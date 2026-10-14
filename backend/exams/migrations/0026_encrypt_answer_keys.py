"""Encrypt existing answer keys atomically. Keep application writes stopped.

This migration is intentionally irreversible: rolling back must not silently
publish plaintext answers. Restore a pre-migration database backup and matching
code if a full rollback is necessary.
"""
import json

from django.db import migrations, models
from exams.encrypted_fields import (
    EncryptedAnswerField, EncryptedAnswerKeyField, answer_key_cipher, encrypt_value,
)

TARGETS = (
    ('AdmissionExam', 'answer_key'),
    ('Question', 'correct_answer'),
    ('AcademicQuestionBankItem', 'correct_answer'),
    ('AcademicQuestion', 'correct_answer'),
    ('AcademicResultAnswer', 'correct_answer'),
)
CHOICES = [('A', 'A'), ('B', 'B'), ('C', 'C'), ('D', 'D')]


def require_key(apps, schema_editor):
    answer_key_cipher()


def encrypt_existing(apps, schema_editor):
    alias = schema_editor.connection.alias
    # At this point all five columns are plain TextFields. PostgreSQL's
    # JSONB-to-text cast preserves the JSON before it is parsed and encrypted.
    for model_name, field_name in TARGETS:
        model = apps.get_model('exams', model_name)
        context = f'{model._meta.label_lower}.{field_name}'
        rows = model.objects.using(alias).values_list('pk', field_name)
        for pk, value in rows.iterator(chunk_size=500):
            if field_name == 'answer_key':
                value = json.loads(value) if isinstance(value, str) else value
                if not isinstance(value, dict):
                    raise ValueError('Admission answer key is not a JSON object; migration rolled back.')
            model.objects.using(alias).filter(pk=pk).update(**{field_name: encrypt_value(value, context)})


class Migration(migrations.Migration):
    atomic = True
    dependencies = [('exams', '0025_academic_result_answer')]
    operations = [
        migrations.RunPython(require_key),
        migrations.AlterField('admissionexam', 'answer_key', models.TextField(default=dict, blank=True)),
        *[migrations.AlterField(name.lower(), 'correct_answer', models.TextField(max_length=1, choices=CHOICES))
          for name, _ in TARGETS if name != 'AdmissionExam'],
        migrations.RunPython(encrypt_existing),
        migrations.AlterField('admissionexam', 'answer_key', EncryptedAnswerKeyField(default=dict, blank=True)),
        *[migrations.AlterField(name.lower(), 'correct_answer', EncryptedAnswerField(max_length=1, choices=CHOICES))
          for name, _ in TARGETS if name != 'AdmissionExam'],
    ]
