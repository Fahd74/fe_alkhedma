"""One-time name-search token backfill: dry-run safety and apply behavior."""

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
    assert stats == {"scanned": 3, "stale": 1, "updated": 0, "skipped": 1}
    entry = db.documents[("providerDiscoveryEntries", "provider-1_gov-cairo")]
    assert entry["nameSearchPrefixes"] == ["a", "ah", "ahm", "ahmed"]


def test_backfill_apply_refreshes_only_stale_tokens():
    db = _db()
    stats = backfill_name_search_prefixes(db, apply=True)
    assert stats == {"scanned": 3, "stale": 1, "updated": 1, "skipped": 1}
    entry = db.documents[("providerDiscoveryEntries", "provider-1_gov-cairo")]
    assert entry["nameSearchPrefixes"] == name_search_prefixes("Ahmed Mohamed")
    assert "mohamed" in entry["nameSearchPrefixes"]
    # No other projection field is touched.
    assert entry["startingPricePiastres"] == 45000
    # A second run is a no-op.
    assert backfill_name_search_prefixes(db, apply=True) == {
        "scanned": 3, "stale": 0, "updated": 0, "skipped": 1,
    }
