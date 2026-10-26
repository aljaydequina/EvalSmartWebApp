"""Small uploads kept in the application database instead of the server disk.

Render's free web services lose local files whenever they restart or spin
down, so profile photos and the school logo are stored with the other records.
"""
from django.apps import apps
from django.conf import settings
from django.core.files.base import ContentFile
from django.core.files.storage import FileSystemStorage, Storage
from django.utils.deconstruct import deconstructible


MAX_STORED_FILE_BYTES = 2 * 1024 * 1024


@deconstructible
class DatabaseFileStorage(Storage):
    # shortcut: suited to small images only; move to object storage if large
    # files are ever kept here, to avoid growing the database and its backups.
    def __init__(self, fallback_location=None):
        self.fallback_location = fallback_location

    def _rows(self):
        return apps.get_model('accounts', 'StoredFile').objects

    def _fallback(self):
        # Files saved before this storage existed stay readable while their
        # original copies remain on disk.
        return FileSystemStorage(location=self.fallback_location)

    def _save(self, name, content):
        content.seek(0)
        data = content.read(MAX_STORED_FILE_BYTES + 1)
        if len(data) > MAX_STORED_FILE_BYTES:
            raise ValueError('Stored file must not exceed 2 MB.')
        self._rows().create(name=name, content=data, byte_size=len(data))
        return name

    def _open(self, name, mode='rb'):
        if mode != 'rb':
            raise ValueError('Stored files are read-only after upload.')
        row = self._rows().filter(name=name).first()
        if row is not None:
            return ContentFile(bytes(row.content), name=name)
        return self._fallback().open(name, mode)

    def exists(self, name):
        return self._rows().filter(name=name).exists() or self._fallback().exists(name)

    def size(self, name):
        size = self._rows().filter(name=name).values_list('byte_size', flat=True).first()
        return size if size is not None else self._fallback().size(name)

    def delete(self, name):
        self._rows().filter(name=name).delete()
        self._fallback().delete(name)

    def url(self, name):
        raise NotImplementedError('Serve this file through its authenticated endpoint.')


@deconstructible
class PublicMediaDatabaseStorage(DatabaseFileStorage):
    """Keeps the existing public /media/ address for files such as the logo."""

    def url(self, name):
        return f'{settings.MEDIA_URL}{name}'
