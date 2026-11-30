import asyncio
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..config import settings
from ..db import SessionLocal, get_db
from ..models import Call, Consent, Lead, LeadStatus
from ..services import dnd, mock_sarvam, sarvam
from .webhooks import handle_call_result

router = APIRouter(tags=["calls"])

# One batch at a time (demo). Lives in memory, resets when the server restarts.
batch = {"running": False, "total": 0, "done": 0, "failed": 0, "current": "", "started_at": None, "stop": False}


async def place_call(lead: Lead, db: Session) -> dict:
    """Start one call for a lead that passed the checks. Shared by single and batch calls."""
    call = Call(lead_id=lead.id)
    db.add(call)
    db.commit()
    if settings.sarvam_mock:
        payload = mock_sarvam.fake_payload(lead, call.id)
        call.sarvam_call_id = payload["attempt_id"]
        db.commit()
        handle_call_result(payload, db)
        db.refresh(lead)
        return {"call_id": call.id, "mock": True, "lead_status": lead.status.value}
    try:
        call.sarvam_call_id = await sarvam.start_outbound_call(lead, call.id)
        call.state = "ringing"
    except Exception as e:
        call.state = "failed"
        call.summary = f"Could not start call: {str(e)[:200]}"
        db.commit()
        raise
    db.commit()
    return {"call_id": call.id, "state": call.state}


@router.post("/leads/{lead_id}/call")
async def start_call(lead_id: int, db: Session = Depends(get_db)):
    lead = db.get(Lead, lead_id)
    if not lead:
        raise HTTPException(404, "Lead not found")
    ok, reason = dnd.can_call(lead)
    if not ok:
        raise HTTPException(409, reason)
    try:
        return await place_call(lead, db)
    except Exception as e:
        raise HTTPException(502, str(e))


def next_leads(db: Session, limit: int) -> list[Lead]:
    """Not-called leads that are allowed to be called, oldest first."""
    q = (select(Lead).join(Consent, Consent.lead_id == Lead.id)
         .where(Lead.status == LeadStatus.new, Consent.call_ok.is_(True))
         .order_by(Lead.id).limit(limit))
    return list(db.scalars(q).all())


def ringing_now(db: Session) -> int:
    # Calls stuck "ringing" for 15+ min are treated as lost.
    cutoff = datetime.now(timezone.utc) - timedelta(minutes=15)
    for c in db.scalars(select(Call).where(Call.state == "ringing", Call.created_at < cutoff)).all():
        c.state = "failed"
        c.summary = c.summary or "No result from Sarvam after 15 minutes."
    db.commit()
    return db.scalar(select(func.count()).select_from(Call).where(Call.state == "ringing"))


async def run_batch(lead_ids: list[int]):
    db = SessionLocal()
    try:
        for lid in lead_ids:
            if batch["stop"]:
                break
            # Stay under Sarvam's concurrent-call limit.
            while not settings.sarvam_mock and ringing_now(db) >= settings.max_concurrent_calls:
                if batch["stop"]:
                    break
                await asyncio.sleep(5)
            lead = db.get(Lead, lid)
            ok, _ = dnd.can_call(lead) if lead else (False, "")
            if not ok or lead.status != LeadStatus.new:
                batch["done"] += 1
                continue
            batch["current"] = lead.business_name or lead.first_name
            try:
                await place_call(lead, db)
            except Exception:
                batch["failed"] += 1
            batch["done"] += 1
            await asyncio.sleep(settings.batch_gap_seconds)
    finally:
        batch["running"] = False
        batch["current"] = ""
        db.close()


@router.post("/calls/batch")
async def start_batch(background: BackgroundTasks, limit: int = 20, db: Session = Depends(get_db)):
    if batch["running"]:
        raise HTTPException(409, "A batch is already running. Wait for it to finish or stop it.")
    limit = max(1, min(limit, 100))
    leads = next_leads(db, limit)
    if not leads:
        raise HTTPException(409, "No leads to call. Leads need status 'Not called' and 'OK to call'.")
    batch.update(running=True, total=len(leads), done=0, failed=0, current="", stop=False,
                 started_at=datetime.now(timezone.utc).isoformat())
    background.add_task(run_batch, [l.id for l in leads])
    return {"queued": len(leads)}


@router.get("/calls/batch")
def batch_status(db: Session = Depends(get_db)):
    waiting = db.scalar(select(func.count()).select_from(Lead).join(Consent, Consent.lead_id == Lead.id)
                        .where(Lead.status == LeadStatus.new, Consent.call_ok.is_(True)))
    return {**batch, "ready_to_call": waiting}


@router.post("/calls/batch/stop")
def stop_batch():
    batch["stop"] = True
    return {"stopping": batch["running"]}
