from datetime import datetime, timedelta, timezone

from alkhedma_backend import create_app


class BookingService:
    def create(self, *, token, key, payload):
        self.created = (token, key, payload)
        return {"bookingId": "booking-1", "status": "pending", "version": 1}

    def get(self, *, token, booking_id):
        return {"bookingId": booking_id, "status": "pending", "version": 1}

    def list_active(self, *, token, limit, cursor):
        return [], {"nextCursor": None, "hasMore": False}

    def list_history(self, *, token, limit, cursor, status):
        self.history_status = status
        return [], {"nextCursor": None, "hasMore": False}

    def list_schedule(self, *, token, month, limit, cursor):
        self.schedule_month = month
        return [], {"nextCursor": None, "hasMore": False}

    def list_offers(self, *, token, booking_id, limit, cursor):
        self.offer_booking_id = booking_id
        return [], {"nextCursor": None, "hasMore": False}

    def list_appointment_proposals(self, *, token, booking_id, limit, cursor):
        self.proposal_booking_id = booking_id
        return [], {"nextCursor": None, "hasMore": False}

    def list_clarifications(self, *, token, booking_id, limit, cursor):
        self.clarification_booking_id = booking_id
        return [], {"nextCursor": None, "hasMore": False}

    def negotiate(self, *, token, operation, booking_id, record_id, key, payload):
        command = (operation, booking_id, record_id, key, payload)
        self.commands = getattr(self, "commands", []) + [command]
        if operation.endswith("create"):
            return {"offerId": "offer-1", "status": "pending"}
        return {"bookingId": booking_id, "status": "pending", "version": payload["expectedVersion"] + 1}

    def mutate(self, *, token, operation, booking_id, clarification_id, key, payload):
        command = (operation, booking_id, clarification_id, key, payload)
        self.lifecycle_commands = getattr(self, "lifecycle_commands", []) + [command]
        if operation == "clarification_create":
            return {"clarificationId": "clarification-1", "status": "open"}
        return {"bookingId": booking_id, "status": "pending", "version": payload["expectedVersion"] + 1}


def build_client(service=None):
    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        BOOKING_SERVICE = service

    return create_app(TestConfig).test_client()


def body():
    requested_appointment = (datetime.now(timezone.utc) + timedelta(days=1)).replace(
        second=0, microsecond=0
    )
    return {
        "providerId": "provider-1",
        "providerServiceId": "provider-1",
        "problemDescription": "A leaking tap",
        "initialOffer": {"amountPiastres": 35000},
        "requestedAppointmentAt": requested_appointment.isoformat().replace("+00:00", "Z"),
    }


def test_create_booking_returns_201_contract_envelope_and_passes_verified_transport_values():
    service = BookingService()
    response = build_client(service).post(
        "/api/v1/bookings",
        json=body(),
        headers={
            "Authorization": "Bearer test-token",
            "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
            "X-Request-ID": "booking-request-1",
        },
    )

    assert response.status_code == 201
    assert response.get_json() == {
        "data": {"bookingId": "booking-1", "status": "pending", "version": 1},
        "meta": {"requestId": "booking-request-1"},
    }
    assert service.created[0] == "test-token"
    assert service.created[1] == "3b4c5315-21cf-4e53-ae48-e5f65c6b2280"


def test_booking_reads_require_bearer_token_and_return_paginated_envelope():
    client = build_client(BookingService())
    missing = client.get("/api/v1/bookings/me/active")
    listed = client.get("/api/v1/bookings/me/active?limit=4", headers={"Authorization": "Bearer token"})

    assert missing.status_code == 401
    assert listed.status_code == 200
    assert listed.get_json()["pagination"] == {"nextCursor": None, "hasMore": False}


def test_history_filter_and_provider_schedule_month_are_passed_through():
    service = BookingService()
    client = build_client(service)
    headers = {"Authorization": "Bearer token"}

    history = client.get("/api/v1/bookings/me/history?status=completed", headers=headers)
    schedule = client.get("/api/v1/bookings/me/schedule?month=2026-12", headers=headers)
    invalid = client.get("/api/v1/bookings/me/schedule?month=2026-13", headers=headers)

    assert history.status_code == 200 and service.history_status == "completed"
    assert schedule.status_code == 200 and service.schedule_month == "2026-12"
    assert invalid.status_code == 422


def test_create_booking_rejects_missing_or_invalid_idempotency_key():
    client = build_client(BookingService())
    missing = client.post("/api/v1/bookings", json=body(), headers={"Authorization": "Bearer token"})
    invalid = client.post(
        "/api/v1/bookings", json=body(),
        headers={"Authorization": "Bearer token", "Idempotency-Key": "not-a-uuid"},
    )
    assert missing.status_code == 400
    assert invalid.status_code == 400


def test_negotiation_routes_validate_and_pass_commands_to_the_service():
    service = BookingService()
    client = build_client(service)
    headers = {
        "Authorization": "Bearer token",
        "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
    }
    listed = client.get("/api/v1/bookings/booking-1/offers?limit=5", headers=headers)
    created = client.post(
        "/api/v1/bookings/booking-1/offers",
        json={"expectedVersion": 1, "amountPiastres": 35000}, headers=headers,
    )
    accepted = client.post(
        "/api/v1/bookings/booking-1/appointment-proposals/proposal-1/accept",
        json={"expectedVersion": 2}, headers=headers,
    )
    invalid = client.post(
        "/api/v1/bookings/booking-1/offers",
        json={"expectedVersion": 1, "amountPiastres": 12000}, headers=headers,
    )

    assert listed.status_code == 200 and service.offer_booking_id == "booking-1"
    assert created.status_code == 201
    assert service.commands[0][0] == "offer_create"
    assert service.commands[0][4] == {"expectedVersion": 1, "amountPiastres": 35000}
    assert accepted.status_code == 200
    assert service.commands[1][0:3] == ("appointment_accept", "booking-1", "proposal-1")
    assert invalid.status_code == 422


def test_create_booking_rejects_provider_service_id_mismatch_before_repository_call():
    service = BookingService()
    request = body()
    request["providerServiceId"] = "another-service"

    response = build_client(service).post(
        "/api/v1/bookings",
        json=request,
        headers={
            "Authorization": "Bearer test-token",
            "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
        },
    )

    assert response.status_code == 422
    assert response.get_json()["error"]["details"]["fieldErrors"]["providerServiceId"] == [
        "must_match_provider_id"
    ]
    assert not hasattr(service, "created")


def test_booking_lifecycle_routes_use_contract_envelopes_and_forward_commands():
    service = BookingService()
    client = build_client(service)
    headers = {
        "Authorization": "Bearer token",
        "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
    }

    listed = client.get("/api/v1/bookings/booking-1/clarifications", headers=headers)
    clarification = client.post(
        "/api/v1/bookings/booking-1/clarifications",
        json={"expectedVersion": 1, "text": "Please describe the issue."}, headers=headers,
    )
    response = client.post(
        "/api/v1/bookings/booking-1/clarifications/clarification-1/response",
        json={"expectedVersion": 2, "text": "It leaks under the sink."}, headers=headers,
    )
    rejected = client.post(
        "/api/v1/bookings/booking-1/reject",
        json={"expectedVersion": 3, "reasonCode": "outsideCoverage"}, headers=headers,
    )
    cancelled = client.post(
        "/api/v1/bookings/booking-1/cancel",
        json={"expectedVersion": 4, "reasonCode": "noLongerNeedService"}, headers=headers,
    )
    status = client.post(
        "/api/v1/bookings/booking-1/status-transitions",
        json={"expectedVersion": 5, "status": "inProgress"}, headers=headers,
    )

    assert listed.status_code == 200 and service.clarification_booking_id == "booking-1"
    assert clarification.status_code == 201
    assert response.status_code == rejected.status_code == cancelled.status_code == status.status_code == 200
    assert [item[0] for item in service.lifecycle_commands] == [
        "clarification_create", "clarification_respond", "reject", "cancel", "status_transition"
    ]
    assert service.lifecycle_commands[1][2] == "clarification-1"
    assert clarification.get_json()["meta"]["requestId"]


def test_booking_lifecycle_routes_reject_invalid_payloads_before_service_call():
    service = BookingService()
    response = build_client(service).post(
        "/api/v1/bookings/booking-1/clarifications",
        json={"expectedVersion": 1},
        headers={
            "Authorization": "Bearer token",
            "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
        },
    )

    assert response.status_code == 422
    assert response.get_json()["error"]["details"]["fieldErrors"]["body"] == ["text_or_media_required"]
    assert not hasattr(service, "lifecycle_commands")
