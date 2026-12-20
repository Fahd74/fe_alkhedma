"""One-time backfill of Discovery name-search tokens on existing projections.

Existing ``providerDiscoveryEntries`` documents keep the tokens written when
they were last updated by their owning module. After the any-word search
change (BE-DISC-01, approved by Fahd on 2026-12-20) they must be refreshed
once so second-word name search also matches providers registered earlier.

This module only recomputes ``nameSearchPrefixes`` from the stored
``providerName``; it never touches any other projection field. It is a
maintenance tool, not a Discovery write workflow: Discovery stays read-only
for business operations.
"""

from __future__ import annotations

from google.api_core.exceptions import FailedPrecondition, NotFound

from alkhedma_backend.modules.discovery.projection import (
    PROJECTIONS,
    name_search_prefixes,
)


def backfill_name_search_prefixes(db, *, apply: bool = False) -> dict:
    """Refresh stale ``nameSearchPrefixes`` values; dry-run unless apply=True.

    Uses a ``last_update_time`` write precondition so a concurrent update
    (for example a provider rename) is never overwritten with stale tokens,
    and treats a concurrent delete or precondition mismatch as a conflict
    instead of aborting the run.

    Returns counts: scanned, stale (would change / changed), updated,
    skipped (missing or blank providerName, left untouched), conflicts
    (changed or deleted between read and write; re-run to refresh).
    """
    stats = {"scanned": 0, "stale": 0, "updated": 0, "skipped": 0, "conflicts": 0}
    for snapshot in db.collection(PROJECTIONS).stream():
        stats["scanned"] += 1
        data = snapshot.to_dict() or {}
        name = data.get("providerName")
        if not isinstance(name, str) or not name.strip():
            stats["skipped"] += 1
            continue
        expected = name_search_prefixes(name)
        if data.get("nameSearchPrefixes") == expected:
            continue
        stats["stale"] += 1
        if apply:
            try:
                update_time = getattr(snapshot, "update_time", None)
                if update_time is not None and hasattr(db, "write_option"):
                    option = db.write_option(last_update_time=update_time)
                    snapshot.reference.update(
                        {"nameSearchPrefixes": expected}, option=option
                    )
                else:
                    snapshot.reference.update({"nameSearchPrefixes": expected})
            except (FailedPrecondition, NotFound):
                stats["conflicts"] += 1
                continue
            stats["updated"] += 1
    return stats
