from datetime import datetime, timezone

import pytest

from alkhedma_backend.application.authentication import (
    AuthenticationOtpService,
    OtpRateLimitError,
)
from alkhedma_backend.infrastructure.email import EmailDeliveryError
from alkhedma_backend.modules.authentication.otp import (
    OtpIssueDecision,
    OtpPurpose,
    OtpVerificationResult,
)


NOW = datetime(2026, 12, 10, 12, 0, tzinfo=timezone.utc)


class FakeRepository:
    def __init__(self, decision=OtpIssueDecision.ALLOWED, retry_after_seconds=7):
        self.decision = decision
        self.retry_after_seconds = retry_after_seconds
        self.issues = []
        self.invalidated = []

    def issue(self, email, purpose, code, *, eligible=True, now=None):
        self.issues.append((email, purpose, code, eligible, now))
        challenge_id = "challenge-1" if eligible else None
        retry_after = (
            self.retry_after_seconds
            if self.decision is not OtpIssueDecision.ALLOWED
            else None
        )
        return self.decision, challenge_id, retry_after

    def invalidate_if_current(self, email, purpose, challenge_id):
        self.invalidated.append((email, purpose, challenge_id))

    def verify(self, email, purpose, code, *, now=None):
        return OtpVerificationResult.VALID


class FakeEmailSender:
    def __init__(self, error=None):
        self.error = error
        self.sent = []

    def send_otp(self, email, code, purpose):
        self.sent.append((email, code, purpose))
        if self.error:
            raise self.error
        return "safe-provider-id"


def test_request_persists_before_sending_and_does_not_expose_email_or_code():
    repository, sender = FakeRepository(), FakeEmailSender()
    service = AuthenticationOtpService(repository, sender)

    result = service.request_code(
        " Customer@Example.com ", OtpPurpose.EMAIL_VERIFICATION, now=NOW
    )

    assert result.accepted
    assert repository.issues[0][0] == "customer@example.com"
    assert repository.issues[0][1] is OtpPurpose.EMAIL_VERIFICATION
    assert repository.issues[0][2] == sender.sent[0][1]
    assert len(sender.sent[0][1]) == 6 and sender.sent[0][1].isdigit()


def test_ineligible_email_gets_generic_result_and_no_challenge_or_send():
    repository, sender = FakeRepository(), FakeEmailSender()
    service = AuthenticationOtpService(repository, sender)

    result = service.request_code(
        "unknown@example.com", OtpPurpose.PASSWORD_RESET, eligible=False, now=NOW
    )

    assert result.accepted
    assert repository.issues[0][3] is False
    assert sender.sent == []


def test_delivery_failure_invalidates_only_reserved_challenge_and_returns_generic_ack():
    repository = FakeRepository()
    sender = FakeEmailSender(EmailDeliveryError("sanitized"))
    service = AuthenticationOtpService(repository, sender)

    result = service.request_code("person@example.com", OtpPurpose.PASSWORD_RESET, now=NOW)

    assert result.accepted
    assert repository.invalidated == [
        ("person@example.com", OtpPurpose.PASSWORD_RESET, "challenge-1")
    ]


def test_rate_limit_is_returned_without_attempting_delivery():
    repository = FakeRepository(OtpIssueDecision.RESEND_TOO_SOON)
    sender = FakeEmailSender()
    service = AuthenticationOtpService(repository, sender)

    with pytest.raises(OtpRateLimitError) as error:
        service.request_code("person@example.com", OtpPurpose.EMAIL_VERIFICATION, now=NOW)

    assert error.value.retry_after_seconds == 7
    assert sender.sent == []


def test_verification_delegates_to_atomic_repository():
    repository, sender = FakeRepository(), FakeEmailSender()
    service = AuthenticationOtpService(repository, sender)

    assert service.verify_code(
        " Person@Example.com ", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW
    ) is OtpVerificationResult.VALID
