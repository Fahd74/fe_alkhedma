from datetime import datetime, timedelta, timezone
from concurrent.futures import ThreadPoolExecutor
import os
import uuid

import pytest
from google.api_core.exceptions import AlreadyExists
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from alkhedma_backend.application.booking import (
    BookingConflict,
    BookingForbidden,
    BookingNotFound,
    BookingValidationError,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import FirestoreIdempotencyStore
from alkhedma_backend.modules.booking import firestore_booking
from alkhedma_backend.modules.booking.firestore_booking import FirestoreBookingRepository


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="requires the Firestore Emulator",
)


def test_booking_creation_is_atomic_idempotent_and_participant_scoped(monkeypatch):
    # The local Windows test environment has no IANA zone database. The fixture
    # uses an all-day schedule so a winter Cairo UTC+2 zone is sufficient here.
    monkeypatch.setattr(firestore_booking, "_provider_timezone", lambda: timezone(timedelta(hours=2)))
    project_id = "alkhedma-test"
    db = firestore.Client(project=project_id, credentials=AnonymousCredentials())
    pepper = "booking-emulator-test-pepper"
    idempotency = FirestoreIdempotencyStore(db, pepper)
    repository = FirestoreBookingRepository(db, idempotency)

    uid = f"booking-test-uid-{uuid.uuid4()}"
    customer_id = str(uuid.uuid4())
    provider_id = str(uuid.uuid4())
    service_id = provider_id
    coverage_id = str(uuid.uuid4())
    refs = [
        db.collection("userAccounts").document(customer_id),
        db.collection("userAccounts").document(provider_id),
        db.collection("firebaseUidMappings").document(uid),
        db.collection("customerProfiles").document(customer_id),
        db.collection("providerServices").document(service_id),
        db.collection("providerCoverages").document(coverage_id),
        db.collection("providerWorkingSchedules").document(provider_id),
    ]
    refs[0].set({"accountId": customer_id, "firebaseUid": uid, "role": "customer", "status": "active"})
    refs[1].set({"accountId": provider_id, "role": "provider", "status": "active"})
    refs[2].set({"accountId": customer_id})
    refs[3].set({"defaultAddress": {
        "governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Test Street", "buildingNumber": "10"
    }})
    refs[4].set({
        "providerServiceId": provider_id,
        "providerAccountId": provider_id,
        "serviceCategoryId": "cat-plumbing",
        "startingPricePiastres": 45000,
    })
    refs[5].set({"providerAccountId": provider_id, "governorateId": "gov-cairo"})
    refs[6].set({"workingDays": [1, 2, 3, 4, 5, 6, 7], "workingPeriods": [{"startTime": "00:00", "endTime": "23:59"}]})

    now = datetime.now(timezone.utc)
    appointment = (now + timedelta(days=3)).replace(second=0, microsecond=0)
    payload = {
        "providerId": provider_id,
        "providerServiceId": service_id,
        "problemDescription": "Synthetic emulator booking",
        "mediaAssetIds": [],
        "initialOffer": {"amountPiastres": 50000},
        "requestedAppointmentAt": appointment,
    }
    principal = {"accountId": customer_id, "role": "customer"}
    booking_ref = None
    second_booking_ref = None
    concurrent_booking_ref = None
    idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.create", uid, "emulator-key")
    )
    second_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.create", uid, "emulator-key-2")
    )
    concurrent_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.create", uid, "concurrent-key")
    )
    below_floor_idem_ref = None
    invalid_mapping_idem_ref = None
    failure_ref = db.collection("bookings").document(f"atomic-failure-{uuid.uuid4()}")
    history_ref = db.collection("bookings").document(f"test-booking-history-{uuid.uuid4()}")
    schedule_ref = db.collection("bookings").document(f"test-booking-schedule-{uuid.uuid4()}")
    try:
        first = repository.create_booking(
            firebase_uid=uid, principal=principal, key="emulator-key", payload=payload
        )
        second = repository.create_booking(
            firebase_uid=uid, principal=principal, key="emulator-key-2", payload=payload
        )
        replay = repository.create_booking(
            firebase_uid=uid, principal=principal, key="emulator-key", payload=payload
        )
        assert first == replay
        assert first["status"] == "pending"
        booking_ref = db.collection("bookings").document(first["bookingId"])
        second_booking_ref = db.collection("bookings").document(second["bookingId"])
        booking = booking_ref.get().to_dict()
        assert booking["status"] == "Pending"
        assert booking["version"] == 1
        assert booking["participantAccountIds"] == [customer_id, provider_id]
        assert booking["serviceAddress"]["governorateId"] == "gov-cairo"
        assert booking["providerServiceSnapshot"]["startingPriceSnapshot"] == 45000
        assert len(list(booking_ref.collection("priceOffers").stream())) == 1
        assert len(list(booking_ref.collection("appointmentProposals").stream())) == 1
        assert repository.get_booking(account_id=customer_id, booking_id=first["bookingId"])["bookingId"] == first["bookingId"]
        first_page, pagination = repository.list_active(principal=principal, limit=1, cursor=None)
        second_page, second_pagination = repository.list_active(
            principal=principal, limit=1, cursor=pagination["nextCursor"]
        )
        assert pagination["hasMore"] and pagination["nextCursor"]
        assert not second_pagination["hasMore"]
        assert {first_page[0]["bookingId"], second_page[0]["bookingId"]} == {
            first["bookingId"], second["bookingId"]
        }
        with pytest.raises(BookingValidationError) as cursor_error:
            repository.list_history(
                principal=principal, limit=1, cursor=pagination["nextCursor"], status=None
            )
        assert cursor_error.value.field_errors["cursor"] == ["invalid_cursor"]
        provider_principal = {"accountId": provider_id, "role": "provider"}
        provider_requests, _ = repository.list_active(principal=provider_principal, limit=10, cursor=None)
        assert len(provider_requests) == 2

        with ThreadPoolExecutor(max_workers=2) as executor:
            futures = [
                executor.submit(
                    repository.create_booking,
                    firebase_uid=uid, principal=principal, key="concurrent-key", payload=payload,
                )
                for _ in range(2)
            ]
            concurrent_results = [future.result() for future in futures]
        assert concurrent_results[0] == concurrent_results[1]
        concurrent_booking_ref = db.collection("bookings").document(concurrent_results[0]["bookingId"])
        assert len(list(concurrent_booking_ref.collection("priceOffers").stream())) == 1
        assert len(list(concurrent_booking_ref.collection("appointmentProposals").stream())) == 1

        below_floor_key = "below-provider-starting-price"
        below_floor_idem_ref = db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.create", uid, below_floor_key)
        )
        with pytest.raises(BookingValidationError) as minimum_price_error:
            repository.create_booking(
                firebase_uid=uid,
                principal=principal,
                key=below_floor_key,
                payload={**payload, "initialOffer": {"amountPiastres": 40000}},
            )
        assert minimum_price_error.value.field_errors["initialOffer.amountPiastres"] == [
            "below_starting_price"
        ]
        assert not below_floor_idem_ref.get().exists

        # Changes to the Provider's current records must not mutate Booking snapshots.
        refs[4].update({"startingPricePiastres": 70000})
        refs[3].update({"defaultAddress.street": "Changed after Booking creation"})
        persisted_booking = repository.get_booking(account_id=customer_id, booking_id=first["bookingId"])
        assert persisted_booking["startingPricePiastres"] == 45000
        assert persisted_booking["serviceAddress"]["street"] == "Test Street"
        assert booking_ref.get().to_dict()["providerServiceSnapshot"]["startingPriceSnapshot"] == 45000
        refs[4].update({"startingPricePiastres": 45000})

        failed_booking_ids = []
        booking_rollback_key = "booking-create-failure-after-writes"
        booking_rollback_idem_ref = db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.create", uid, booking_rollback_key)
        )

        def fail_after_booking_writes(booking):
            failed_booking_ids.append(booking["bookingId"])
            raise RuntimeError("simulated Booking response failure")

        with monkeypatch.context() as patch:
            patch.setattr(firestore_booking, "_booking_to_api", fail_after_booking_writes)
            with pytest.raises(RuntimeError, match="simulated Booking response failure"):
                repository.create_booking(
                    firebase_uid=uid,
                    principal=principal,
                    key=booking_rollback_key,
                    payload=payload,
                )

        assert len(failed_booking_ids) == 1
        failed_booking_ref = db.collection("bookings").document(failed_booking_ids[0])
        assert not failed_booking_ref.get().exists
        assert not list(failed_booking_ref.collection("priceOffers").stream())
        assert not list(failed_booking_ref.collection("appointmentProposals").stream())
        assert not booking_rollback_idem_ref.get().exists

        refs[4].update({"providerServiceId": "mismatched-service-id"})
        invalid_mapping_key = "invalid-provider-service-mapping"
        invalid_mapping_idem_ref = db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.create", uid, invalid_mapping_key)
        )
        with pytest.raises(BookingConflict) as mapping_error:
            repository.create_booking(
                firebase_uid=uid,
                principal=principal,
                key=invalid_mapping_key,
                payload=payload,
            )
        assert mapping_error.value.code == "PROVIDER_OR_SERVICE_UNAVAILABLE"
        assert not invalid_mapping_idem_ref.get().exists

        refs[0].update({"status": "pendingVerification"})
        with pytest.raises(BookingForbidden):
            repository.resolve_identity(uid)

        history_record = {
            "bookingId": history_ref.id, "customerAccountId": customer_id,
            "providerAccountId": provider_id, "participantAccountIds": [customer_id, provider_id],
            "providerServiceId": service_id, "status": "Completed", "version": 2,
            "problemDescription": "Synthetic history", "serviceAddress": refs[3].get().to_dict()["defaultAddress"],
            "startingPricePiastres": 45000, "serviceAppointmentAt": appointment,
            "createdAt": now, "updatedAt": now, "latestActivityAt": now,
        }
        schedule_record = {
            **history_record, "bookingId": schedule_ref.id, "status": "Accepted",
        }
        history_ref.set(history_record)
        schedule_ref.set(schedule_record)
        history, history_pagination = repository.list_history(
            principal=principal, limit=10, cursor=None, status="completed"
        )
        schedule, schedule_pagination = repository.list_schedule(
            principal=provider_principal, month=appointment.strftime("%Y-%m"), limit=10, cursor=None
        )
        assert [item["bookingId"] for item in history] == [history_ref.id]
        assert [item["bookingId"] for item in schedule] == [schedule_ref.id]
        assert not history_pagination["hasMore"] and not schedule_pagination["hasMore"]
        with pytest.raises(BookingNotFound):
            repository.get_booking(account_id="unrelated-account", booking_id=first["bookingId"])

        with pytest.raises(BookingConflict) as error:
            repository.create_booking(
                firebase_uid=uid,
                principal=principal,
                key="emulator-key",
                payload={**payload, "initialOffer": {"amountPiastres": 36000}},
            )
        assert error.value.code == "IDEMPOTENCY_KEY_REUSED"

        def fail_after_write(tx):
            tx.create(failure_ref, {"status": "Pending"})
            raise RuntimeError("simulated transaction failure")

        with pytest.raises(RuntimeError):
            idempotency.run_atomically(
                scope="booking.create", principal=uid, key="failure-key",
                payload={"failure": True}, operation=fail_after_write,
            )
        assert not failure_ref.get().exists
    finally:
        if booking_ref is not None:
            for collection in ("priceOffers", "appointmentProposals"):
                for child in booking_ref.collection(collection).stream():
                    child.reference.delete()
            booking_ref.delete()
        if second_booking_ref is not None:
            for collection in ("priceOffers", "appointmentProposals"):
                for child in second_booking_ref.collection(collection).stream():
                    child.reference.delete()
            second_booking_ref.delete()
        if concurrent_booking_ref is not None:
            for collection in ("priceOffers", "appointmentProposals"):
                for child in concurrent_booking_ref.collection(collection).stream():
                    child.reference.delete()
            concurrent_booking_ref.delete()
        history_ref.delete()
        schedule_ref.delete()
        for ref in refs:
            ref.delete()
        idem_ref.delete()
        second_idem_ref.delete()
        concurrent_idem_ref.delete()
        if below_floor_idem_ref is not None:
            below_floor_idem_ref.delete()
        if invalid_mapping_idem_ref is not None:
            invalid_mapping_idem_ref.delete()


def test_booking_counteroffer_supersedes_pending_offer_and_is_idempotent():
    project_id = "alkhedma-test"
    db = firestore.Client(project=project_id, credentials=AnonymousCredentials())
    idempotency = FirestoreIdempotencyStore(db, "booking-negotiation-emulator-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    customer_id = str(uuid.uuid4())
    provider_id = str(uuid.uuid4())
    firebase_uid = f"booking-negotiation-uid-{uuid.uuid4()}"
    booking_ref = db.collection("bookings").document()
    offer_ref = booking_ref.collection("priceOffers").document()
    first_key = str(uuid.uuid4())
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "startingPricePiastres": 40000,
        "status": "Pending",
        "version": 1,
        "createdAt": datetime.now(timezone.utc),
        "updatedAt": datetime.now(timezone.utc),
        "latestActivityAt": datetime.now(timezone.utc),
    })
    offer_ref.set({
        "senderAccountId": customer_id,
        "amountPiastres": 40000,
        "status": "Pending",
        "createdAt": datetime.now(timezone.utc),
    })
    principal = {"accountId": provider_id, "role": "provider"}
    payload = {"expectedVersion": 1, "amountPiastres": 45000, "note": "Includes parts"}
    args = {
        "firebase_uid": firebase_uid,
        "principal": principal,
        "operation": "offer_create",
        "booking_id": booking_ref.id,
        "record_id": None,
        "key": first_key,
        "payload": payload,
    }
    idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.offer_create", firebase_uid, first_key)
    )
    try:
        with pytest.raises(BookingConflict) as wrong_party:
            repository.negotiate(
                firebase_uid=f"customer-uid-{uuid.uuid4()}",
                principal={"accountId": customer_id, "role": "customer"},
                operation="offer_accept", booking_id=booking_ref.id,
                record_id=offer_ref.id, key=str(uuid.uuid4()), payload={"expectedVersion": 1},
            )
        assert wrong_party.value.code == "STATE_CONFLICT"
        with pytest.raises(BookingValidationError) as below_starting_price:
            repository.negotiate(
                **{**args, "key": str(uuid.uuid4()), "payload": {**payload, "amountPiastres": 39999}}
            )
        assert below_starting_price.value.field_errors["amountPiastres"] == ["below_starting_price"]
        assert booking_ref.get().to_dict()["version"] == 1
        with ThreadPoolExecutor(max_workers=2) as executor:
            duplicate_requests = [executor.submit(repository.negotiate, **args) for _ in range(2)]
            created, concurrent_replay = [future.result() for future in duplicate_requests]
        assert created == concurrent_replay
        replay = repository.negotiate(**args)
        assert created == replay
        assert created["senderRole"] == "provider"
        assert created["status"] == "pending"
        assert offer_ref.get().to_dict()["status"] == "Superseded"
        assert booking_ref.get().to_dict()["version"] == 2
        first_page, first_paging = repository.list_offers(
            account_id=provider_id, booking_id=booking_ref.id, limit=1, cursor=None
        )
        second_page, second_paging = repository.list_offers(
            account_id=provider_id, booking_id=booking_ref.id,
            limit=1, cursor=first_paging["nextCursor"],
        )
        assert [offer["status"] for offer in first_page + second_page] == ["superseded", "pending"]
        assert first_paging["hasMore"] and first_paging["nextCursor"]
        assert not second_paging["hasMore"] and second_paging["nextCursor"] is None
        with pytest.raises(BookingValidationError):
            repository.list_appointment_proposals(
                account_id=provider_id, booking_id=booking_ref.id,
                limit=1, cursor=first_paging["nextCursor"],
            )
        with pytest.raises(BookingConflict) as error:
            repository.negotiate(
                **{**args, "key": str(uuid.uuid4()), "payload": {**payload, "expectedVersion": 1}}
            )
        assert error.value.code == "VERSION_CONFLICT"
    finally:
        for child in booking_ref.collection("priceOffers").stream():
            child.reference.delete()
        for child in booking_ref.collection("appointmentProposals").stream():
            child.reference.delete()
        booking_ref.delete()
        idem_ref.delete()


def test_booking_appointment_counterproposal_supersedes_pending_and_keeps_history(monkeypatch):
    monkeypatch.setattr(firestore_booking, "_provider_timezone", lambda: timezone(timedelta(hours=2)))
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"appointment-negotiation-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-appointment-emulator-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    initial_ref = booking_ref.collection("appointmentProposals").document()
    schedule_ref = db.collection("providerWorkingSchedules").document(provider_id)
    now = datetime.now(timezone.utc)
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "startingPricePiastres": 30000,
        "status": "Pending",
        "version": 1,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    initial_ref.set({
        "proposedByAccountId": customer_id,
        "requestedAppointmentAt": now + timedelta(days=2),
        "status": "Pending",
        "createdAt": now,
    })
    local_timezone = timezone(timedelta(hours=2))
    local_day = (now + timedelta(days=3)).astimezone(local_timezone).date()
    appointment = datetime.combine(
        local_day, datetime.min.time().replace(hour=10, minute=30), tzinfo=local_timezone
    ).astimezone(timezone.utc)
    outside_schedule = datetime.combine(
        local_day, datetime.min.time().replace(hour=18), tzinfo=local_timezone
    ).astimezone(timezone.utc)
    schedule_ref.set({
        "workingDays": [local_day.isoweekday()],
        "workingPeriods": [{"startTime": "09:00", "endTime": "17:00"}],
    })
    key = str(uuid.uuid4())
    payload = {"expectedVersion": 1, "appointmentAt": appointment}
    idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_create", uid, key)
    )
    try:
        with pytest.raises(BookingConflict) as outside_working_hours:
            repository.negotiate(
                firebase_uid=uid,
                principal={"accountId": provider_id, "role": "provider"},
                operation="appointment_create",
                booking_id=booking_ref.id,
                record_id=None,
                key=str(uuid.uuid4()),
                payload={"expectedVersion": 1, "appointmentAt": outside_schedule},
            )
        assert outside_working_hours.value.code == "PROVIDER_OUTSIDE_WORKING_SCHEDULE"
        assert booking_ref.get().to_dict()["version"] == 1
        result = repository.negotiate(
            firebase_uid=uid,
            principal={"accountId": provider_id, "role": "provider"},
            operation="appointment_create",
            booking_id=booking_ref.id,
            record_id=None,
            key=key,
            payload=payload,
        )
        first_page, first_paging = repository.list_appointment_proposals(
            account_id=customer_id, booking_id=booking_ref.id, limit=1, cursor=None
        )
        second_page, second_paging = repository.list_appointment_proposals(
            account_id=customer_id, booking_id=booking_ref.id,
            limit=1, cursor=first_paging["nextCursor"],
        )
        assert result["proposedByRole"] == "provider"
        assert initial_ref.get().to_dict()["status"] == "Superseded"
        assert [item["status"] for item in first_page + second_page] == ["superseded", "pending"]
        assert first_paging["hasMore"] and first_paging["nextCursor"]
        assert not second_paging["hasMore"] and second_paging["nextCursor"] is None
        assert booking_ref.get().to_dict()["version"] == 2
    finally:
        for child in booking_ref.collection("appointmentProposals").stream():
            child.reference.delete()
        for child in booking_ref.collection("priceOffers").stream():
            child.reference.delete()
        booking_ref.delete()
        schedule_ref.delete()
        idem_ref.delete()


def test_booking_acceptance_records_status_and_creates_chat_atomically():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-acceptance-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-acceptance-emulator-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    offer_ref = booking_ref.collection("priceOffers").document()
    proposal_ref = booking_ref.collection("appointmentProposals").document()
    now = datetime.now(timezone.utc)
    appointment = now + timedelta(days=3)
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "startingPricePiastres": 30000,
        "status": "Pending",
        "version": 1,
        "requestedAppointmentAt": appointment,
        "serviceAppointmentAt": appointment,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    offer_ref.set({
        "senderAccountId": customer_id, "amountPiastres": 35000,
        "status": "Pending", "createdAt": now,
    })
    proposal_ref.set({
        "proposedByAccountId": provider_id, "appointmentAt": appointment,
        "status": "Pending", "createdAt": now,
    })
    provider_key = str(uuid.uuid4())
    customer_key = str(uuid.uuid4())
    provider_command = {
        "firebase_uid": uid,
        "principal": {"accountId": provider_id, "role": "provider"},
        "operation": "offer_accept", "booking_id": booking_ref.id,
        "record_id": offer_ref.id, "key": provider_key,
        "payload": {"expectedVersion": 1},
    }
    customer_command = {
        "firebase_uid": uid,
        "principal": {"accountId": customer_id, "role": "customer"},
        "operation": "appointment_accept", "booking_id": booking_ref.id,
        "record_id": proposal_ref.id, "key": customer_key,
        "payload": {"expectedVersion": 2},
    }
    provider_idem = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.offer_accept", uid, provider_key)
    )
    customer_idem = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_accept", uid, customer_key)
    )
    chat_ref = db.collection("bookingChats").document(booking_ref.id)
    try:
        pending = repository.negotiate(**provider_command)
        assert pending["status"] == "pending"
        assert booking_ref.get().to_dict()["agreedPricePiastres"] == 35000
        assert not chat_ref.get().exists
        assert list(booking_ref.collection("statusHistory").stream()) == []

        accepted = repository.negotiate(**customer_command)
        replay = repository.negotiate(**customer_command)
        assert accepted == replay
        assert accepted["status"] == "accepted"
        assert accepted["agreedPricePiastres"] == 35000
        assert accepted["confirmedAppointmentAt"] == appointment.isoformat().replace("+00:00", "Z")
        assert chat_ref.get().exists
        history = list(booking_ref.collection("statusHistory").stream())
        assert len(history) == 1
        assert history[0].to_dict() == {
            "fromStatus": "Pending",
            "toStatus": "Accepted",
            "actorAccountId": customer_id,
            "createdAt": history[0].to_dict()["createdAt"],
        }
        stored_booking = booking_ref.get().to_dict()
        assert stored_booking["status"] == "Accepted"
        assert stored_booking["version"] == 3
        assert stored_booking["acceptedPriceOfferId"] == offer_ref.id
    finally:
        for collection in ("priceOffers", "appointmentProposals", "statusHistory"):
            for child in booking_ref.collection(collection).stream():
                child.reference.delete()
        chat_ref.delete()
        booking_ref.delete()
        provider_idem.delete()
        customer_idem.delete()


def test_booking_acceptance_transaction_rolls_back_when_history_write_fails(monkeypatch):
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-acceptance-rollback-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-acceptance-rollback-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    proposal_ref = booking_ref.collection("appointmentProposals").document()
    history_ref = booking_ref.collection("statusHistory").document("occupied-history-record")
    now = datetime.now(timezone.utc)
    appointment = now + timedelta(days=3)
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "startingPricePiastres": 30000,
        "agreedPricePiastres": 35000,
        "acceptedPriceOfferId": "accepted-offer-1",
        "status": "Pending",
        "version": 4,
        "serviceAppointmentAt": appointment,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    proposal_ref.set({
        "proposedByAccountId": provider_id, "appointmentAt": appointment,
        "status": "Pending", "createdAt": now,
    })
    history_ref.set({"occupied": True})
    monkeypatch.setattr(repository, "_status_history_ref", lambda _booking_ref: history_ref)
    key = str(uuid.uuid4())
    idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_accept", uid, key)
    )
    try:
        with pytest.raises(AlreadyExists):
            repository.negotiate(
                firebase_uid=uid,
                principal={"accountId": customer_id, "role": "customer"},
                operation="appointment_accept", booking_id=booking_ref.id,
                record_id=proposal_ref.id, key=key, payload={"expectedVersion": 4},
            )
        assert booking_ref.get().to_dict()["status"] == "Pending"
        assert booking_ref.get().to_dict()["version"] == 4
        assert proposal_ref.get().to_dict()["status"] == "Pending"
        assert not db.collection("bookingChats").document(booking_ref.id).get().exists
        assert history_ref.get().to_dict() == {"occupied": True}
        assert not idem_ref.get().exists
    finally:
        proposal_ref.delete()
        history_ref.delete()
        booking_ref.delete()
        db.collection("bookingChats").document(booking_ref.id).delete()
        idem_ref.delete()


def test_rejecting_offer_and_declining_appointment_keep_booking_pending():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-decision-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-decision-emulator-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    offer_ref = booking_ref.collection("priceOffers").document()
    proposal_ref = booking_ref.collection("appointmentProposals").document()
    now = datetime.now(timezone.utc)
    requested_at = now + timedelta(days=4)
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "startingPricePiastres": 30000,
        "status": "Pending",
        "version": 1,
        "requestedAppointmentAt": requested_at,
        "serviceAppointmentAt": requested_at,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    offer_ref.set({
        "senderAccountId": customer_id, "amountPiastres": 35000,
        "status": "Pending", "createdAt": now,
    })
    proposal_ref.set({
        "proposedByAccountId": customer_id, "requestedAppointmentAt": requested_at,
        "status": "Pending", "createdAt": now,
    })
    reject_key, decline_key = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency_refs = [
        db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.offer_reject", uid, reject_key)
        ),
        db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.appointment_decline", uid, decline_key)
        ),
    ]
    try:
        repository.negotiate(
            firebase_uid=uid,
            principal={"accountId": provider_id, "role": "provider"},
            operation="offer_reject", booking_id=booking_ref.id,
            record_id=offer_ref.id, key=reject_key, payload={"expectedVersion": 1},
        )
        repository.negotiate(
            firebase_uid=uid,
            principal={"accountId": provider_id, "role": "provider"},
            operation="appointment_decline", booking_id=booking_ref.id,
            record_id=proposal_ref.id, key=decline_key, payload={"expectedVersion": 2},
        )
        stored = booking_ref.get().to_dict()
        assert offer_ref.get().to_dict()["status"] == "Rejected"
        assert proposal_ref.get().to_dict()["status"] == "Declined"
        assert stored["status"] == "Pending"
        assert stored["version"] == 3
        assert stored["serviceAppointmentAt"] == requested_at
        assert "confirmedAppointmentAt" not in stored
        assert not db.collection("bookingChats").document(booking_ref.id).get().exists
    finally:
        offer_ref.delete()
        proposal_ref.delete()
        booking_ref.delete()
        for ref in idempotency_refs:
            ref.delete()


def test_text_clarification_lifecycle_is_atomic_repeatable_and_participant_scoped():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-clarification-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-clarification-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    now = datetime.now(timezone.utc)
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "providerServiceId": provider_id,
        "problemDescription": "Synthetic clarification booking",
        "serviceAddress": {"governorateId": "gov-cairo", "street": "Test Street"},
        "startingPricePiastres": 30000,
        "status": "Pending",
        "version": 1,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    provider = {"accountId": provider_id, "role": "provider"}
    customer = {"accountId": customer_id, "role": "customer"}
    create_key = str(uuid.uuid4())
    create_args = {
        "firebase_uid": uid,
        "principal": provider,
        "operation": "clarification_create",
        "booking_id": booking_ref.id,
        "clarification_id": None,
        "key": create_key,
        "payload": {"expectedVersion": 1, "text": "Could you describe the leak?", "mediaAssetIds": []},
    }
    create_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.clarification_create", uid, create_key)
    )
    response_key = str(uuid.uuid4())
    response_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.clarification_respond", uid, response_key)
    )
    second_create_idem_ref = None
    try:
        created = repository.mutate_booking(**create_args)
        replayed = repository.mutate_booking(**create_args)
        assert created == replayed
        assert created.notification_context == {
            "eventType": "clarificationRequested",
            "recipientAccountId": customer_id,
        }
        assert replayed.notification_context is None
        clarification_id = created["clarificationId"]
        clarification_ref = booking_ref.collection("clarificationRequests").document(clarification_id)
        assert created["status"] == "open"
        assert created["text"] == "Could you describe the leak?"
        assert created["mediaAssetIds"] == []
        assert booking_ref.get().to_dict()["status"] == "Clarification"
        assert booking_ref.get().to_dict()["version"] == 2
        assert booking_ref.get().to_dict()["firstProviderResponseAt"]

        with pytest.raises(BookingConflict) as one_open_request:
            repository.mutate_booking(**{
                **create_args,
                "key": str(uuid.uuid4()),
                "payload": {"expectedVersion": 2, "text": "A second question", "mediaAssetIds": []},
            })
        assert one_open_request.value.code == "STATE_CONFLICT"

        with pytest.raises(BookingForbidden):
            repository.mutate_booking(**{
                **create_args,
                "principal": customer,
                "key": str(uuid.uuid4()),
                "payload": {"expectedVersion": 2, "text": "Unauthorized request", "mediaAssetIds": []},
            })

        response_args = {
            "firebase_uid": uid,
            "principal": customer,
            "operation": "clarification_respond",
            "booking_id": booking_ref.id,
            "clarification_id": clarification_id,
            "key": response_key,
            "payload": {"expectedVersion": 2, "text": "It is beneath the sink.", "mediaAssetIds": []},
        }
        answered = repository.mutate_booking(**response_args)
        assert answered["status"] == "answered"
        assert answered["responseText"] == "It is beneath the sink."
        assert answered["responseMediaAssetIds"] == []
        assert answered["respondedAt"]
        assert booking_ref.get().to_dict()["status"] == "Pending"
        assert booking_ref.get().to_dict()["version"] == 3
        assert clarification_ref.get().to_dict()["status"] == "Answered"

        second_create_key = str(uuid.uuid4())
        second_create_idem_ref = db.collection("idempotencyRecords").document(
            idempotency._record_id("booking.clarification_create", uid, second_create_key)
        )
        next_request = repository.mutate_booking(**{
            **create_args,
            "key": second_create_key,
            "payload": {"expectedVersion": 3, "text": "Could you share the tap type?", "mediaAssetIds": []},
        })
        assert next_request["clarificationId"] != clarification_id
        assert next_request["status"] == "open"
        assert booking_ref.get().to_dict()["version"] == 4

        first_page, pagination = repository.list_clarifications(
            account_id=customer_id, booking_id=booking_ref.id, limit=1, cursor=None
        )
        second_page, second_pagination = repository.list_clarifications(
            account_id=customer_id, booking_id=booking_ref.id, limit=1, cursor=pagination["nextCursor"]
        )
        assert pagination["hasMore"] and pagination["nextCursor"]
        assert not second_pagination["hasMore"]
        assert {item["status"] for item in first_page + second_page} == {"answered", "open"}

        with pytest.raises(BookingNotFound):
            repository.list_clarifications(
                account_id="unrelated-account", booking_id=booking_ref.id, limit=10, cursor=None
            )
        with pytest.raises(BookingConflict) as second_response:
            repository.mutate_booking(**{
                **response_args,
                "key": str(uuid.uuid4()),
                "payload": {"expectedVersion": 4, "text": "A second answer", "mediaAssetIds": []},
            })
        assert second_response.value.code == "STATE_CONFLICT"

        history = list(booking_ref.collection("statusHistory").stream())
        assert sorted(
            (item.to_dict()["fromStatus"], item.to_dict()["toStatus"])
            for item in history
        ) == sorted([
            ("Pending", "Clarification"),
            ("Clarification", "Pending"),
            ("Pending", "Clarification"),
        ])
    finally:
        for child_collection in ("clarificationRequests", "statusHistory", "priceOffers", "appointmentProposals"):
            for child in booking_ref.collection(child_collection).stream():
                child.reference.delete()
        booking_ref.delete()
        create_idem_ref.delete()
        response_idem_ref.delete()
        if second_create_idem_ref is not None:
            second_create_idem_ref.delete()


def test_rejection_cancellation_and_provider_execution_transition_rules():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-lifecycle-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-lifecycle-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    now = datetime.now(timezone.utc)
    idempotency_refs = []

    def booking(status):
        ref = db.collection("bookings").document()
        ref.set({
            "bookingId": ref.id,
            "customerAccountId": customer_id,
            "providerAccountId": provider_id,
            "participantAccountIds": [customer_id, provider_id],
            "providerServiceId": provider_id,
            "problemDescription": "Synthetic lifecycle booking",
            "serviceAddress": {"governorateId": "gov-cairo", "street": "Test Street"},
            "startingPricePiastres": 30000,
            "status": status,
            "version": 1,
            "createdAt": now,
            "updatedAt": now,
            "latestActivityAt": now,
        })
        refs.append(ref)
        return ref

    def command(ref, operation, role, payload):
        key = str(uuid.uuid4())
        idempotency_refs.append(db.collection("idempotencyRecords").document(
            idempotency._record_id(f"booking.{operation}", uid, key)
        ))
        return repository.mutate_booking(
            firebase_uid=uid,
            principal={"accountId": provider_id if role == "provider" else customer_id, "role": role},
            operation=operation,
            booking_id=ref.id,
            clarification_id=None,
            key=key,
            payload=payload,
        )

    refs = []
    try:
        pending_cancel = booking("Pending")
        rejected = booking("Pending")
        clarification_rejected = booking("Clarification")
        clarification_cancel = booking("Clarification")
        accepted = booking("Accepted")
        customer_accepted_cancel = booking("Accepted")
        direct = booking("Accepted")
        clarification_rejected.collection("clarificationRequests").document().set({
            "status": "Open", "mediaAssetIds": [], "createdAt": now,
        })
        clarification_cancel.collection("clarificationRequests").document().set({
            "status": "Open", "mediaAssetIds": [], "createdAt": now,
        })

        with pytest.raises(BookingConflict):
            command(pending_cancel, "cancel", "provider", {
                "expectedVersion": 1, "reasonCode": "other",
            })
        cancelled = command(pending_cancel, "cancel", "customer", {
            "expectedVersion": 1,
            "reasonCode": "noLongerNeedService",
            "details": "Plans changed",
        })
        stored_cancel = pending_cancel.get().to_dict()
        assert cancelled["status"] == "cancelled"
        assert stored_cancel["cancellationDetails"]["actorAccountId"] == customer_id
        assert stored_cancel["cancellationDetails"]["reasonCode"] == "noLongerNeedService"
        assert stored_cancel["cancellationDetails"]["details"] == "Plans changed"

        rejected_result = command(rejected, "reject", "provider", {
            "expectedVersion": 1, "reasonCode": "other", "details": "Outside service scope",
        })
        assert rejected_result["status"] == "rejected"
        rejected_history = list(rejected.collection("statusHistory").stream())[0].to_dict()
        assert rejected_history["reasonCode"] == "other"
        assert rejected_history["details"] == "Outside service scope"
        clarification_rejected_result = command(clarification_rejected, "reject", "provider", {
            "expectedVersion": 1, "reasonCode": "scheduleUnavailable",
        })
        assert clarification_rejected_result["status"] == "rejected"
        assert clarification_rejected.get().to_dict()["firstProviderResponseAt"]

        clarification_cancelled = command(clarification_cancel, "cancel", "customer", {
            "expectedVersion": 1, "reasonCode": "emergencyOrPersonalCircumstances",
        })
        assert clarification_cancelled["status"] == "cancelled"

        customer_reject = booking("Pending")
        with pytest.raises(BookingForbidden):
            command(customer_reject, "reject", "customer", {
                "expectedVersion": 1, "reasonCode": "outsideCoverage",
            })

        on_the_way = command(accepted, "status_transition", "provider", {
            "expectedVersion": 1, "status": "onTheWay",
        })
        assert on_the_way["status"] == "onTheWay"
        with pytest.raises(BookingConflict):
            command(accepted, "cancel", "customer", {
                "expectedVersion": 2, "reasonCode": "other",
            })
        in_progress = command(accepted, "status_transition", "provider", {
            "expectedVersion": 2, "status": "inProgress",
        })
        assert in_progress["status"] == "inProgress"
        with pytest.raises(BookingConflict):
            command(accepted, "cancel", "provider", {
                "expectedVersion": 3, "reasonCode": "other",
            })
        completed = command(accepted, "status_transition", "provider", {
            "expectedVersion": 3, "status": "completed",
        })
        assert completed["status"] == "completed"
        with pytest.raises(BookingForbidden):
            command(accepted, "status_transition", "customer", {
                "expectedVersion": 4, "status": "completed",
            })
        with pytest.raises(BookingConflict):
            command(accepted, "cancel", "customer", {
                "expectedVersion": 4, "reasonCode": "other",
            })
        with pytest.raises(BookingConflict) as stale_execution:
            command(accepted, "status_transition", "provider", {
                "expectedVersion": 3, "status": "completed",
            })
        assert stale_execution.value.code == "VERSION_CONFLICT"

        with pytest.raises(BookingForbidden):
            command(direct, "status_transition", "customer", {
                "expectedVersion": 1, "status": "inProgress",
            })
        direct_progress = command(direct, "status_transition", "provider", {
            "expectedVersion": 1, "status": "inProgress",
        })
        assert direct_progress["status"] == "inProgress"
        assert direct.get().to_dict()["version"] == 2

        accepted_cancel = booking("Accepted")
        provider_cancelled = command(accepted_cancel, "cancel", "provider", {
            "expectedVersion": 1, "reasonCode": "providerUnableToAttendOrSchedulingConflict",
        })
        assert provider_cancelled["status"] == "cancelled"
        assert accepted_cancel.get().to_dict()["cancellationDetails"]["actorAccountId"] == provider_id
        customer_cancelled = command(customer_accepted_cancel, "cancel", "customer", {
            "expectedVersion": 1, "reasonCode": "appointmentUnsuitable",
        })
        assert customer_cancelled["status"] == "cancelled"
    finally:
        for ref in refs:
            for child_collection in ("statusHistory", "clarificationRequests", "priceOffers", "appointmentProposals"):
                for child in ref.collection(child_collection).stream():
                    child.reference.delete()
            ref.delete()
        for ref in idempotency_refs:
            ref.delete()


def test_accepted_booking_rescheduling_keeps_confirmed_time_until_acceptance(monkeypatch):
    monkeypatch.setattr(firestore_booking, "_provider_timezone", lambda: timezone(timedelta(hours=2)))
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    uid = f"booking-reschedule-uid-{uuid.uuid4()}"
    customer_id, provider_id = str(uuid.uuid4()), str(uuid.uuid4())
    idempotency = FirestoreIdempotencyStore(db, "booking-reschedule-pepper")
    repository = FirestoreBookingRepository(db, idempotency)
    booking_ref = db.collection("bookings").document()
    schedule_ref = db.collection("providerWorkingSchedules").document(provider_id)
    now = datetime.now(timezone.utc)
    confirmed = now + timedelta(days=2)
    local_day = (now + timedelta(days=4)).astimezone(timezone(timedelta(hours=2))).date()
    proposed = datetime.combine(
        local_day, datetime.min.time().replace(hour=10), tzinfo=timezone(timedelta(hours=2))
    ).astimezone(timezone.utc)
    schedule_ref.set({
        "workingDays": [local_day.isoweekday()],
        "workingPeriods": [{"startTime": "09:00", "endTime": "17:00"}],
    })
    booking_ref.set({
        "bookingId": booking_ref.id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "providerServiceId": provider_id,
        "problemDescription": "Synthetic rescheduling booking",
        "serviceAddress": {"governorateId": "gov-cairo", "street": "Test Street"},
        "startingPricePiastres": 30000,
        "agreedPricePiastres": 35000,
        "status": "Accepted",
        "version": 1,
        "confirmedAppointmentAt": confirmed,
        "serviceAppointmentAt": confirmed,
        "createdAt": now,
        "updatedAt": now,
        "latestActivityAt": now,
    })
    proposal_key = str(uuid.uuid4())
    proposal_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_create", uid, proposal_key)
    )
    accept_key = str(uuid.uuid4())
    accept_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_accept", uid, accept_key)
    )
    transition_key = str(uuid.uuid4())
    transition_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.status_transition", uid, transition_key)
    )
    blocked_proposal_key = str(uuid.uuid4())
    blocked_proposal_idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("booking.appointment_create", uid, blocked_proposal_key)
    )
    try:
        proposal = repository.negotiate(
            firebase_uid=uid,
            principal={"accountId": provider_id, "role": "provider"},
            operation="appointment_create",
            booking_id=booking_ref.id,
            record_id=None,
            key=proposal_key,
            payload={"expectedVersion": 1, "appointmentAt": proposed},
        )
        proposal_ref = booking_ref.collection("appointmentProposals").document(proposal["proposalId"])
        stored_pending = booking_ref.get().to_dict()
        assert stored_pending["status"] == "Accepted"
        assert stored_pending["version"] == 2
        assert stored_pending["confirmedAppointmentAt"] == confirmed
        assert proposal["status"] == "pending"

        accepted = repository.negotiate(
            firebase_uid=uid,
            principal={"accountId": customer_id, "role": "customer"},
            operation="appointment_accept",
            booking_id=booking_ref.id,
            record_id=proposal["proposalId"],
            key=accept_key,
            payload={"expectedVersion": 2},
        )
        stored_accepted = booking_ref.get().to_dict()
        assert accepted["status"] == "accepted"
        assert stored_accepted["status"] == "Accepted"
        assert stored_accepted["version"] == 3
        assert stored_accepted["confirmedAppointmentAt"] == proposed
        assert proposal_ref.get().to_dict()["status"] == "Accepted"
        assert list(booking_ref.collection("statusHistory").stream()) == []

        on_the_way = repository.mutate_booking(
            firebase_uid=uid,
            principal={"accountId": provider_id, "role": "provider"},
            operation="status_transition",
            booking_id=booking_ref.id,
            clarification_id=None,
            key=transition_key,
            payload={"expectedVersion": 3, "status": "onTheWay"},
        )
        assert on_the_way["status"] == "onTheWay"
        with pytest.raises(BookingConflict) as travel_started:
            repository.negotiate(
                firebase_uid=uid,
                principal={"accountId": customer_id, "role": "customer"},
                operation="appointment_create",
                booking_id=booking_ref.id,
                record_id=None,
                key=blocked_proposal_key,
                payload={"expectedVersion": 4, "appointmentAt": proposed + timedelta(days=1)},
            )
        assert travel_started.value.code == "STATE_CONFLICT"
        assert booking_ref.get().to_dict()["confirmedAppointmentAt"] == proposed
        assert not blocked_proposal_idem_ref.get().exists
    finally:
        for child_collection in ("appointmentProposals", "statusHistory", "clarificationRequests", "priceOffers"):
            for child in booking_ref.collection(child_collection).stream():
                child.reference.delete()
        booking_ref.delete()
        schedule_ref.delete()
        for ref in (proposal_idem_ref, accept_idem_ref, transition_idem_ref, blocked_proposal_idem_ref):
            ref.delete()
