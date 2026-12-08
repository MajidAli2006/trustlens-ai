from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Single source of runtime configuration.

    Every value has a safe default, so the service runs with no configuration
    at all (in-memory storage, authentication and rate limiting off, console
    logs). Each is overridable from an environment variable prefixed with
    ``TRUSTLENS_`` or from ``.env`` (see ``.env.example``). Never hardcode
    secrets or production URLs.
    """

    model_config = SettingsConfigDict(
        env_prefix="TRUSTLENS_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # --- Environment -------------------------------------------------------
    env: str = "development"
    api_prefix: str = "/api/v1"

    # --- CORS --------------------------------------------------------------
    cors_origins: str = "http://localhost:8137,http://localhost:3000"

    # --- Limits ------------------------------------------------------------
    max_content_chars: int = 20_000

    # --- Persistence -------------------------------------------------------
    # A SQLAlchemy URL, e.g. "sqlite:///./trustlens.db" or a Postgres DSN.
    # Left blank, the service keeps data in memory for the process lifetime.
    database_url: str = ""

    # --- Authentication ----------------------------------------------------
    # When set, every API route requires a matching ``X-API-Key`` header.
    # Left blank, the API is open (intended for local development only).
    api_key: str = ""

    # --- Rate limiting -----------------------------------------------------
    # Requests per minute per client. 0 disables the limiter.
    rate_limit_per_minute: int = 0
    # Derive the client from X-Forwarded-For instead of the direct peer. Enable
    # ONLY behind a trusted proxy that overwrites that header; otherwise a
    # client can spoof it. When off, the direct peer address is used.
    trust_proxy_header: bool = False

    # --- Request limits ----------------------------------------------------
    # Reject a request whose declared Content-Length exceeds this many bytes,
    # before the body is parsed. 0 disables the check.
    max_request_bytes: int = 1_000_000

    # --- Observability -----------------------------------------------------
    log_level: str = "INFO"
    # Emit one JSON object per log line (for log collectors) instead of text.
    log_json: bool = False

    @property
    def cors_origin_list(self) -> list[str]:
        return [o.strip() for o in self.cors_origins.split(",") if o.strip()]

    @property
    def is_production(self) -> bool:
        return self.env.lower() in {"prod", "production"}

    @property
    def persistence_enabled(self) -> bool:
        return bool(self.database_url.strip())

    @property
    def auth_enabled(self) -> bool:
        return bool(self.api_key.strip())


@lru_cache
def get_settings() -> Settings:
    return Settings()
