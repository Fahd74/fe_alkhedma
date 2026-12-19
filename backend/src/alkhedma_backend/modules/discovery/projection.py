"""Approved Discovery projection contract shared by its owning source modules.

Discovery is read-only. The owning source module (Provider Management, Accounts &
Profiles, Reviews & Ratings) writes the affected ``providerDiscoveryEntries``
documents in the same Firestore transaction as its own source update, as required
by Architecture v1.0.1 Section 18.6. This module holds only the small, shared
derivations so every writer produces identical projection values.
"""

from __future__ import annotations


PROJECTIONS = "providerDiscoveryEntries"
# One projection per Egyptian governorate; Architecture §18.6 bounds fan-out at 27.
MAX_PROVIDER_DISCOVERY_ENTRIES = 27


def name_search_prefixes(name: str) -> list[str]:
    """Return the approved deterministic name-prefix tokens used by Discovery search."""
    normalized = " ".join(name.strip().casefold().split())
    return [normalized[:index] for index in range(1, len(normalized) + 1)]
