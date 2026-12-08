from __future__ import annotations

import json
import logging
import sys

from app.core.config import Settings

_REQUEST_FIELDS = (
    "request_id",
    "method",
    "path",
    "status_code",
    "duration_ms",
    "client",
)


class JsonFormatter(logging.Formatter):
    """Renders each record as a single JSON object for log collectors."""

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, object] = {
            "time": self.formatTime(record, "%Y-%m-%dT%H:%M:%S%z"),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
        }
        for field in _REQUEST_FIELDS:
            value = getattr(record, field, None)
            if value is not None:
                payload[field] = value
        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)
        return json.dumps(payload, default=str)


def configure_logging(settings: Settings) -> None:
    """Install a single stdout handler for the application logger.

    Text by default; set ``TRUSTLENS_LOG_JSON=true`` for structured output.
    The content is operational only; request/response bodies are never logged,
    so user content does not leak into logs.
    """
    handler = logging.StreamHandler(sys.stdout)
    if settings.log_json:
        handler.setFormatter(JsonFormatter())
    else:
        handler.setFormatter(
            logging.Formatter("%(asctime)s %(levelname)s %(name)s %(message)s")
        )

    root = logging.getLogger("trustlens")
    root.handlers = [handler]
    root.setLevel(settings.log_level.upper())
    root.propagate = False
