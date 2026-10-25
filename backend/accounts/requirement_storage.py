"""Private requirement files backed by the existing application database."""
from uuid import uuid4

from django.apps import apps
from django.core.files.base import ContentFile
from django.core.files.storage import FileSystemStorage, Storage
from django.utils.deconstruct import deconstructible


MAX_REQUIREMENT_BYTES = 5 * 1024 * 1024


@deconstructible
class RequirementStorage(Storage):
    # shortcut: bounded demo documents only; use private object storage before
    # large-scale admissions to avoid growing the application database/backups.
    def _rows(self):
        return apps.get_model('accounts', 'RequirementFile').objects

    def get_available_name(self, name, max_length=None):
        directory, _, filename = name.replace('\\', '/').rpartition('/')
        return super().get_available_name(
            f'{directory + "/" if directory else ""}{uuid4().hex}_{filename}',
            max_length=max_length)

    def _save(self, name, content):
        content.seek(0)
        data = content.read(MAX_REQUIREMENT_BYTES + 1)
        if len(data) > MAX_REQUIREMENT_BYTES:
            raise ValueError('Requirement file must not exceed 5 MB.')
        self._rows().create(name=name, content=data, byte_size=len(data))
        return name

    def _open(self, name, mode='rb'):
        if mode != 'rb':
            raise ValueError('Requirement documents are read-only after upload.')
        row = self._rows().filter(name=name).first()
        if row is not None:
            return ContentFile(bytes(row.content), name=name)
        # Existing uploads remain readable while their original files exist.
        return FileSystemStorage().open(name, mode)

    def exists(self, name):
        return self._rows().filter(name=name).exists() or FileSystemStorage().exists(name)

    def size(self, name):
        size = self._rows().filter(name=name).values_list('byte_size', flat=True).first()
        return size if size is not None else FileSystemStorage().size(name)

    def delete(self, name):
        self._rows().filter(name=name).delete()
        FileSystemStorage().delete(name)

    def url(self, name):
        raise NotImplementedError('Use the authenticated requirement document-link endpoint.')
