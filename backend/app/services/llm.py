STATUSES = ["positive", "negative", "reschedule", "schedule", "converted"]


async def summarize(transcript: str) -> dict:
    """Return {"summary": str, "status": one of STATUSES, "whatsapp_ok": bool, "next_call_at": str|None}."""
    # TODO: call Sarvam LLM API with a JSON-only prompt.
    raise NotImplementedError
