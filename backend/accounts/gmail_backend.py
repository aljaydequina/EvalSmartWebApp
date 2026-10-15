"""Django email delivery through Gmail HTTPS API; no SMTP fallback."""
import base64
import logging
import threading
from email.utils import parseaddr

from django.conf import settings
from django.core.exceptions import ImproperlyConfigured, ValidationError
from django.core.mail.backends.base import BaseEmailBackend
from django.core.validators import validate_email
from django.views.decorators.debug import sensitive_variables
from google.auth.exceptions import GoogleAuthError
from google.auth.transport.requests import AuthorizedSession
from google.oauth2.credentials import Credentials
from requests.exceptions import RequestException

logger = logging.getLogger(__name__)
SEND_SCOPE = 'https://www.googleapis.com/auth/gmail.send'
SEND_URL = 'https://gmail.googleapis.com/gmail/v1/users/me/messages/send'
TOKEN_URL = 'https://oauth2.googleapis.com/token'


class GmailDeliveryError(Exception):
    """Safe for application logs: never includes Google response bodies."""


def validate_configuration():
    required = ('GMAIL_API_CLIENT_ID', 'GMAIL_API_CLIENT_SECRET',
                'GMAIL_API_REFRESH_TOKEN', 'GMAIL_API_SENDER')
    if any(not str(getattr(settings, key, '')).strip() for key in required):
        raise ImproperlyConfigured('Gmail API credentials are incomplete. Run configure_gmail_api.py locally.')
    try:
        validate_email(settings.GMAIL_API_SENDER)
        validate_email(settings.DEFAULT_FROM_EMAIL)
    except ValidationError:
        raise ImproperlyConfigured('Configure a valid Gmail sender address.') from None
    if settings.DEFAULT_FROM_EMAIL.casefold() != settings.GMAIL_API_SENDER.casefold():
        raise ImproperlyConfigured('DEFAULT_FROM_EMAIL must match the authorized GMAIL_API_SENDER.')


class EmailBackend(BaseEmailBackend):
    def __init__(self, fail_silently=False, **kwargs):
        super().__init__(fail_silently=fail_silently, **kwargs)
        self._session = None
        self._lock = threading.RLock()
        self.timeout = getattr(settings, 'EMAIL_TIMEOUT', 15) or 15

    @sensitive_variables()
    def open(self):
        with self._lock:
            if self._session is not None:
                return False
            try:
                validate_configuration()
                credentials = Credentials(
                    token=None, token_uri=TOKEN_URL,
                    client_id=settings.GMAIL_API_CLIENT_ID,
                    client_secret=settings.GMAIL_API_CLIENT_SECRET,
                    refresh_token=settings.GMAIL_API_REFRESH_TOKEN,
                    scopes=[SEND_SCOPE],
                )
                self._session = AuthorizedSession(
                    credentials, max_refresh_attempts=1, refresh_timeout=self.timeout,
                )
            except (ImproperlyConfigured, GoogleAuthError, ValueError):
                if not self.fail_silently:
                    raise GmailDeliveryError('Gmail API is not configured correctly.') from None
                return False
            return True

    def close(self):
        with self._lock:
            if self._session is not None:
                self._session.close()
                self._session = None

    @sensitive_variables()
    def send_messages(self, email_messages):
        if not email_messages:
            return 0
        with self._lock:
            opened = self.open()
            if self._session is None:
                return 0
            sent = 0
            try:
                for message in email_messages:
                    if not message.recipients():
                        continue
                    try:
                        sent += int(self._send(message))
                    except (GmailDeliveryError, GoogleAuthError, RequestException, ValueError):
                        # No response bodies, message contents, addresses or tokens in logs.
                        logger.error('Gmail API delivery failed. Check authorization, quotas and connectivity.')
                        if not self.fail_silently:
                            raise GmailDeliveryError(
                                'Gmail API could not confirm delivery. Check authorization and Gmail Sent before retrying.'
                            ) from None
            finally:
                if opened:
                    self.close()
            return sent

    @sensitive_variables()
    def _send(self, message):
        # Check the serialized From too: extra_headers can override from_email.
        mime = message.message()
        sender = parseaddr(str(mime['From']))[1]
        if sender.casefold() != settings.GMAIL_API_SENDER.casefold():
            raise GmailDeliveryError('The message sender must match the authorized Gmail account.')
        # Django's SMTP backend carries Bcc in the envelope. Gmail API uses MIME.
        if mime.get_all('Bcc'):
            del mime['Bcc']
        if message.bcc:
            mime['Bcc'] = ', '.join(message.bcc)
        raw = base64.urlsafe_b64encode(mime.as_bytes()).decode('ascii')
        # No retry on timeouts/429/5xx: acceptance can be uncertain and retrying
        # blindly could duplicate a password or account email. Auth retries only.
        response = self._session.post(
            SEND_URL, json={'raw': raw}, timeout=self.timeout,
            allow_redirects=False,
        )
        try:
            if response.status_code != 200:
                raise GmailDeliveryError('Gmail rejected the send request.')
            payload = response.json()
            if not isinstance(payload, dict) or not payload.get('id'):
                raise GmailDeliveryError('Gmail did not return a message ID.')
            return True
        finally:
            response.close()
