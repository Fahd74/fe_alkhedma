"""Lazy Firebase Admin SDK setup for trusted Backend operations."""

from __future__ import annotations

import firebase_admin
from firebase_admin import auth, firestore


class FirebaseIdentityError(Exception):
    """Safe Firebase identity-operation failure without provider diagnostics."""


class FirebaseTokenError(FirebaseIdentityError):
    """A client-supplied Firebase token is invalid, expired, or revoked."""


class FirebaseIdentityProvider:
    def __init__(self, project_id: str | None = None) -> None:
        self._app = get_firebase_app(project_id)

    def verify_id_token(self, token: str) -> dict:
        try:
            return auth.verify_id_token(token, app=self._app, check_revoked=True)
        except Exception:
            raise FirebaseTokenError("Firebase ID token could not be verified") from None

    def verify_registration_identity(self, token: str) -> tuple[str, str]:
        claims = self.verify_id_token(token)
        uid = claims.get("uid")
        email = claims.get("email")
        if not isinstance(uid, str) or not uid or not isinstance(email, str) or not email:
            raise FirebaseTokenError("Firebase identity is missing required account data")
        return uid, email


def get_firebase_app(project_id: str | None = None):
    try:
        return firebase_admin.get_app()
    except ValueError:
        options = {"projectId": project_id} if project_id else None
        return firebase_admin.initialize_app(options=options)


def get_auth_client(project_id: str | None = None):
    return auth, get_firebase_app(project_id)


def get_firestore_client(project_id: str | None = None):
    return firestore.client(app=get_firebase_app(project_id))
