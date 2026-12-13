"""Provider Management command validation and normalization."""

from __future__ import annotations

import re

from alkhedma_backend.modules.provider_management.reference_data import (
    governorate_ids,
    service_category_ids,
)

_TIME = re.compile(r"^(?:[01][0-9]|2[0-3]):[0-5][0-9]$")


class ProviderValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Provider request validation failed")
        self.field_errors = field_errors


def validate_service(body: object) -> dict:
    errors: dict[str, list[str]] = {}
    if not isinstance(body, dict):
        raise ProviderValidationError({"body": ["invalid_object"]})
    if set(body) != {"serviceCategoryId", "startingPricePiastres"}:
        errors["body"] = ["required_or_unexpected_field"]
    category = body.get("serviceCategoryId")
    if not isinstance(category, str) or category not in service_category_ids():
        errors["serviceCategoryId"] = ["unknown_service_category"]
    price = body.get("startingPricePiastres")
    if isinstance(price, bool) or not isinstance(price, int) or price < 30000:
        errors["startingPricePiastres"] = ["minimum_30000_piastres"]
    if errors:
        raise ProviderValidationError(errors)
    return {"serviceCategoryId": category, "startingPricePiastres": price}


def validate_coverage(body: object) -> list[str]:
    errors: dict[str, list[str]] = {}
    if not isinstance(body, dict):
        raise ProviderValidationError({"body": ["invalid_object"]})
    if set(body) != {"governorateIds"}:
        errors["body"] = ["required_or_unexpected_field"]
    ids = body.get("governorateIds")
    if not isinstance(ids, list) or not 1 <= len(ids) <= 27:
        errors["governorateIds"] = ["one_to_27_required"]
    elif any(not isinstance(item, str) for item in ids):
        errors["governorateIds"] = ["invalid_governorate_id"]
    else:
        if len(ids) != len(set(ids)):
            errors["governorateIds"] = ["duplicates_not_allowed"]
        if any(item not in governorate_ids() for item in ids):
            errors["governorateIds"] = ["unknown_governorate"]
    if errors:
        raise ProviderValidationError(errors)
    return list(ids)


def validate_schedule(body: object) -> dict:
    errors: dict[str, list[str]] = {}
    if not isinstance(body, dict):
        raise ProviderValidationError({"body": ["invalid_object"]})
    if set(body) != {"workingDays"}:
        errors["body"] = ["required_or_unexpected_field"]
    days = body.get("workingDays")
    if not isinstance(days, list) or not 1 <= len(days) <= 7:
        errors["workingDays"] = ["one_to_seven_required"]
        if errors:
            raise ProviderValidationError(errors)

    normalized_days = []
    seen_weekdays = set()
    shared_periods = None
    for day_index, day in enumerate(days):
        prefix = f"workingDays[{day_index}]"
        if not isinstance(day, dict) or set(day) != {"weekday", "periods"}:
            errors[prefix] = ["invalid_working_day"]
            continue
        weekday = day.get("weekday")
        if isinstance(weekday, bool) or not isinstance(weekday, int) or not 1 <= weekday <= 7:
            errors[f"{prefix}.weekday"] = ["must_be_1_to_7"]
        elif weekday in seen_weekdays:
            errors[f"{prefix}.weekday"] = ["duplicate_weekday"]
        else:
            seen_weekdays.add(weekday)

        periods = day.get("periods")
        if not isinstance(periods, list) or not periods:
            errors[f"{prefix}.periods"] = ["at_least_one_required"]
            continue

        normalized_periods = []
        for period_index, period in enumerate(periods):
            period_key = f"{prefix}.periods[{period_index}]"
            if not isinstance(period, dict) or set(period) != {"startTime", "endTime"}:
                errors[period_key] = ["invalid_period"]
                continue
            start = period.get("startTime")
            end = period.get("endTime")
            if not isinstance(start, str) or not _TIME.fullmatch(start):
                errors[f"{period_key}.startTime"] = ["invalid_time"]
                continue
            if not isinstance(end, str) or not _TIME.fullmatch(end):
                errors[f"{period_key}.endTime"] = ["invalid_time"]
                continue
            if start >= end:
                errors[period_key] = ["start_must_precede_end"]
                continue
            normalized_periods.append({"startTime": start, "endTime": end})

        normalized_periods.sort(key=lambda value: (value["startTime"], value["endTime"]))
        if any(left["endTime"] > right["startTime"] for left, right in zip(normalized_periods, normalized_periods[1:])):
            errors[f"{prefix}.periods"] = ["overlap_not_allowed"]
        if shared_periods is None:
            shared_periods = normalized_periods
        elif normalized_periods != shared_periods:
            errors[f"{prefix}.periods"] = ["periods_must_match_all_working_days"]
        if isinstance(weekday, int) and not isinstance(weekday, bool) and 1 <= weekday <= 7:
            normalized_days.append({"weekday": weekday})

    if errors:
        raise ProviderValidationError(errors)
    normalized_days.sort(key=lambda value: value["weekday"])
    return {"workingDays": normalized_days, "workingPeriods": shared_periods or []}
