import csv
import io

from fastapi.responses import StreamingResponse

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..models import Call, Consent, Lead

router = APIRouter(prefix="/leads", tags=["leads"])

FIELDS = ["phone", "first_name", "last_name", "business_name", "business_type", "city", "notes"]


@router.post("/upload")
async def upload_csv(file: UploadFile = File(...), db: Session = Depends(get_db)):
    if not file.filename.lower().endswith(".csv"):
        raise HTTPException(400, "Need a .csv file")
    text = (await file.read()).decode("utf-8-sig")
    added, skipped = 0, 0
    for row in csv.DictReader(io.StringIO(text)):
        phone = (row.get("phone") or "").strip()
        if not phone or db.scalar(select(Lead).where(Lead.phone == phone)):
            skipped += 1
            continue
        db.add(Lead(**{f: (row.get(f) or "").strip() for f in FIELDS}))
        added += 1
    db.commit()
    return {"added": added, "skipped": skipped}


def lead_out(lead: Lead) -> dict:
    last = max(lead.calls, key=lambda c: c.id) if lead.calls else None
    return {
        "id": lead.id, "phone": lead.phone, "first_name": lead.first_name, "last_name": lead.last_name,
        "business_name": lead.business_name, "business_type": lead.business_type, "city": lead.city,
        "notes": lead.notes, "status": lead.status.value, "created_at": lead.created_at,
        "call_ok": bool(lead.consent and lead.consent.call_ok),
        "whatsapp_ok": bool(lead.consent and lead.consent.whatsapp_ok),
        "calls": len(lead.calls),
        "last_summary": last.summary if last else "",
        "last_call_at": last.created_at if last else None,
    }


def call_out(c: Call) -> dict:
    return {
        "id": c.id, "state": c.state, "sarvam_status": c.sarvam_status, "duration_sec": c.duration_sec,
        "summary": c.summary, "requirement": c.requirement, "next_call_text": c.next_call_text,
        "transcript": c.transcript, "whatsapp_result": c.whatsapp_result, "created_at": c.created_at,
    }


@router.get("")
def list_leads(status: str | None = None, q: str | None = None, db: Session = Depends(get_db)):
    query = select(Lead).order_by(Lead.id.desc())
    if status:
        query = query.where(Lead.status == status)
    if q:
        like = f"%{q}%"
        query = query.where(Lead.first_name.ilike(like) | Lead.business_name.ilike(like) | Lead.phone.ilike(like) | Lead.city.ilike(like))
    return [lead_out(l) for l in db.scalars(query).all()]


@router.get("/export.csv")
def export_csv(db: Session = Depends(get_db)):
    buf = io.StringIO()
    w = csv.writer(buf)
    w.writerow(FIELDS + ["status", "calls", "last_summary", "whatsapp_ok"])
    for l in db.scalars(select(Lead).order_by(Lead.id)).all():
        o = lead_out(l)
        w.writerow([o[f] for f in FIELDS] + [o["status"], o["calls"], o["last_summary"], o["whatsapp_ok"]])
    buf.seek(0)
    return StreamingResponse(iter([buf.getvalue()]), media_type="text/csv",
                             headers={"Content-Disposition": "attachment; filename=leads_export.csv"})


@router.get("/{lead_id}")
def get_lead(lead_id: int, db: Session = Depends(get_db)):
    lead = db.get(Lead, lead_id)
    if not lead:
        raise HTTPException(404, "Lead not found")
    out = lead_out(lead)
    out["call_history"] = [call_out(c) for c in sorted(lead.calls, key=lambda c: c.id, reverse=True)]
    return out


@router.post("/{lead_id}/consent")
def set_consent(lead_id: int, call_ok: bool = True, whatsapp_ok: bool = False, source: str = "test number", db: Session = Depends(get_db)):
    """Demo: mark a test number as OK to call."""
    lead = db.get(Lead, lead_id)
    if not lead:
        raise HTTPException(404, "Lead not found")
    if lead.consent is None:
        lead.consent = Consent(lead_id=lead.id)
    lead.consent.call_ok = call_ok
    lead.consent.whatsapp_ok = whatsapp_ok
    lead.consent.source = source
    db.commit()
    return {"ok": True}


@router.post("/{lead_id}/whatsapp-test")
def whatsapp_test(lead_id: int, db: Session = Depends(get_db)):
    """Send the greeting template to this lead now (for testing)."""
    from ..services import whatsapp
    lead = db.get(Lead, lead_id)
    if not lead:
        raise HTTPException(404, "Lead not found")
    try:
        return {"ok": True, "provider": whatsapp.settings.whatsapp_provider,
                "result": whatsapp.send_template(lead.phone, params=whatsapp.greeting_params(lead.first_name))}
    except Exception as e:
        raise HTTPException(502, str(e))
