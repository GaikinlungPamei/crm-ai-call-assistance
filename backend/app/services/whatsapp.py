"""Send WhatsApp templates through Meta Cloud API or the 360dialog sandbox.

WHATSAPP_PROVIDER=meta  -> Meta Cloud API (needs verified business)
WHATSAPP_PROVIDER=d360  -> 360dialog sandbox (demo: only your own number, 25 messages max)
"""
import httpx

from ..config import settings

META_GRAPH = "https://graph.facebook.com/v25.0"
D360_SANDBOX = "https://waba-sandbox.360dialog.io/v1"


def _template(name: str, lang: str, params: list[str] | None) -> dict:
    tpl: dict = {"name": name, "language": {"code": lang}}
    if params:
        tpl["components"] = [{"type": "body", "parameters": [{"type": "text", "text": p} for p in params]}]
    return tpl


def send_template(to: str, template: str | None = None, lang: str | None = None, params: list[str] | None = None) -> dict:
    """Send an approved WhatsApp template. Returns provider JSON or raises."""
    to = to.lstrip("+")
    if settings.whatsapp_provider == "d360":
        name = template or settings.d360_template
        body = {"messaging_product": "whatsapp", "recipient_type": "individual", "to": to,
                "type": "template", "template": _template(name, lang or settings.d360_template_lang, params)}
        url = f"{D360_SANDBOX}/messages"
        headers = {"D360-API-KEY": settings.d360_api_key}
    else:
        name = template or settings.whatsapp_template
        body = {"messaging_product": "whatsapp", "to": to, "type": "template",
                "template": _template(name, lang or settings.whatsapp_template_lang, params)}
        url = f"{META_GRAPH}/{settings.whatsapp_phone_number_id}/messages"
        headers = {"Authorization": f"Bearer {settings.whatsapp_token}"}

    r = httpx.post(url, json=body, headers=headers, timeout=15)
    if r.status_code >= 400:
        raise RuntimeError(f"WhatsApp ({settings.whatsapp_provider}) error {r.status_code}: {r.text[:200]}")
    return r.json()


def greeting_params(first_name: str) -> list[str] | None:
    """The 360dialog sandbox template has one placeholder; hello_world has none."""
    if settings.whatsapp_provider == "d360":
        return [first_name or "there"]
    return None
