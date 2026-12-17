"""Small transactional Firestore fake used by backend unit tests."""

from __future__ import annotations

from copy import deepcopy

from firebase_admin import firestore


class Snapshot:
    def __init__(self, db, key):
        self._db = db
        self.key = key
        self.id = key[1]
        self.reference = DocumentReference(db, key)
        self.exists = key in db.documents

    def to_dict(self):
        value = self._db.documents.get(self.key)
        return deepcopy(value) if value is not None else None


class DocumentReference:
    def __init__(self, db, key):
        self._db = db
        self.key = key
        self.id = key[1]

    def get(self, transaction=None):
        return Snapshot(self._db, self.key)

    def set(self, value, merge=False):
        if merge and self.key in self._db.documents:
            self._db.documents[self.key] = {**self._db.documents[self.key], **deepcopy(value)}
        else:
            self._db.documents[self.key] = deepcopy(value)

    def update(self, value):
        if self.key not in self._db.documents:
            raise RuntimeError("document does not exist")
        updated = self._db.documents[self.key]
        for field, field_value in value.items():
            if field_value is firestore.DELETE_FIELD:
                updated.pop(field, None)
            else:
                updated[field] = deepcopy(field_value)

    def delete(self):
        self._db.documents.pop(self.key, None)


class Query:
    def __init__(self, db, collection, filters=(), limit_count=None):
        self._db = db
        self._collection = collection
        self._filters = tuple(filters)
        self._limit_count = limit_count

    def where(self, field=None, operator=None, expected=None, filter=None):
        if filter is not None:
            field, operator, expected = filter.field_path, filter.op_string, filter.value
        if operator != "==":
            raise NotImplementedError(operator)
        return Query(
            self._db,
            self._collection,
            self._filters + ((field, expected),),
            self._limit_count,
        )

    def limit(self, count):
        return Query(self._db, self._collection, self._filters, count)

    def get(self, transaction=None):
        matches = []
        for key, value in self._db.documents.items():
            if key[0] != self._collection:
                continue
            if all(value.get(field) == expected for field, expected in self._filters):
                matches.append(Snapshot(self._db, key))
        if self._limit_count is not None:
            matches = matches[: self._limit_count]
        return matches

    def stream(self):
        return iter(self.get())


class Collection(Query):
    def document(self, document_id):
        return DocumentReference(self._db, (self._collection, document_id))


class Transaction:
    def __init__(self, db):
        self._db = db
        self._writes = []

    def set(self, reference, value, merge=False):
        self._writes.append(("set", reference.key, deepcopy(value)))

    def update(self, reference, value):
        self._writes.append(("update", reference.key, deepcopy(value)))

    def delete(self, reference):
        self._writes.append(("delete", reference.key, None))

    def commit(self):
        candidate = deepcopy(self._db.documents)
        for operation, key, value in self._writes:
            if operation == "delete":
                candidate.pop(key, None)
            elif operation == "set":
                candidate[key] = deepcopy(value)
            else:
                if key not in candidate:
                    raise RuntimeError("document does not exist")
                updated = candidate[key]
                for field, field_value in value.items():
                    if field_value is firestore.DELETE_FIELD:
                        updated.pop(field, None)
                    else:
                        updated[field] = deepcopy(field_value)
        self._db.documents = candidate


class FakeFirestore:
    def __init__(self, documents=None):
        self.documents = deepcopy(documents or {})
        self.transactions = []

    def collection(self, name):
        return Collection(self, name)

    def transaction(self):
        transaction = Transaction(self)
        self.transactions.append(transaction)
        return transaction


def install_transactional_fake(monkeypatch):
    def transactional(callback):
        def execute(transaction):
            result = callback(transaction)
            transaction.commit()
            return result
        return execute

    monkeypatch.setattr(firestore, "transactional", transactional)
