"""INT-BOOK-01: booking list cards need the real service category and the
latest proposed price, not the provider starting price."""

from datetime import datetime, timezone

from alkhedma_backend.modules.booking.firestore_booking import _booking_to_api


def _booking(**overrides):
    booking = {
        "bookingId": "booking-1",
        "customerAccountId": "customer-1",
        "providerAccountId": "provider-1",
        "providerServiceId": "provider-1",
        "status": "Pending",
        "version": 2,
        "problemDescription": "تسريب مياه",
        "serviceAddress": {"governorateId": "cairo"},
        "startingPricePiastres": 30000,
        "latestProposedPricePiastres": 52000,
        "createdAt": datetime(2026, 12, 20, tzinfo=timezone.utc),
        "updatedAt": datetime(2026, 12, 20, tzinfo=timezone.utc),
        "latestActivityAt": datetime(2026, 12, 20, tzinfo=timezone.utc),
        "providerServiceSnapshot": {
            "providerServiceId": "provider-1",
            "providerAccountId": "provider-1",
            "serviceCategoryId": "plumbing",
            "startingPriceSnapshot": 30000,
            "serviceCategoryDisplayName": "سباكة",
        },
    }
    booking.update(overrides)
    return booking


def test_booking_api_exposes_category_and_latest_proposed_price():
    result = _booking_to_api(_booking())

    assert result["serviceCategory"] == {"id": "plumbing", "name": "سباكة"}
    assert result["latestProposedPricePiastres"] == 52000
    assert result["startingPricePiastres"] == 30000


def test_booking_api_omits_card_fields_for_legacy_documents():
    booking = _booking()
    del booking["latestProposedPricePiastres"]
    booking["providerServiceSnapshot"] = {}

    result = _booking_to_api(booking)

    assert "latestProposedPricePiastres" not in result
    assert "serviceCategory" not in result
