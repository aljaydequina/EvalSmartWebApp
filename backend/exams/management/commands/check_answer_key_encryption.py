"""Read-only audit of all stored answer keys without printing their contents."""
from django.core.management.base import BaseCommand, CommandError
from django.db import connection
from exams.encrypted_fields import answer_key_cipher, decrypt_value, AnswerKeyDecryptionError
from exams.models import AdmissionExam, Question, AcademicQuestionBankItem, AcademicQuestion, AcademicResultAnswer


class Command(BaseCommand):
    help = 'Verify every answer-key value is encrypted and decryptable (read-only).'

    def handle(self, *args, **options):
        answer_key_cipher()
        failures = 0
        for model, name in [(AdmissionExam, 'answer_key'), (Question, 'correct_answer'),
                            (AcademicQuestionBankItem, 'correct_answer'),
                            (AcademicQuestion, 'correct_answer'), (AcademicResultAnswer, 'correct_answer')]:
            quote = connection.ops.quote_name
            total = invalid = 0
            with connection.cursor() as cursor:
                cursor.execute(f'SELECT {quote(name)} FROM {quote(model._meta.db_table)}')
                while rows := cursor.fetchmany(500):
                    for (value,) in rows:
                        total += 1
                        try:
                            result = decrypt_value(value, f'{model._meta.label_lower}.{name}')
                            if not isinstance(result, dict if name == 'answer_key' else str):
                                invalid += 1
                        except AnswerKeyDecryptionError:
                            invalid += 1
            failures += invalid
            self.stdout.write(f'{model._meta.db_table}.{name}: {total} checked, {invalid} invalid')
        if failures:
            raise CommandError('Answer-key encryption audit failed. Check the migration and key configuration.')
        self.stdout.write(self.style.SUCCESS('All stored answer keys are encrypted and decryptable.'))
