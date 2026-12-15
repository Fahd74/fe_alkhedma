import json
from io import BytesIO
from unittest.mock import patch
from urllib.error import HTTPError, URLError

import pytest

from alkhedma_backend.infrastructure.email import (
    BREVO_SEND_URL,
    BrevoEmailProvider,
    EmailDeliveryError,
)
from alkhedma_backend.modules.authentication.otp import OtpPurpose


def provider():
    return BrevoEmailProvider(api_key="secret-test-key", sender_email="sender@example.test")


def test_sends_otp_through_brevo_without_returning_otp_or_api_key(capsys):
    response = BytesIO(b'{"messageId":"provider-message-1"}')
    response.status = 201

    with patch("alkhedma_backend.infrastructure.email.urlopen", return_value=response) as send:
        message_id = provider().send_otp(
            "recipient@example.test", "012345", OtpPurpose.EMAIL_VERIFICATION
        )

    request = send.call_args.args[0]
    payload = json.loads(request.data)
    assert message_id == "provider-message-1"
    assert request.full_url == BREVO_SEND_URL
    assert request.get_header("Api-key") == "secret-test-key"
    assert payload["to"] == [{"email": "recipient@example.test"}]
    assert "012345" in payload["textContent"]
    assert capsys.readouterr().out == ""


@pytest.mark.parametrize("exception", [
    HTTPError(BREVO_SEND_URL, 401, "Unauthorized", hdrs=None, fp=BytesIO(b"secret response")),
    URLError("private transport detail"),
])
def test_provider_failures_are_sanitized(exception):
    with patch("alkhedma_backend.infrastructure.email.urlopen", side_effect=exception):
        with pytest.raises(EmailDeliveryError) as raised:
            provider().send_otp("recipient@example.test", "012345", OtpPurpose.PASSWORD_RESET)

    assert "secret response" not in str(raised.value)
    assert "private transport detail" not in str(raised.value)
    assert "012345" not in str(raised.value)
    assert "secret-test-key" not in str(raised.value)


@pytest.mark.parametrize("code", ["12345", "1234567", "12A456"])
def test_rejects_invalid_otp_before_provider_call(code):
    with patch("alkhedma_backend.infrastructure.email.urlopen") as send:
        with pytest.raises(ValueError, match="six decimal digits"):
            provider().send_otp("recipient@example.test", code, OtpPurpose.EMAIL_VERIFICATION)

    send.assert_not_called()
