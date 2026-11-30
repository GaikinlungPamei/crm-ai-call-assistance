from ..models import Lead


def can_call(lead: Lead) -> tuple[bool, str]:
    """Demo rule: only call leads with saved consent."""
    if not lead.consent or not lead.consent.call_ok:
        return False, "No call consent for this lead"
    # TODO: real DND/NCPR check before going live.
    return True, ""
