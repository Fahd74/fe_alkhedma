"""Chat command transaction, eligibility, and read-path checks against Firestore."""

from datetime import datetime, timedelta, timezone
import os
import uuid

import pytest
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from alkhedma_backend.application.chat import (
    ChatConflict,
    ChatForbidden,
    ChatNotFound,
    ChatValidationError,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
)
from alkhedma_backend.modules.chat.firestore_chat import FirestoreChatRepository


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="requires the Firestore Emulator",
)

MESSAGE_FIELDS = {"messageId", "senderRole", "text", "createdAt"}


class ChatFixture:
    """Booking, chat root, and idempotency records for one Chat test."""

    def __init__(self, status="Accepted", *, chat_root=True):
        self.db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
        self.idempotency = FirestoreIdempotencyStore(self.db, "chat-emulator-test-pepper")
        self.repository = FirestoreChatRepository(self.db, self.idempotency)
        self.uid = f"chat-test-uid-{uuid.uuid4()}"
        self.customer_id, self.provider_id = str(uuid.uuid4()), str(uuid.uuid4())
        self.stranger_id = str(uuid.uuid4())
        now = datetime.now(timezone.utc)
        self.booking_ref = self.db.collection("bookings").document()
        self.booking_ref.set({
            "bookingId": self.booking_ref.id,
            "customerAccountId": self.customer_id,
            "providerAccountId": self.provider_id,
            "participantAccountIds": [self.customer_id, self.provider_id],
            "status": status,
            "version": 1,
            "startingPricePiastres": 30000,
            "createdAt": now,
            "updatedAt": now,
            "latestActivityAt": now,
        })
        self.chat_ref = self.db.collection("bookingChats").document(self.booking_ref.id)
        if chat_root:
            self.chat_ref.set({})
        self.now = now
        self._keys = []

    @property
    def booking_id(self):
        return self.booking_ref.id

    def key(self):
        value = str(uuid.uuid4())
        self._keys.append(value)
        return value

    def send(self, *, key=None, text="See you then.", account_id=None, role="customer"):
        return self.repository.send_message(
            firebase_uid=self.uid,
            account_id=account_id or (self.customer_id if role == "customer" else self.provider_id),
            role=role,
            booking_id=self.booking_id,
            key=key or self.key(),
            payload={"text": text},
        )

    def seed_message(self, message_id, *, text="hello", sender_role="customer", created_at=None):
        document = self.chat_ref.collection("messages").document(message_id)
        document.set({
            "messageId": message_id,
            "senderRole": sender_role,
            "text": text,
            "createdAt": created_at or self.now,
        })
        return document

    def messages(self):
        return list(self.chat_ref.collection("messages").stream())

    def latest_activity(self):
        return self.booking_ref.get().to_dict()["latestActivityAt"]

    def cleanup(self):
        for snapshot in self.chat_ref.collection("messages").stream():
            snapshot.reference.delete()
        self.chat_ref.delete()
        self.booking_ref.delete()
        for key in self._keys:
            self.db.collection("idempotencyRecords").document(
                self.idempotency._record_id("chat.message.create", self.uid, key)
            ).delete()


@pytest.fixture
def chat():
    fixture = ChatFixture()
    try:
        yield fixture
    finally:
        fixture.cleanup()


def _fixture(status, *, chat_root=True):
    fixture = ChatFixture(status, chat_root=chat_root)
    return fixture


def test_participant_message_is_persisted_with_booking_activity_in_one_transaction(chat):
    response = chat.send()

    stored = chat.chat_ref.collection("messages").document(response["messageId"]).get()
    assert stored.exists
    assert set(stored.to_dict()) == MESSAGE_FIELDS
    assert stored.to_dict()["messageId"] == response["messageId"]
    assert stored.to_dict()["senderRole"] == "customer"
    assert set(response) == MESSAGE_FIELDS
    assert response["text"] == "See you then."

    booking = chat.booking_ref.get().to_dict()
    assert booking["latestActivityAt"] == stored.to_dict()["createdAt"]
    # Chat is an independent aggregate: it must not bump the Booking version.
    assert booking["version"] == 1


def test_provider_can_send_and_the_text_is_stored_without_trimming(chat):
    text = " " + "x" * 998 + " "
    response = chat.send(text=text, role="provider")

    stored = chat.chat_ref.collection("messages").document(response["messageId"]).get().to_dict()
    assert len(text) == 1000
    assert stored["senderRole"] == "provider"
    assert stored["text"] == text


def test_non_participant_cannot_send_or_read(chat):
    chat.seed_message("message-1")

    with pytest.raises(ChatNotFound):
        chat.send(account_id=chat.stranger_id)
    with pytest.raises(ChatNotFound):
        chat.repository.list_messages(
            account_id=chat.stranger_id, booking_id=chat.booking_id, limit=20, cursor=None
        )
    assert len(chat.messages()) == 1


def test_role_mismatch_with_the_booking_participant_field_is_forbidden(chat):
    with pytest.raises(ChatForbidden):
        # The Provider account is a participant but the caller claims the Customer role.
        chat.send(account_id=chat.provider_id, role="customer")


@pytest.mark.parametrize("status", ["Pending", "Clarification"])
def test_preacceptance_booking_rejects_chat_writes_and_reads(status):
    fixture = _fixture(status)
    try:
        with pytest.raises(ChatConflict) as blocked:
            fixture.send()
        assert blocked.value.code == "STATE_CONFLICT"
        with pytest.raises(ChatConflict):
            fixture.repository.list_messages(
                account_id=fixture.customer_id, booking_id=fixture.booking_id, limit=20, cursor=None
            )
        assert fixture.messages() == []
    finally:
        fixture.cleanup()


@pytest.mark.parametrize("status", ["Completed", "Cancelled"])
def test_terminal_booking_is_read_only_but_history_stays_readable(status):
    fixture = _fixture(status)
    try:
        fixture.seed_message("message-terminal")

        with pytest.raises(ChatConflict) as blocked:
            fixture.send()
        assert blocked.value.code == "STATE_CONFLICT"

        data, pagination = fixture.repository.list_messages(
            account_id=fixture.provider_id, booking_id=fixture.booking_id, limit=20, cursor=None
        )
        assert [message["messageId"] for message in data] == ["message-terminal"]
        assert pagination == {"nextCursor": None, "hasMore": False}
        assert len(fixture.messages()) == 1
    finally:
        fixture.cleanup()


def test_rejected_booking_has_no_chat_at_all():
    # Rejection is pre-acceptance and the chat root is created on acceptance,
    # so a Rejected booking has no legitimate messages: reads and writes both
    # conflict, even if a stray chat root/message exists.
    fixture = _fixture("Rejected")
    try:
        fixture.seed_message("message-stray")

        with pytest.raises(ChatConflict) as blocked_send:
            fixture.send()
        assert blocked_send.value.code == "STATE_CONFLICT"

        with pytest.raises(ChatConflict) as blocked_read:
            fixture.repository.list_messages(
                account_id=fixture.customer_id, booking_id=fixture.booking_id, limit=20, cursor=None
            )
        assert blocked_read.value.code == "STATE_CONFLICT"
    finally:
        fixture.cleanup()


def test_idempotent_retry_replays_the_same_message_without_duplicating_it(chat):
    key = chat.key()
    first = chat.send(key=key)
    activity_after_first = chat.latest_activity()

    replay = chat.send(key=key)

    assert replay == first
    assert len(chat.messages()) == 1
    assert chat.latest_activity() == activity_after_first


def test_reusing_a_key_for_a_different_payload_conflicts(chat):
    key = chat.key()
    chat.send(key=key, text="first")

    with pytest.raises(ChatConflict) as reused:
        chat.send(key=key, text="second")
    assert reused.value.code == "IDEMPOTENCY_KEY_REUSED"
    assert len(chat.messages()) == 1


def test_messages_are_newest_first_and_cursor_paginated(chat):
    for index in range(3):
        chat.seed_message(
            f"message-{index}",
            text=f"text-{index}",
            created_at=chat.now + timedelta(minutes=index),
        )

    first_page, first_pagination = chat.repository.list_messages(
        account_id=chat.customer_id, booking_id=chat.booking_id, limit=2, cursor=None
    )
    assert [message["messageId"] for message in first_page] == ["message-2", "message-1"]
    assert first_pagination["hasMore"] is True

    second_page, second_pagination = chat.repository.list_messages(
        account_id=chat.customer_id,
        booking_id=chat.booking_id,
        limit=2,
        cursor=first_pagination["nextCursor"],
    )
    assert [message["messageId"] for message in second_page] == ["message-0"]
    assert second_pagination == {"nextCursor": None, "hasMore": False}


def test_equal_timestamps_break_ties_by_message_id_descending(chat):
    chat.seed_message("message-a", created_at=chat.now)
    chat.seed_message("message-b", created_at=chat.now)

    data, _ = chat.repository.list_messages(
        account_id=chat.customer_id, booking_id=chat.booking_id, limit=10, cursor=None
    )

    assert [message["messageId"] for message in data] == ["message-b", "message-a"]


def test_a_cursor_from_another_booking_is_rejected(chat):
    chat.seed_message("message-1", created_at=chat.now)
    chat.seed_message("message-2", created_at=chat.now + timedelta(minutes=1))
    _, pagination = chat.repository.list_messages(
        account_id=chat.customer_id, booking_id=chat.booking_id, limit=1, cursor=None
    )

    other = _fixture("Accepted")
    try:
        with pytest.raises(ChatValidationError):
            other.repository.list_messages(
                account_id=other.customer_id,
                booking_id=other.booking_id,
                limit=1,
                cursor=pagination["nextCursor"],
            )
    finally:
        other.cleanup()


def test_reading_a_booking_without_a_chat_root_returns_not_found():
    fixture = _fixture("Accepted", chat_root=False)
    try:
        with pytest.raises(ChatNotFound):
            fixture.repository.list_messages(
                account_id=fixture.customer_id, booking_id=fixture.booking_id, limit=20, cursor=None
            )
        # Sending restores the root that Booking acceptance is responsible for and
        # keeps the participant read path usable.
        response = fixture.send()
        assert response["messageId"]
        assert fixture.chat_ref.get().exists
    finally:
        fixture.cleanup()
