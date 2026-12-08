from __future__ import annotations

import re
from dataclasses import dataclass

from app.schemas.analysis import (
    DetectionSource,
    EvidenceMatch,
    Finding,
    FindingSeverity,
    ScamCategory,
)

_URL_RE = re.compile(r"\b((?:https?://|www\.)[^\s<>()\[\]\"]+)", re.IGNORECASE)
_IP_RE = re.compile(r"^\d{1,3}(\.\d{1,3}){3}$")

_SUSPICIOUS_TLDS = {
    "zip",
    "mov",
    "top",
    "xyz",
    "link",
    "click",
    "country",
    "gq",
    "work",
    "review",
    "kim",
    "loan",
    "rest",
}
_SHORTENERS = {
    "bit.ly",
    "tinyurl.com",
    "t.co",
    "goo.gl",
    "ow.ly",
    "is.gd",
    "buff.ly",
    "rebrand.ly",
    "cutt.ly",
    "shorturl.at",
}
# Multi-label public suffixes, so the registrable domain of "barclays.co.uk" is
# "barclays.co.uk" rather than "co.uk". Offline and curated (no network); the
# set is small and UK-centric to match the brand list below. This is not a full
# Public Suffix List; add entries as the brand set grows.
_MULTI_LABEL_SUFFIXES = {
    "co.uk",
    "org.uk",
    "gov.uk",
    "ac.uk",
    "me.uk",
    "ltd.uk",
    "plc.uk",
    "net.uk",
    "sch.uk",
    "nhs.uk",
    "police.uk",
    "mod.uk",
    "com.au",
    "net.au",
    "org.au",
    "co.jp",
    "co.nz",
    "co.za",
    "com.br",
}

# Brand token -> the official registrable domains it is allowed to appear on.
# A link that mentions the brand on any other registrable domain is flagged.
# Keep the official set honest: include a brand's real alternates so genuine
# sites are never called impersonations.
_BRAND_DOMAINS = {
    "hmrc": ("gov.uk",),
    "dvla": ("gov.uk",),
    "royalmail": ("royalmail.com",),
    "dpd": ("dpd.co.uk", "dpd.com"),
    "evri": ("evri.com",),
    "paypal": ("paypal.com",),
    "netflix": ("netflix.com",),
    "amazon": ("amazon.co.uk", "amazon.com"),
    "barclays": ("barclays.co.uk", "barclays.com"),
    "natwest": ("natwest.com",),
    "hsbc": ("hsbc.co.uk", "hsbc.com"),
    "lloyds": ("lloydsbank.com", "lloyds.com"),
    "monzo": ("monzo.com",),
}


@dataclass
class ExtractedUrl:
    raw: str
    start: int
    end: int
    host: str

    @property
    def match(self) -> EvidenceMatch:
        return EvidenceMatch(start=self.start, end=self.end)

    @property
    def is_ip_host(self) -> bool:
        return bool(_IP_RE.match(self.host))

    @property
    def has_punycode(self) -> bool:
        return "xn--" in self.host

    @property
    def has_non_ascii(self) -> bool:
        return any(ord(c) > 127 for c in self.host)

    @property
    def registrable_domain(self) -> str:
        parts = self.host.split(".")
        if len(parts) <= 2:
            return self.host
        last_two = ".".join(parts[-2:])
        if last_two in _MULTI_LABEL_SUFFIXES and len(parts) >= 3:
            return ".".join(parts[-3:])
        return last_two

    @property
    def tld(self) -> str:
        parts = self.host.split(".")
        return parts[-1] if parts else ""

    @property
    def labels(self) -> set[str]:
        """Host labels, split on dots and hyphens, so a brand is matched as a
        whole label (``barclays`` in ``barclays-secure.top``) rather than as a
        loose substring (which would match ``gov`` inside ``governor.com``)."""
        return {label for label in re.split(r"[.\-]", self.host) if label}


class UrlAnalyzer:
    """Static, offline URL inspection. It does not resolve, open or follow any
    URL, so a scanned link cannot be used to reach an internal host."""

    def extract(self, text: str) -> list[ExtractedUrl]:
        urls: list[ExtractedUrl] = []
        for m in _URL_RE.finditer(text):
            raw = m.group(1)
            has_scheme = raw.lower().startswith("http")
            rest = raw.split("://", 1)[1] if has_scheme else raw
            if rest.lower().startswith("www."):
                rest = rest[4:]
            host = re.split(r"[/?#]", rest, maxsplit=1)[0].lower()
            urls.append(ExtractedUrl(raw=raw, start=m.start(), end=m.end(), host=host))
        return urls

    def analyze(self, text: str) -> list[Finding]:
        findings: list[Finding] = []
        for url in self.extract(text):
            if not url.host:
                continue
            if url.is_ip_host:
                findings.append(
                    Finding(
                        code="URL_IP_ADDRESS",
                        severity=FindingSeverity.high,
                        evidence=url.raw,
                        explanation=(
                            "The link points directly to a numeric IP address "
                            "rather than a named domain. Legitimate "
                            "organisations rarely do this."
                        ),
                        source=DetectionSource.static_url_analysis,
                        category=ScamCategory.phishing,
                        matches=[url.match],
                    )
                )
            if url.has_punycode or url.has_non_ascii:
                findings.append(
                    Finding(
                        code="URL_HOMOGRAPH",
                        severity=FindingSeverity.high,
                        evidence=url.raw,
                        explanation=(
                            "The web address uses internationalised or Punycode "
                            "characters (xn--), which can disguise a look-alike domain."
                        ),
                        source=DetectionSource.static_url_analysis,
                        category=ScamCategory.phishing,
                        matches=[url.match],
                    )
                )
            if url.registrable_domain in _SHORTENERS:
                findings.append(
                    Finding(
                        code="URL_SHORTENER",
                        severity=FindingSeverity.medium,
                        evidence=url.raw,
                        explanation=(
                            "The link uses a URL shortener, so its true destination "
                            "is hidden until opened."
                        ),
                        source=DetectionSource.static_url_analysis,
                        category=ScamCategory.phishing,
                        matches=[url.match],
                    )
                )
            if url.tld in _SUSPICIOUS_TLDS:
                findings.append(
                    Finding(
                        code="URL_SUSPICIOUS_TLD",
                        severity=FindingSeverity.low,
                        evidence=url.raw,
                        explanation=(
                            f'The domain ends in ".{url.tld}", a top-level domain '
                            "commonly abused in fraudulent campaigns."
                        ),
                        source=DetectionSource.static_url_analysis,
                        matches=[url.match],
                    )
                )
            self._check_brand(url, findings)
        return findings

    @staticmethod
    def _check_brand(url: ExtractedUrl, findings: list[Finding]) -> None:
        labels = url.labels
        for brand, officials in _BRAND_DOMAINS.items():
            if brand in labels and url.registrable_domain not in officials:
                findings.append(
                    Finding(
                        code="URL_BRAND_LOOKALIKE",
                        severity=FindingSeverity.high,
                        evidence=url.raw,
                        explanation=(
                            f'The address mentions "{brand}" but its registrable '
                            f'domain is "{url.registrable_domain}", not the official '
                            f'"{officials[0]}". This is a common impersonation '
                            "technique."
                        ),
                        source=DetectionSource.static_url_analysis,
                        category=ScamCategory.bank_impersonation,
                        matches=[url.match],
                    )
                )
                return
