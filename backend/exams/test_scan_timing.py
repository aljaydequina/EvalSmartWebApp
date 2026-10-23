from unittest import mock

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase
from django.urls import reverse
from rest_framework.test import APIClient

from accounts.models import User
from .scanner_views import CaptureCheckThrottle, _omr_timer


class ScanTimingTests(TestCase):
    def setUp(self):
        self.instructor = User.objects.create_user(username='timing_teacher', role='INSTRUCTOR')
        self.client = APIClient()
        self.client.force_authenticate(self.instructor)

    def test_preview_check_reports_processing_time(self):
        image = SimpleUploadedFile('camera_preview.jpg', b'jpeg-bytes', content_type='image/jpeg')
        with mock.patch('exams.capture_readiness.check_capture',
                        return_value={'ready': False, 'message': 'Hold steady.'}):
            response = self.client.post(reverse('camera-capture-check'),
                                        {'mode': 'academic', 'image': image}, format='multipart')
        self.assertEqual(response.status_code, 200)
        self.assertIsInstance(response.data['processing_ms'], int)

    def test_timer_logs_failed_scans(self):
        timing = {}
        with self.assertLogs('optiq.scan_timing', level='INFO') as logs:
            with self.assertRaises(ValueError):
                with _omr_timer('academic', timing):
                    raise ValueError('unreadable sheet')
        self.assertIn('academic scan failed processing_ms=', logs.output[0])
        self.assertIsInstance(timing['processing_ms'], int)

    def test_preview_limit_covers_450_ms_polling(self):
        requests, seconds = CaptureCheckThrottle().parse_rate(CaptureCheckThrottle.rate)
        self.assertGreater(requests * 60 / seconds, 60 / 0.45)
