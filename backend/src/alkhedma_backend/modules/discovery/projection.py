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
    """Return the deterministic name-prefix tokens used by Discovery search.

    Tokens cover every prefix of the full normalized name (so a multi-word
    query matches from the start of the name) plus every prefix of each
    individual word (so a single-word query matches any word in the name,
    for example "mohamed" finds "Ahmed Mohamed"). Fahd approved the
    any-word behavior on 2026-12-20.
    """
    normalized = " ".join(name.strip().casefold().split())
    tokens: list[str] = []
    seen: set[str] = set()
    sources = [normalized, *normalized.split()]
    for source in sources:
        for index in range(1, len(source) + 1):
            token = source[:index]
            if token not in seen:
                seen.add(token)
                tokens.append(token)
    return tokens
