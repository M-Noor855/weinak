from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict

# Always resolve .env relative to this file, regardless of working directory
_ENV_FILE = Path(__file__).parent / ".env"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=str(_ENV_FILE),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # API keys — server-side only, never sent to Flutter
    gemini_api_key: str = ""
    google_places_api_key: str = ""

    # Gemini model
    gemini_model: str = "gemini-3.6-flash"

    # Database
    database_path: str = "./data/smart_address.db"

    # Email
    email_sender: str = ""
    email_app_password: str = ""
    email_recipient: str = "sec.mnoor@gmail.com"

    # Tuning constants
    max_landmarks_to_search: int = 4
    max_results_per_query: int = 8
    cluster_radius_meters: float = 800.0
    candidate_dedup_radius_meters: float = 100.0
    max_candidates: int = 3


settings = Settings()
