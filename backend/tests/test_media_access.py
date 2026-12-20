"""Unit tests for clarification media privacy in FirestoreMediaRepository."""

from types import SimpleNamespace

from alkhedma_backend.modules.media.firestore_media import FirestoreMediaRepository


class _FakeSnapshot:
    def __init__(self, data):
        self._data = data
        self.exists = data is not None

    def to_dict(self):
        return self._data


class _FakeQuery:
    def __init__(self, docs, filters=None):
        self._docs = docs
        self._filters = list(filters or [])

    def where(self, *, filter):
        return _FakeQuery(self._docs, [*self._filters, filter])

    def limit(self, _count):
        return self

    def get(self):
        matched = []
        for doc in self._docs:
            ok = True
            for flt in self._filters:
                value = doc.get(flt.field_path)
                if flt.op_string == "array_contains":
                    ok = isinstance(value, list) and flt.value in value
                else:
                    ok = False
                if not ok:
                    break
            if ok:
                matched.append(_FakeSnapshot(doc))
        return matched


class _FakeDocRef:
    def __init__(self, data, subcollections):
        self._data = data
        self._subcollections = subcollections

    def get(self):
        return _FakeSnapshot(self._data)

    def collection(self, name):
        return _FakeQuery(self._subcollections.get(name, []))


class _FakeCollection:
    def __init__(self, docs):
        self._docs = docs

    def document(self, doc_id):
        entry = self._docs.get(doc_id)
        if entry is None:
            return _FakeDocRef(None, {})
        data, subcollections = entry
        return _FakeDocRef(data, subcollections)


class _FakeDb:
    def __init__(self, bookings):
        self._bookings = bookings

    def collection(self, name):
        assert name == "bookings"
        return _FakeCollection(self._bookings)


def _repo(clarifications):
    booking = {"participantAccountIds": ["customer-1", "provider-1"]}
    db = _FakeDb({"booking-1": (booking, {"clarificationRequests": clarifications})})
    return FirestoreMediaRepository(db, idempotency=None)


def _caller(account_id, role):
    return SimpleNamespace(account_id=account_id, role=role)


def test_unattached_clarification_request_image_is_private_to_uploader():
    repo = _repo(clarifications=[])
    asset = {
        "mediaAssetId": "media-req-1",
        "ownerAccountId": "provider-1",
        "purpose": "bookingClarificationRequest",
        "bookingId": "booking-1",
    }

    assert repo.can_access_asset(_caller("provider-1", "provider"), asset) is True
    assert repo.can_access_asset(_caller("customer-1", "customer"), asset) is False
    assert repo.can_access_asset(_caller("outsider-1", "customer"), asset) is False


def test_attached_clarification_request_image_is_accessible_to_other_participant_only():
    repo = _repo(clarifications=[{"mediaAssetIds": ["media-req-1"], "responseMediaAssetIds": []}])
    asset = {
        "mediaAssetId": "media-req-1",
        "ownerAccountId": "provider-1",
        "purpose": "bookingClarificationRequest",
        "bookingId": "booking-1",
    }

    assert repo.can_access_asset(_caller("customer-1", "customer"), asset) is True
    assert repo.can_access_asset(_caller("outsider-1", "customer"), asset) is False


def test_unattached_clarification_response_image_is_private_to_uploader():
    repo = _repo(clarifications=[{"mediaAssetIds": ["media-req-1"], "responseMediaAssetIds": []}])
    asset = {
        "mediaAssetId": "media-resp-1",
        "ownerAccountId": "customer-1",
        "purpose": "bookingClarificationResponse",
        "bookingId": "booking-1",
    }

    assert repo.can_access_asset(_caller("customer-1", "customer"), asset) is True
    assert repo.can_access_asset(_caller("provider-1", "provider"), asset) is False


def test_attached_clarification_response_image_is_accessible_to_provider_only():
    repo = _repo(
        clarifications=[{"mediaAssetIds": [], "responseMediaAssetIds": ["media-resp-1"]}]
    )
    asset = {
        "mediaAssetId": "media-resp-1",
        "ownerAccountId": "customer-1",
        "purpose": "bookingClarificationResponse",
        "bookingId": "booking-1",
    }

    assert repo.can_access_asset(_caller("provider-1", "provider"), asset) is True
    assert repo.can_access_asset(_caller("outsider-1", "provider"), asset) is False
