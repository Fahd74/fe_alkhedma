"""Flask application factory for the Alkhedma Backend."""

from flask import Flask

from alkhedma_backend.api.accounts import accounts_blueprint
from alkhedma_backend.api.authentication import auth_blueprint
from alkhedma_backend.api.bookings import booking_blueprint
from alkhedma_backend.api.chat import chat_blueprint
from alkhedma_backend.api.discovery import discovery_blueprint
from alkhedma_backend.api.health import health_blueprint
from alkhedma_backend.api.notifications import notifications_blueprint
from alkhedma_backend.api.provider_management import provider_management_blueprint
from alkhedma_backend.api.reviews import reviews_blueprint
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.authentication import (
    AuthenticationOtpService,
    PasswordResetService,
    RegistrationService,
)
from alkhedma_backend.application.notifications import NotificationService
from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.application.reviews import ReviewService
from alkhedma_backend.application.booking import BookingService
from alkhedma_backend.application.chat import ChatService
from alkhedma_backend.application.discovery import DiscoveryService
from alkhedma_backend.config import Config
from alkhedma_backend.infrastructure.email import BrevoEmailProvider
from alkhedma_backend.infrastructure.fcm import FcmPushSender
from alkhedma_backend.infrastructure.firebase import FirebaseIdentityProvider, get_firestore_client
from alkhedma_backend.infrastructure.logging import configure_logging, register_request_logging
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import FirestoreAccountProfileStore
from alkhedma_backend.modules.authentication.firestore_accounts import FirestoreAccountLookup
from alkhedma_backend.modules.authentication.firestore_idempotency import FirestoreIdempotencyStore
from alkhedma_backend.modules.authentication.firestore_otp import FirestoreOtpChallengeStore
from alkhedma_backend.modules.authentication.firestore_registration import FirestoreRegistrationStore
from alkhedma_backend.modules.booking.firestore_booking import FirestoreBookingRepository
from alkhedma_backend.modules.chat.firestore_chat import FirestoreChatRepository
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import FirestoreDiscoveryStore
from alkhedma_backend.modules.identity_access.service import FirestoreIdentityAccessService
from alkhedma_backend.modules.notifications.firestore_devices import FirestoreDeviceRegistrationStore
from alkhedma_backend.modules.notifications.firestore_send_log import FirestoreNotificationSendLogStore
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore
from alkhedma_backend.modules.reviews.cursor import ReviewCursorCodec
from alkhedma_backend.modules.reviews.firestore_store import FirestoreReviewsStore
from alkhedma_backend.reference_data import load_reference_catalogue


def create_app(config: type[Config] = Config) -> Flask:
    """Create and configure the Flask application."""
    app = Flask(__name__)
    app.config.from_object(config)
    app.extensions["reference_catalogue"] = load_reference_catalogue()

    configure_logging(app, app.config["LOG_LEVEL"])
    register_request_logging(app)
    app.register_blueprint(health_blueprint)
    app.register_blueprint(auth_blueprint)
    app.register_blueprint(booking_blueprint)
    app.register_blueprint(chat_blueprint)
    app.register_blueprint(discovery_blueprint)
    app.register_blueprint(accounts_blueprint)
    app.register_blueprint(provider_management_blueprint)
    app.register_blueprint(notifications_blueprint)
    app.register_blueprint(reviews_blueprint)
    _configure_authentication(app)
    _configure_booking(app)
    _configure_accounts(app)
    _configure_chat(app)
    _configure_provider_management(app)
    _configure_discovery(app)
    _configure_notifications(app)
    _configure_reviews(app)

    return app


def _configure_authentication(app: Flask) -> None:
    otp_service = app.config.get("AUTH_OTP_SERVICE")
    account_lookup = app.config.get("AUTH_ACCOUNT_LOOKUP")
    reset_service = app.config.get("AUTH_PASSWORD_RESET_SERVICE")
    registration_service = app.config.get("AUTH_REGISTRATION_SERVICE")
    if otp_service is not None and account_lookup is not None:
        app.extensions["authentication_otp_service"] = otp_service
        app.extensions["authentication_account_lookup"] = account_lookup
        app.extensions["authentication_password_reset_service"] = reset_service
        app.extensions["authentication_registration_service"] = registration_service
        return

    if not all((app.config.get("OTP_HMAC_PEPPER"), app.config.get("BREVO_API_KEY"), app.config.get("BREVO_SENDER_EMAIL"))):
        app.extensions["authentication_otp_service"] = None
        app.extensions["authentication_account_lookup"] = None
        app.extensions["authentication_password_reset_service"] = None
        app.extensions["authentication_registration_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        store = FirestoreOtpChallengeStore(db, app.config["OTP_HMAC_PEPPER"])
        sender = BrevoEmailProvider(
            api_key=app.config["BREVO_API_KEY"],
            sender_email=app.config["BREVO_SENDER_EMAIL"],
            sender_name=app.config["BREVO_SENDER_NAME"],
        )
        app.extensions["authentication_otp_service"] = AuthenticationOtpService(store, sender)
        accounts = FirestoreAccountLookup(db)
        app.extensions["authentication_account_lookup"] = accounts
        if app.config.get("IDEMPOTENCY_KEY_PEPPER"):
            idempotency = FirestoreIdempotencyStore(db, app.config["IDEMPOTENCY_KEY_PEPPER"])
            identity = FirebaseIdentityProvider(app.config.get("FIREBASE_PROJECT_ID"))
            app.extensions["authentication_password_reset_service"] = PasswordResetService(
                store,
                idempotency,
                accounts,
                identity,
            )
            app.extensions["authentication_registration_service"] = RegistrationService(
                store,
                idempotency,
                identity,
                FirestoreRegistrationStore(db),
            )
        else:
            app.extensions["authentication_password_reset_service"] = None
            app.extensions["authentication_registration_service"] = None
    except Exception:
        app.logger.warning("authentication_dependencies_unavailable")
        app.extensions["authentication_otp_service"] = None
        app.extensions["authentication_account_lookup"] = None
        app.extensions["authentication_password_reset_service"] = None
        app.extensions["authentication_registration_service"] = None


def _configure_booking(app: Flask) -> None:
    service = app.config.get("BOOKING_SERVICE")
    if service is not None:
        app.extensions["booking_service"] = service
        return
    pepper = app.config.get("IDEMPOTENCY_KEY_PEPPER")
    if not pepper:
        app.extensions["booking_service"] = None
        return
    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        idempotency = FirestoreIdempotencyStore(db, pepper)
        repository = FirestoreBookingRepository(
            db,
            idempotency,
            media_validator=app.config.get("BOOKING_MEDIA_VALIDATOR"),
        )
        identity = FirebaseIdentityProvider(app.config.get("FIREBASE_PROJECT_ID"))
        app.extensions["booking_service"] = BookingService(
            identity,
            repository,
            notification_service=lambda: app.extensions.get("notification_service"),
            logger=app.logger,
        )
    except Exception:
        app.logger.warning("booking_dependencies_unavailable")
        app.extensions["booking_service"] = None


def _configure_accounts(app: Flask) -> None:
    identity_access = app.config.get("IDENTITY_ACCESS_SERVICE")
    account_profiles = app.config.get("ACCOUNT_PROFILE_SERVICE")
    if identity_access is not None and account_profiles is not None:
        app.extensions["identity_access_service"] = identity_access
        app.extensions["account_profile_service"] = account_profiles
        return

    project_id = app.config.get("FIREBASE_PROJECT_ID")
    identity_provider = app.config.get("FIREBASE_IDENTITY_PROVIDER")
    if not project_id and identity_provider is None:
        app.extensions["identity_access_service"] = None
        app.extensions["account_profile_service"] = None
        return

    try:
        db = get_firestore_client(project_id)
        identity_provider = identity_provider or FirebaseIdentityProvider(project_id)
        app.extensions["identity_access_service"] = FirestoreIdentityAccessService(
            db, identity_provider
        )
        app.extensions["account_profile_service"] = AccountProfileService(
            FirestoreAccountProfileStore(db),
            profile_picture_validator=app.config.get("PROFILE_PICTURE_VALIDATOR"),
        )
    except Exception:
        app.logger.warning("account_profile_dependencies_unavailable")
        app.extensions["identity_access_service"] = None
        app.extensions["account_profile_service"] = None


def _configure_chat(app: Flask) -> None:
    chat_service = app.config.get("CHAT_SERVICE")
    if chat_service is not None:
        app.extensions["chat_service"] = chat_service
        return

    pepper = app.config.get("IDEMPOTENCY_KEY_PEPPER")
    if app.extensions.get("identity_access_service") is None or not pepper:
        app.extensions["chat_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        idempotency = FirestoreIdempotencyStore(db, pepper)
        app.extensions["chat_service"] = ChatService(
            FirestoreChatRepository(db, idempotency),
            logger=app.logger,
        )
    except Exception:
        app.logger.warning("chat_dependencies_unavailable")
        app.extensions["chat_service"] = None


def _configure_provider_management(app: Flask) -> None:
    provider_service = app.config.get("PROVIDER_MANAGEMENT_SERVICE")
    if provider_service is not None:
        app.extensions["provider_management_service"] = provider_service
        return

    if app.extensions.get("identity_access_service") is None:
        app.extensions["provider_management_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        app.extensions["provider_management_service"] = ProviderManagementService(
            FirestoreProviderManagementStore(db)
        )
    except Exception:
        app.logger.warning("provider_management_dependencies_unavailable")
        app.extensions["provider_management_service"] = None


def _configure_discovery(app: Flask) -> None:
    service = app.config.get("DISCOVERY_SERVICE")
    if service is not None:
        app.extensions["discovery_service"] = service
        return

    account_profiles = app.extensions.get("account_profile_service")
    provider_management = app.extensions.get("provider_management_service")
    pepper = app.config.get("IDEMPOTENCY_KEY_PEPPER")
    if not all((account_profiles, provider_management, pepper)):
        app.extensions["discovery_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        idempotency = FirestoreIdempotencyStore(db, pepper)
        cursor_codec = DiscoveryCursorCodec(
            idempotency.derive_key("alkhedma.discovery.cursor.v1")
        )
        repository = FirestoreDiscoveryStore(db, cursor_codec)
        app.extensions["discovery_service"] = DiscoveryService(
            repository,
            app.extensions["reference_catalogue"],
            account_profiles,
            provider_management,
            cursor_codec,
        )
    except Exception:
        app.logger.warning("discovery_dependencies_unavailable")
        app.extensions["discovery_service"] = None


def _configure_notifications(app: Flask) -> None:
    notification_service = app.config.get("NOTIFICATION_SERVICE")
    if notification_service is not None:
        app.extensions["notification_service"] = notification_service
        return

    if app.extensions.get("identity_access_service") is None:
        app.extensions["notification_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        app.extensions["notification_service"] = NotificationService(
            FirestoreDeviceRegistrationStore(db),
            FirestoreNotificationSendLogStore(db),
            FcmPushSender(app.config.get("FIREBASE_PROJECT_ID")),
            logger=app.logger,
        )
    except Exception:
        app.logger.warning("notification_dependencies_unavailable")
        app.extensions["notification_service"] = None


def _configure_reviews(app: Flask) -> None:
    service = app.config.get("REVIEWS_SERVICE")
    if service is not None:
        app.extensions["reviews_service"] = service
        return

    pepper = app.config.get("IDEMPOTENCY_KEY_PEPPER")
    if app.extensions.get("identity_access_service") is None or not pepper:
        app.extensions["reviews_service"] = None
        return

    try:
        db = get_firestore_client(app.config.get("FIREBASE_PROJECT_ID"))
        idempotency = FirestoreIdempotencyStore(db, pepper)
        cursor_codec = ReviewCursorCodec(
            idempotency.derive_key("alkhedma.reviews.cursor.v1")
        )
        repository = FirestoreReviewsStore(db, idempotency, cursor_codec)
        app.extensions["reviews_service"] = ReviewService(repository)
    except Exception:
        app.logger.warning("reviews_dependencies_unavailable")
        app.extensions["reviews_service"] = None
