"""Brevo transactional email adapter for authentication OTP messages."""

from __future__ import annotations

import json
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from alkhedma_backend.modules.authentication.otp import OtpPurpose


BREVO_SEND_URL = "https://api.brevo.com/v3/smtp/email"


class EmailDeliveryError(Exception):
    """Provider failure with a safe message that excludes response contents."""


class BrevoEmailProvider:
    def __init__(
        self,
        *,
        api_key: str,
        sender_email: str,
        sender_name: str = "Home Services Marketplace",
        timeout_seconds: float = 10,
    ) -> None:
        if not api_key.strip() or not sender_email.strip():
            raise ValueError("Brevo API key and sender email are required")
        self._api_key = api_key
        self._sender_email = sender_email
        self._sender_name = sender_name
        self._timeout_seconds = timeout_seconds

    def send_otp(self, recipient: str, code: str, purpose: OtpPurpose) -> str | None:
        if len(code) != 6 or not code.isdigit():
            raise ValueError("OTP must contain six decimal digits")
        if not recipient.strip():
            raise ValueError("Recipient email is required")

        purpose_label = (
            "email verification"
            if purpose is OtpPurpose.EMAIL_VERIFICATION
            else "password reset"
        )
        payload = {
            "sender": {"email": self._sender_email, "name": self._sender_name},
            "to": [{"email": recipient}],
            "subject": "Home Services Marketplace verification code",
            "textContent": (
                f"Your {purpose_label} code is {code}. "
                "It expires in five minutes. If you did not request it, ignore this email."
            ),
        }
        request = Request(
            BREVO_SEND_URL,
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "accept": "application/json",
                "api-key": self._api_key,
                "content-type": "application/json",
            },
            method="POST",
        )
        try:
            with urlopen(request, timeout=self._timeout_seconds) as response:
                result: Any = json.loads(response.read().decode("utf-8"))
                message_id = result.get("messageId") if isinstance(result, dict) else None
                return message_id if isinstance(message_id, str) else None
        except HTTPError as error:
            raise EmailDeliveryError(f"Brevo rejected OTP email (HTTP {error.code})") from None
        except (URLError, TimeoutError, OSError, ValueError):
            raise EmailDeliveryError("Brevo OTP email delivery failed") from None
