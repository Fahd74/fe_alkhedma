"""Reviews API authorization, validation, and OpenAPI contract tests."""

import json
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

from alkhedma_backend import create_app
from alkhedma_backend.application.reviews import _validate_reply, _validate_review
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError


class IdentityAccessStub:
    def resolve(self, token):
        identities = {
            "customer-token": Caller("customer-1", "customer", "active", "uid-customer-1"),
            "provider-token": Caller("provider-1", "provider", "active", "uid-provider-1"),
        }
        if token not in identities:
            raise IdentityAccessError(401)
        return identities[token]


class ReviewsServiceStub:
    def __init__(self):
        self.calls = []

    def publish_review(self, caller, booking_id, key, body):
        _validate_review(body)
        self.calls.append(("publish", caller, booking_id, key, body))
        return {
            "reviewId": booking_id,
            "bookingId": booking_id,
            "providerId": "provider-1",
            "customerDisplayName": "Mona Hassan",
            "rating": body["rating"],
            "createdAt": "2026-12-15T10:00:00Z",
            **({"comment": body["comment"]} if "comment" in body else {}),
        }

    def publish_reply(self, caller, review_id, key, body):
        _validate_reply(body)
        self.calls.append(("reply", caller, review_id, key, body))
        return {
            "reviewId": review_id,
            "bookingId": "booking-1",
            "providerId": "provider-1",
            "customerDisplayName": "Mona Hassan",
            "rating": 5,
            "reply": {"text": body["text"], "createdAt": "2026-12-15T10:00:00Z"},
            "createdAt": "2026-12-15T09:00:00Z",
        }

    def list_provider_reviews(self, provider_id, *, limit, cursor):
        self.calls.append(("list", provider_id, limit, cursor))
        return [{
            "reviewId": "booking-1",
            "bookingId": "booking-1",
            "providerId": provider_id,
            "customerDisplayName": "Mona Hassan",
            "rating": 5,
            "createdAt": "2026-12-15T10:00:00Z",
        }], {"nextCursor": None, "hasMore": False}


def build_app():
    service = ReviewsServiceStub()

    class TestConfig:
        TESTING = True
        LOG_LEVEL = "CRITICAL"
        IDENTITY_ACCESS_SERVICE = IdentityAccessStub()
        ACCOUNT_PROFILE_SERVICE = object()
        PROVIDER_MANAGEMENT_SERVICE = object()
        NOTIFICATION_SERVICE = object()
        REVIEWS_SERVICE = service

    return create_app(TestConfig), service


def _contract():
    path = Path(__file__).resolve().parents[2] / "docs" / "api" / "openapi.json"
    return json.loads(path.read_text(encoding="utf-8"))


def _schema(name):
    return _contract()["components"]["schemas"][name]


def test_publish_review_uses_authenticated_customer_and_matches_openapi():
    app, service = build_app()
    response = app.test_client().post(
        "/api/v1/bookings/booking-1/review",
        json={"rating": 5, "comment": "Excellent service."},
        headers={
            "Authorization": "Bearer customer-token",
            "Idempotency-Key": "6a47e871-4495-4f6e-8afe-daa9a9dc35dc",
        },
    )

    assert response.status_code == 201
    result = response.get_json()
    Draft202012Validator(_schema("Review"), format_checker=FormatChecker()).validate(result["data"])
    Draft202012Validator(_schema("ResponseMeta"), format_checker=FormatChecker()).validate(result["meta"])
    assert result["data"]["rating"] == 5
    assert service.calls[0][1].account_id == "customer-1"
    assert service.calls[0][3] == "6a47e871-4495-4f6e-8afe-daa9a9dc35dc"


def test_review_and_reply_accept_rating_and_text_boundaries():
    app, service = build_app()
    client = app.test_client()
    review_response = client.post(
        "/api/v1/bookings/booking-boundary/review",
        json={"rating": 1, "comment": "x" * 1000},
        headers={
            "Authorization": "Bearer customer-token",
            "Idempotency-Key": "6a47e871-4495-4f6e-8afe-daa9a9dc35dc",
        },
    )
    reply_response = client.post(
        "/api/v1/reviews/review-boundary/reply",
        json={"text": "y" * 1000},
        headers={
            "Authorization": "Bearer provider-token",
            "Idempotency-Key": "1f7baf5d-ef1c-4e53-b0df-d8d35f84a822",
        },
    )

    assert review_response.status_code == 201
    assert review_response.get_json()["data"]["rating"] == 1
    assert len(review_response.get_json()["data"]["comment"]) == 1000
    assert reply_response.status_code == 200
    assert len(reply_response.get_json()["data"]["reply"]["text"]) == 1000
    assert len(service.calls) == 2


def test_review_publish_rejects_wrong_role_missing_auth_and_invalid_idempotency_key():
    app, service = build_app()
    client = app.test_client()
    url = "/api/v1/bookings/booking-1/review"
    body = {"rating": 4}

    assert client.post(url, json=body).status_code == 401
    assert client.post(
        url,
        json=body,
        headers={"Authorization": "Bearer provider-token", "Idempotency-Key": "6a47e871-4495-4f6e-8afe-daa9a9dc35dc"},
    ).status_code == 403
    invalid_key = client.post(
        url,
        json=body,
        headers={"Authorization": "Bearer customer-token", "Idempotency-Key": "invalid"},
    )
    assert invalid_key.status_code == 400
    assert not service.calls


def test_review_publish_rejects_invalid_rating_unknown_fields_and_long_comment():
    app, service = build_app()
    client = app.test_client()
    headers = {
        "Authorization": "Bearer customer-token",
        "Idempotency-Key": "6a47e871-4495-4f6e-8afe-daa9a9dc35dc",
    }
    url = "/api/v1/bookings/booking-1/review"

    for body in ({"rating": True}, {"rating": 0}, {"rating": 6}, {"rating": 5, "providerId": "provider-2"}, {"rating": 5, "comment": "x" * 1001}):
        response = client.post(url, json=body, headers=headers)
        assert response.status_code == 422
        assert response.get_json()["error"]["code"] == "VALIDATION_ERROR"
    assert not service.calls


def test_provider_reply_requires_provider_role_and_contract_valid_text():
    app, service = build_app()
    client = app.test_client()
    url = "/api/v1/reviews/booking-1/reply"
    key = "1f7baf5d-ef1c-4e53-b0df-d8d35f84a822"

    assert client.post(url, json={"text": "Thanks"}, headers={"Authorization": "Bearer customer-token", "Idempotency-Key": key}).status_code == 403
    for body in ({}, {"text": ""}, {"text": "x" * 1001}, {"text": "Thanks", "extra": True}):
        response = client.post(url, json=body, headers={"Authorization": "Bearer provider-token", "Idempotency-Key": key})
        assert response.status_code == 422

    response = client.post(url, json={"text": "Thanks"}, headers={"Authorization": "Bearer provider-token", "Idempotency-Key": key})
    assert response.status_code == 200
    result = response.get_json()
    Draft202012Validator(_schema("Review"), format_checker=FormatChecker()).validate(result["data"])
    Draft202012Validator(_schema("ResponseMeta"), format_checker=FormatChecker()).validate(result["meta"])
    assert service.calls[-1][0] == "reply"


def test_list_provider_reviews_validates_pagination_and_returns_contract_envelope():
    app, service = build_app()
    client = app.test_client()
    headers = {"Authorization": "Bearer customer-token"}
    response = client.get("/api/v1/providers/provider-1/reviews?limit=10", headers=headers)

    assert response.status_code == 200
    result = response.get_json()
    Draft202012Validator(_schema("Review"), format_checker=FormatChecker()).validate(result["data"][0])
    Draft202012Validator(_schema("ResponseMeta"), format_checker=FormatChecker()).validate(result["meta"])
    assert service.calls[-1] == ("list", "provider-1", 10, None)

    invalid = client.get("/api/v1/providers/provider-1/reviews?limit=0", headers=headers)
    assert invalid.status_code == 422
    invalid_cursor = client.get("/api/v1/providers/provider-1/reviews?cursor=", headers=headers)
    assert invalid_cursor.status_code == 400
    assert invalid_cursor.get_json()["error"]["code"] == "INVALID_REQUEST"

    capped = client.get("/api/v1/providers/provider-1/reviews?limit=500", headers=headers)
    assert capped.status_code == 200
    assert service.calls[-1] == ("list", "provider-1", 50, None)


def test_review_list_openapi_declares_validation_response():
    operation = _contract()["paths"]["/providers/{providerId}/reviews"]["get"]
    assert operation["responses"]["422"]["$ref"] == "#/components/responses/Http422Error"

    import runpy

    generator = Path(__file__).resolve().parents[1] / "tools" / "build_openapi.py"
    generated = runpy.run_path(str(generator))["build"]()
    assert generated["paths"]["/providers/{providerId}/reviews"]["get"] == operation


def test_review_routes_do_not_expose_edit_or_delete_operations():
    app, _ = build_app()
    routes = {
        (rule.rule, method)
        for rule in app.url_map.iter_rules()
        for method in rule.methods - {"HEAD", "OPTIONS"}
        if "review" in rule.rule
    }

    assert routes == {
        ("/api/v1/providers/<provider_id>/reviews", "GET"),
        ("/api/v1/bookings/<booking_id>/review", "POST"),
        ("/api/v1/reviews/<review_id>/reply", "POST"),
    }
