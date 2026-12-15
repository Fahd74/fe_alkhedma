"""Environment-backed application configuration."""

import os


class Config:
    """Configuration shared by local and hosted Backend environments."""

    APP_ENV = os.environ.get("APP_ENV", "development")
    LOG_LEVEL = os.environ.get("LOG_LEVEL", "INFO").upper()
    DEBUG = APP_ENV == "development" and os.environ.get("FLASK_DEBUG", "false").lower() == "true"
    SECRET_KEY = os.environ.get("APP_SECRET_KEY")
    FIREBASE_PROJECT_ID = os.environ.get("FIREBASE_PROJECT_ID") or os.environ.get("GOOGLE_CLOUD_PROJECT")
    OTP_HMAC_PEPPER = os.environ.get("OTP_HMAC_PEPPER")
    IDEMPOTENCY_KEY_PEPPER = os.environ.get("IDEMPOTENCY_KEY_PEPPER")
    BREVO_API_KEY = os.environ.get("BREVO_API_KEY")
    BREVO_SENDER_EMAIL = os.environ.get("BREVO_SENDER_EMAIL")
    BREVO_SENDER_NAME = os.environ.get("BREVO_SENDER_NAME", "Home Services Marketplace")
    AUTH_OTP_SERVICE = None
    AUTH_ACCOUNT_LOOKUP = None
    FIREBASE_IDENTITY_PROVIDER = None
    IDENTITY_ACCESS_SERVICE = None
    PROVIDER_MANAGEMENT_SERVICE = None
    ACCOUNT_PROFILE_SERVICE = None
    DISCOVERY_SERVICE = None
    NOTIFICATION_SERVICE = None
