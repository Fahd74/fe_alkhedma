"""Firestore Emulator tests for Media ownership, idempotency, and cleanup safety."""

from datetime import datetime, timedelta, timezone
import os
import uuid

import pytest
from firebase_admin import firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.application.media import MediaConflict, MediaForbidden
from alkhedma_backend.modules.authentication.firestore_idempotency import FirestoreIdempotencyStore
from alkhedma_backend.modules.identity_access.service import Caller
from alkhedma_backend.modules.media.firestore_media import FirestoreMediaRepository


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="requires the Firestore Emulator",
)


def _fixture():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    suffix = uuid.uuid4().hex
    customer_id = f"media-customer-{suffix}"
    provider_id = f"media-provider-{suffix}"
    customer_uid = f"media-uid-customer-{suffix}"
    provider_uid = f"media-uid-provider-{suffix}"
    booking_id = f"media-booking-{suffix}"
    now = datetime.now(timezone.utc)
    for account_id, uid, role in (
        (customer_id, customer_uid, "customer"),
        (provider_id, provider_uid, "provider"),
    ):
        db.collection("firebaseUidMappings").document(uid).set({"accountId": account_id})
        db.collection("userAccounts").document(account_id).set({
            "accountId": account_id,
            "firebaseUid": uid,
            "role": role,
            "status": "active",
            "fullName": "Test User",
        })
    db.collection("bookings").document(booking_id).set({
        "bookingId": booking_id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "mediaAssetIds": [],
    })
    idempotency = FirestoreIdempotencyStore(db, f"media-idempotency-{suffix}")
    repository = FirestoreMediaRepository(db, idempotency)
    customer = Caller(customer_id, "customer", "active", customer_uid)
    provider = Caller(provider_id, "provider", "active", provider_uid)
    return db, repository, booking_id, customer_id, provider_id, customer, provider, now


def _asset(repository, caller, key, now, *, purpose="bookingRequest", status="pending", booking_id=None):
    media_id = repository.new_media_asset_id(caller.firebase_uid, key)
    asset = {
        "mediaAssetId": media_id,
        "ownerAccountId": caller.account_id,
        "purpose": purpose,
        "contentType": "image/png",
        "sizeBytes": 128,
        "storageBucket": "private-media",
        "storagePath": f"service-media/{media_id}.png",
        "status": status,
        "uploadExpiresAt": now + timedelta(minutes=30),
        "createdAt": now,
        "updatedAt": now,
    }
    if booking_id:
        asset["bookingId"] = booking_id
    return asset


def _create(repository, caller, key, payload, asset, now):
    response = {
        "mediaAssetId": asset["mediaAssetId"],
        "uploadUrl": "https://storage.example.test/signed-upload?token=private-test-token",
        "expiresAt": "2026-12-16T11:00:00Z",
        "requiredHeaders": {"content-type": "image/png"},
    }
    return repository.create_upload_session(
        caller=caller, key=key, payload=payload, asset=asset,
        response=response, now=now,
    )


def test_upload_session_and_idempotency_are_atomic_and_identity_scoped():
    db, repo, booking_id, customer_id, provider_id, customer, provider, now = _fixture()
    key = str(uuid.uuid4())
    payload = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": 128}
    asset = _asset(repo, customer, key, now)
    try:
        first = _create(repo, customer, key, payload, asset, now)
        replay = _create(repo, customer, key, payload, asset, now)
        assert replay == first
        assert db.collection("mediaAssets").document(asset["mediaAssetId"]).get().exists

        with pytest.raises(MediaConflict, match="IDEMPOTENCY_KEY_REUSED"):
            _create(repo, customer, key, {**payload, "sizeBytes": 129}, asset, now)

        other = Caller(f"{customer_id}-other", "customer", "active", f"{customer.firebase_uid}-other")
        assert repo.new_media_asset_id(customer.firebase_uid, key) != repo.new_media_asset_id(other.firebase_uid, key)
    finally:
        db.collection("mediaAssets").document(asset["mediaAssetId"]).delete()
        db.collection("idempotencyRecords").document(
            repo._idempotency._record_id("media.uploadSession", customer.firebase_uid, key)
        ).delete()
        db.collection("bookings").document(booking_id).delete()
        _delete_account_records(db, customer)
        _delete_account_records(db, provider)


def test_clarification_upload_checks_authenticated_booking_role_and_owner():
    db, repo, booking_id, _, _, customer, provider, now = _fixture()
    key = str(uuid.uuid4())
    payload = {
        "purpose": "bookingClarificationRequest",
        "contentType": "image/png",
        "sizeBytes": 128,
        "bookingId": booking_id,
    }
    asset = _asset(repo, provider, key, now, purpose=payload["purpose"], booking_id=booking_id)
    try:
        _create(repo, provider, key, payload, asset, now)
        assert db.collection("mediaAssets").document(asset["mediaAssetId"]).get().exists

        customer = Caller("not-provider", "provider", "active", "not-provider-uid")
        bad_key = str(uuid.uuid4())
        bad_asset = _asset(repo, customer, bad_key, now, purpose=payload["purpose"], booking_id=booking_id)
        with pytest.raises(MediaForbidden):
            _create(repo, customer, bad_key, payload, bad_asset, now)
    finally:
        db.collection("mediaAssets").document(asset["mediaAssetId"]).delete()
        db.collection("idempotencyRecords").document(
            repo._idempotency._record_id("media.uploadSession", provider.firebase_uid, key)
        ).delete()
        db.collection("bookings").document(booking_id).delete()
        _delete_account_records(db, customer)
        _delete_account_records(db, provider)


def test_media_validation_requires_matching_owner_purpose_and_ready_state():
    db, repo, booking_id, customer_id, _, customer, provider, now = _fixture()
    key = str(uuid.uuid4())
    asset = _asset(repo, customer, key, now, status="ready")
    ref = db.collection("mediaAssets").document(asset["mediaAssetId"])
    ref.set(asset)

    @firestore.transactional
    def transaction_check(tx, media_id, owner, purpose):
        return repo.is_usable_in_transaction(tx, media_id, owner, purpose=purpose)

    try:
        tx = db.transaction()
        assert transaction_check(tx, asset["mediaAssetId"], customer_id, "bookingRequest") is True
        tx = db.transaction()
        assert transaction_check(tx, asset["mediaAssetId"], "other-customer", "bookingRequest") is False
        tx = db.transaction()
        assert transaction_check(tx, asset["mediaAssetId"], customer_id, "bookingClarificationResponse") is False
        ref.update({"status": "pending"})
        tx = db.transaction()
        assert transaction_check(tx, asset["mediaAssetId"], customer_id, "bookingRequest") is False
    finally:
        ref.delete()
        db.collection("bookings").document(booking_id).delete()
        _delete_account_records(db, customer)
        _delete_account_records(db, provider)


def test_delete_checks_all_reference_paths_and_removes_only_unreferenced_assets():
    db, repo, booking_id, customer_id, _, customer, provider, now = _fixture()
    key = str(uuid.uuid4())
    asset = _asset(repo, customer, key, now, status="ready")
    ref = db.collection("mediaAssets").document(asset["mediaAssetId"])
    ref.set(asset)
    booking_ref = db.collection("bookings").document(booking_id)
    booking_ref.update({"mediaAssetIds": [asset["mediaAssetId"]]})

    try:
        with pytest.raises(MediaConflict, match="MEDIA_ASSET_IN_USE"):
            repo.begin_delete(customer, asset["mediaAssetId"], now=now)
        assert ref.get().to_dict()["status"] == "ready"

        booking_ref.update({"mediaAssetIds": []})
        user_ref = db.collection("userAccounts").document(customer_id)
        user_ref.update({"profilePictureMediaAssetId": asset["mediaAssetId"]})
        with pytest.raises(MediaConflict, match="MEDIA_ASSET_IN_USE"):
            repo.begin_delete(customer, asset["mediaAssetId"], now=now)
        user_ref.update({"profilePictureMediaAssetId": firestore.DELETE_FIELD})

        deleting = repo.begin_delete(customer, asset["mediaAssetId"], now=now)
        assert deleting["storagePath"] == asset["storagePath"]
        assert ref.get().to_dict()["status"] == "deleting"
        repo.finish_delete(asset["mediaAssetId"])
        assert not ref.get().exists
    finally:
        ref.delete()
        booking_ref.delete()
        _delete_account_records(db, customer)
        _delete_account_records(db, provider)


def test_pending_asset_cannot_be_deleted_until_its_upload_capability_expires():
    db, repo, booking_id, _, _, customer, provider, now = _fixture()
    key = str(uuid.uuid4())
    asset = _asset(repo, customer, key, now)
    ref = db.collection("mediaAssets").document(asset["mediaAssetId"])
    ref.set(asset)
    try:
        with pytest.raises(MediaConflict, match="MEDIA_UPLOAD_SESSION_ACTIVE"):
            repo.begin_delete(customer, asset["mediaAssetId"], now=now)
        expired = now + timedelta(hours=1)
        ref.update({"uploadExpiresAt": now - timedelta(seconds=1)})
        deleting = repo.begin_delete(customer, asset["mediaAssetId"], now=expired)
        assert deleting["status"] == "pending"
        assert ref.get().to_dict()["status"] == "deleting"
        repo.finish_delete(asset["mediaAssetId"])
        assert not ref.get().exists
    finally:
        ref.delete()
        db.collection("bookings").document(booking_id).delete()
        _delete_account_records(db, customer)
        _delete_account_records(db, provider)


def _delete_account_records(db, caller):
    db.collection("firebaseUidMappings").document(caller.firebase_uid).delete()
    db.collection("userAccounts").document(caller.account_id).delete()
