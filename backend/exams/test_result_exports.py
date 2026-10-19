from io import BytesIO

from django.test import TestCase
from django.urls import reverse
from openpyxl import load_workbook
from rest_framework.test import APIClient

from accounts.models import User
from subjects.models import Subject
from .models import (AcademicTest, AcademicResult, AdmissionExam, AdmissionResult,
                     AcademicQuestion, AcademicResultAnswer, Question, AdmissionResultAnswer)
from .result_exports import MIME


class ResultExportTests(TestCase):
    def setUp(self):
        self.teacher = User.objects.create_user(username='export_teacher', role='INSTRUCTOR')
        self.student = User.objects.create_user(username='student', role='STUDENT',
                                               student_number='000123', first_name='=1+1')
        self.osas = User.objects.create_user(username='export_osas', role='OSAS')
        self.subject = Subject.objects.create(code='ENG', name='Engineering', instructor=self.teacher)
        self.test = AcademicTest.objects.create(subject=self.subject, created_by=self.teacher,
                                               title='Practice', qualifying_score=1)
        self.result = AcademicResult.objects.create(test=self.test, student=self.student,
                                                    score=1, total_items=2)
        self.exam = AdmissionExam.objects.create(title='Admission')
        self.applicant = User.objects.create_user(username='=2+2', role='APPLICANT')
        self.admission = AdmissionResult.objects.create(exam=self.exam, applicant=self.applicant,
            score=1, total_items=2, stanine_average='4.50', overall_stanine=5,
            section_scores=[{'section_title': 'Reasoning', 'raw_score': 1, 'total_items': 2,
                             'percentile': None, 'stanine': 5, 'is_simulated': True}])
        self.client = APIClient()
        self.academic_url = reverse('academic-results-export', args=[self.test.pk])
        self.osas_url = reverse('admission-results-export')

    def workbook(self, response):
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response['Content-Type'], MIME)
        self.assertIn('attachment;', response['Content-Disposition'])
        self.assertEqual(response['Cache-Control'], 'private, no-store')
        return load_workbook(BytesIO(response.content))

    def test_academic_export_matches_existing_analytics(self):
        self.client.force_authenticate(self.teacher)
        data = self.client.get(reverse('academic-test-analytics', args=[self.test.pk])).data
        book = self.workbook(self.client.get(self.academic_url))
        rows = list(book['Student Results'].values)
        self.assertEqual(rows[1][1], '000123')
        self.assertEqual(rows[1][3:7], (1, 2, 50, data['student_results'][0]['status']))
        summary = dict(list(book['Summary'].values)[1:])
        self.assertEqual(summary['Average Percentage'], data['summary']['average_percentage'])
        self.assertEqual(book['Student Results'].freeze_panes, 'A2')
        self.assertTrue(book['Student Results'].tables)
        self.assertIn('Bloom Performance', book.sheetnames)
        self.assertIn('Item Analysis', book.sheetnames)
        self.result.refresh_from_db()
        self.assertEqual(self.result.score, 1)

    def test_untrusted_strings_are_not_formulas(self):
        self.client.force_authenticate(self.teacher)
        book = self.workbook(self.client.get(self.academic_url))
        self.assertEqual(book['Student Results']['C2'].value, '=1+1')
        self.assertEqual(book['Student Results']['C2'].data_type, 's')
        self.client.force_authenticate(self.osas)
        book = self.workbook(self.client.get(self.osas_url))
        self.assertEqual(book['Applicant Results']['C2'].value, '=2+2')
        self.assertEqual(book['Applicant Results']['C2'].data_type, 's')

    def test_admission_preserves_pending_and_simulated_results(self):
        self.client.force_authenticate(self.osas)
        source = self.client.get(reverse('admission-result-list')).data[0]
        book = self.workbook(self.client.get(self.osas_url))
        rows = list(book['Applicant Results'].values)
        result = dict(zip(rows[0], rows[1]))
        self.assertEqual(result['Qualification Status'], source['qualification_status'])
        self.assertEqual(result['Is Simulated'], True)
        self.assertEqual(result['Stanine Average'], 4.5)
        self.assertIsNone(book['Section Scores']['G2'].value)
        self.assertEqual(book['Custom Item Analysis'].max_row, 1)
        self.admission.refresh_from_db()
        self.assertEqual(self.admission.score, 1)

    def test_empty_results_produce_valid_workbook(self):
        self.result.delete()
        self.admission.delete()
        self.client.force_authenticate(self.teacher)
        self.assertEqual(self.workbook(self.client.get(self.academic_url))['Student Results'].max_row, 1)
        self.client.force_authenticate(self.osas)
        self.assertEqual(self.workbook(self.client.get(self.osas_url))['Applicant Results'].max_row, 1)

    def test_other_instructor_cannot_export(self):
        other = User.objects.create_user(username='other', role='INSTRUCTOR')
        self.client.force_authenticate(other)
        self.assertEqual(self.client.get(self.academic_url).status_code, 404)

    def test_wrong_roles_and_anonymous_cannot_export(self):
        for user in (self.student, self.applicant, self.osas):
            self.client.force_authenticate(user)
            self.assertEqual(self.client.get(self.academic_url).status_code, 403)
        for user in (self.student, self.applicant, self.teacher):
            self.client.force_authenticate(user)
            self.assertEqual(self.client.get(self.osas_url).status_code, 403)
        self.client.force_authenticate(None)
        for url in (self.academic_url, self.osas_url):
            self.assertIn(self.client.get(url).status_code, (401, 403))

    def test_admin_can_export_admission(self):
        admin = User.objects.create_user(username='admin', role='ADMIN')
        self.client.force_authenticate(admin)
        self.workbook(self.client.get(self.osas_url))

    def test_admission_filter_is_not_silently_ignored(self):
        self.client.force_authenticate(self.osas)
        self.assertEqual(self.client.get(self.osas_url, {'status': 'QUALIFIED'}).status_code, 400)

    def test_export_does_not_accept_post(self):
        self.client.force_authenticate(self.osas)
        self.assertEqual(self.client.post(self.osas_url, {}).status_code, 405)

    def test_populated_academic_item_and_topic_analysis(self):
        question = AcademicQuestion.objects.create(test=self.test, order=1,
            question_text='Voltage?', correct_answer='A', bloom_level='APPLY')
        AcademicResultAnswer.objects.create(result=self.result, question=question,
            question_order=1, selected_answer='A', correct_answer='A', is_correct=True,
            topic='Circuits', bloom_level='APPLY')
        self.client.force_authenticate(self.teacher)
        book = self.workbook(self.client.get(self.academic_url))
        rows = list(book['Item Analysis'].values)
        item = dict(zip(rows[0], rows[1]))
        self.assertEqual(item['A'], 1)
        self.assertEqual(item['Difficulty Percentage'], 100)
        self.assertEqual(item['Correct Count'], 1)
        self.assertEqual(list(book['Topic Performance'].values)[1], ('Circuits', 1, 1, 0, 100))

    def test_populated_admission_item_analysis_matches_screen(self):
        question = Question.objects.create(exam=self.exam, order=1,
            question_text='=UNTRUSTED()', correct_answer='A')
        AdmissionResultAnswer.objects.create(result=self.admission, question=question,
            selected_answer=None, is_correct=False)
        self.client.force_authenticate(self.osas)
        book = self.workbook(self.client.get(self.osas_url))
        rows = list(book['Custom Item Analysis'].values)
        item = dict(zip(rows[0], rows[1]))
        self.assertEqual(item['Blank Count'], 1)
        self.assertEqual(item['Correct Count'], 0)
        self.assertEqual(item['Total Responses'], 1)
        self.assertEqual(book['Custom Item Analysis']['D2'].data_type, 's')
