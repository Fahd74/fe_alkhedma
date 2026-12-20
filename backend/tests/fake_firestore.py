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
    """Equality/array-contains filters, ordering and value cursors.

    Ordering mirrors Firestore semantics needed by Discovery: null sorts
    before numbers ascending and last descending, and the document id is
    the final tie-breaker when ordered by ``__name__``.
    """

    def __init__(
        self, db, collection, filters=(), orders=(), limit_count=None,
        start_values=None,
    ):
        self._db = db
        self._collection = collection
        self._filters = tuple(filters)
        self._orders = tuple(orders)
        self._limit_count = limit_count
        self._start_values = start_values

    def _clone(self, **changes):
        state = {
            "filters": self._filters,
            "orders": self._orders,
            "limit_count": self._limit_count,
            "start_values": self._start_values,
        }
        state.update(changes)
        return Query(self._db, self._collection, **state)

    def where(self, field=None, operator=None, expected=None, filter=None):
        if filter is not None:
            field, operator, expected = filter.field_path, filter.op_string, filter.value
        if operator not in ("==", "array_contains"):
            raise NotImplementedError(operator)
        return self._clone(filters=self._filters + ((field, operator, expected),))

    def order_by(self, field, direction):
        return self._clone(orders=self._orders + ((field, direction),))

    def limit(self, count):
        return self._clone(limit_count=count)

    def start_after(self, snapshot_or_values):
        if isinstance(snapshot_or_values, (list, tuple)):
            values = list(snapshot_or_values)
        else:
            values = [snapshot_or_values.id]
        return self._clone(start_values=values)

    def get(self, transaction=None):
        rows = [
            (key[1], value)
            for key, value in self._db.documents.items()
            if key[0] == self._collection and self._matches(value)
        ]
        rows.sort(key=lambda item: item[0])
        for field, direction in reversed(self._orders):
            reverse = direction == "DESCENDING"
            rows.sort(
                key=lambda item: self._order_value(item, field, reverse),
                reverse=reverse,
            )
        if self._start_values is not None:
            cursor_key = self._cursor_key(self._start_values)
            rows = [row for row in rows if self._row_key(row) > cursor_key]
        if self._limit_count is not None:
            rows = rows[: self._limit_count]
        return [Snapshot(self._db, (self._collection, doc_id)) for doc_id, _ in rows]

    def stream(self):
        return iter(self.get())

    def _matches(self, value):
        for field, operator, expected in self._filters:
            current = value.get(field)
            if operator == "==" and current != expected:
                return False
            if operator == "array_contains" and expected not in (current or []):
                return False
        return True

    def _row_key(self, item):
        document_id, value = item
        values = [
            document_id if field == "__name__" else value.get(field)
            for field, _ in self._orders
        ]
        return self._cursor_key(values)

    def _cursor_key(self, values):
        key = []
        for (field, direction), current in zip(self._orders, values):
            if isinstance(current, str):
                key.append((1, current))
            elif isinstance(current, bool):
                key.append((0, -float(current) if direction == "DESCENDING" else float(current)))
            elif current is None:
                key.append((0, float("inf") if direction == "DESCENDING" else float("-inf")))
            elif direction == "DESCENDING":
                key.append((0, -float(current)))
            else:
                key.append((0, float(current)))
        return tuple(key)

    @staticmethod
    def _order_value(item, field, reverse):
        document_id, value = item
        if field == "__name__":
            return document_id
        current = value.get(field)
        if current is None:
            # Firestore: null is the smallest value — first ascending,
            # last descending (the sort's reverse flag handles the rest).
            return float("-inf")
        return current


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

    def get_all(self, references):
        return [reference.get() for reference in references]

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
