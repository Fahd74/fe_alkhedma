"""Provider Management use cases and business validation."""

from __future__ import annotations

from alkhedma_backend.modules.provider_management.validation import (
    validate_coverage,
    validate_schedule,
    validate_service,
)


class ProviderResourceNotFound(Exception):
    """The requested provider-owned record has not been configured."""


class ProviderManagementService:
    def __init__(self, store) -> None:
        self._store = store

    def get_service(self, provider_id: str) -> dict:
        result = self._store.get_service(provider_id)
        if result is None:
            raise ProviderResourceNotFound()
        return result

    def replace_service(self, provider_id: str, body: object) -> dict:
        return self._store.replace_service(provider_id, validate_service(body))

    def get_coverage(self, provider_id: str) -> dict:
        result = self._store.get_coverage(provider_id)
        if result is None:
            raise ProviderResourceNotFound()
        return result

    def replace_coverage(self, provider_id: str, body: object) -> dict:
        return self._store.replace_coverage(provider_id, validate_coverage(body))

    def get_schedule(self, provider_id: str) -> dict:
        result = self._store.get_schedule(provider_id)
        if result is None:
            raise ProviderResourceNotFound()
        return result

    def replace_schedule(self, provider_id: str, body: object) -> dict:
        return self._store.replace_schedule(provider_id, validate_schedule(body))
