from __future__ import annotations

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app import __version__
from app.api.v1 import api_router
from app.core.config import get_settings
from app.core.logging import configure_logging
from app.core.middleware import RateLimitMiddleware, RequestContextMiddleware

settings = get_settings()
configure_logging(settings)

# Interactive API docs and the OpenAPI schema are served outside production,
# where exposing the full surface area is an unnecessary disclosure.
_docs_url = None if settings.is_production else "/docs"
_openapi_url = None if settings.is_production else "/openapi.json"

app = FastAPI(
    title="TrustLens AI API",
    version=__version__,
    description=(
        "Explainable, deterministic fraud-signal analysis. Decision support "
        "only: this service never guarantees detection, verifies account "
        "ownership, moves money, or replaces a bank or the police."
    ),
    docs_url=_docs_url,
    openapi_url=_openapi_url,
)

# Middleware runs outermost-first in reverse order of registration. CORS is
# registered last so it wraps every response, error responses included; the
# request-context middleware (inside CORS) converts an unhandled error into a
# 500 so that response still receives CORS headers. The rate limiter sits
# innermost so its 429s pass back out through logging.
if settings.rate_limit_per_minute > 0:
    app.add_middleware(
        RateLimitMiddleware,
        limit_per_minute=settings.rate_limit_per_minute,
        trust_proxy=settings.trust_proxy_header,
    )
app.add_middleware(
    RequestContextMiddleware,
    trust_proxy=settings.trust_proxy_header,
    max_request_bytes=settings.max_request_bytes,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origin_list,
    allow_credentials=False,
    allow_methods=["GET", "POST", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)


@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    """Fallback for an unexpected error that escapes the request-context
    middleware, so the response is still a stable JSON shape with no stack
    trace. The middleware handles the common case (and adds CORS headers)."""
    request_id = getattr(request.state, "request_id", None)
    headers = {"X-Request-ID": request_id} if request_id else None
    return JSONResponse(
        status_code=500,
        content={"detail": "Internal server error.", "request_id": request_id},
        headers=headers,
    )


app.include_router(api_router, prefix=settings.api_prefix)


@app.get("/", include_in_schema=False)
def root() -> dict[str, str]:
    return {
        "name": "TrustLens AI API",
        "version": __version__,
        "docs": "/docs",
        "api": settings.api_prefix,
    }
