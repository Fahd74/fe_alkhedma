from datetime import datetime, timedelta, timezone

import pytest

from alkhedma_backend.application.booking import (
    BookingValidationError,
    validate_booking_lifecycle_command,
    validate_booking_create,
    validate_negotiation_command,
)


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


def test_booking_create_accepts_problem_description_at_srs_limit():
    command = validate_booking_create(valid_request(problemDescription="x" * 1000), now=NOW)

    assert len(command["problemDescription"]) == 1000


@pytest.mark.parametrize("field", ["initialOffer", "requestedAppointmentAt"])
def test_booking_create_requires_initial_offer_and_requested_appointment(field):
    request = valid_request()
    request.pop(field)

    with pytest.raises(BookingValidationError) as error:
        validate_booking_create(request, now=NOW)

    assert error.value.field_errors["body"] == ["missing_required_field"]


@pytest.mark.parametrize(
    ("changes", "field"),
    [
        ({"problemDescription": " "}, "problemDescription"),
        ({"problemDescription": "x" * 1001}, "problemDescription"),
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


def test_negotiation_commands_validate_expected_version_and_offer_fields():
    assert validate_negotiation_command(
        "offer_create", {"expectedVersion": 2, "amountPiastres": 35000, "note": "parts"}, now=NOW
    ) == {"expectedVersion": 2, "amountPiastres": 35000, "note": "parts"}
    for body in (
        {"expectedVersion": True, "amountPiastres": 35000},
        {"expectedVersion": 1, "amountPiastres": 29999},
        {"expectedVersion": 1, "amountPiastres": 35000, "extra": "not allowed"},
    ):
        with pytest.raises(BookingValidationError):
            validate_negotiation_command("offer_create", body, now=NOW)


def test_appointment_proposal_command_requires_future_timestamp():
    valid = (NOW + timedelta(days=2)).replace(second=0, microsecond=0)
    command = validate_negotiation_command(
        "appointment_create",
        {"expectedVersion": 3, "appointmentAt": valid.isoformat().replace("+00:00", "Z")},
        now=NOW,
    )
    assert command["appointmentAt"] == valid
    with pytest.raises(BookingValidationError):
        validate_negotiation_command(
            "appointment_create",
            {"expectedVersion": 3, "appointmentAt": NOW.isoformat().replace("+00:00", "Z")},
            now=NOW,
        )


def test_text_only_clarification_commands_are_valid_and_normalize_empty_media_lists():
    request = validate_booking_lifecycle_command(
        "clarification_create",
        {"expectedVersion": 2, "text": "Could you describe the leak?"},
    )
    response = validate_booking_lifecycle_command(
        "clarification_response",
        {"expectedVersion": 3, "text": "It is under the sink."},
    )

    assert request == {
        "expectedVersion": 2,
        "text": "Could you describe the leak?",
        "mediaAssetIds": [],
    }
    assert response == {
        "expectedVersion": 3,
        "text": "It is under the sink.",
        "mediaAssetIds": [],
    }


@pytest.mark.parametrize(
    ("kind", "body", "field"),
    [
        ("clarification_create", {"expectedVersion": 1}, "body"),
        ("clarification_create", {"expectedVersion": 1, "text": " "}, "body"),
        ("clarification_create", {"expectedVersion": 1, "text": "x", "mediaAssetIds": ["a"] * 4}, "mediaAssetIds"),
        ("clarification_response", {"expectedVersion": 1, "mediaAssetIds": ["a", "b"]}, "mediaAssetIds"),
        ("reject", {"expectedVersion": 1, "reasonCode": "unknown"}, "reasonCode"),
        ("reject", {"expectedVersion": 1, "reasonCode": "outsideCoverage", "details": "x"}, "details"),
        ("cancel", {"expectedVersion": 1, "reasonCode": "other", "details": "x" * 501}, "details"),
        ("status", {"expectedVersion": 1, "status": "travelling"}, "status"),
    ],
)
def test_booking_lifecycle_command_validation_rejects_invalid_values(kind, body, field):
    with pytest.raises(BookingValidationError) as error:
        validate_booking_lifecycle_command(kind, body)
    assert field in error.value.field_errors


def test_rejection_cancellation_and_execution_dtos_follow_openapi_enums():
    assert validate_booking_lifecycle_command(
        "reject", {"expectedVersion": 2, "reasonCode": "other", "details": "Outside the service scope."}
    ) == {"expectedVersion": 2, "reasonCode": "other", "details": "Outside the service scope."}
    assert validate_booking_lifecycle_command(
        "cancel", {"expectedVersion": 3, "reasonCode": "noLongerNeedService"}
    ) == {"expectedVersion": 3, "reasonCode": "noLongerNeedService"}
    assert validate_booking_lifecycle_command(
        "status", {"expectedVersion": 4, "status": "inProgress"}
    ) == {"expectedVersion": 4, "status": "inProgress"}
