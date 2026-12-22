"""Use cases and validation for UserAccount and role profiles."""

from __future__ import annotations

from alkhedma_backend.modules.accounts_profiles.firestore_profiles import AccountNotFound


class ProfileValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Account/profile request validation failed")
        self.field_errors = field_errors


class ProfilePictureUnavailable(Exception):
    """Profile-picture authorization could not be completed."""


class ProfilePictureNotUsable(Exception):
    """The media asset is missing, not owned by the caller, or wrong-purpose."""


class AccountProfileService:
    ACCOUNT_FIELDS = {"fullName", "phoneNumber", "profilePictureMediaAssetId"}
    PROVIDER_FIELDS = {"bio", "yearsOfExperience"}

    def __init__(self, store, profile_picture_validator=None) -> None:
        self._store = store
        self._profile_picture_validator = profile_picture_validator

    def get_account(self, account_id: str) -> dict:
        account = self._store.get_account(account_id)
        if account is None:
            raise AccountNotFound()
        return account

    def patch_account(self, account_id: str, role: str, body: object) -> dict:
        fields = _object(body)
        errors = {}
        unexpected = set(fields) - self.ACCOUNT_FIELDS
        if unexpected:
            errors["body"] = ["unexpected_field"]
        if not fields:
            errors["body"] = ["min_properties"]
        if "fullName" in fields and (
            not isinstance(fields["fullName"], str)
            or len(fields["fullName"]) > 100
            or not fields["fullName"].strip()
        ):
            errors["fullName"] = ["invalid_length"]
        if "phoneNumber" in fields:
            value = fields["phoneNumber"]
            if value is not None and (not isinstance(value, str) or len(value) > 32 or not value.strip()):
                errors["phoneNumber"] = ["invalid_length"]
        if "profilePictureMediaAssetId" in fields:
            value = fields["profilePictureMediaAssetId"]
            if value is not None and (not isinstance(value, str) or len(value) > 128 or not value.strip()):
                errors["profilePictureMediaAssetId"] = ["invalid_length"]
        if errors:
            raise ProfileValidationError(errors)
        # Normalize only after validating wire length bounds and non-blank values.
        fields = {
            key: value.strip() if isinstance(value, str) else value
            for key, value in fields.items()
        }
        if "profilePictureMediaAssetId" in fields and fields["profilePictureMediaAssetId"] is not None:
            validator = self._profile_picture_validator
            if validator is None:
                raise ProfilePictureUnavailable()
            try:
                validator.assert_usable(account_id, fields["profilePictureMediaAssetId"], role)
            except ProfilePictureNotUsable:
                raise
            except Exception:
                raise ProfilePictureUnavailable() from None
            transactional_validator = getattr(validator, "assert_usable_in_transaction", None)
            transactional_update = getattr(self._store, "patch_account_with_picture_validator", None)
            if callable(transactional_validator) and callable(transactional_update):
                try:
                    return transactional_update(account_id, fields, transactional_validator)
                except ProfilePictureNotUsable:
                    raise
                except Exception:
                    raise ProfilePictureUnavailable() from None
        return self._store.patch_account(account_id, fields)

    def get_profile(self, account_id: str, role: str) -> dict:
        return self._store.get_profile(account_id, role)

    def patch_profile(self, account_id: str, role: str, body: object) -> dict:
        fields = _object(body)
        errors = {}
        allowed = {"defaultAddress"} if role == "customer" else self.PROVIDER_FIELDS
        if not set(fields).issubset(allowed):
            errors["body"] = ["unexpected_field"]
        if role == "customer" and "defaultAddress" in fields:
            address = fields["defaultAddress"]
            if address is not None:
                address_errors = _validate_address(address)
                if address_errors:
                    errors.update(address_errors)
        if role == "provider":
            if "bio" in fields:
                value = fields["bio"]
                if value is not None and (not isinstance(value, str) or len(value) > 2000):
                    errors["bio"] = ["invalid_length"]
            if "yearsOfExperience" in fields:
                value = fields["yearsOfExperience"]
                if value is not None and (
                    isinstance(value, bool) or not isinstance(value, int) or not 0 <= value <= 80
                ):
                    errors["yearsOfExperience"] = ["out_of_range"]
        if errors:
            raise ProfileValidationError(errors)
        if not fields:
            return self.get_profile(account_id, role)
        return self._store.patch_profile(account_id, role, fields)


def _object(body: object) -> dict:
    if not isinstance(body, dict):
        raise ProfileValidationError({"body": ["invalid_object"]})
    return body


def _validate_address(address: object) -> dict[str, list[str]]:
    if not isinstance(address, dict):
        return {"defaultAddress": ["invalid_object"]}
    fields = {
        "governorateId": (1, 128),
        "cityArea": (1, 120),
        "street": (1, 160),
        "buildingNumber": (1, 32),
        "floorApartment": (0, 32),
        "landmark": (0, 160),
    }
    errors = {}
    if set(address) - set(fields):
        errors["defaultAddress"] = ["unexpected_field"]
    for name, (minimum, maximum) in fields.items():
        if name not in address:
            if name in {"governorateId", "cityArea", "street", "buildingNumber"}:
                errors[f"defaultAddress.{name}"] = ["required"]
            continue
        value = address[name]
        if not isinstance(value, str) or not minimum <= len(value) <= maximum:
            errors[f"defaultAddress.{name}"] = ["invalid_length"]
    return errors
