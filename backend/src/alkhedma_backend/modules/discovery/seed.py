"""Deterministic representative Discovery seed data (INT-DISC-01).

Guarded seed script chosen over creating data through real API paths:
registration needs email OTP + a Firebase user per provider, ratings
diversity is unreachable without completed bookings and reviews, and
pagination volume would need dozens of accounts. A deterministic,
namespaced, idempotent seed encodes the exact matrix the integration
tests and the local-LAN journey need, and can be removed with --cleanup.

Every document id carries the ``int-disc-seed-`` namespace so cleanup only
ever touches seed data. The seed writes all six collections a complete
discovery journey reads: userAccounts, providerProfiles, providerServices,
providerCoverages, providerWorkingSchedules and providerDiscoveryEntries,
plus one customer account/profile with a default address (its Firebase UID
mapping is only written when the operator passes a real test UID).
"""

from __future__ import annotations

import re
from datetime import datetime, timedelta, timezone

from google.cloud.firestore_v1.base_query import FieldFilter

from alkhedma_backend.modules.discovery.projection import (
    PROJECTIONS,
    name_search_prefixes,
)

SEED_PREFIX = "int-disc-seed-"
CUSTOMER_ID = f"{SEED_PREFIX}customer"


class SeedGuardError(ValueError):
    """Refusing to seed: target or UID binding is not provably safe."""


_NON_PRODUCTION_TOKENS = {"test", "dev", "demo", "staging"}
_PRODUCTION_TOKENS = {"prod", "production"}
_LOCAL_EMULATOR_RE = re.compile(
    r"^(localhost|127\.0\.0\.1|\[::1\]):(\d{1,5})$", re.IGNORECASE
)


def validate_seed_target(
    project_id: str | None,
    confirm_project: str | None,
    *,
    emulator_host: str | None = None,
) -> None:
    """Raise SeedGuardError unless writing the seed is provably safe.

    The non-production marker must be a whole ``-``/``_`` separated token
    of the project id (``latest``/``devices`` do not count). A Firestore
    emulator bypasses the marker check only when its host is a local
    ``host:port``; any other FIRESTORE_EMULATOR_HOST value is refused
    outright so a stray environment variable cannot silently retarget
    the seed at a shared emulator.
    """
    if not project_id or confirm_project != project_id:
        raise SeedGuardError(
            "--apply requires --confirm-project matching FIREBASE_PROJECT_ID"
        )
    if emulator_host:
        match = _LOCAL_EMULATOR_RE.match(emulator_host.strip())
        if not match or not 1 <= int(match.group(2)) <= 65535:
            raise SeedGuardError(
                "refusing to seed: FIRESTORE_EMULATOR_HOST must be a local "
                "host:port (localhost, 127.0.0.1 or [::1])"
            )
        return
    tokens = set(re.split(r"[-_]", project_id.casefold()))
    if tokens & _PRODUCTION_TOKENS:
        raise SeedGuardError(
            "refusing to seed: FIREBASE_PROJECT_ID contains a production token"
        )
    if not tokens & _NON_PRODUCTION_TOKENS:
        raise SeedGuardError(
            "refusing to seed: FIREBASE_PROJECT_ID does not look "
            "non-production (expected a test/dev/demo/staging token in "
            "the id, or a local FIRESTORE_EMULATOR_HOST)"
        )

# 23 Cairo plumbing providers: more than one default page (20), rating ties,
# price ties, unreviewed providers for the rating-sort tail, Arabic names
# whose second word is searchable on its own.
_CAIRO_PLUMBING = [
    ("أحمد محمد", 5.0, 32, 45000),
    ("محمد علي", 5.0, 21, 45000),
    ("منى حسن", 4.8, 32, 40000),
    ("خالد سمير", 4.8, 9, 38000),
    ("سارة محمود", 4.5, 14, 35000),
    ("عمر فاروق", 4.5, 14, 35000),
    ("يوسف إبراهيم", 4.2, 7, 32000),
    ("نور الدين", 4.0, 5, 30000),
    ("كريم عادل", 3.9, 3, 30000),
    ("هبة مصطفى", 3.5, 2, 31000),
    ("طارق حسين", 3.0, 1, 33000),
    ("دينا وليد", 2.5, 1, 34000),
    ("سامح رضا", None, 0, 30000),
    ("ريم خالد", None, 0, 36000),
    ("حسام نبيل", None, 0, 42000),
    ("آية شريف", 4.9, 40, 50000),
    ("مصطفى كامل", 4.7, 18, 47000),
    ("إيمان سامي", 4.6, 11, 44000),
    ("وليد منصور", 4.4, 8, 39000),
    ("شيماء عوض", 4.3, 6, 37000),
    ("عمرو زكي", 4.1, 4, 36000),
    ("لمياء فؤاد", 3.8, 2, 35500),
    ("باسم حلمي", 3.2, 1, 34500),
]

# Extra matrix rows: another category in Cairo, and plumbing outside Cairo
# so governorate/category AND-filtering has something to exclude.
_EXTRA = [
    ("حسن الشاذلي", "cat-electrical", "gov-cairo", 4.9, 25, 30000),
    ("فاطمة الزهراء", "cat-electrical", "gov-cairo", None, 0, 32000),
    ("علي حسن", "cat-plumbing", "gov-giza", 5.0, 30, 30000),
    ("مريم عادل", "cat-plumbing", "gov-alexandria", 4.6, 12, 34000),
]


def _provider_rows() -> list[dict]:
    rows = []
    for index, (name, rating, review_count, price) in enumerate(
        _CAIRO_PLUMBING, start=1
    ):
        rows.append(
            {
                "providerId": f"{SEED_PREFIX}provider-{index:02d}",
                "fullName": name,
                "serviceCategoryId": "cat-plumbing",
                "governorateIds": ["gov-cairo"],
                "averageRating": rating,
                "reviewCount": review_count,
                "startingPricePiastres": price,
            }
        )
    for offset, (name, category, governorate, rating, count, price) in enumerate(
        _EXTRA, start=len(rows) + 1
    ):
        rows.append(
            {
                "providerId": f"{SEED_PREFIX}provider-{offset:02d}",
                "fullName": name,
                "serviceCategoryId": category,
                "governorateIds": [governorate],
                "averageRating": rating,
                "reviewCount": count,
                "startingPricePiastres": price,
            }
        )
    # One provider covers two governorates so multi-coverage fan-out is
    # exercised by the same seed.
    rows[0]["governorateIds"] = ["gov-cairo", "gov-giza"]
    return rows


def seed_documents(
    *, now: datetime | None = None, customer_firebase_uid: str | None = None
) -> dict[tuple[str, str], dict]:
    """Return {(collection, document_id): document} for the whole seed."""
    now = now or datetime.now(timezone.utc)
    documents: dict[tuple[str, str], dict] = {}

    documents[("userAccounts", CUSTOMER_ID)] = {
        "accountId": CUSTOMER_ID,
        "firebaseUid": customer_firebase_uid or f"{SEED_PREFIX}customer-uid",
        "fullName": "عميل تجريبي",
        "email": "int-disc-customer@example.test",
        "role": "customer",
        "status": "active",
        "createdAt": now,
        "updatedAt": now,
    }
    documents[("customerProfiles", CUSTOMER_ID)] = {
        "defaultAddress": {
            "governorateId": "gov-cairo",
            "cityArea": "مدينة نصر",
            "street": "شارع تجريبي",
            "buildingNumber": "12",
        }
    }
    if customer_firebase_uid:
        documents[("firebaseUidMappings", customer_firebase_uid)] = {
            "accountId": CUSTOMER_ID
        }

    for row in _provider_rows():
        provider_id = row["providerId"]
        review_count = row["reviewCount"]
        # Ratings are integer stars in production, so the stored average
        # must be an achievable sum/count, with real review documents and
        # a rating summary behind it (details must not show "32 reviews"
        # over an empty list).
        rating_sum = (
            int(row["averageRating"] * review_count + 0.5) if review_count else 0
        )
        average_rating = rating_sum / review_count if review_count else None
        documents[("userAccounts", provider_id)] = {
            "accountId": provider_id,
            "firebaseUid": f"{provider_id}-uid",
            "fullName": row["fullName"],
            "email": f"{provider_id}@example.test",
            "role": "provider",
            "status": "active",
            "createdAt": now,
            "updatedAt": now,
        }
        documents[("providerProfiles", provider_id)] = {
            "bio": "مقدم خدمة تجريبي لاختبارات تكامل الاكتشاف.",
            "yearsOfExperience": 5,
        }
        documents[("providerServices", provider_id)] = {
            "providerServiceId": provider_id,
            "providerAccountId": provider_id,
            "serviceCategoryId": row["serviceCategoryId"],
            "startingPricePiastres": row["startingPricePiastres"],
            "createdAt": now,
            "updatedAt": now,
        }
        documents[("providerWorkingSchedules", provider_id)] = {
            "workingDays": [1, 2, 3, 4, 5],
            "workingPeriods": [{"startTime": "09:00", "endTime": "17:00"}],
            "createdAt": now,
            "updatedAt": now,
        }
        for governorate_id in row["governorateIds"]:
            documents[
                ("providerCoverages", f"{provider_id}_{governorate_id}")
            ] = {
                "providerAccountId": provider_id,
                "governorateId": governorate_id,
                "createdAt": now,
                "updatedAt": now,
            }
            documents[(PROJECTIONS, f"{provider_id}_{governorate_id}")] = {
                "providerId": provider_id,
                "governorateId": governorate_id,
                "serviceCategoryId": row["serviceCategoryId"],
                "providerName": row["fullName"],
                "nameSearchPrefixes": name_search_prefixes(row["fullName"]),
                "profilePictureMediaAssetId": None,
                "startingPricePiastres": row["startingPricePiastres"],
                "averageRating": average_rating,
                "reviewCount": review_count,
                "hasReviews": review_count > 0,
                "updatedAt": now,
            }
        if review_count:
            documents[("providerRatingSummaries", provider_id)] = {
                "ratingSum": rating_sum,
                "reviewCount": review_count,
                "averageRating": average_rating,
                "updatedAt": now,
            }
            base, remainder = divmod(rating_sum, review_count)
            stars = [base + 1] * remainder + [base] * (review_count - remainder)
            for index, rating in enumerate(stars, start=1):
                documents[
                    ("reviews", f"{provider_id}-review-{index:02d}")
                ] = {
                    "customerAccountId": CUSTOMER_ID,
                    "providerAccountId": provider_id,
                    "rating": rating,
                    "comment": "تجربة تجريبية لاختبارات تكامل الاكتشاف.",
                    "createdAt": now - timedelta(days=index),
                }
    return documents


def apply_seed(
    db,
    *,
    apply: bool,
    cleanup: bool = False,
    customer_firebase_uid: str | None = None,
) -> dict:
    """Seed or remove the namespace. Dry-run (apply=False) writes nothing.

    A real Firebase UID is only bound when it has no existing mapping (or
    already maps to the seeded customer): overwriting a live account's
    mapping and later deleting it on cleanup would orphan that account.
    Cleanup removes every mapping that points at the seeded customer,
    whether or not the operator repeats the UID, and never touches a
    mapping that points anywhere else.
    """
    documents = seed_documents(customer_firebase_uid=customer_firebase_uid)
    stats = {"documents": len(documents), "written": 0, "deleted": 0, "skipped": 0}
    if not apply:
        return stats

    mapping_keys = {
        key for key in documents if key[0] == "firebaseUidMappings"
    }
    if customer_firebase_uid and not cleanup:
        existing = (
            db.collection("firebaseUidMappings")
            .document(customer_firebase_uid)
            .get()
        )
        if existing.exists:
            owner = (existing.to_dict() or {}).get("accountId")
            if owner != CUSTOMER_ID:
                raise SeedGuardError(
                    "refusing to seed: --customer-firebase-uid already maps "
                    "to a different account; use a fresh test user"
                )
    if cleanup:
        # Find seed mappings even when the UID is not repeated, so cleanup
        # cannot leave an orphan mapping behind.
        for snapshot in (
            db.collection("firebaseUidMappings")
            .where(filter=FieldFilter("accountId", "==", CUSTOMER_ID))
            .get()
        ):
            mapping_keys.add(("firebaseUidMappings", snapshot.id))
        for key in mapping_keys:
            snapshot = db.collection(key[0]).document(key[1]).get()
            if snapshot.exists and (snapshot.to_dict() or {}).get(
                "accountId"
            ) != CUSTOMER_ID:
                stats["skipped"] += 1
                documents.pop(key, None)
            elif key not in documents:
                documents[key] = {}

    for (collection, document_id), document in documents.items():
        reference = db.collection(collection).document(document_id)
        if cleanup:
            reference.delete()
            stats["deleted"] += 1
        else:
            reference.set(document)
            stats["written"] += 1
    return stats
