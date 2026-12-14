from datetime import datetime, timezone

import pytest

from alkhedma_backend.application.booking import BookingValidationError, validate_booking_create


NOW = datetime(2026, 12, 13, 12, 0, tzinfo=timezone.utc)


def valid_request(**changes):
    body = {
        "providerId": "provider-1",
        "providerServiceId": "provider-1",
        "problemDescription": "The kitchen tap is leaking",
        "initialOffer": {"amountPiastres": 35000, "note": "Please call first"},
        "requestedAppointmentAt": "2026-12-14T10:30:00Z",
    }
    body.update(changes)
    return body


def test_booking_create_accepts_contract_request_and_normalizes_appointment_to_utc():
    command = validate_booking_create(
        valid_request(requestedAppointmentAt="2026-12-14T12:30:00+02:00"), now=NOW
    )

    assert command["requestedAppointmentAt"] == datetime(2026, 12, 14, 10, 30, tzinfo=timezone.utc)
    assert command["mediaAssetIds"] == []


@pytest.mark.parametrize(
    ("changes", "field"),
    [
        ({"problemDescription": " "}, "problemDescription"),
        ({"mediaAssetIds": ["asset-1", "asset-2"]}, "mediaAssetIds"),
        ({"mediaAssetIds": ["asset-1", "asset-1"]}, "mediaAssetIds"),
        ({"initialOffer": {"amountPiastres": 29999}}, "initialOffer.amountPiastres"),
        ({"providerServiceId": "another-service"}, "providerServiceId"),
        ({"requestedAppointmentAt": "2026-12-14T10:30:15Z"}, "requestedAppointmentAt"),
        ({"requestedAppointmentAt": "2026-12-14T10:30:00"}, "requestedAppointmentAt"),
        ({"requestedAppointmentAt": "2026-12-14 10:30:00Z"}, "requestedAppointmentAt"),
        ({"unapprovedField": True}, "body"),
    ],
)
def test_booking_create_rejects_invalid_contract_values(changes, field):
    with pytest.raises(BookingValidationError) as error:
        validate_booking_create(valid_request(**changes), now=NOW)
    assert field in error.value.field_errors


def test_booking_create_validates_explicit_service_address():
    address = {
        "governorateId": "gov-cairo",
        "cityArea": "Nasr City",
        "street": "Example Street",
        "buildingNumber": "12",
        "floorApartment": "3/5",
    }
    command = validate_booking_create(valid_request(serviceAddress=address), now=NOW)
    assert command["serviceAddress"] == address

    with pytest.raises(BookingValidationError) as error:
        validate_booking_create(valid_request(serviceAddress={"governorateId": "gov-cairo"}), now=NOW)
    assert "serviceAddress" in error.value.field_errors
