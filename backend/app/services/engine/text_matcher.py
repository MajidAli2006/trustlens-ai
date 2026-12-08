from __future__ import annotations

import re

from app.schemas.analysis import EvidenceMatch


def build_pattern(phrases: list[str]) -> re.Pattern[str]:
    """Case-insensitive alternation of literal phrases, with word boundaries
    where a phrase begins/ends with a word character. Mirrors the Dart
    ``TextMatcher.anyOf``."""
    parts: list[str] = []
    for phrase in phrases:
        escaped = re.escape(phrase)
        start_b = r"\b" if re.match(r"\w", phrase) else ""
        end_b = r"\b" if re.search(r"\w$", phrase) else ""
        parts.append(f"{start_b}{escaped}{end_b}")
    return re.compile("(?:" + "|".join(parts) + ")", re.IGNORECASE)


def ranges(text: str, pattern: re.Pattern[str]) -> list[EvidenceMatch]:
    return [EvidenceMatch(start=m.start(), end=m.end()) for m in pattern.finditer(text)]


def snippet(text: str, match: EvidenceMatch) -> str:
    if match.start < 0 or match.end > len(text) or match.start >= match.end:
        return ""
    return text[match.start : match.end].strip()
