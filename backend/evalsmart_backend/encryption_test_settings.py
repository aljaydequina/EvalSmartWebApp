"""Isolated tests: never connect to the configured deployment database."""
import os

os.environ['SECRET_KEY'] = 'tests-only-key-do-not-use-for-deployment-1234567890'
os.environ['DATABASE_URL'] = 'sqlite:///:memory:'
os.environ['DEBUG'] = 'True'

from .settings import *  # noqa: F403,E402

DATABASES = {'default': {'ENGINE': 'django.db.backends.sqlite3', 'NAME': ':memory:'}}
ALLOWED_HOSTS = ['testserver', 'localhost']
SECURE_SSL_REDIRECT = False
PASSWORD_HASHERS = ['django.contrib.auth.hashers.MD5PasswordHasher']
CACHES = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}
EMAIL_BACKEND = 'django.core.mail.backends.locmem.EmailBackend'

from cryptography.fernet import Fernet
ANSWER_KEY_ENCRYPTION_KEYS = Fernet.generate_key().decode('ascii')
