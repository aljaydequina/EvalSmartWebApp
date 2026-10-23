from django.test import TestCase
from django.urls import reverse
from rest_framework.test import APIClient

from .models import User


class SimultaneousSessionTests(TestCase):
    """Login tokens are independent: many users, or one user on two devices."""

    password = 'Sample-pass-2026'

    def setUp(self):
        for number in (1, 2):
            User.objects.create_user(username=f'session_teacher_{number}',
                                     password=self.password, role='INSTRUCTOR')

    def login(self, username):
        response = APIClient().post(reverse('login'),
                                    {'username': username, 'password': self.password},
                                    format='json')
        self.assertEqual(response.status_code, 200, response.data)
        return response.data['access']

    def signed_in_as(self, token):
        client = APIClient()
        client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')
        response = client.get(reverse('profile'))
        self.assertEqual(response.status_code, 200, response.data)
        return response.data['username']

    def test_two_instructors_stay_signed_in_together(self):
        first = self.login('session_teacher_1')
        second = self.login('session_teacher_2')
        for _ in range(3):
            self.assertEqual(self.signed_in_as(first), 'session_teacher_1')
            self.assertEqual(self.signed_in_as(second), 'session_teacher_2')

    def test_second_login_keeps_the_first_device_signed_in(self):
        laptop = self.login('session_teacher_1')
        phone = self.login('session_teacher_1')
        self.assertEqual(self.signed_in_as(laptop), 'session_teacher_1')
        self.assertEqual(self.signed_in_as(phone), 'session_teacher_1')
