from __future__ import annotations

import logging
import re
import time
import uuid
from collections import defaultdict, deque

from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
from starlette.requests import Request
from starlette.responses import JSONResponse, Response

_logger = logging.getLogger("trustlens.access")

# A conservative request-id: bounded length and a safe charset, so an inbound
# value cannot inject into a log line or response header.
_REQUEST_ID_RE = re.compile(r"^[A-Za-z0-9._-]{1,128}$")

# Health and readiness probe suffixes, exempt from rate limiting so an
# orchestrator is never throttled into reporting the service unhealthy.
_PROBE_SUFFIXES = ("/health", "/ready")


def client_ip(request: Request, trust_proxy: bool) -> str:
    """The client address used for logging and rate limiting.

    With ``trust_proxy`` the left-most ``X-Forwarded-For`` hop (the original
    client) is used; enable it ONLY behind a proxy that overwrites that header,
    or it can be spoofed. Otherwise the direct peer address is used.
    """
    if trust_proxy:
        forwarded = request.headers.get("X-Forwarded-For")
        if forwarded:
            first = forwarded.split(",")[0].strip()
            if first:
                return first
    return request.client.host if request.client else "unknown"


class RequestContextMiddleware(BaseHTTPMiddleware):
    """Assigns each request an id, times it, logs one access line, caps the
    request size, and converts an unhandled error into a stable 500.

    Sits inside CORS, so the 500 (and 413) it returns still receive CORS
    headers. Only metadata is logged, never request or response bodies.
    """

    def __init__(
        self,
        app: object,
        *,
        trust_proxy: bool = False,
        max_request_bytes: int = 0,
    ) -> None:
        super().__init__(app)
        self._trust_proxy = trust_proxy
        self._max_request_bytes = max_request_bytes

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        inbound = request.headers.get("X-Request-ID")
        request_id = (
            inbound if inbound and _REQUEST_ID_RE.match(inbound) else uuid.uuid4().hex
        )
        request.state.request_id = request_id
        client = client_ip(request, self._trust_proxy)
        started = time.perf_counter()

        too_large = self._too_large(request)
        if too_large is not None:
            self._log(request, request_id, client, too_large, started)
            return self._with_id(
                JSONResponse(
                    status_code=413,
                    content={
                        "detail": "Request body is too large.",
                        "request_id": request_id,
                    },
                ),
                request_id,
            )

        try:
            response = await call_next(request)
        except Exception:
            duration_ms = round((time.perf_counter() - started) * 1000, 2)
            _logger.exception(
                "request failed",
                extra={
                    "request_id": request_id,
                    "method": request.method,
                    "path": request.url.path,
                    "duration_ms": duration_ms,
                    "client": client,
                },
            )
            return self._with_id(
                JSONResponse(
                    status_code=500,
                    content={
                        "detail": "Internal server error.",
                        "request_id": request_id,
                    },
                ),
                request_id,
            )

        self._log(request, request_id, client, response.status_code, started)
        return self._with_id(response, request_id)

    def _too_large(self, request: Request) -> int | None:
        """Return 413 if the declared Content-Length exceeds the cap."""
        if self._max_request_bytes <= 0:
            return None
        raw = request.headers.get("Content-Length")
        if raw is None:
            return None
        try:
            length = int(raw)
        except ValueError:
            return None
        return 413 if length > self._max_request_bytes else None

    @staticmethod
    def _with_id(response: Response, request_id: str) -> Response:
        response.headers["X-Request-ID"] = request_id
        return response

    @staticmethod
    def _log(
        request: Request,
        request_id: str,
        client: str,
        status_code: int,
        started: float,
    ) -> None:
        _logger.info(
            "request",
            extra={
                "request_id": request_id,
                "method": request.method,
                "path": request.url.path,
                "status_code": status_code,
                "duration_ms": round((time.perf_counter() - started) * 1000, 2),
                "client": client,
            },
        )


class RateLimitMiddleware(BaseHTTPMiddleware):
    """Fixed-capacity sliding-window limiter, per client address.

    Enabled only when ``limit_per_minute`` is positive. State is per process; a
    multi-process or multi-host deployment should enforce limits at a shared
    gateway instead. Health and readiness probes are exempt.
    """

    # Sweep stale client entries roughly this often (in requests handled), so
    # the per-client map does not grow without bound under many distinct clients.
    _sweep_interval = 1024

    def __init__(
        self, app: object, limit_per_minute: int, *, trust_proxy: bool = False
    ) -> None:
        super().__init__(app)
        self._limit = limit_per_minute
        self._trust_proxy = trust_proxy
        self._window = 60.0
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._since_sweep = 0

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        if self._limit <= 0 or request.url.path.endswith(_PROBE_SUFFIXES):
            return await call_next(request)

        client = client_ip(request, self._trust_proxy)
        now = time.monotonic()
        cutoff = now - self._window
        hits = self._hits[client]
        while hits and hits[0] <= cutoff:
            hits.popleft()

        if len(hits) >= self._limit:
            retry_after = max(1, int(self._window - (now - hits[0])))
            return JSONResponse(
                status_code=429,
                content={"detail": "Rate limit exceeded. Please slow down."},
                headers={"Retry-After": str(retry_after)},
            )

        hits.append(now)
        self._maybe_sweep(cutoff)
        return await call_next(request)

    def _maybe_sweep(self, cutoff: float) -> None:
        """Drop clients whose most recent request has aged out of the window.

        Runs on the event loop (single-threaded), so no locking is needed. The
        current client always has a fresh entry and is never swept.
        """
        self._since_sweep += 1
        if self._since_sweep < self._sweep_interval:
            return
        self._since_sweep = 0
        stale = [
            key for key, hits in self._hits.items() if not hits or hits[-1] <= cutoff
        ]
        for key in stale:
            del self._hits[key]
