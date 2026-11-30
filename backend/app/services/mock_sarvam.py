"""Fake Sarvam for the demo. Builds a webhook payload like the real one."""
import random
import uuid

from ..models import Lead

SCENARIOS = [
    ("positive", "yes", "website", "Friday 4 PM", "Interested in a website. Wants a call with the team."),
    ("negative", "no", "none", "", "Not interested right now."),
    ("reschedule", "no", "", "Tomorrow 11 AM", "Busy now. Asked to call back tomorrow."),
    ("schedule", "yes", "mobile app", "Monday 10 AM", "Wants a mobile app. Meeting booked for Monday."),
]


def fake_payload(lead: Lead, call_id: int) -> dict:
    status, wa, req, when, summary = random.choice(SCENARIOS)
    return {
        "attempt_id": f"mock-{uuid.uuid4()}",
        "status": "connected",
        "channel_info": {"channel_type": "v2v", "channel_provider": "mock", "agent_phone_number": "+910000000000"},
        "app_id": "mock",
        "app_version": 1,
        "duration": random.randint(30, 180),
        "interaction_id": None,
        "failure_reason": None,
        "final_agent_variables": {
            "call_summary": summary,
            "lead_status": status,
            "whatsapp_ok": wa,
            "requirement": req,
            "next_call_time": when,
        },
        "webhook_config": {"url": "mock", "metadata": {"call_id": call_id, "lead_id": lead.id}},
        "interaction_transcript": [
            {"role": "agent", "en_text": f"Hi {lead.first_name}, this is Gravia, an AI assistant from Gravity Innovation."},
            {"role": "user", "en_text": "(mock call)"},
        ],
    }
