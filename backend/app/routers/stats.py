from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..db import get_db
from ..models import Call, Lead, LeadStatus

router = APIRouter(prefix="/stats", tags=["stats"])


@router.get("")
def stats(db: Session = Depends(get_db)):
    by_status = {s.value: 0 for s in LeadStatus}
    for st, n in db.execute(select(Lead.status, func.count()).group_by(Lead.status)).all():
        by_status[st.value] = n

    since = datetime.now(timezone.utc) - timedelta(days=6)
    rows = db.scalars(select(Call).where(Call.created_at >= since.replace(hour=0, minute=0, second=0, microsecond=0))).all()
    days = {(date.today() - timedelta(days=i)).isoformat(): 0 for i in range(6, -1, -1)}
    for c in rows:
        d = c.created_at.date().isoformat()
        if d in days:
            days[d] += 1

    today = date.today().isoformat()
    return {
        "total_leads": db.scalar(select(func.count()).select_from(Lead)),
        "total_calls": db.scalar(select(func.count()).select_from(Call)),
        "calls_today": days.get(today, 0),
        "connected_calls": db.scalar(select(func.count()).select_from(Call).where(Call.sarvam_status == "connected")),
        "whatsapp_sent": db.scalar(select(func.count()).select_from(Call).where(Call.whatsapp_result == "sent")),
        "by_status": by_status,
        "calls_by_day": [{"day": d, "calls": n} for d, n in days.items()],
    }
