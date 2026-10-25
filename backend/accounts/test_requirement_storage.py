import shutil
import tempfile
from pathlib import Path
from unittest.mock import patch

from django.core.files.base import ContentFile
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from django.urls import reverse
from rest_framework.test import APIClient

from accounts.models import (
    AdmissionRequirement, ApplicantApplication, ApplicantRequirementSubmission,
    RequirementFile, User,
)
from accounts.requirement_storage import MAX_REQUIREMENT_BYTES, RequirementStorage
from exams.models import AdmissionIntake


class RequirementStorageTests(TestCase):
    def setUp(self):
        self.media = tempfile.mkdtemp(prefix='test-requirement-media-', dir=Path.cwd())
        self.assertEqual(Path(self.media).resolve().parent, Path.cwd().resolve())
        self.override = override_settings(MEDIA_ROOT=self.media)
        self.override.enable()
        self.addCleanup(self.override.disable)
        self.addCleanup(lambda: shutil.rmtree(self.media, ignore_errors=True))
        self.applicant = User.objects.create_user(username='applicant', role='APPLICANT')
        self.osas = User.objects.create_user(username='osas', role='OSAS')
        self.other = User.objects.create_user(username='other', role='APPLICANT')
        self.instructor = User.objects.create_user(username='instructor', role='INSTRUCTOR')
        self.intake = AdmissionIntake.objects.create(title='Demo', school_year='2026-2027')
        self.requirement = AdmissionRequirement.objects.create(name='Test PDF')
        self.intake.requirements.add(self.requirement)
        self.application = ApplicantApplication.objects.create(
            applicant=self.applicant, intake=self.intake)
        self.client = APIClient()
        self.pdf = b'%PDF-1.4\nprivate demo requirement\n%%EOF'

    def upload(self, data=None):
        self.client.force_authenticate(self.applicant)
        return self.client.post(reverse('applicant-requirement-upload'), {
            'intake_id': self.intake.pk, 'requirement': self.requirement.pk,
            'file': SimpleUploadedFile('requirement.pdf', data or self.pdf, 'application/pdf'),
        }, format='multipart')

    def link(self, pk, user):
        self.client.force_authenticate(user)
        return self.client.post(reverse('requirement-document-link', args=[pk]))

    def test_upload_survives_loss_of_local_media_and_fresh_storage_instance(self):
        uploaded = self.upload()
        self.assertEqual(uploaded.status_code, 201)
        pk = uploaded.data['submission']['id']
        submission = ApplicantRequirementSubmission.objects.get(pk=pk)
        self.assertEqual(RequirementFile.objects.count(), 1)
        shutil.rmtree(self.media)
        with RequirementStorage().open(submission.file.name) as handle:
            self.assertEqual(handle.read(), self.pdf)
        url = self.link(pk, self.osas).data['url']
        response = APIClient().get(url)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response['Content-Type'], 'application/pdf')
        self.assertEqual(b''.join(response.streaming_content), self.pdf)
        response.close()

    def test_other_applicants_and_instructors_cannot_obtain_links(self):
        pk = self.upload().data['submission']['id']
        for user in [self.other, self.instructor]:
            self.assertEqual(self.link(pk, user).status_code, 404)
        self.assertEqual(APIClient().post(
            reverse('requirement-document-link', args=[pk])).status_code, 401)
        self.assertEqual(self.link(pk, self.applicant).status_code, 200)

    def test_expired_link_fails_but_new_link_works(self):
        pk = self.upload().data['submission']['id']
        with patch('django.core.signing.time.time', return_value=1000):
            old = self.link(pk, self.osas).data['url']
        self.assertEqual(APIClient().get(old).status_code, 404)
        fresh = self.link(pk, self.osas).data['url']
        response = APIClient().get(fresh)
        self.assertEqual(response.status_code, 200)
        response.close()

    def test_replacement_revokes_old_link_and_returns_new_content(self):
        pk = self.upload().data['submission']['id']
        old = self.link(pk, self.osas).data['url']
        new_pdf = b'%PDF-1.4\nreplacement\n%%EOF'
        self.assertEqual(self.upload(new_pdf).status_code, 200)
        self.assertEqual(APIClient().get(old).status_code, 404)
        fresh = self.link(pk, self.osas).data['url']
        response = APIClient().get(fresh)
        self.assertEqual(b''.join(response.streaming_content), new_pdf)
        response.close()

    def test_upload_size_and_extension_validation_still_apply(self):
        self.assertEqual(self.upload(b'x' * (MAX_REQUIREMENT_BYTES + 1)).status_code, 400)
        self.assertEqual(RequirementFile.objects.count(), 0)
        self.client.force_authenticate(self.applicant)
        response = self.client.post(reverse('applicant-requirement-upload'), {
            'intake_id': self.intake.pk, 'requirement': self.requirement.pk,
            'file': SimpleUploadedFile('bad.html', b'<script>bad</script>'),
        }, format='multipart')
        self.assertEqual(response.status_code, 400)

    def test_legacy_local_file_still_opens_and_missing_file_is_404(self):
        name = 'admission_requirements/old.pdf'
        path = Path(self.media) / name
        path.parent.mkdir(parents=True)
        path.write_bytes(self.pdf)
        submission = ApplicantRequirementSubmission.objects.create(
            application=self.application, requirement=self.requirement, file=name)
        response = APIClient().get(self.link(submission.pk, self.osas).data['url'])
        self.assertEqual(b''.join(response.streaming_content), self.pdf)
        response.close()
        path.unlink()
        self.assertEqual(APIClient().get(
            self.link(submission.pk, self.osas).data['url']).status_code, 404)

    def test_storage_has_no_public_url_and_enforces_limit(self):
        storage = RequirementStorage()
        with self.assertRaises(NotImplementedError):
            storage.url('admission_requirements/secret.pdf')
        with self.assertRaises(ValueError):
            storage.save('admission_requirements/big.pdf', ContentFile(b'x' * (MAX_REQUIREMENT_BYTES + 1)))

    def test_two_uploads_with_same_filename_keep_separate_contents(self):
        storage = RequirementStorage()
        first = storage.save('admission_requirements/same.pdf', ContentFile(b'one'))
        second = storage.save('admission_requirements/same.pdf', ContentFile(b'two'))
        self.assertNotEqual(first, second)
        self.assertEqual(storage.open(first).read(), b'one')
        self.assertEqual(storage.open(second).read(), b'two')
