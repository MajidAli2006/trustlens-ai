from __future__ import annotations

from fastapi import HTTPException, status

from app.core.config import Settings


def ensure_within_limit(value: str, field: str, settings: Settings) -> None:
    """Reject request bodies whose text exceeds the configured ceiling.

    Shared by every route that accepts free text so the limit is enforced in
    one place and stays in step with ``Settings.max_content_chars``.
    """
    if len(value) > settings.max_content_chars:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=(
                f"{field} exceeds the maximum of "
                f"{settings.max_content_chars} characters."
            ),
        )
