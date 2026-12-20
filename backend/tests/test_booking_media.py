import pytest

from alkhedma_backend.application.booking import (
    BookingDependenciesUnavailable,
    BookingValidationError,
)
from alkhedma_backend.modules.booking.firestore_booking import FirestoreBookingRepository


def repository_with_validator(validator):
    repository = object.__new__(FirestoreBookingRepository)
    repository._media_validator = validator
    return repository


def test_booking_media_validation_requires_customer_owned_booking_request_context():
    transaction = object()
    calls = []

    def validator(tx, media_asset_id, owner_account_id, *, purpose):
        calls.append((tx, media_asset_id, owner_account_id, purpose))
        return True

    repository = repository_with_validator(validator)

    repository._validate_booking_media(transaction, ["media-1"], "customer-1")

    assert calls == [(transaction, "media-1", "customer-1", "bookingRequest")]


def test_booking_media_validation_fails_closed_when_shared_media_is_unavailable():
    repository = repository_with_validator(None)

    with pytest.raises(BookingDependenciesUnavailable):
        repository._validate_booking_media(object(), ["media-1"], "customer-1")


def test_booking_media_validation_rejects_unowned_or_wrong_context_assets():
    repository = repository_with_validator(
        lambda tx, media_asset_id, owner_account_id, *, purpose: False
    )

    with pytest.raises(BookingValidationError) as error:
        repository._validate_booking_media(object(), ["media-1"], "customer-1")

    assert error.value.field_errors == {"mediaAssetIds": ["ineligible_asset"]}


def test_text_only_booking_does_not_require_shared_media():
    repository = repository_with_validator(None)

    repository._validate_booking_media(object(), [], "customer-1")


@pytest.mark.parametrize(
    "purpose",
    ["bookingClarificationRequest", "bookingClarificationResponse"],
)
def test_clarification_media_validation_passes_keyword_only_purpose(purpose):
    transaction = object()
    calls = []

    def validator(tx, media_asset_id, owner_account_id, *, purpose):
        calls.append((tx, media_asset_id, owner_account_id, purpose))
        return True

    repository = repository_with_validator(validator)
    repository._validate_clarification_media(transaction, ["media-9"], "user-1", purpose=purpose)

    assert calls == [(transaction, "media-9", "user-1", purpose)]
