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

from datetime import datetime, timezone

from alkhedma_backend.modules.discovery.projection import (
    PROJECTIONS,
    name_search_prefixes,
)

SEED_PREFIX = "int-disc-seed-"
CUSTOMER_ID = f"{SEED_PREFIX}customer"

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
                "averageRating": row["averageRating"],
                "reviewCount": row["reviewCount"],
                "hasReviews": row["reviewCount"] > 0,
                "updatedAt": now,
            }
    return documents


def apply_seed(
    db,
    *,
    apply: bool,
    cleanup: bool = False,
    customer_firebase_uid: str | None = None,
) -> dict:
    """Seed or remove the namespace. Dry-run (apply=False) writes nothing."""
    documents = seed_documents(customer_firebase_uid=customer_firebase_uid)
    stats = {"documents": len(documents), "written": 0, "deleted": 0}
    if not apply:
        return stats
    for (collection, document_id), document in documents.items():
        reference = db.collection(collection).document(document_id)
        if cleanup:
            reference.delete()
            stats["deleted"] += 1
        else:
            reference.set(document)
            stats["written"] += 1
    return stats
