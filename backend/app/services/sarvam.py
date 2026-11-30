import httpx

from ..config import settings
from ..models import Lead

BASE = "https://apps.sarvam.ai/api/outbounds/v1"


def build_brief(lead: Lead) -> dict:
    """Input variables the agent uses in its script."""
    return {
        "first_name": lead.first_name,
        "business_name": lead.business_name,
        "business_type": lead.business_type,
        "city": lead.city,
        "notes": lead.notes,
    }


async def start_outbound_call(lead: Lead, call_id: int) -> str:
    """Ask Sarvam to call the lead. Returns Sarvam attempt_id."""
    url = f"{BASE}/orgs/{settings.sarvam_org_id}/workspaces/{settings.sarvam_workspace_id}/outbounds"
    body = {
        "app_config": {
            "app_id": settings.sarvam_app_id,
            "app_version": settings.sarvam_app_version,
            "connection_config": {
                "connection_id": settings.sarvam_connection_id,
                "agent_phone_number": settings.sarvam_agent_phone,
            },
            "agent_variables": build_brief(lead),
        },
        "user_config": {"user_phone_number": lead.phone},
        "webhook_config": {
            "url": f"{settings.public_base_url}/webhooks/sarvam?token={settings.webhook_token}",
            "metadata": {"call_id": call_id, "lead_id": lead.id},
        },
    }
    async with httpx.AsyncClient(timeout=20) as client:
        r = await client.post(url, json=body, headers={"X-API-Key": settings.sarvam_api_key})
        if r.status_code >= 400:
            raise RuntimeError(f"Sarvam error {r.status_code}: {r.text}")
        return r.json()["attempt_id"]
