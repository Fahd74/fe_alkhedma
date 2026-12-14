"""Device registration API: contract envelope, ownership, and validation."""

import pytest

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.notifications import NotificationService
from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.infrastructure.fcm import PushSendResult
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import FirestoreAccountProfileStore
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError
from alkhedma_backend.modules.notifications.firestore_devices import FirestoreDeviceRegistrationStore
from alkhedma_backend.modules.notifications.firestore_send_log import FirestoreNotificationSendLogStore
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore
from fake_firestore import FakeFirestore, install_transactional_fake


class TestIdentityAccess:
    def resolve(self, token):
        if token == "customer-token":
            return Caller("customer-1", "customer", "active", "uid-1")
        if token == "provider-token":
            return Caller("provider-1", "provider", "active", "uid-2")
        if token == "other-token":
            return Caller("customer-2", "customer", "active", "uid-3")
        raise IdentityAccessError(401)


class RecordingSender:
    def send(self, token, payload):
        return PushSendResult(sent=True, provider_message_id="projects/demo/messages/1")


def build_app(monkeypatch):
    install_transactional_fake(monkeypatch)
    db = FakeFirestore()

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "CRITICAL"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = TestIdentityAccess()
        ACCOUNT_PROFILE_SERVICE = AccountProfileService(FirestoreAccountProfileStore(db))
        PROVIDER_MANAGEMENT_SERVICE = ProviderManagementService(FirestoreProviderManagementStore(db))
        NOTIFICATION_SERVICE = NotificationService(
            FirestoreDeviceRegistrationStore(db),
            FirestoreNotificationSendLogStore(db),
            RecordingSender(),
        )

    return create_app(TestConfig), db


def test_register_device_returns_contract_envelope_and_never_returns_the_token(monkeypatch):
    app, db = build_app(monkeypatch)
    response = app.test_client().put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "secret-token-value"},
        headers={"Authorization": "Bearer customer-token", "X-Request-ID": "device-request-1"},
    )

    assert response.status_code == 200
    body = response.get_json()
    assert body == {
        "data": {"deviceId": "install-abc", "active": True},
        "meta": {"requestId": "device-request-1"},
    }
    assert "secret-token-value" not in response.get_data(as_text=True)
    stored = db.documents[("deviceRegistrations", "install-abc")]
    assert stored["accountId"] == "customer-1"
    assert stored["fcmToken"] == "secret-token-value"
    assert stored["active"] is True
    assert stored["deviceRegistrationId"] == "install-abc"


def test_same_account_refresh_updates_the_token_without_creating_another_record(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    headers = {"Authorization": "Bearer customer-token"}

    client.put("/api/v1/devices/install-abc", json={"fcmToken": "first-token"}, headers=headers)
    refreshed = client.put("/api/v1/devices/install-abc", json={"fcmToken": "second-token"}, headers=headers)

    assert refreshed.status_code == 200
    assert db.documents[("deviceRegistrations", "install-abc")]["fcmToken"] == "second-token"
    assert len([key for key in db.documents if key[0] == "deviceRegistrations"]) == 1


def test_one_account_may_register_multiple_installations(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    headers = {"Authorization": "Bearer customer-token"}

    assert client.put("/api/v1/devices/install-one", json={"fcmToken": "token-one"}, headers=headers).status_code == 200
    assert client.put("/api/v1/devices/install-two", json={"fcmToken": "token-two"}, headers=headers).status_code == 200

    devices = [
        value
        for key, value in db.documents.items()
        if key[0] == "deviceRegistrations" and value["accountId"] == "customer-1"
    ]
    assert {device["deviceId"] for device in devices} == {"install-one", "install-two"}


def test_a_live_installation_cannot_be_rebound_to_another_account(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()

    client.put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "customer-token-value"},
        headers={"Authorization": "Bearer customer-token"},
    )
    response = client.put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "other-token-value"},
        headers={"Authorization": "Bearer other-token"},
    )

    assert response.status_code == 403
    assert response.get_json()["error"]["code"] == "FORBIDDEN"
    stored = db.documents[("deviceRegistrations", "install-abc")]
    assert stored["accountId"] == "customer-1"
    assert stored["fcmToken"] == "customer-token-value"


def test_logout_deactivates_only_the_current_installation(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    headers = {"Authorization": "Bearer customer-token"}
    client.put("/api/v1/devices/install-one", json={"fcmToken": "token-one"}, headers=headers)
    client.put("/api/v1/devices/install-two", json={"fcmToken": "token-two"}, headers=headers)

    response = client.delete("/api/v1/devices/install-one", headers=headers)

    assert response.status_code == 200
    assert response.get_json()["data"] == {"deviceId": "install-one", "active": False}
    assert db.documents[("deviceRegistrations", "install-one")]["active"] is False
    assert db.documents[("deviceRegistrations", "install-two")]["active"] is True


def test_deactivated_installation_can_be_reactivated_on_login(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    client.put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "customer-token-value"},
        headers={"Authorization": "Bearer customer-token"},
    )
    client.delete("/api/v1/devices/install-abc", headers={"Authorization": "Bearer customer-token"})

    response = client.put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "customer-token-value-2"},
        headers={"Authorization": "Bearer customer-token"},
    )

    assert response.status_code == 200
    stored = db.documents[("deviceRegistrations", "install-abc")]
    assert stored["active"] is True
    assert stored["accountId"] == "customer-1"
    assert stored["fcmToken"] == "customer-token-value-2"


def test_another_accounts_installation_is_hidden_on_deactivation(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    client.put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "customer-token-value"},
        headers={"Authorization": "Bearer customer-token"},
    )

    response = client.delete("/api/v1/devices/install-abc", headers={"Authorization": "Bearer other-token"})

    assert response.status_code == 404
    assert response.get_json()["error"]["code"] == "NOT_FOUND"
    assert db.documents[("deviceRegistrations", "install-abc")]["active"] is True


def test_deactivating_an_unknown_installation_returns_not_found(monkeypatch):
    app, _ = build_app(monkeypatch)
    response = app.test_client().delete(
        "/api/v1/devices/unknown-install",
        headers={"Authorization": "Bearer customer-token"},
    )

    assert response.status_code == 404
    assert response.get_json()["error"]["code"] == "NOT_FOUND"


@pytest.mark.parametrize(
    "body, expected_field",
    [
        ({}, "fcmToken"),
        ({"fcmToken": ""}, "fcmToken"),
        ({"fcmToken": "   "}, "fcmToken"),
        ({"fcmToken": 42}, "fcmToken"),
        ({"fcmToken": "x" * 4097}, "fcmToken"),
        ({"fcmToken": "token", "extra": "field"}, "body"),
    ],
)
def test_invalid_registration_payloads_return_validation_errors(monkeypatch, body, expected_field):
    app, _ = build_app(monkeypatch)
    response = app.test_client().put(
        "/api/v1/devices/install-abc",
        json=body,
        headers={"Authorization": "Bearer customer-token"},
    )

    assert response.status_code == 422
    error = response.get_json()["error"]
    assert error["code"] == "VALIDATION_ERROR"
    assert expected_field in error["details"]["fieldErrors"]


def test_registration_requires_a_json_body_and_a_bearer_token(monkeypatch):
    app, _ = build_app(monkeypatch)
    client = app.test_client()

    no_body = client.put("/api/v1/devices/install-abc", headers={"Authorization": "Bearer customer-token"})
    no_token = client.put("/api/v1/devices/install-abc", json={"fcmToken": "token"})

    assert no_body.status_code == 400
    assert no_body.get_json()["error"]["code"] == "INVALID_REQUEST"
    assert no_token.status_code == 401
    assert no_token.get_json()["error"]["code"] == "UNAUTHENTICATED"


def test_device_registration_is_unavailable_without_a_service(monkeypatch):
    app, _ = build_app(monkeypatch)
    app.extensions["notification_service"] = None

    response = app.test_client().put(
        "/api/v1/devices/install-abc",
        json={"fcmToken": "token"},
        headers={"Authorization": "Bearer customer-token"},
    )

    assert response.status_code == 503
    assert response.get_json()["error"]["code"] == "SERVICE_UNAVAILABLE"
