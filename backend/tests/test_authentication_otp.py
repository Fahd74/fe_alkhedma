from datetime import datetime, timedelta, timezone

import pytest

from alkhedma_backend.modules.authentication.otp import (
    OTP_MAX_SENDS_PER_HOUR,
    OTP_MAX_ATTEMPTS,
    OTP_RESEND_DELAY,
    OTP_VALIDITY,
    OtpChallenge,
    OtpIssueDecision,
    OtpPurpose,
    OtpVerificationResult,
    create_otp,
    can_issue_otp,
    digest_otp,
    otp_retry_after_seconds,
)


PEPPER = "test-only-pepper"
NOW = datetime(2026, 12, 10, 12, 0, tzinfo=timezone.utc)


def challenge(otp="012345", purpose=OtpPurpose.EMAIL_VERIFICATION):
    return OtpChallenge.issue(
        email=" Test@Example.com ",
        purpose=purpose,
        otp=otp,
        pepper=PEPPER,
        now=NOW,
    )


def test_otp_generation_is_six_decimal_digits():
    assert all(len(code := create_otp()) == 6 and code.isdigit() for _ in range(100))


def test_digest_is_bound_to_email_and_purpose():
    digest = digest_otp("123456", "person@example.com", OtpPurpose.EMAIL_VERIFICATION, PEPPER)

    assert digest != digest_otp("123456", "other@example.com", OtpPurpose.EMAIL_VERIFICATION, PEPPER)
    assert digest != digest_otp("123456", "person@example.com", OtpPurpose.PASSWORD_RESET, PEPPER)
    assert digest != "123456"


def test_valid_code_is_single_use_and_normalizes_email():
    item = challenge()

    assert item.email == "test@example.com"
    assert item.verify("012345", pepper=PEPPER, now=NOW) is OtpVerificationResult.VALID
    assert item.verify("012345", pepper=PEPPER, now=NOW) is OtpVerificationResult.USED


def test_wrong_code_counts_attempts_and_exhausts_at_limit():
    item = challenge()

    for _ in range(OTP_MAX_ATTEMPTS - 1):
        assert item.verify("999999", pepper=PEPPER, now=NOW) is OtpVerificationResult.INVALID

    assert item.verify("999999", pepper=PEPPER, now=NOW) is OtpVerificationResult.EXHAUSTED
    assert item.verify("012345", pepper=PEPPER, now=NOW) is OtpVerificationResult.EXHAUSTED


def test_expired_code_is_rejected_at_expiry_boundary():
    item = challenge()

    assert item.verify(
        "012345", pepper=PEPPER, now=NOW + OTP_VALIDITY
    ) is OtpVerificationResult.EXPIRED


def test_distinct_purpose_challenge_rejects_the_other_purpose_code():
    item = challenge(otp="999999", purpose=OtpPurpose.PASSWORD_RESET)

    assert item.verify("012345", pepper=PEPPER, now=NOW) is OtpVerificationResult.INVALID
    assert OTP_RESEND_DELAY == timedelta(seconds=60)
    assert OTP_MAX_SENDS_PER_HOUR == 5


def test_missing_pepper_is_rejected():
    with pytest.raises(ValueError, match="OTP pepper is required"):
        digest_otp("123456", "person@example.com", OtpPurpose.EMAIL_VERIFICATION, "")


def test_naive_timestamp_is_rejected():
    with pytest.raises(ValueError, match="must include a timezone"):
        OtpChallenge.issue(
            email="person@example.com",
            purpose=OtpPurpose.EMAIL_VERIFICATION,
            otp="123456",
            pepper=PEPPER,
            now=datetime(2026, 12, 10, 12, 0),
        )


def test_resend_cooldown_and_hourly_limit_are_applied():
    assert can_issue_otp([NOW], now=NOW + timedelta(seconds=59)) is OtpIssueDecision.RESEND_TOO_SOON
    assert can_issue_otp([NOW], now=NOW + OTP_RESEND_DELAY) is OtpIssueDecision.ALLOWED
    recent_sends = [NOW - timedelta(minutes=10 * index) for index in range(5)]
    assert (
        can_issue_otp(recent_sends, now=NOW + timedelta(seconds=60))
        is OtpIssueDecision.HOURLY_LIMIT_REACHED
    )
    assert (
        can_issue_otp(recent_sends, now=NOW + timedelta(hours=1))
        is OtpIssueDecision.ALLOWED
    )


def test_retry_after_is_remaining_cooldown_or_oldest_hourly_send_expiry():
    assert otp_retry_after_seconds(
        [NOW], OtpIssueDecision.RESEND_TOO_SOON, now=NOW + timedelta(seconds=59)
    ) == 1

    recent_sends = [NOW - timedelta(minutes=10 * index) for index in range(5)]
    assert otp_retry_after_seconds(
        recent_sends,
        OtpIssueDecision.HOURLY_LIMIT_REACHED,
        now=NOW + timedelta(minutes=1),
    ) == 19 * 60


def test_retry_after_rounds_up_partial_second():
    assert otp_retry_after_seconds(
        [NOW],
        OtpIssueDecision.RESEND_TOO_SOON,
        now=NOW + timedelta(seconds=59, milliseconds=500),
    ) == 1
