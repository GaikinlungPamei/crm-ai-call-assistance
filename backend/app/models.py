import enum
from datetime import datetime

from sqlalchemy import DateTime, Enum, ForeignKey, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db import Base


class LeadStatus(str, enum.Enum):
    new = "new"
    positive = "positive"
    negative = "negative"
    reschedule = "reschedule"
    schedule = "schedule"
    converted = "converted"


class Lead(Base):
    __tablename__ = "leads"

    id: Mapped[int] = mapped_column(primary_key=True)
    phone: Mapped[str] = mapped_column(String(20), unique=True, index=True)
    first_name: Mapped[str] = mapped_column(String(100), default="")
    last_name: Mapped[str] = mapped_column(String(100), default="")
    business_name: Mapped[str] = mapped_column(String(200), default="")
    business_type: Mapped[str] = mapped_column(String(100), default="")
    city: Mapped[str] = mapped_column(String(100), default="")
    notes: Mapped[str] = mapped_column(Text, default="")
    status: Mapped[LeadStatus] = mapped_column(Enum(LeadStatus), default=LeadStatus.new)
    next_call_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    calls: Mapped[list["Call"]] = relationship(back_populates="lead")
    consent: Mapped["Consent | None"] = relationship(back_populates="lead", uselist=False)


class Call(Base):
    __tablename__ = "calls"

    id: Mapped[int] = mapped_column(primary_key=True)
    lead_id: Mapped[int] = mapped_column(ForeignKey("leads.id"), index=True)
    sarvam_call_id: Mapped[str | None] = mapped_column(String(100), index=True)
    state: Mapped[str] = mapped_column(String(30), default="queued")  # queued, ringing, done, failed
    transcript: Mapped[str] = mapped_column(Text, default="")
    summary: Mapped[str] = mapped_column(Text, default="")
    requirement: Mapped[str] = mapped_column(Text, default="")
    next_call_text: Mapped[str] = mapped_column(String(200), default="")
    sarvam_status: Mapped[str] = mapped_column(String(30), default="")  # connected, no_answer, busy, failed
    interaction_id: Mapped[str | None] = mapped_column(String(100))
    whatsapp_result: Mapped[str] = mapped_column(String(300), default="")  # sent / error text / skipped
    recording_url: Mapped[str] = mapped_column(String(500), default="")
    duration_sec: Mapped[int] = mapped_column(default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    lead: Mapped[Lead] = relationship(back_populates="calls")


class Consent(Base):
    __tablename__ = "consents"

    id: Mapped[int] = mapped_column(primary_key=True)
    lead_id: Mapped[int] = mapped_column(ForeignKey("leads.id"), unique=True)
    call_ok: Mapped[bool] = mapped_column(default=False)
    whatsapp_ok: Mapped[bool] = mapped_column(default=False)
    source: Mapped[str] = mapped_column(String(100), default="")  # e.g. "test number", "call"
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    lead: Mapped[Lead] = relationship(back_populates="consent")
