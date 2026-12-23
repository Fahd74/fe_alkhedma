from alkhedma_backend import create_app


def build_app(*, registration_service=None):
    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        AUTH_REGISTRATION_SERVICE = registration_service

    return create_app(TestConfig)


def test_removed_otp_and_password_reset_routes_return_404():
    client = build_app().test_client()
    for path in (
        "/api/v1/auth/registration-otp",
        "/api/v1/auth/password-reset-otp",
        "/api/v1/auth/password-reset",
    ):
        response = client.post(path, json={"email": "person@example.com"})
        assert response.status_code == 404


def test_customer_registration_requires_customer_address_and_auth_headers():
    client = build_app().test_client()
    body = {"fullName": "Mona", "role": "customer"}

    response = client.post("/api/v1/auth/register", json=body)

    assert response.status_code == 422
    assert "defaultAddress" in response.get_json()["error"]["details"]["fieldErrors"]


def test_registration_rejects_verification_code_field():
    body = {"verificationCode": "123456", "fullName": "Provider", "role": "provider"}
    response = build_app().test_client().post(
        "/api/v1/auth/register",
        json=body,
        headers={
            "Authorization": "Bearer firebase-token",
            "Idempotency-Key": "00000000-0000-4000-8000-000000000001",
        },
    )

    assert response.status_code == 422
    assert "body" in response.get_json()["error"]["details"]["fieldErrors"]


def test_provider_registration_rejects_customer_address():
    body = {
        "fullName": "Provider",
        "role": "provider",
        "defaultAddress": {"governorateId": "gov-cairo"},
    }
    response = build_app().test_client().post(
        "/api/v1/auth/register",
        json=body,
        headers={"Idempotency-Key": "00000000-0000-4000-8000-000000000001"},
    )

    assert response.status_code == 422


def test_registration_creates_account_without_otp_and_returns_contract_response():
    class RegistrationService:
        def __init__(self):
            self.calls = []

        def register(self, **kwargs):
            assert kwargs["token"] == "firebase-token"
            assert "code" not in kwargs
            assert kwargs["role"] == "provider"
            assert kwargs["default_address"] is None
            assert kwargs["key"] == "00000000-0000-4000-8000-000000000001"
            self.calls.append(kwargs)
            return {"accountId": "account-1", "role": "provider", "status": "active"}

    registration_service = RegistrationService()
    response = build_app(registration_service=registration_service).test_client().post(
        "/api/v1/auth/register",
        json={
            "fullName": "Provider",
            "role": "provider",
            "phoneNumber": "  +20123456789  ",
        },
        headers={
            "Authorization": "Bearer firebase-token",
            "Idempotency-Key": "00000000-0000-4000-8000-000000000001",
        },
    )

    assert response.status_code == 201
    assert response.get_json()["data"]["status"] == "active"
    assert registration_service.calls[0]["phone_number"] == "+20123456789"


def test_registration_rejects_whitespace_only_phone_number():
    response = build_app().test_client().post(
        "/api/v1/auth/register",
        json={
            "fullName": "Provider",
            "role": "provider",
            "phoneNumber": "   ",
        },
        headers={
            "Authorization": "Bearer firebase-token",
            "Idempotency-Key": "00000000-0000-4000-8000-000000000001",
        },
    )

    assert response.status_code == 422
    assert "phoneNumber" in response.get_json()["error"]["details"]["fieldErrors"]
