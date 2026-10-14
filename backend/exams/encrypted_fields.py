"""Authenticated encryption for answer keys stored in PostgreSQL/SQLite.

Application code sees the same str/dict values as before. Raw SQL and database
backups contain ciphertext. The key must live outside the database and APK.
Do not remove this module: historical migrations import these field classes.
"""
import json

from cryptography.fernet import Fernet, InvalidToken, MultiFernet
from decouple import config
from django import forms
from django.conf import settings
from django.core.exceptions import FieldError, ImproperlyConfigured, ValidationError
from django.db import models

PREFIX = 'optiq-ak:v1:'


class AnswerKeyDecryptionError(ValueError):
    """Missing, damaged or foreign ciphertext; never silently grade against it."""


def answer_key_cipher():
    raw = getattr(settings, 'ANSWER_KEY_ENCRYPTION_KEYS', None)
    if raw is None:
        raw = config('ANSWER_KEY_ENCRYPTION_KEYS', default='')
    values = raw.split(',') if isinstance(raw, str) else raw
    if not isinstance(values, (list, tuple)) or not values:
        raise ImproperlyConfigured('Set ANSWER_KEY_ENCRYPTION_KEYS before using answer keys or running migrations.')
    try:
        keys = [Fernet(value.strip()) for value in values]
    except (ValueError, TypeError, AttributeError):
        raise ImproperlyConfigured('ANSWER_KEY_ENCRYPTION_KEYS must contain comma-separated Fernet keys.') from None
    return MultiFernet(keys)


def encrypt_value(value, context):
    payload = json.dumps({'v': 1, 'context': context, 'value': value},
                         ensure_ascii=False, separators=(',', ':'), allow_nan=False)
    return PREFIX + answer_key_cipher().encrypt(payload.encode('utf-8')).decode('ascii')


def decrypt_value(value, context):
    if not isinstance(value, str) or not value.startswith(PREFIX):
        raise AnswerKeyDecryptionError('Unencrypted answer key found. Complete the answer-key encryption migration.')
    try:
        payload = json.loads(answer_key_cipher().decrypt(value[len(PREFIX):].encode('ascii')))
        if not isinstance(payload, dict) or payload.get('v') != 1 or payload.get('context') != context or 'value' not in payload:
            raise ValueError
        return payload['value']
    except (InvalidToken, UnicodeError, ValueError, TypeError):
        raise AnswerKeyDecryptionError('Answer key could not be decrypted. Check the encryption key and database integrity.') from None


class _EncryptedFieldMixin:
    @property
    def encryption_context(self):
        return f'{self.model._meta.label_lower}.{self.name}'

    def get_lookup(self, lookup_name):
        # Randomized ciphertext cannot support equality/search lookups. Fail
        # explicitly instead of returning misleading empty query results.
        if lookup_name != 'isnull':
            raise FieldError('Answer-key fields cannot be filtered in SQL. Load an authorized exam and compare in Python.')
        return super().get_lookup(lookup_name)


class EncryptedAnswerField(_EncryptedFieldMixin, models.TextField):
    """Text storage with the existing A/B/C/D choices and model validation."""
    def get_prep_value(self, value):
        if value is None:
            return None
        return encrypt_value(super().get_prep_value(value), self.encryption_context)

    def from_db_value(self, value, expression, connection):
        if value is None:
            return None
        decoded = decrypt_value(value, self.encryption_context)
        if not isinstance(decoded, str):
            raise AnswerKeyDecryptionError('Unexpected answer-key value type.')
        return decoded


class EncryptedAnswerKeyField(_EncryptedFieldMixin, models.TextField):
    """Admission answer-key dictionaries serialized inside authenticated tokens."""
    def to_python(self, value):
        if value is None or isinstance(value, dict):
            return value
        try:
            decoded = json.loads(value)
        except (ValueError, TypeError):
            raise ValidationError('Answer key must be a JSON object.') from None
        if not isinstance(decoded, dict):
            raise ValidationError('Answer key must be a JSON object.')
        return decoded

    def get_prep_value(self, value):
        if value is None:
            return None
        return encrypt_value(self.to_python(value), self.encryption_context)

    def from_db_value(self, value, expression, connection):
        if value is None:
            return None
        decoded = decrypt_value(value, self.encryption_context)
        if not isinstance(decoded, dict):
            raise AnswerKeyDecryptionError('Unexpected admission answer-key value type.')
        return decoded

    def formfield(self, **kwargs):
        return super().formfield(form_class=forms.JSONField, **kwargs)

    def value_to_string(self, obj):
        return json.dumps(self.value_from_object(obj))
