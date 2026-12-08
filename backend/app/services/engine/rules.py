from __future__ import annotations

from dataclasses import dataclass, field

from app.schemas.analysis import (
    DetectionSource,
    Finding,
    FindingSeverity,
    ScamCategory,
)

from . import text_matcher as tm

RULES_VERSION = "rules-v1"


@dataclass
class KeywordRule:
    code: str
    severity: FindingSeverity
    explanation: str
    phrases: list[str]
    category: ScamCategory | None = None
    source: DetectionSource = DetectionSource.deterministic_rule
    _pattern: object = field(default=None, init=False, repr=False)

    def __post_init__(self) -> None:
        self._pattern = tm.build_pattern(self.phrases)

    def evaluate(self, text: str) -> Finding | None:
        found = tm.ranges(text, self._pattern)  # type: ignore[arg-type]
        if not found:
            return None
        return Finding(
            code=self.code,
            severity=self.severity,
            evidence=tm.snippet(text, found[0]),
            explanation=self.explanation,
            source=self.source,
            category=self.category,
            matches=found,
        )


RULES: list[KeywordRule] = [
    KeywordRule(
        code="OTP_REQUEST",
        severity=FindingSeverity.critical,
        category=ScamCategory.otp_request,
        explanation=(
            "The message asks for a one-time passcode or verification code. "
            "Genuine organisations never ask you to share these."
        ),
        phrases=[
            "one-time passcode",
            "one time passcode",
            "one-time code",
            "verification code",
            "security code",
            "otp",
            "passcode we sent",
            "code we sent",
            "read me the code",
            "share the code",
        ],
    ),
    KeywordRule(
        code="CREDENTIAL_REQUEST",
        severity=FindingSeverity.high,
        category=ScamCategory.credential_request,
        explanation=(
            "The message asks for a password, PIN or full card details. "
            "Legitimate organisations do not request these in full."
        ),
        phrases=[
            "enter your password",
            "confirm your password",
            "your pin",
            "card number",
            "full card details",
            "login details",
            "log in to confirm",
            "verify your login",
            "update your password",
            "confirm your card",
            "cvv",
            "security number on the back",
        ],
    ),
    KeywordRule(
        code="REMOTE_ACCESS",
        severity=FindingSeverity.critical,
        category=ScamCategory.remote_access_request,
        explanation=(
            "The message asks you to install remote-access software, which lets "
            "a stranger control your device."
        ),
        phrases=[
            "anydesk",
            "teamviewer",
            "remote access",
            "install this app so we can",
            "download the support tool",
            "give us access to your",
            "screen share",
            "quick support",
        ],
    ),
    KeywordRule(
        code="UNUSUAL_PAYMENT",
        severity=FindingSeverity.high,
        category=ScamCategory.unusual_payment_method,
        explanation=(
            "Payment is requested via an unusual or hard-to-reverse method, a "
            "common sign of fraud."
        ),
        phrases=[
            "gift card",
            "gift cards",
            "itunes card",
            "google play card",
            "steam card",
            "voucher code",
            "bitcoin",
            "crypto",
            "cryptocurrency",
            "usdt",
            "western union",
            "moneygram",
            "bank transfer today",
            "send the money to",
        ],
    ),
    KeywordRule(
        code="PAYMENT_REDIRECTION",
        severity=FindingSeverity.high,
        category=ScamCategory.payment_redirection,
        explanation=(
            "The message states that bank or payment details have changed. "
            "Payment-redirection fraud relies on this exact move."
        ),
        phrases=[
            "our bank details have changed",
            "new bank details",
            "updated account details",
            "please use the new account",
            "change of bank account",
            "remit to the new",
            "account has been updated",
            "pay into this account instead",
        ],
    ),
    KeywordRule(
        code="URGENCY",
        severity=FindingSeverity.medium,
        category=ScamCategory.urgency_pressure,
        explanation=(
            "The message uses time pressure to push you into acting before you "
            "can check it."
        ),
        phrases=[
            "within 30 minutes",
            "within 24 hours",
            "act now",
            "immediately",
            "urgent",
            "as soon as possible",
            "right away",
            "final notice",
            "last warning",
            "account will be suspended",
            "account will be closed",
            "expires today",
            "limited time",
        ],
    ),
    KeywordRule(
        code="THREAT_INTIMIDATION",
        severity=FindingSeverity.high,
        category=ScamCategory.government_impersonation,
        explanation=(
            "The message threatens arrest, fines or legal action to frighten you "
            "into complying."
        ),
        phrases=[
            "you will be arrested",
            "arrest warrant",
            "legal action will be taken",
            "you owe tax",
            "unpaid tax",
            "national insurance number has been",
            "suspended due to suspicious activity",
            "court case",
            "police will",
        ],
    ),
    KeywordRule(
        code="DELIVERY_FEE",
        severity=FindingSeverity.medium,
        category=ScamCategory.delivery_scam,
        explanation=(
            'A small "redelivery" or "customs" fee is requested for a parcel — a '
            "widespread delivery-scam pattern."
        ),
        phrases=[
            "redelivery fee",
            "reschedule your delivery",
            "pay a small fee",
            "customs fee",
            "shipping fee to release",
            "parcel is waiting",
            "unable to deliver your parcel",
            "package could not be delivered",
        ],
    ),
    KeywordRule(
        code="BANK_IMPERSONATION",
        severity=FindingSeverity.medium,
        category=ScamCategory.bank_impersonation,
        explanation=(
            "The message claims to be from a bank and prompts account action — "
            "verify independently via the number on your card."
        ),
        phrases=[
            "your account has been locked",
            "unusual activity on your account",
            "verify your account",
            "confirm your identity",
            "suspicious transaction",
            "reactivate your account",
            "your card has been blocked",
        ],
    ),
    KeywordRule(
        code="FAMILY_IMPERSONATION",
        severity=FindingSeverity.high,
        category=ScamCategory.family_impersonation,
        explanation=(
            "The message claims to be a family member messaging from a new number "
            "and needing money — a known impersonation scam."
        ),
        phrases=[
            "this is my new number",
            "i lost my phone",
            "mum its me",
            "mum it's me",
            "dad its me",
            "hi mum",
            "hi dad",
            "i need money",
            "can you send me money",
            "phone is broken",
            "pay this bill for me",
        ],
    ),
    KeywordRule(
        code="JOB_SCAM",
        severity=FindingSeverity.medium,
        category=ScamCategory.fake_job_offer,
        explanation=(
            'Unsolicited high-pay, low-effort "work" offers are a common '
            "recruitment-scam hook."
        ),
        phrases=[
            "earn £",
            "work from home earning",
            "part-time job paying",
            "no experience needed",
            "daily payout",
            "simple tasks",
            "rate the products",
            "pay a deposit to start",
        ],
    ),
    KeywordRule(
        code="INVESTMENT_SCAM",
        severity=FindingSeverity.medium,
        category=ScamCategory.investment_scam,
        explanation=(
            "Guaranteed or unusually high investment returns are a hallmark of "
            "investment fraud."
        ),
        phrases=[
            "guaranteed returns",
            "guaranteed profit",
            "risk-free investment",
            "double your money",
            "high returns",
            "exclusive investment opportunity",
            "crypto investment",
        ],
    ),
    KeywordRule(
        code="SECRECY",
        severity=FindingSeverity.low,
        explanation=(
            "You are asked to keep the request secret or not to contact anyone — "
            "a tactic to stop you from checking."
        ),
        phrases=[
            "don't tell anyone",
            "do not tell anyone",
            "keep this confidential",
            "don't contact the bank",
            "do not call us back",
            "between us",
        ],
    ),
]
