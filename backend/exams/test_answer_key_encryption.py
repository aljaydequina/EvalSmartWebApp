from io import StringIO
from importlib import import_module
from cryptography.fernet import Fernet
from django.conf import settings
from django.core.exceptions import FieldError, ImproperlyConfigured
from django.core.management import call_command
from django.db import connection, transaction
from django.db.migrations.executor import MigrationExecutor
from django.test import TestCase, TransactionTestCase, override_settings
from rest_framework.test import APIRequestFactory, force_authenticate
from accounts.models import User
from subjects.models import Subject, Enrollment
from .encrypted_fields import PREFIX, decrypt_value, AnswerKeyDecryptionError
from .models import (AcademicTest, AcademicQuestion, AcademicQuestionBankItem,
                     AcademicOMRPaper, AcademicResult, AcademicResultAnswer,
                     AdmissionExam, Question)
from .scanner_views import AcademicOMRSaveResultView
from .serializers import AcademicQuestionSerializer
from .standardized_scoring import score_standardized_pages

KEY = {'total_answers': 1, 'sections': [{'section_title': 'Sample Section',
        'section_order': 1, 'answers': [{'item': 1, 'answer': 'A'}]}]}


class AnswerKeyEncryptionTests(TestCase):
    def setUp(self):
        self.teacher = User.objects.create_user(username='teacher', role='INSTRUCTOR')
        self.student = User.objects.create_user(username='student', role='STUDENT')
        self.subject = Subject.objects.create(code='TEST', name='Test', instructor=self.teacher)
        Enrollment.objects.create(subject=self.subject, student=self.student)
        self.exam = AcademicTest.objects.create(subject=self.subject, title='Test', created_by=self.teacher)
        self.question = AcademicQuestion.objects.create(test=self.exam, order=1,
            question_text='Sample?', choice_a='One', choice_b='Two', choice_c='Three', choice_d='Four', correct_answer='A')

    def raw(self, model, field, pk):
        with connection.cursor() as cursor:
            cursor.execute(f'SELECT {field} FROM {model._meta.db_table} WHERE id = %s', [pk])
            return cursor.fetchone()[0]

    def test_ciphertext_roundtrip_and_randomization(self):
        raw = self.raw(AcademicQuestion, 'correct_answer', self.question.pk)
        self.assertTrue(raw.startswith(PREFIX))
        self.question.refresh_from_db()
        self.assertEqual(self.question.correct_answer, 'A')
        self.question.save()
        self.assertNotEqual(raw, self.raw(AcademicQuestion, 'correct_answer', self.question.pk))
        self.assertEqual(AcademicQuestionSerializer(self.question).data['correct_answer'], 'A')

    def test_bulk_create_update_and_values(self):
        item = AcademicQuestionBankItem(subject=self.subject, created_by=self.teacher,
            question_text='Bank?', choice_a='One', choice_b='Two', choice_c='Three', choice_d='Four', correct_answer='B')
        AcademicQuestionBankItem.objects.bulk_create([item])
        AcademicQuestionBankItem.objects.filter(pk=item.pk).update(correct_answer='C')
        self.assertTrue(self.raw(AcademicQuestionBankItem, 'correct_answer', item.pk).startswith(PREFIX))
        self.assertEqual(AcademicQuestionBankItem.objects.values_list('correct_answer', flat=True).get(pk=item.pk), 'C')
        with self.assertRaises(FieldError):
            AcademicQuestionBankItem.objects.filter(correct_answer='C').exists()

    def test_json_and_admission_grading(self):
        exam = AdmissionExam.objects.create(title='Admission', answer_key=KEY)
        Question.objects.create(exam=exam, order=1, question_text='Legacy?',
            choice_a='1', choice_b='2', choice_c='3', choice_d='4', correct_answer='D')
        self.assertTrue(self.raw(AdmissionExam, 'answer_key', exam.pk).startswith(PREFIX))
        exam.refresh_from_db()
        self.assertEqual(exam.answer_key, KEY)
        pages = [{'page_number': 1, 'sections': [{'section_title': 'Sample Section',
            'answers': [{'item': 1, 'selected_answer': 'A', 'status': 'OK'}]}]}]
        self.assertEqual(score_standardized_pages(exam, pages)['score'], 1)
        pages[0]['sections'][0]['answers'][0]['selected_answer'] = 'B'
        self.assertEqual(score_standardized_pages(exam, pages)['score'], 0)
        call_command('check_answer_key_encryption', stdout=StringIO())

    def test_existing_scanner_save_grades_and_encrypts_snapshot(self):
        paper = AcademicOMRPaper.objects.create(test=self.exam, student=self.student)
        request = APIRequestFactory().post('/save/', {'paper_token': str(paper.paper_token),
            'pages': [{'page_number': 1, 'answers': [{'question': self.question.id,
            'selected_answer': 'A', 'status': 'OK'}]}]}, format='json')
        force_authenticate(request, self.teacher)
        response = AcademicOMRSaveResultView.as_view()(request)
        self.assertEqual(response.status_code, 201, response.data)
        result = AcademicResult.objects.get(test=self.exam, student=self.student)
        self.assertEqual(result.score, 1)
        answer = AcademicResultAnswer.objects.get(result=result)
        self.assertEqual(answer.correct_answer, 'A')
        self.assertTrue(self.raw(AcademicResultAnswer, 'correct_answer', answer.pk).startswith(PREFIX))

    def test_wrong_key_tampering_and_plaintext_fail_closed(self):
        token = self.raw(AcademicQuestion, 'correct_answer', self.question.pk)
        context = 'exams.academicquestion.correct_answer'
        with override_settings(ANSWER_KEY_ENCRYPTION_KEYS=Fernet.generate_key().decode()):
            with self.assertRaises(AnswerKeyDecryptionError):
                decrypt_value(token, context)
        for invalid in ['A', token[:-8] + 'AAAAAAAA']:
            with self.assertRaises(AnswerKeyDecryptionError):
                decrypt_value(invalid, context)
        with self.assertRaises(AnswerKeyDecryptionError):
            decrypt_value(token, 'exams.question.correct_answer')

    def test_missing_key_blocks_writes_and_rotation_reads_old_data(self):
        old = settings.ANSWER_KEY_ENCRYPTION_KEYS
        with override_settings(ANSWER_KEY_ENCRYPTION_KEYS=''):
            with self.assertRaises(ImproperlyConfigured):
                with transaction.atomic():
                    self.question.save()
        new = Fernet.generate_key().decode()
        with override_settings(ANSWER_KEY_ENCRYPTION_KEYS=f'{new},{old}'):
            self.question.refresh_from_db()
            self.assertEqual(self.question.correct_answer, 'A')
            self.question.save()
        with override_settings(ANSWER_KEY_ENCRYPTION_KEYS=new):
            self.question.refresh_from_db()
            self.assertEqual(self.question.correct_answer, 'A')


class ExistingAnswerMigrationTests(TransactionTestCase):
    def test_existing_records_migrate_without_plaintext_remaining(self):
        executor = MigrationExecutor(connection)
        old_state = executor.loader.project_state([('exams', '0025_academic_result_answer')])
        new_state = executor.loader.project_state([('exams', '0026_encrypt_answer_keys')])
        migration = import_module('exams.migrations.0026_encrypt_answer_keys')
        with connection.schema_editor() as editor:
            for name, field in migration.TARGETS:
                old_model = old_state.apps.get_model('exams', name)
                new_model = new_state.apps.get_model('exams', name)
                editor.alter_field(old_model, new_model._meta.get_field(field), old_model._meta.get_field(field))
        teacher = User.objects.create_user(username='migration_teacher', role='INSTRUCTOR')
        subject = Subject.objects.create(code='MIG', name='Migration', instructor=teacher)
        old = old_state.apps
        exam = old.get_model('exams', 'AdmissionExam').objects.create(title='Existing', answer_key=KEY)
        test = old.get_model('exams', 'AcademicTest').objects.create(subject_id=subject.pk, title='Existing')
        common = dict(question_text='Old?', choice_a='1', choice_b='2', choice_c='3', choice_d='4', correct_answer='B')
        old.get_model('exams', 'Question').objects.create(exam_id=exam.pk, order=1, **common)
        old.get_model('exams', 'AcademicQuestion').objects.create(test_id=test.pk, order=1, **common)
        old.get_model('exams', 'AcademicQuestionBankItem').objects.create(subject_id=subject.pk, created_by_id=teacher.pk, **common)
        student = User.objects.create_user(username='migration_student', role='STUDENT')
        result = old.get_model('exams', 'AcademicResult').objects.create(
            test_id=test.pk, student_id=student.pk, score=1, total_items=1)
        old.get_model('exams', 'AcademicResultAnswer').objects.create(
            result_id=result.pk, question_order=1, selected_answer='B', correct_answer='B', is_correct=True)
        state = old_state.clone()
        with connection.schema_editor() as editor:
            for operation in migration.Migration.operations:
                before = state.clone()
                operation.state_forwards('exams', state)
                operation.database_forwards('exams', editor, before, state)
        self.assertEqual(AdmissionExam.objects.get(pk=exam.pk).answer_key, KEY)
        self.assertEqual(AcademicQuestion.objects.get(test_id=test.pk).correct_answer, 'B')
        self.assertEqual(AcademicResultAnswer.objects.get(result_id=result.pk).correct_answer, 'B')
        call_command('check_answer_key_encryption', stdout=StringIO())
