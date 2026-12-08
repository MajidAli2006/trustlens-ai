from __future__ import annotations

from app.schemas.analysis import (
    AnalysisStatus,
    DetectionSource,
    FindingSeverity,
    RiskLevel,
    ScanInput,
    ScanInputType,
)
from app.services.engine.engine import AnalysisEngine

ENGINE = AnalysisEngine()


def analyse(text: str, type_: ScanInputType = ScanInputType.text):
    return ENGINE.analyze(ScanInput(type=type_, content=text))


def test_empty_content_is_inconclusive() -> None:
    result = analyse("  ")
    assert result.status is AnalysisStatus.inconclusive
    assert result.risk_level is RiskLevel.inconclusive
    assert result.risk_index is None


def test_benign_text_is_low_not_safe() -> None:
    result = analyse(
        "Hi, are we still on for lunch at the usual place tomorrow at noon?"
    )
    assert result.risk_level is RiskLevel.low
    # We never claim content is safe.
    summary = result.summary.lower()
    assert "safe" not in summary or "not a guarantee" in summary


def test_classic_phishing_is_high_or_critical() -> None:
    text = (
        "URGENT: Your bank account has been suspended. Verify your identity "
        "now by entering your password and the one-time code we sent, or your "
        "account will be permanently closed. Click http://secure-bank.verify-login.ru"
    )
    result = analyse(text)
    assert result.status is AnalysisStatus.completed
    assert result.risk_level in {RiskLevel.high, RiskLevel.critical}
    assert result.risk_index is not None and result.risk_index >= 45
    assert result.findings, "expected findings for an obvious phishing message"


def test_evidence_offsets_point_at_original_text() -> None:
    text = "Please send the one-time passcode to confirm."
    result = analyse(text)
    for finding in result.findings:
        for match in finding.matches:
            assert 0 <= match.start < match.end <= len(text)
            # The engine matched on the original text, so the slice is real.
            assert text[match.start : match.end]


def test_url_finding_uses_static_source() -> None:
    result = analyse("Log in here: http://paypal.account-secure.xyz/login now")
    url_findings = [
        f for f in result.findings if f.source is DetectionSource.static_url_analysis
    ]
    assert url_findings, "expected a static URL finding"


def test_findings_sorted_by_severity_desc() -> None:
    result = analyse(
        "URGENT verify your password and one-time code at http://bad.ru or lose access"
    )
    weights = [FindingSeverity(f.severity) for f in result.findings]
    severity_order = {
        FindingSeverity.critical: 4,
        FindingSeverity.high: 3,
        FindingSeverity.medium: 2,
        FindingSeverity.low: 1,
        FindingSeverity.info: 0,
    }
    scores = [severity_order[s] for s in weights]
    assert scores == sorted(scores, reverse=True)


def test_result_roundtrips_through_json() -> None:
    result = analyse("Verify your account password immediately at http://bad.ru")
    payload = result.model_dump(mode="json")
    assert payload["analysis_id"] == result.analysis_id
    assert payload["score_version"]
    assert isinstance(payload["findings"], list)


def test_limitations_always_present() -> None:
    result = analyse("Hello there, hope you are having a good day today.")
    assert result.limitations, "every result must state its limitations"


def test_genuine_brand_domains_are_not_flagged_as_lookalike() -> None:
    from app.services.engine.url_analyzer import UrlAnalyzer

    analyzer = UrlAnalyzer()
    genuine = [
        "https://www.barclays.co.uk/login",
        "https://amazon.co.uk/orders",
        "https://www.hsbc.co.uk",
        "https://dpd.co.uk/track",
        "https://secure.barclays.co.uk/x",
        "https://paypal.com/signin",
        "https://governor-example.com",
    ]
    for url in genuine:
        codes = [f.code for f in analyzer.analyze(url)]
        assert "URL_BRAND_LOOKALIKE" not in codes, url


def test_brand_lookalikes_are_flagged() -> None:
    from app.services.engine.url_analyzer import UrlAnalyzer

    analyzer = UrlAnalyzer()
    lookalikes = [
        "https://hsbc-secure-verify.top/login",
        "https://barclays.secure-login.top",
        "https://amazon-refund.xyz",
        "http://paypal.account-verify.top",
    ]
    for url in lookalikes:
        codes = [f.code for f in analyzer.analyze(url)]
        assert "URL_BRAND_LOOKALIKE" in codes, url
