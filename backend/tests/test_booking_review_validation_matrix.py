"""Business DTO boundary matrix for Booking and Reviews."""

import pytest

from alkhedma_backend.application.booking import (
    BookingValidationError,
    validate_booking_lifecycle_command,
    validate_negotiation_command,
)
from alkhedma_backend.application.reviews import (
    ReviewValidationError,
    _validate_reply,
    _validate_review,
)


@pytest.mark.parametrize('version', [None, 0, -1, True, 1.5, '1'])
@pytest.mark.parametrize(('kind', 'fields'), [
    ('clarification_create', {'text': 'Describe the issue'}),
    ('clarification_response', {'text': 'The tap leaks'}),
    ('reject', {'reasonCode': 'other'}),
    ('cancel', {'reasonCode': 'noLongerNeedService'}),
    ('status', {'status': 'inProgress'}),
])
def test_lifecycle_requires_positive_integer_version(kind, fields, version):
    with pytest.raises(BookingValidationError) as error:
        validate_booking_lifecycle_command(kind, {**fields, 'expectedVersion': version})
    assert 'expectedVersion' in error.value.field_errors


@pytest.mark.parametrize('version', [None, 0, -1, True, 1.5, '1'])
def test_offer_requires_positive_integer_version(version):
    with pytest.raises(BookingValidationError) as error:
        validate_negotiation_command('offer_create', {
            'expectedVersion': version, 'amountPiastres': 30000,
        })
    assert 'expectedVersion' in error.value.field_errors


@pytest.mark.parametrize(('kind', 'maximum'), [
    ('clarification_create', 3), ('clarification_response', 1),
])
def test_clarification_media_count_and_text_boundaries(kind, maximum):
    ids = [f'asset-{i}' for i in range(maximum)]
    result = validate_booking_lifecycle_command(kind, {
        'expectedVersion': 1, 'text': 'x' * 1000, 'mediaAssetIds': ids,
    })
    assert result['mediaAssetIds'] == ids
    for fields, field in [
        ({'mediaAssetIds': ids + ['extra']}, 'mediaAssetIds'),
        ({'mediaAssetIds': ['same', 'same']}, 'mediaAssetIds'),
        ({'text': 'x' * 1001}, 'text'),
        ({'text': '  '}, 'body'),
    ]:
        with pytest.raises(BookingValidationError) as error:
            validate_booking_lifecycle_command(kind, {'expectedVersion': 1, **fields})
        assert field in error.value.field_errors


@pytest.mark.parametrize('rating', [1, 5])
def test_review_accepts_rating_and_comment_boundaries(rating):
    _validate_review({'rating': rating, 'comment': 'x' * 1000})
    _validate_review({'rating': rating})


@pytest.mark.parametrize('rating', [0, 6, True, 2.5, '5', None])
def test_review_rejects_invalid_ratings(rating):
    with pytest.raises(ReviewValidationError) as error:
        _validate_review({'rating': rating})
    assert 'rating' in error.value.field_errors


@pytest.mark.parametrize('body', [{'rating': 5, 'comment': 'x' * 1001}, {'rating': 5, 'comment': None}])
def test_review_rejects_invalid_comment(body):
    with pytest.raises(ReviewValidationError) as error:
        _validate_review(body)
    assert 'comment' in error.value.field_errors


def test_reply_text_boundaries():
    for text in ('x', 'x' * 1000):
        _validate_reply({'text': text})
    for text in ('', 'x' * 1001, None):
        with pytest.raises(ReviewValidationError) as error:
            _validate_reply({'text': text})
        assert 'text' in error.value.field_errors
