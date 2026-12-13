"""Load the shared, versioned service and governorate catalogue."""

from __future__ import annotations

import json
from functools import lru_cache
from pathlib import Path


@lru_cache(maxsize=1)
def catalogue() -> dict:
    path = Path(__file__).resolve().parents[5] / "shared" / "reference_data" / "catalogue.v1.json"
    with path.open(encoding="utf-8") as source:
        value = json.load(source)
    if not isinstance(value, dict) or not isinstance(value.get("serviceCategories"), list) or not isinstance(value.get("governorates"), list):
        raise RuntimeError("The shared reference catalogue is invalid")
    return value


def service_category_ids() -> set[str]:
    return {item["id"] for item in catalogue()["serviceCategories"] if isinstance(item, dict) and isinstance(item.get("id"), str)}


def governorate_ids() -> set[str]:
    return {item["id"] for item in catalogue()["governorates"] if isinstance(item, dict) and isinstance(item.get("id"), str)}


def governorate_order() -> list[str]:
    return [item["id"] for item in catalogue()["governorates"] if isinstance(item, dict) and isinstance(item.get("id"), str)]
