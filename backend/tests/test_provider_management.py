"""Provider Management validation, atomic persistence, and projection tests."""

from copy import deepcopy

import pytest

from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore
from alkhedma_backend.modules.provider_management.reference_data import governorate_order
from alkhedma_backend.modules.provider_management.validation import (
    ProviderValidationError,
    validate_coverage,
    validate_schedule,
    validate_service,
)
from fake_firestore import FakeFirestore, install_transactional_fake


@pytest.fixture
def provider_db(monkeypatch):
    install_transactional_fake(monkeypatch)
    return FakeFirestore({
        ("userAccounts", "provider-1"): {
            "accountId": "provider-1",
            "firebaseUid": "uid-1",
            "role": "provider",
            "status": "active",
            "fullName": "Amir Hassan",
        },
        ("providerProfiles", "provider-1"): {},
        ("bookings", "booking-1"): {
            "bookingId": "booking-1",
            "providerAccountId": "provider-1",
            "providerServiceSnapshot": {"startingPriceSnapshot": 34000},
            "serviceAppointmentAt": "2026-12-20T10:00:00Z",
        },
    })


def test_service_requires_catalogue_category_and_minimum_egp_300():
    assert validate_service({
        "serviceCategoryId": "cat-plumbing",
        "startingPricePiastres": 30000,
    }) == {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000}

    for body in (
        {"serviceCategoryId": "not-a-category", "startingPricePiastres": 30000},
        {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 29999},
        {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": True},
        {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000, "isActive": True},
    ):
        with pytest.raises(ProviderValidationError):
            validate_service(body)


def test_coverage_rejects_empty_duplicate_and_unknown_governorates():
    assert validate_coverage({"governorateIds": ["gov-cairo"]}) == ["gov-cairo"]
    for body in (
        {"governorateIds": []},
        {"governorateIds": ["gov-cairo", "gov-cairo"]},
        {"governorateIds": ["gov-not-real"]},
        {"governorateIds": ["gov-cairo"], "providerId": "someone-else"},
    ):
        with pytest.raises(ProviderValidationError):
            validate_coverage(body)


def test_schedule_normalizes_period_order_and_requires_identical_daily_periods():
    schedule = validate_schedule({
        "workingDays": [
            {"weekday": 2, "periods": [
                {"startTime": "14:00", "endTime": "18:00"},
                {"startTime": "09:00", "endTime": "12:00"},
            ]},
            {"weekday": 1, "periods": [
                {"startTime": "09:00", "endTime": "12:00"},
                {"startTime": "14:00", "endTime": "18:00"},
            ]},
        ]
    })
    assert schedule == {
        "workingDays": [{"weekday": 1}, {"weekday": 2}],
        "workingPeriods": [
            {"startTime": "09:00", "endTime": "12:00"},
            {"startTime": "14:00", "endTime": "18:00"},
        ],
    }

    different = {
        "workingDays": [
            {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "12:00"}]},
            {"weekday": 2, "periods": [{"startTime": "10:00", "endTime": "12:00"}]},
        ]
    }
    with pytest.raises(ProviderValidationError, match="Provider request validation failed"):
        validate_schedule(different)


@pytest.mark.parametrize("periods", [
    [{"startTime": "17:00", "endTime": "09:00"}],
    [{"startTime": "09:00", "endTime": "12:00"}, {"startTime": "11:59", "endTime": "13:00"}],
    [{"startTime": "22:00", "endTime": "23:59"}, {"startTime": "23:59", "endTime": "23:59"}],
])
def test_schedule_rejects_reversed_invalid_or_overlapping_periods(periods):
    with pytest.raises(ProviderValidationError):
        validate_schedule({"workingDays": [{"weekday": 1, "periods": periods}]})


def test_schedule_rejects_no_days_duplicate_days_and_no_periods():
    cases = [
        {"workingDays": []},
        {"workingDays": [{"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "10:00"}]},
                          {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "10:00"}]}]},
        {"workingDays": [{"weekday": 1, "periods": []}]},
        {"workingDays": [{"weekday": True, "periods": [{"startTime": "09:00", "endTime": "10:00"}]}]},
    ]
    for body in cases:
        with pytest.raises(ProviderValidationError):
            validate_schedule(body)


def test_replacements_are_atomic_and_existing_booking_snapshots_are_preserved(provider_db):
    service = ProviderManagementService(FirestoreProviderManagementStore(provider_db))
    booking_before = deepcopy(provider_db.documents[("bookings", "booking-1")])

    assert service.replace_service("provider-1", {
        "serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000,
    }) == {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000}
    service.replace_coverage("provider-1", {"governorateIds": ["gov-cairo", "gov-giza"]})
    assert not any(collection == "providerDiscoveryEntries" for collection, _ in provider_db.documents)
    service.replace_schedule("provider-1", {"workingDays": [
        {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
        {"weekday": 3, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
    ]})

    assert provider_db.documents[("providerServices", "provider-1")]["providerServiceId"] == "provider-1"
    stored_schedule = provider_db.documents[("providerWorkingSchedules", "provider-1")]
    assert stored_schedule["workingDays"] == [1, 3]
    assert stored_schedule["workingPeriods"] == [{"startTime": "09:00", "endTime": "17:00"}]
    assert len([key for key in provider_db.documents if key[0] == "providerServices"]) == 1
    assert len([key for key in provider_db.documents if key[0] == "providerCoverages"]) == 2
    assert len([key for key in provider_db.documents if key[0] == "providerDiscoveryEntries"]) == 2
    service_id = provider_db.documents[("providerServices", "provider-1")]["providerServiceId"]
    for key in (("providerDiscoveryEntries", "provider-1_gov-cairo"), ("providerDiscoveryEntries", "provider-1_gov-giza")):
        assert provider_db.documents[key]["providerId"] == service_id
        assert provider_db.documents[key]["startingPricePiastres"] == 30000
        assert provider_db.documents[key]["serviceCategoryId"] == "cat-plumbing"

    # Replacements update their source/projection atomically but never rewrite Booking snapshots.
    service.replace_service("provider-1", {
        "serviceCategoryId": "cat-electrical", "startingPricePiastres": 45000,
    })
    service.replace_coverage("provider-1", {"governorateIds": ["gov-giza"]})
    assert ("providerDiscoveryEntries", "provider-1_gov-cairo") not in provider_db.documents
    assert provider_db.documents[("providerDiscoveryEntries", "provider-1_gov-giza")]["serviceCategoryId"] == "cat-electrical"
    assert provider_db.documents[("bookings", "booking-1")] == booking_before
    assert service.get_coverage("provider-1") == {"governorateIds": ["gov-giza"]}
    assert service.get_schedule("provider-1")["workingDays"][0]["periods"] == [
        {"startTime": "09:00", "endTime": "17:00"}
    ]


def test_replacement_uses_shared_catalogue_order_and_supports_full_27_governorates(provider_db):
    service = ProviderManagementService(FirestoreProviderManagementStore(provider_db))
    all_ids = governorate_order()
    service.replace_coverage("provider-1", {"governorateIds": list(reversed(all_ids))})
    assert service.get_coverage("provider-1")["governorateIds"] == all_ids
    assert len([key for key in provider_db.documents if key[0] == "providerCoverages"]) == 27

    service.replace_service("provider-1", {
        "serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000,
    })
    service.replace_schedule("provider-1", {"workingDays": [
        {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
    ]})
    assert len([key for key in provider_db.documents if key[0] == "providerDiscoveryEntries"]) == 27


def test_invalid_last_coverage_replacement_leaves_all_firestore_documents_unchanged(provider_db):
    service = ProviderManagementService(FirestoreProviderManagementStore(provider_db))
    service.replace_coverage("provider-1", {"governorateIds": ["gov-cairo"]})
    before = deepcopy(provider_db.documents)

    with pytest.raises(ProviderValidationError):
        service.replace_coverage("provider-1", {"governorateIds": []})

    assert provider_db.documents == before
