from fastapi import APIRouter, Depends, HTTPException, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..db import get_db
from ..models import Call, Consent, LeadStatus
from ..services import whatsapp

router = APIRouter(prefix="/webhooks", tags=["webhooks"])

STATUSES = {s.value for s in LeadStatus}


@router.post("/sarvam")
async def sarvam_webhook(request: Request, token: str = "", db: Session = Depends(get_db)):
    # Sarvam sends no signature, so we check our own token in the URL.
    if token != settings.webhook_token:
        raise HTTPException(403, "Bad token")
    return handle_call_result(await request.json(), db)


def handle_call_result(p: dict, db: Session) -> dict:

    meta = (p.get("webhook_config") or {}).get("metadata") or {}
    call = db.get(Call, meta.get("call_id")) if meta.get("call_id") else None
    if call is None:
        call = db.scalar(select(Call).where(Call.sarvam_call_id == p.get("attempt_id")))
    if call is None:
        return {"ok": False, "reason": "unknown call"}

    call.sarvam_status = p.get("status", "")
    call.duration_sec = int(p.get("duration") or 0)
    call.interaction_id = p.get("interaction_id")
    call.state = "done" if call.sarvam_status == "connected" else "failed"

    turns = p.get("interaction_transcript") or []
    call.transcript = "\n".join(f"{t.get('role')}: {t.get('en_text')}" for t in turns)

    v = p.get("final_agent_variables") or {}
    call.summary = str(v.get("call_summary") or "")
    call.requirement = str(v.get("requirement") or "")
    call.next_call_text = str(v.get("next_call_time") or "")

    lead = call.lead
    status = str(v.get("lead_status") or "").lower()
    if status in STATUSES:
        lead.status = LeadStatus(status)

    if str(v.get("whatsapp_ok") or "").lower() in ("yes", "true"):
        if lead.consent is None:
            lead.consent = Consent(lead_id=lead.id, source="call")
        lead.consent.whatsapp_ok = True
        if settings.whatsapp_enabled:
            try:
                whatsapp.send_template(lead.phone, params=whatsapp.greeting_params(lead.first_name))
                call.whatsapp_result = "sent"
            except Exception as e:  # keep the call result even if WhatsApp fails
                call.whatsapp_result = str(e)[:300]
        else:
            call.whatsapp_result = "skipped (WHATSAPP_ENABLED=false)"

    db.commit()
    return {"ok": True}


@router.post("/whatsapp")
async def whatsapp_webhook(request: Request):
    # TODO: delivery status + replies from Meta.
    return {"received": True}
