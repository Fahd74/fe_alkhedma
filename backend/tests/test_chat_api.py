"""Chat message API: contract envelope, validation, and error mapping."""

import pytest

from alkhedma_backend import create_app
from alkhedma_backend.application.chat import (
    ChatConflict,
    ChatForbidden,
    ChatNotFound,
    ChatValidationError,
)
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError

IDEMPOTENCY_KEY = "6f1d6f0e-2a86-4d84-9d1d-4b0f5f2f9a11"
MESSAGE = {
    "messageId": "message-1",
    "senderRole": "customer",
    "text": "See you then.",
    "createdAt": "2026-12-15T10:00:00Z",
}


class TestIdentityAccess:
    def resolve(self, token):
        if token == "customer-token":
            return Caller("customer-1", "customer", "active", "uid-customer-1")
        if token == "provider-token":
            return Caller("provider-1", "provider", "active", "uid-provider-1")
        raise IdentityAccessError(401)


class TestAccountProfiles:
    """The account capability is not exercised by Chat routes."""


class RecordingNotifications:
    def __init__(self):
        self.calls = []

    def notify_business_event(self, event_type, booking_id, recipient_account_id):
        self.calls.append((event_type, booking_id, recipient_account_id))


class ChatService:
    def __init__(self):
        self.sent = None
        self.listed = None
        self.error = None

    def send(self, *, caller, booking_id, key, payload):
        if self.error is not None:
            raise self.error
        self.sent = (caller.account_id, caller.role, booking_id, key, payload)
        return {**MESSAGE, "senderRole": caller.role, "text": payload["text"]}

    def list_messages(self, *, caller, booking_id, limit, cursor):
        if self.error is not None:
            raise self.error
        self.listed = (caller.account_id, booking_id, limit, cursor)
        return [MESSAGE], {"nextCursor": "next-opaque-cursor", "hasMore": True}


def build_client(service, notifications=None):
    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = TestIdentityAccess()
        ACCOUNT_PROFILE_SERVICE = TestAccountProfiles()
        PROVIDER_MANAGEMENT_SERVICE = object()
        CHAT_SERVICE = service
        NOTIFICATION_SERVICE = notifications if notifications is not None else object()

    return create_app(TestConfig).test_client()


def auth(token="customer-token", key=IDEMPOTENCY_KEY):
    headers = {"Authorization": f"Bearer {token}"}
    if key is not None:
        headers["Idempotency-Key"] = key
    return headers


def test_send_message_returns_201_contract_envelope_and_passes_verified_values():
    service = ChatService()
    notifications = RecordingNotifications()
    response = build_client(service, notifications).post(
        "/api/v1/bookings/booking-1/chat/messages",
        json={"text": "See you then."},
        headers={**auth(), "X-Request-ID": "chat-request-1"},
    )

    assert response.status_code == 201
    assert response.get_json() == {
        "data": {**MESSAGE, "senderRole": "customer"},
        "meta": {"requestId": "chat-request-1"},
    }
    assert service.sent == ("customer-1", "customer", "booking-1", IDEMPOTENCY_KEY, {"text": "See you then."})
    # Regular Chat messages never dispatch push notifications.
    assert notifications.calls == []


def test_send_message_requires_a_bearer_token_and_a_valid_idempotency_key():
    client = build_client(ChatService())

    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages", json={"text": "hi"}
    ).status_code == 401
    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages", json={"text": "hi"}, headers=auth(key=None)
    ).status_code == 400
    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages", json={"text": "hi"}, headers=auth(key="not-a-uuid")
    ).status_code == 400
    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages",
        json={"text": "hi"},
        headers=auth(key="{" + IDEMPOTENCY_KEY + "}"),
    ).status_code == 400


def test_send_message_requires_a_json_object_body():
    client = build_client(ChatService())
    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages", data="text", headers=auth()
    ).status_code == 400
    assert client.post(
        "/api/v1/bookings/booking-1/chat/messages", json=["hi"], headers=auth()
    ).status_code == 400


@pytest.mark.parametrize(
    ("body", "field", "reason"),
    [
        ({}, "text", "required"),
        ({"text": 12}, "text", "invalid_type"),
        ({"text": ""}, "text", "invalid_length"),
        ({"text": "x" * 1001}, "text", "invalid_length"),
        ({"text": "hi", "mediaAssetIds": ["asset-1"]}, "body", "unexpected_field"),
    ],
)
def test_send_message_rejects_invalid_message_dtos(body, field, reason):
    response = build_client(ChatService()).post(
        "/api/v1/bookings/booking-1/chat/messages", json=body, headers=auth()
    )

    assert response.status_code == 422
    error = response.get_json()["error"]
    assert error["code"] == "VALIDATION_ERROR"
    assert error["details"]["fieldErrors"] == {field: [reason]}


def test_message_length_boundary_is_accepted_without_trimming():
    service = ChatService()
    text = " " + "x" * 998 + " "
    response = build_client(service).post(
        "/api/v1/bookings/booking-1/chat/messages", json={"text": text}, headers=auth()
    )

    assert response.status_code == 201
    assert service.sent[-1] == {"text": text}
    assert response.get_json()["data"]["text"] == text


def test_list_messages_returns_paginated_envelope_and_bounded_options():
    service = ChatService()
    client = build_client(service)
    default = client.get("/api/v1/bookings/booking-1/chat/messages", headers=auth())

    assert default.status_code == 200
    assert default.get_json()["data"] == [MESSAGE]
    assert default.get_json()["pagination"] == {"nextCursor": "next-opaque-cursor", "hasMore": True}
    assert service.listed[2:] == (20, None)

    bounded = client.get(
        "/api/v1/bookings/booking-1/chat/messages?limit=500&cursor=opaque", headers=auth()
    )

    assert bounded.status_code == 200
    assert service.listed[2:] == (50, "opaque")


@pytest.mark.parametrize(
    ("query", "expected_status", "reason"),
    [
        ("?limit=0", 422, "minimum_1"),
        ("?limit=abc", 422, "invalid_integer"),
        ("?cursor=", 400, "invalid_cursor"),
    ],
)
def test_list_messages_rejects_invalid_pagination_options(query, expected_status, reason):
    response = build_client(ChatService()).get(
        f"/api/v1/bookings/booking-1/chat/messages{query}", headers=auth()
    )

    assert response.status_code == expected_status
    assert response.get_json()["error"]["details"]["fieldErrors"] == {
        "limit" if "limit" in query else "cursor": [reason]
    }


def test_invalid_booking_id_is_rejected_before_the_service_is_called():
    client = build_client(ChatService())
    long_id = "b" * 129

    assert client.get(
        f"/api/v1/bookings/{long_id}/chat/messages", headers=auth()
    ).status_code == 400
    assert client.post(
        f"/api/v1/bookings/{long_id}/chat/messages", json={"text": "hi"}, headers=auth()
    ).status_code == 400


@pytest.mark.parametrize(
    ("error", "status", "code"),
    [
        (ChatNotFound(), 404, "NOT_FOUND"),
        (ChatForbidden(), 403, "FORBIDDEN"),
        (ChatConflict("STATE_CONFLICT"), 409, "STATE_CONFLICT"),
        (ChatConflict("IDEMPOTENCY_KEY_REUSED"), 409, "IDEMPOTENCY_KEY_REUSED"),
        (ChatValidationError({"cursor": ["invalid_cursor"]}), 400, "INVALID_REQUEST"),
        (RuntimeError("boom"), 503, "SERVICE_UNAVAILABLE"),
    ],
)
def test_chat_errors_map_to_the_frozen_error_envelope(error, status, code):
    service = ChatService()
    service.error = error
    client = build_client(service)
    headers = auth()

    sent = client.post(
        "/api/v1/bookings/booking-1/chat/messages", json={"text": "hi"}, headers=headers
    )
    listed = client.get("/api/v1/bookings/booking-1/chat/messages", headers=headers)

    assert sent.status_code == status
    assert sent.get_json()["error"]["code"] == code
    assert listed.status_code == status
    assert listed.get_json()["error"]["code"] == code


def test_chat_is_unavailable_when_the_capability_service_is_not_configured():
    response = build_client(None).get(
        "/api/v1/bookings/booking-1/chat/messages", headers=auth()
    )

    assert response.status_code == 503
    assert response.get_json()["error"]["code"] == "SERVICE_UNAVAILABLE"
