"""Atomic Firestore persistence for Provider Management and its Discovery projection."""

from __future__ import annotations

from datetime import datetime, timezone

from firebase_admin import firestore

from alkhedma_backend.modules.provider_management.reference_data import governorate_order


class ProviderAccountMissing(Exception):
    """The authorized provider account disappeared before its mutation."""


class ProviderAccountNotAuthorized(Exception):
    """The provider account is no longer active when the write transaction starts."""


class FirestoreProviderManagementStore:
    SERVICE_COLLECTION = "providerServices"
    COVERAGE_COLLECTION = "providerCoverages"
    SCHEDULE_COLLECTION = "providerWorkingSchedules"
    PROJECTION_COLLECTION = "providerDiscoveryEntries"

    def __init__(self, db) -> None:
        self._db = db

    def get_service(self, provider_id: str) -> dict | None:
        snapshot = self._db.collection(self.SERVICE_COLLECTION).document(provider_id).get()
        if not snapshot.exists:
            return None
        data = snapshot.to_dict() or {}
        return {
            "serviceCategoryId": data["serviceCategoryId"],
            "startingPricePiastres": data["startingPricePiastres"],
        }

    def get_coverage(self, provider_id: str) -> dict | None:
        snapshots = (
            self._db.collection(self.COVERAGE_COLLECTION)
            .where("providerAccountId", "==", provider_id)
            .get()
        )
        ids = {
            data["governorateId"]
            for snapshot in snapshots
            if (data := snapshot.to_dict()) and data.get("governorateId")
        }
        if not ids:
            return None
        return {"governorateIds": [item for item in governorate_order() if item in ids]}

    def get_schedule(self, provider_id: str) -> dict | None:
        snapshot = self._db.collection(self.SCHEDULE_COLLECTION).document(provider_id).get()
        if not snapshot.exists:
            return None
        data = snapshot.to_dict() or {}
        periods = data.get("workingPeriods", [])
        return {
            "workingDays": [
                {"weekday": weekday, "periods": [dict(period) for period in periods]}
                for weekday in data.get("workingDays", [])
            ]
        }

    def replace_service(self, provider_id: str, service: dict) -> dict:
        now = datetime.now(timezone.utc)

        def update(tx, account, current_service, coverages, schedule, old_projections):
            data = {
                # A provider has one service and the contract omits its ID from this resource.
                # The account ID is therefore the stable service ID and prevents concurrent
                # first-time replacements from creating two services for the same provider.
                "providerServiceId": provider_id,
                "providerAccountId": provider_id,
                **service,
                "createdAt": _created_at(current_service, now),
                "updatedAt": now,
            }
            return self._replace_source_and_projection(
                tx, provider_id, account, current_service, coverages, schedule, old_projections,
                service=data, now=now,
            )

        self._run_replacement(provider_id, update)
        return dict(service)

    def replace_coverage(self, provider_id: str, governorate_ids: list[str]) -> dict:
        now = datetime.now(timezone.utc)

        def update(tx, account, current_service, coverages, schedule, old_projections):
            existing = {
                item.get("governorateId"): item
                for item in coverages
                if item.get("governorateId")
            }
            new_coverages = []
            for governorate_id in governorate_ids:
                previous = existing.get(governorate_id, {})
                new_coverages.append({
                    "providerAccountId": provider_id,
                    "governorateId": governorate_id,
                    "createdAt": previous.get("createdAt", now),
                    "updatedAt": now,
                })
            return self._replace_source_and_projection(
                tx, provider_id, account, current_service, coverages, schedule, old_projections,
                coverages=new_coverages, now=now,
            )

        self._run_replacement(provider_id, update)
        ordered = [item for item in governorate_order() if item in set(governorate_ids)]
        return {"governorateIds": ordered}

    def replace_schedule(self, provider_id: str, schedule: dict) -> dict:
        now = datetime.now(timezone.utc)

        def update(tx, account, current_service, coverages, current_schedule, old_projections):
            data = {
                "providerAccountId": provider_id,
                "workingDays": [item["weekday"] for item in schedule["workingDays"]],
                "workingPeriods": [dict(item) for item in schedule["workingPeriods"]],
                "createdAt": _created_at(current_schedule, now),
                "updatedAt": now,
            }
            return self._replace_source_and_projection(
                tx, provider_id, account, current_service, coverages, current_schedule,
                old_projections, schedule=data, now=now,
            )

        self._run_replacement(provider_id, update)
        return {
            "workingDays": [
                {
                    "weekday": item["weekday"],
                    "periods": [dict(period) for period in schedule["workingPeriods"]],
                }
                for item in schedule["workingDays"]
            ]
        }

    def _run_replacement(self, provider_id: str, update) -> None:
        account_ref = self._db.collection("userAccounts").document(provider_id)
        service_ref = self._db.collection(self.SERVICE_COLLECTION).document(provider_id)
        schedule_ref = self._db.collection(self.SCHEDULE_COLLECTION).document(provider_id)
        coverage_query = self._db.collection(self.COVERAGE_COLLECTION).where(
            "providerAccountId", "==", provider_id
        )
        projection_query = self._db.collection(self.PROJECTION_COLLECTION).where(
            "providerId", "==", provider_id
        )
        transaction = self._db.transaction()

        @firestore.transactional
        def replace(tx):
            account_snapshot = account_ref.get(transaction=tx)
            service_snapshot = service_ref.get(transaction=tx)
            schedule_snapshot = schedule_ref.get(transaction=tx)
            coverage_snapshots = coverage_query.get(transaction=tx)
            projection_snapshots = projection_query.get(transaction=tx)
            if not account_snapshot.exists:
                raise ProviderAccountMissing()
            account = account_snapshot.to_dict() or {}
            if (
                account.get("accountId") != provider_id
                or account.get("role") != "provider"
                or account.get("status") != "active"
            ):
                raise ProviderAccountNotAuthorized()
            current_service = service_snapshot.to_dict() if service_snapshot.exists else None
            current_schedule = schedule_snapshot.to_dict() if schedule_snapshot.exists else None
            coverages = [snapshot.to_dict() or {} for snapshot in coverage_snapshots]
            old_projections = list(projection_snapshots)
            return update(
                tx, account, current_service, coverages, current_schedule, old_projections
            )

        replace(transaction)

    def _replace_source_and_projection(
        self,
        tx,
        provider_id: str,
        account: dict,
        current_service: dict | None,
        current_coverages: list[dict],
        current_schedule: dict | None,
        old_projections: list,
        *,
        service: dict | None = None,
        coverages: list[dict] | None = None,
        schedule: dict | None = None,
        now: datetime,
    ) -> None:
        next_service = service if service is not None else current_service
        next_coverages = coverages if coverages is not None else current_coverages
        next_schedule = schedule if schedule is not None else current_schedule

        if service is not None:
            tx.set(self._db.collection(self.SERVICE_COLLECTION).document(provider_id), service)
        if schedule is not None:
            tx.set(self._db.collection(self.SCHEDULE_COLLECTION).document(provider_id), schedule)
        if coverages is not None:
            new_governorates = {item["governorateId"] for item in coverages}
            for item in current_coverages:
                governorate_id = item.get("governorateId")
                if governorate_id and governorate_id not in new_governorates:
                    tx.delete(
                        self._db.collection(self.COVERAGE_COLLECTION).document(
                            _coverage_id(provider_id, governorate_id)
                        )
                    )
            for item in coverages:
                tx.set(
                    self._db.collection(self.COVERAGE_COLLECTION).document(
                        _coverage_id(provider_id, item["governorateId"])
                    ),
                    item,
                )

        old_by_governorate = {}
        desired_governorates = {
            item.get("governorateId") for item in next_coverages if item.get("governorateId")
        }
        for snapshot in old_projections:
            data = snapshot.to_dict() or {}
            governorate_id = data.get("governorateId")
            if governorate_id:
                old_by_governorate.setdefault(governorate_id, data)
            if (
                not governorate_id
                or governorate_id not in desired_governorates
                or snapshot.id != _projection_id(provider_id, governorate_id)
            ):
                tx.delete(snapshot.reference)

        ready = bool(
            next_service
            and next_coverages
            and next_schedule
            and next_schedule.get("workingDays")
            and next_schedule.get("workingPeriods")
            and isinstance(account.get("fullName"), str)
            and account["fullName"].strip()
        )
        if not ready:
            return

        for coverage in next_coverages:
            governorate_id = coverage.get("governorateId")
            if not governorate_id:
                continue
            previous = old_by_governorate.get(governorate_id, {})
            review_count = _review_count(previous.get("reviewCount"))
            projection = {
                "providerId": provider_id,
                "governorateId": governorate_id,
                "serviceCategoryId": next_service["serviceCategoryId"],
                "providerName": account["fullName"].strip(),
                "nameSearchPrefixes": _name_prefixes(account["fullName"]),
                "profilePictureMediaAssetId": account.get("profilePictureMediaAssetId"),
                "startingPricePiastres": next_service["startingPricePiastres"],
                "averageRating": _average_rating(previous.get("averageRating")),
                "reviewCount": review_count,
                "hasReviews": bool(previous.get("hasReviews", review_count > 0)),
                "updatedAt": now,
            }
            tx.set(
                self._db.collection(self.PROJECTION_COLLECTION).document(
                    _projection_id(provider_id, governorate_id)
                ),
                projection,
            )


def _created_at(existing: dict | None, fallback: datetime):
    return (existing or {}).get("createdAt", fallback)


def _coverage_id(provider_id: str, governorate_id: str) -> str:
    return f"{provider_id}_{governorate_id}"


def _projection_id(provider_id: str, governorate_id: str) -> str:
    return f"{provider_id}_{governorate_id}"


def _name_prefixes(name: str) -> list[str]:
    normalized = " ".join(name.strip().casefold().split())
    return [normalized[:index] for index in range(1, len(normalized) + 1)]


def _average_rating(value):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not 1 <= value <= 5:
        return None
    return value


def _review_count(value):
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        return 0
    return value
