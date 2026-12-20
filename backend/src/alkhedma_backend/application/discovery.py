"""Read-only Discovery use cases and API representations."""

from __future__ import annotations

from alkhedma_backend.application.provider_management import ProviderResourceNotFound
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    AccountNotAuthorized,
    AccountNotFound,
    ProfileInvariantViolation,
    ProfileNotFound,
)
from alkhedma_backend.modules.discovery.firestore_store import DiscoveryQueryError


class DiscoveryNotFound(Exception):
    """A Provider or one of its required public Discovery records is missing."""


class DiscoveryValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Discovery query validation failed")
        self.field_errors = field_errors


class DiscoveryService:
    DEFAULT_LIMIT = 20
    MAX_LIMIT = 50

    def __init__(self, repository, catalogue, account_profiles, provider_management, cursor_codec) -> None:
        self._repository = repository
        self._catalogue = catalogue
        self._account_profiles = account_profiles
        self._provider_management = provider_management
        self._cursor_codec = cursor_codec
        self._categories = {item.id: item for item in catalogue.service_categories}
        self._governorates = {item.id: item for item in catalogue.governorates}

    def list_service_categories(self, *, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        items = self._catalogue.service_categories
        return self._page_reference_items(items, "service-categories", limit, cursor)

    def list_governorates(self, *, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        items = self._catalogue.governorates
        return self._page_reference_items(items, "governorates", limit, cursor)

    def search_providers(
        self,
        *,
        governorate_id: str,
        service_category_id: str | None = None,
        name: str | None = None,
        sort_by: str | None = None,
        limit: int = DEFAULT_LIMIT,
        cursor: str | None = None,
    ) -> tuple[list[dict], dict]:
        if governorate_id not in self._governorates:
            raise DiscoveryValidationError({"governorateId": ["unknown_reference"]})
        if service_category_id is not None and service_category_id not in self._categories:
            raise DiscoveryValidationError({"serviceCategoryId": ["unknown_reference"]})
        if name is not None:
            if not isinstance(name, str) or not 1 <= len(name) <= 100:
                raise DiscoveryValidationError({"name": ["invalid_length"]})
            name = " ".join(name.strip().casefold().split())
            if not name:
                raise DiscoveryValidationError({"name": ["invalid_value"]})
        normalized_sort = sort_by or "rating"
        if normalized_sort not in {"rating", "startingPrice"}:
            raise DiscoveryValidationError({"sortBy": ["invalid_value"]})
        limit = _validated_limit(limit)
        if cursor == "":
            raise DiscoveryValidationError({"cursor": ["invalid_cursor"]})

        try:
            rows, pagination = self._repository.search_providers(
                governorate_id=governorate_id,
                service_category_id=service_category_id,
                name_prefix=name,
                sort_by=normalized_sort,
                limit=limit,
                cursor=cursor,
            )
        except DiscoveryQueryError:
            raise DiscoveryValidationError({"cursor": ["invalid_cursor"]}) from None
        return [self._provider_card(row) for row in rows], pagination

    def get_provider_details(self, provider_id: str) -> dict:
        if not isinstance(provider_id, str) or not 1 <= len(provider_id) <= 128:
            raise DiscoveryValidationError({"providerId": ["invalid_length"]})
        entry = self._repository.get_provider_entry(provider_id)
        if not entry or entry.get("providerId") != provider_id:
            raise DiscoveryNotFound()

        try:
            account = self._account_profiles.get_account(provider_id)
            if account is None or account.get("role") != "provider":
                raise DiscoveryNotFound()
            profile = self._account_profiles.get_profile(provider_id, "provider")
            service = self._provider_management.get_service(provider_id)
            coverage = self._provider_management.get_coverage(provider_id)
            schedule = self._provider_management.get_schedule(provider_id)
        except (
            AccountNotAuthorized,
            AccountNotFound,
            ProfileInvariantViolation,
            ProfileNotFound,
            ProviderResourceNotFound,
        ):
            raise DiscoveryNotFound() from None

        category_id = service.get("serviceCategoryId")
        if category_id not in self._categories:
            raise RuntimeError("Provider service has an unknown category")
        governorate_ids = (coverage or {}).get("governorateIds", [])
        governorates = []
        for governorate_id in governorate_ids:
            item = self._governorates.get(governorate_id)
            if item is None:
                raise RuntimeError("Provider coverage has an unknown governorate")
            governorates.append({"id": item.id, "name": item.name})

        provider_name = account.get("fullName")
        if not isinstance(provider_name, str) or not provider_name.strip():
            raise RuntimeError("Provider account has no display name")
        result = {
            "providerId": provider_id,
            "providerName": provider_name.strip(),
            "service": {
                "serviceCategoryId": category_id,
                "startingPricePiastres": service["startingPricePiastres"],
            },
            "governorates": governorates,
            "workingDays": schedule["workingDays"],
            "averageRating": entry.get("averageRating"),
            "reviewCount": entry.get("reviewCount", 0),
            "hasReviews": bool(entry.get("hasReviews", False)),
        }
        for field in ("profilePictureMediaAssetId",):
            if account.get(field) is not None:
                result[field] = account[field]
        for field in ("bio", "yearsOfExperience"):
            if field in profile:
                result[field] = profile[field]
        return result

    def _provider_card(self, row: dict) -> dict:
        provider_id = row.get("providerId")
        name = row.get("providerName")
        category_id = row.get("serviceCategoryId")
        category = self._categories.get(category_id)
        price = row.get("startingPricePiastres")
        review_count = row.get("reviewCount", 0)
        has_reviews = row.get("hasReviews", False)
        average_rating = row.get("averageRating")
        if (
            not isinstance(provider_id, str)
            or not provider_id
            or not isinstance(name, str)
            or not name.strip()
            or category is None
            or isinstance(price, bool)
            or not isinstance(price, int)
            or price < 30_000
            or isinstance(review_count, bool)
            or not isinstance(review_count, int)
            or review_count < 0
            or not isinstance(has_reviews, bool)
            or (
                average_rating is not None
                and (
                    isinstance(average_rating, bool)
                    or not isinstance(average_rating, (int, float))
                    or not 1 <= average_rating <= 5
                )
            )
        ):
            raise RuntimeError("Provider Discovery projection is invalid")
        result = {
            "providerId": provider_id,
            "providerName": name.strip(),
            "serviceCategory": {"id": category.id, "name": category.name},
            "startingPricePiastres": price,
            "averageRating": average_rating,
            "reviewCount": review_count,
            "hasReviews": has_reviews,
        }
        picture_id = row.get("profilePictureMediaAssetId")
        if picture_id is not None:
            result["profilePictureMediaAssetId"] = picture_id
        return result

    def _page_reference_items(self, items, kind: str, limit: int, cursor: str | None):
        limit = _validated_limit(limit)
        if cursor == "":
            raise DiscoveryValidationError({"cursor": ["invalid_cursor"]})
        context = {"kind": kind, "catalogueVersion": self._catalogue.version}
        start_index = 0
        if cursor is not None:
            try:
                last_id = self._cursor_codec.decode(cursor, context)
            except ValueError:
                raise DiscoveryValidationError({"cursor": ["invalid_cursor"]}) from None
            index_by_id = {item.id: index for index, item in enumerate(items)}
            if last_id not in index_by_id:
                raise DiscoveryValidationError({"cursor": ["invalid_cursor"]})
            start_index = index_by_id[last_id] + 1
        page = items[start_index : start_index + limit]
        has_more = start_index + len(page) < len(items)
        next_cursor = self._cursor_codec.encode(page[-1].id, context) if has_more and page else None
        return [{"id": item.id, "name": item.name} for item in page], {
            "nextCursor": next_cursor,
            "hasMore": has_more,
        }


def _validated_limit(value) -> int:
    if isinstance(value, bool):
        raise DiscoveryValidationError({"limit": ["invalid_integer"]})
    try:
        parsed = int(value)
    except (TypeError, ValueError):
        raise DiscoveryValidationError({"limit": ["invalid_integer"]}) from None
    if parsed < 1:
        raise DiscoveryValidationError({"limit": ["minimum_1"]})
    return min(parsed, DiscoveryService.MAX_LIMIT)
