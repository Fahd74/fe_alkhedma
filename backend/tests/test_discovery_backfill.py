"""One-time name-search token backfill: dry-run safety and apply behavior."""

from google.api_core.exceptions import FailedPrecondition, NotFound

from alkhedma_backend.modules.discovery.backfill import backfill_name_search_prefixes
from alkhedma_backend.modules.discovery.projection import name_search_prefixes
from fake_firestore import FakeFirestore


def _db():
    return FakeFirestore({
        ("providerDiscoveryEntries", "provider-1_gov-cairo"): {
            "providerId": "provider-1",
            "providerName": "Ahmed Mohamed",
            # Old full-name-only tokens: stale after the any-word change.
            "nameSearchPrefixes": ["a", "ah", "ahm", "ahmed"],
            "startingPricePiastres": 45000,
        },
        ("providerDiscoveryEntries", "provider-2_gov-cairo"): {
            "providerId": "provider-2",
            "providerName": "Mona Hassan",
            "nameSearchPrefixes": name_search_prefixes("Mona Hassan"),
        },
        ("providerDiscoveryEntries", "provider-3_gov-cairo"): {
            "providerId": "provider-3",
            "providerName": "   ",
            "nameSearchPrefixes": [],
        },
    })


def test_backfill_dry_run_reports_stale_without_writing():
    db = _db()
    stats = backfill_name_search_prefixes(db)
    assert stats == {
        "scanned": 3, "stale": 1, "updated": 0, "skipped": 1, "conflicts": 0,
    }
    entry = db.documents[("providerDiscoveryEntries", "provider-1_gov-cairo")]
    assert entry["nameSearchPrefixes"] == ["a", "ah", "ahm", "ahmed"]


def test_backfill_apply_refreshes_only_stale_tokens():
    db = _db()
    stats = backfill_name_search_prefixes(db, apply=True)
    assert stats == {
        "scanned": 3, "stale": 1, "updated": 1, "skipped": 1, "conflicts": 0,
    }
    entry = db.documents[("providerDiscoveryEntries", "provider-1_gov-cairo")]
    assert entry["nameSearchPrefixes"] == name_search_prefixes("Ahmed Mohamed")
    assert "mohamed" in entry["nameSearchPrefixes"]
    # No other projection field is touched.
    assert entry["startingPricePiastres"] == 45000
    # A second run is a no-op.
    assert backfill_name_search_prefixes(db, apply=True) == {
        "scanned": 3, "stale": 0, "updated": 0, "skipped": 1, "conflicts": 0,
    }


def test_backfill_uses_precondition_and_records_conflicts_without_aborting():
    class PreconditionRef:
        def __init__(self, doc_id, error):
            self.doc_id = doc_id
            self.error = error
            self.options = []

        def update(self, value, option=None):
            self.options.append(option)
            if self.error is not None:
                raise self.error

    class PreconditionSnapshot:
        def __init__(self, doc_id, data, update_time, error=None):
            self.id = doc_id
            self._data = data
            self.update_time = update_time
            self.reference = PreconditionRef(doc_id, error)

        def to_dict(self):
            return dict(self._data)

    class PreconditionCollection:
        def __init__(self, snapshots):
            self._snapshots = snapshots

        def stream(self):
            return iter(self._snapshots)

    class PreconditionDb:
        def __init__(self, snapshots):
            self._snapshots = snapshots
            self.seen_update_times = []

        def collection(self, name):
            return PreconditionCollection(self._snapshots)

        def write_option(self, *, last_update_time):
            self.seen_update_times.append(last_update_time)
            return ("last_update_time", last_update_time)

    snapshots = [
        PreconditionSnapshot(
            "p1_gov-cairo",
            {"providerName": "Ahmed Mohamed", "nameSearchPrefixes": ["a"]},
            "t1",
            error=FailedPrecondition("changed concurrently"),
        ),
        PreconditionSnapshot(
            "p2_gov-cairo",
            {"providerName": "Ali Hassan", "nameSearchPrefixes": ["a"]},
            "t2",
            error=NotFound("deleted concurrently"),
        ),
        PreconditionSnapshot(
            "p3_gov-cairo",
            {"providerName": "Sara Adel", "nameSearchPrefixes": ["s"]},
            "t3",
        ),
    ]
    db = PreconditionDb(snapshots)
    stats = backfill_name_search_prefixes(db, apply=True)
    assert stats == {
        "scanned": 3, "stale": 3, "updated": 1, "skipped": 0, "conflicts": 2,
    }
    assert db.seen_update_times == ["t1", "t2", "t3"]
    assert snapshots[2].reference.options == [("last_update_time", "t3")]
