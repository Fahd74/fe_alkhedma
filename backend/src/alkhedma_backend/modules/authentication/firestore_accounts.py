"""Read-only account lookup needed for generic public OTP request responses."""


USER_ACCOUNTS_COLLECTION = "userAccounts"


class FirestoreAccountLookup:
    def __init__(self, db) -> None:
        self._db = db

    def email_exists(self, email: str) -> bool:
        matches = (
            self._db.collection(USER_ACCOUNTS_COLLECTION)
            .where("email", "==", email.strip().casefold())
            .limit(1)
            .get()
        )
        return bool(matches)

    def active_firebase_uid(self, email: str) -> str | None:
        matches = (
            self._db.collection(USER_ACCOUNTS_COLLECTION)
            .where("email", "==", email.strip().casefold())
            .limit(1)
            .get()
        )
        if not matches:
            return None
        data = matches[0].to_dict() or {}
        if data.get("status") != "active":
            return None
        uid = data.get("firebaseUid")
        return uid if isinstance(uid, str) and uid else None
