from __future__ import annotations

from app.schemas.analysis import DetectionSource, Finding, VerificationStep

INDEPENDENT = VerificationStep(
    id="verify_independently",
    description=(
        "Contact the organisation using a number or website you find yourself "
        "(e.g. the number on your bank card), not the details in this message."
    ),
)
_DONT_CLICK = VerificationStep(
    id="do_not_click",
    description=(
        "Do not tap any links or scan any QR codes in the message until you have "
        "verified it independently."
    ),
)
_URL_CHECK = VerificationStep(
    id="inspect_url",
    description=(
        "Check the web address carefully for look-alike spellings and unexpected "
        "domains. When in doubt, type the official address in yourself."
    ),
)

_BY_CODE: dict[str, VerificationStep] = {
    "OTP_REQUEST": VerificationStep(
        id="never_share_otp",
        description=(
            "Never share a one-time passcode. No genuine bank or company will ask "
            "you to read one out or type it into a link."
        ),
    ),
    "PAYMENT_REDIRECTION": VerificationStep(
        id="confirm_bank_change",
        description=(
            "Call the supplier on a previously known number to confirm any change "
            "of bank details before paying. Treat changed details as unverified."
        ),
    ),
    "REMOTE_ACCESS": VerificationStep(
        id="no_remote_software",
        description=(
            'Do not install any remote-access or "support" software. Hang up and '
            "contact the company through an official channel."
        ),
    ),
    "UNUSUAL_PAYMENT": VerificationStep(
        id="question_payment_method",
        description=(
            "Be very cautious of gift cards, cryptocurrency or wire transfers — "
            "these are chosen by fraudsters because they are hard to reverse."
        ),
    ),
    "FAMILY_IMPERSONATION": VerificationStep(
        id="call_known_number",
        description=(
            "Call your relative on their existing, saved number — or ask a "
            "question only they could answer — before sending anything."
        ),
    ),
}


def build(findings: list[Finding]) -> list[VerificationStep]:
    steps: dict[str, VerificationStep] = {}
    has_url = any(f.source == DetectionSource.static_url_analysis for f in findings)
    if findings:
        steps[INDEPENDENT.id] = INDEPENDENT
        steps[_DONT_CLICK.id] = _DONT_CLICK
    if has_url:
        steps[_URL_CHECK.id] = _URL_CHECK
    for f in findings:
        step = _BY_CODE.get(f.code)
        if step is not None:
            steps[step.id] = step
    return list(steps.values())
