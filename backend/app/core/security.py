from __future__ import annotations

import secrets

from fastapi import Depends, Header, HTTPException, status

from app.core.config import Settings, get_settings


async def require_api_key(
    x_api_key: str | None = Header(default=None),
    settings: Settings = Depends(get_settings),
) -> None:
    """Gate a route behind an API key.

    When no key is configured the API is open (local development). When a key
    is set, callers must present it in the ``X-API-Key`` header; the comparison
    is constant-time so it does not leak the key through timing.
    """
    if not settings.auth_enabled:
        return
    # Compare as bytes so a non-ASCII header value is rejected as unauthorized
    # rather than raising a TypeError (which would surface as a 500).
    provided = (x_api_key or "").encode("utf-8")
    expected = settings.api_key.encode("utf-8")
    if x_api_key is None or not secrets.compare_digest(provided, expected):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="A valid X-API-Key header is required.",
            headers={"WWW-Authenticate": "ApiKey"},
        )
