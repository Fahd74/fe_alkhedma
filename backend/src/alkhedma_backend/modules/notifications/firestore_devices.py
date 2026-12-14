"""Firestore persistence for one device registration per app installation."""

from __future__ import annotations

from datetime import datetime, timezone

from firebase_admin import firestore


class DeviceOwnedByAnotherAccount(Exception):
    """The installation is active for another account and cannot be re-bound."""


class DeviceRegistrationNotFound(Exception):
    """The caller has no current registration for this installation."""


class FirestoreDeviceRegistrationStore:
    COLLECTION = "deviceRegistrations"

    def __init__(self, db) -> None:
        self._db = db

    def _document(self, device_id: str):
        return self._db.collection(self.COLLECTION).document(device_id)

    def register(self, account_id: str, device_id: str, fcm_token: str, now: datetime | None = None) -> dict:
        """Register or refresh this installation's token for the authenticated account.

        A live installation may not be silently re-bound to another account. An
        installation that was deactivated on logout is reactivated for its new
        account, which keeps one record per installation while allowing a
        legitimate account switch on the same device.
        """
        timestamp = now or datetime.now(timezone.utc)
        document = self._document(device_id)
        transaction = self._db.transaction()

        @firestore.transactional
        def run(tx):
            snapshot = document.get(transaction=tx)
            current = snapshot.to_dict() if snapshot.exists else None
            if current is not None and current.get("accountId") != account_id and current.get("active"):
                raise DeviceOwnedByAnotherAccount()
            data = {
                "deviceRegistrationId": device_id,
                "deviceId": device_id,
                "accountId": account_id,
                "fcmToken": fcm_token,
                "active": True,
                "createdAt": (current or {}).get("createdAt", timestamp),
                "updatedAt": timestamp,
            }
            tx.set(document, data)
            return {"deviceId": device_id, "active": True}

        return run(transaction)

    def deactivate(self, account_id: str, device_id: str, now: datetime | None = None) -> dict:
        timestamp = now or datetime.now(timezone.utc)
        document = self._document(device_id)
        transaction = self._db.transaction()

        @firestore.transactional
        def run(tx):
            snapshot = document.get(transaction=tx)
            current = snapshot.to_dict() if snapshot.exists else None
            if current is None or current.get("accountId") != account_id:
                raise DeviceRegistrationNotFound()
            data = {
                **current,
                "active": False,
                "updatedAt": timestamp,
                "deactivatedAt": timestamp,
            }
            tx.set(document, data)
            return {"deviceId": device_id, "active": False}

        return run(transaction)

    def list_active(self, account_id: str) -> list[dict]:
        snapshots = self._db.collection(self.COLLECTION).where("accountId", "==", account_id).get()
        active = []
        for snapshot in snapshots:
            data = snapshot.to_dict() or {}
            if data.get("active") is True and isinstance(data.get("fcmToken"), str):
                active.append({"deviceId": data.get("deviceId", snapshot.id), "fcmToken": data["fcmToken"]})
        active.sort(key=lambda item: item["deviceId"])
        return active
