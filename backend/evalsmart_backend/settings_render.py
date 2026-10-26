"""Render deployment settings. Local settings and scanner code stay unchanged."""
from .settings import *  # noqa: F403

from cryptography.fernet import Fernet
from django.core.exceptions import ImproperlyConfigured

DEBUG = False
ALLOWED_HOSTS = config('ALLOWED_HOSTS', default='', cast=Csv())
_render_host = config('RENDER_EXTERNAL_HOSTNAME', default='').strip()
if _render_host and _render_host not in ALLOWED_HOSTS:
    ALLOWED_HOSTS.append(_render_host)
if not ALLOWED_HOSTS or '*' in ALLOWED_HOSTS:
    raise ImproperlyConfigured('Set an explicit ALLOWED_HOSTS or use the Render-provided hostname.')

CORS_ALLOW_ALL_ORIGINS = False
CORS_ALLOWED_ORIGINS = config('CORS_ALLOWED_ORIGINS', default='', cast=Csv())
CORS_ALLOWED_ORIGIN_REGEXES = []
CSRF_TRUSTED_ORIGINS = config('CSRF_TRUSTED_ORIGINS', default='', cast=Csv())

# Render terminates HTTPS at its proxy before forwarding to Gunicorn.
SECURE_PROXY_SSL_HEADER = ('HTTP_X_FORWARDED_PROTO', 'https')
SECURE_SSL_REDIRECT = True
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_HSTS_SECONDS = 31536000
SECURE_HSTS_INCLUDE_SUBDOMAINS = False
SECURE_HSTS_PRELOAD = False

if DATABASES['default']['ENGINE'] == 'django.db.backends.postgresql':
    DATABASES['default'].setdefault('OPTIONS', {})['sslmode'] = 'require'

STORAGES = {
    'default': {'BACKEND': 'django.core.files.storage.FileSystemStorage'},
    'staticfiles': {'BACKEND': 'whitenoise.storage.CompressedManifestStaticFilesStorage'},
}
MEDIA_ROOT = Path(config('MEDIA_ROOT', default=str(BASE_DIR / 'media')))
ROOT_URLCONF = 'evalsmart_backend.urls_render'

# Fail early for a missing/malformed key; never create a new key on deployment.
ANSWER_KEY_ENCRYPTION_KEYS = config('ANSWER_KEY_ENCRYPTION_KEYS', default='').strip()
try:
    if not ANSWER_KEY_ENCRYPTION_KEYS:
        raise ValueError('missing key')
    for _key in ANSWER_KEY_ENCRYPTION_KEYS.split(','):
        Fernet(_key.strip())
except (ValueError, TypeError) as exc:
    raise ImproperlyConfigured('Set the existing ANSWER_KEY_ENCRYPTION_KEYS for this database.') from exc

_backend_origin = config('RENDER_EXTERNAL_URL', default='').rstrip('/')
PASSWORD_RESET_BASE_URL = config('PASSWORD_RESET_BASE_URL', default=_backend_origin)
if not PASSWORD_RESET_BASE_URL.startswith('https://'):
    raise ImproperlyConfigured('PASSWORD_RESET_BASE_URL must be the HTTPS backend origin.')

# Production must not print reset links or account credentials into console logs.
EMAIL_BACKEND = config('EMAIL_BACKEND', default='accounts.gmail_backend.EmailBackend')

if EMAIL_BACKEND == 'accounts.gmail_backend.EmailBackend':
    if not all((GMAIL_API_CLIENT_ID, GMAIL_API_CLIENT_SECRET, GMAIL_API_REFRESH_TOKEN, GMAIL_API_SENDER)):
        raise ImproperlyConfigured('Configure Gmail API credentials in Render Environment before deployment.')
    if DEFAULT_FROM_EMAIL.casefold() != GMAIL_API_SENDER.casefold():
        raise ImproperlyConfigured('DEFAULT_FROM_EMAIL must match GMAIL_API_SENDER.')

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {
        "console_errors": {
            "class": "logging.StreamHandler",
            "level": "ERROR",
        },
        "console_info": {
            "class": "logging.StreamHandler",
            "level": "INFO",
        },
    },
    "loggers": {
        "django.request": {
            "handlers": ["console_errors"],
            "level": "ERROR",
            "propagate": False,
        },
        # One line per final scan, e.g. "academic scan ok processing_ms=840".
        "optiq.scan_timing": {
            "handlers": ["console_info"],
            "level": "INFO",
            "propagate": False,
        },
        "optiq.documents": {
            "handlers": ["console_info"],
            "level": "WARNING",
            "propagate": False,
        },
    },
}
