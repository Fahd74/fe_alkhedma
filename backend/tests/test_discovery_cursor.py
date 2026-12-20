"""Opaque Discovery cursor integrity and query-context binding."""

import pytest

from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec


def test_cursor_is_opaque_signed_and_bound_to_filter_and_sort_context():
    codec = DiscoveryCursorCodec(b"c" * 32)
    context = {"kind": "provider-search", "governorateId": "gov-cairo", "sortBy": "rating"}
    cursor = codec.encode("provider-1_gov-cairo", context)

    assert "provider-1" not in cursor
    assert codec.decode(cursor, context) == "provider-1_gov-cairo"
    with pytest.raises(ValueError, match="invalid_cursor"):
        codec.decode(cursor, {**context, "sortBy": "startingPrice"})
    with pytest.raises(ValueError, match="invalid_cursor"):
        codec.decode(cursor[:-2] + "aa", context)


def test_search_cursor_carries_sort_values_and_rejects_legacy_cursor():
    codec = DiscoveryCursorCodec(b"c" * 32)
    context = {"kind": "provider-search", "governorateId": "gov-cairo", "sortBy": "rating"}
    cursor = codec.encode_search("provider-1_gov-cairo", [True, 4.5], context)
    assert codec.decode_search(cursor, context) == ("provider-1_gov-cairo", [True, 4.5])

    legacy = codec.encode("provider-1_gov-cairo", context)
    with pytest.raises(ValueError, match="invalid_cursor"):
        codec.decode_search(legacy, context)
