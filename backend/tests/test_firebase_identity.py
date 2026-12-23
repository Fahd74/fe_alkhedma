from unittest.mock import patch

import pytest

from alkhedma_backend.infrastructure.firebase import (
    FirebaseIdentityError,
    FirebaseIdentityProvider,
)


@pytest.fixture
def provider():
    with patch("alkhedma_backend.infrastructure.firebase.get_firebase_app", return_value=object()):
        yield FirebaseIdentityProvider("test-project")


def test_registration_identity_uses_verified_token_claims(provider):
    with patch(
        "alkhedma_backend.infrastructure.firebase.auth.verify_id_token",
        return_value={"uid": "firebase-uid", "email": "person@example.test"},
    ) as verify:
        assert provider.verify_registration_identity("test-id-token") == (
            "firebase-uid",
            "person@example.test",
        )

    verify.assert_called_once_with("test-id-token", app=provider._app, check_revoked=True)


def test_registration_identity_rejects_missing_claims(provider):
    with patch(
        "alkhedma_backend.infrastructure.firebase.auth.verify_id_token",
        return_value={"uid": "firebase-uid"},
    ):
        with pytest.raises(FirebaseIdentityError, match="missing required"):
            provider.verify_registration_identity("test-id-token")
