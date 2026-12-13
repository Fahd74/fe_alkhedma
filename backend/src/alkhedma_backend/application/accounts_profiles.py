"""Accounts & Profiles use cases for the provider role profile."""

from __future__ import annotations


class ProfileNotFound(Exception):
    """The authenticated account has no matching provider profile."""


class ProfileValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Profile request validation failed")
        self.field_errors = field_errors


class AccountProfileService:
    _FIELDS = {"bio", "yearsOfExperience"}

    def __init__(self, store) -> None:
        self._store = store

    def get_provider_profile(self, account_id: str) -> dict:
        profile = self._store.get_provider_profile(account_id)
        if profile is None:
            raise ProfileNotFound()
        return profile

    def patch_provider_profile(self, account_id: str, body: object) -> dict:
        if not isinstance(body, dict):
            raise ProfileValidationError({"body": ["invalid_object"]})
        errors = {}
        if not set(body).issubset(self._FIELDS):
            errors["body"] = ["unexpected_field"]
        if "bio" in body:
            value = body["bio"]
            if value is not None and (not isinstance(value, str) or len(value) > 2000):
                errors["bio"] = ["invalid_length"]
        if "yearsOfExperience" in body:
            value = body["yearsOfExperience"]
            if value is not None and (
                isinstance(value, bool) or not isinstance(value, int) or not 0 <= value <= 80
            ):
                errors["yearsOfExperience"] = ["must_be_0_to_80_or_null"]
        if errors:
            raise ProfileValidationError(errors)
        if not body:
            return self.get_provider_profile(account_id)
        return self._store.patch_provider_profile(account_id, body)
