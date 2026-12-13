"""Load the canonical, versioned catalogue shared with the Flutter app."""

from __future__ import annotations

import json
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
from typing import Any


_CATALOGUE_PATH = (
    Path(__file__).resolve().parents[3]
    / "shared"
    / "reference_data"
    / "catalogue.v1.json"
)
_EXPECTED_COUNTS = {"serviceCategories": 10, "governorates": 27}


@dataclass(frozen=True)
class ReferenceItem:
    id: str
    name: str


@dataclass(frozen=True)
class ReferenceCatalogue:
    version: int
    service_categories: tuple[ReferenceItem, ...]
    governorates: tuple[ReferenceItem, ...]


def _parse_items(payload: Any, key: str) -> tuple[ReferenceItem, ...]:
    if not isinstance(payload, list) or len(payload) != _EXPECTED_COUNTS[key]:
        raise ValueError(
            f"Reference catalogue field '{key}' must contain "
            f"{_EXPECTED_COUNTS[key]} entries"
        )

    items: list[ReferenceItem] = []
    for item in payload:
        if not isinstance(item, dict):
            raise ValueError(f"Reference catalogue field '{key}' has an invalid item")
        item_id = item.get("id")
        name = item.get("name")
        if not isinstance(item_id, str) or not item_id.strip():
            raise ValueError(f"Reference catalogue field '{key}' has an invalid id")
        if not isinstance(name, str) or not name.strip():
            raise ValueError(f"Reference catalogue field '{key}' has an invalid name")
        items.append(ReferenceItem(id=item_id, name=name))

    if len({item.id for item in items}) != len(items):
        raise ValueError(f"Reference catalogue field '{key}' contains duplicate ids")
    return tuple(items)


@lru_cache(maxsize=1)
def load_reference_catalogue() -> ReferenceCatalogue:
    """Load and validate the shared catalogue once per process.

    The path is resolved from this package so local and repository-based hosted
    deployments use the same checked-in JSON file as the Flutter asset bundle.
    """
    with _CATALOGUE_PATH.open(encoding="utf-8") as catalogue_file:
        payload = json.load(catalogue_file)

    if (
        not isinstance(payload, dict)
        or type(payload.get("version")) is not int
        or payload.get("version") != 1
    ):
        raise ValueError("Unsupported or invalid reference catalogue version")

    return ReferenceCatalogue(
        version=1,
        service_categories=_parse_items(payload.get("serviceCategories"), "serviceCategories"),
        governorates=_parse_items(payload.get("governorates"), "governorates"),
    )
