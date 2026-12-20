"""Tests for POST /api/v1/bookings/party-display/batch (ISS-01)."""

import json
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
import pytest

from alkhedma_backend import create_app
from alkhedma_backend.application.booking import (
    BookingNotFound,
    BookingValidationError,
    validate_party_display_batch,
)
from alkhedma_backend.modules.booking.firestore_booking import FirestoreBookingRepository


class _FakeSnapshot:
    def __init__(self, data):
        self._data = data
        self.exists = data is not None

    def to_dict(self):
        return self._data


class _FakeCollection:
    def __init__(self, docs):
        self._docs = docs

    def document(self, doc_id):
        data = self._docs.get(doc_id)
        return type("_Ref", (), {"get": lambda _self, d=data: _FakeSnapshot(d)})()


class _FakeDb:
    def __init__(self, collections):
        self._collections = collections

    def collection(self, name):
        return _FakeCollection(self._collections.get(name, {}))


def _repo(bookings, accounts):
    repo = object.__new__(FirestoreBookingRepository)
    repo._db = _FakeDb({"bookings": bookings, "userAccounts": accounts})
    return repo


def _resolve_schema(schema, document):
    if "$ref" in schema:
        target = document
        for part in schema["$ref"].lstrip("#/").split("/"):
            target = target[part]
        return _resolve_schema(target, document)
    if "allOf" in schema:
        return {**schema, "allOf": [_resolve_schema(s, document) for s in schema["allOf"]]}
    if "properties" in schema:
        return {
            **schema,
            "properties": {k: _resolve_schema(v, document) for k, v in schema["properties"].items()},
        }
    if "items" in schema:
        return {**schema, "items": _resolve_schema(schema["items"], document)}
    return schema


def test_validate_party_display_batch_checks_shape_bounds_and_uniqueness():
    assert validate_party_display_batch({"bookingIds": ["b-1", "b-2"]}) == ["b-1", "b-2"]
    for bad in (
        [],
        {},
        {"bookingIds": []},
        {"bookingIds": ["b-1", "b-1"]},
        {"bookingIds": [f"b-{i}" for i in range(51)]},
        {"bookingIds": [""]},
        {"bookingIds": ["b-1"], "extra": True},
    ):
        with pytest.raises(BookingValidationError):
            validate_party_display_batch(bad)


def test_party_display_batch_preserves_order_and_resolves_counterpart():
    bookings = {
        "b-2": {
            "customerAccountId": "cust-1",
            "providerAccountId": "prov-2",
            "participantAccountIds": ["cust-1", "prov-2"],
        },
        "b-1": {
            "customerAccountId": "cust-1",
            "providerAccountId": "prov-1",
            "participantAccountIds": ["cust-1", "prov-1"],
        },
    }
    accounts = {
        "cust-1": {"fullName": "Customer One"},
        "prov-1": {"fullName": "Provider One", "profilePictureMediaAssetId": "pic-1"},
        "prov-2": {"fullName": "Provider Two"},
    }
    repo = _repo(bookings, accounts)

    for_customer = repo.get_party_display_batch(account_id="cust-1", booking_ids=["b-2", "b-1"])
    assert for_customer == [
        {"bookingId": "b-2", "counterpartDisplayName": "Provider Two"},
        {
            "bookingId": "b-1",
            "counterpartDisplayName": "Provider One",
            "counterpartProfilePictureMediaAssetId": "pic-1",
        },
    ]

    for_provider = repo.get_party_display_batch(account_id="prov-1", booking_ids=["b-1"])
    assert for_provider == [{"bookingId": "b-1", "counterpartDisplayName": "Customer One"}]


def test_party_display_batch_fails_entire_batch_if_any_booking_is_missing_or_foreign():
    bookings = {
        "b-1": {
            "customerAccountId": "cust-1",
            "providerAccountId": "prov-1",
            "participantAccountIds": ["cust-1", "prov-1"],
        },
        "b-foreign": {
            "customerAccountId": "cust-2",
            "providerAccountId": "prov-2",
            "participantAccountIds": ["cust-2", "prov-2"],
        },
    }
    accounts = {"prov-1": {"fullName": "Provider One"}}
    repo = _repo(bookings, accounts)

    with pytest.raises(BookingNotFound):
        repo.get_party_display_batch(account_id="cust-1", booking_ids=["b-1", "b-missing"])
    with pytest.raises(BookingNotFound):
        repo.get_party_display_batch(account_id="cust-1", booking_ids=["b-1", "b-foreign"])


def test_party_display_batch_endpoint_matches_openapi_schema():
    class Service:
        def get_party_display_batch(self, *, token, booking_ids):
            assert token == "valid-token"
            return [
                {
                    "bookingId": booking_id,
                    "counterpartDisplayName": f"Name {booking_id}",
                }
                for booking_id in booking_ids
            ]

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        BOOKING_SERVICE = Service()

    client = create_app(TestConfig).test_client()
    unauth = client.post("/api/v1/bookings/party-display/batch", json={"bookingIds": ["b-1"]})
    assert unauth.status_code == 401

    invalid = client.post(
        "/api/v1/bookings/party-display/batch",
        json={"bookingIds": ["b-1", "b-1"]},
        headers={"Authorization": "Bearer valid-token"},
    )
    assert invalid.status_code == 422

    response = client.post(
        "/api/v1/bookings/party-display/batch",
        json={"bookingIds": ["b-2", "b-1"]},
        headers={"Authorization": "Bearer valid-token", "X-Request-ID": "req-batch-1"},
    )
    assert response.status_code == 200
    payload = response.get_json()
    assert payload == {
        "data": [
            {"bookingId": "b-2", "counterpartDisplayName": "Name b-2"},
            {"bookingId": "b-1", "counterpartDisplayName": "Name b-1"},
        ],
        "meta": {"requestId": "req-batch-1"},
    }

    openapi = json.loads((Path(__file__).parents[2] / "docs/api/openapi.json").read_text())
    schema = _resolve_schema(
        openapi["components"]["schemas"]["getBookingPartyDisplayBatchResponse"], openapi
    )
    Draft202012Validator(schema, format_checker=FormatChecker()).validate(payload)
