"""Shared instructor booking rules for subject and academic-batch API saves."""
from copy import copy

from django.contrib.auth import get_user_model
from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from .models import Subject


DAYS = ('MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN')


def _overlaps(start, end, other_start, other_end):
    return bool(start and end and other_start and other_end
                and start < other_end and end > other_start)


def _reject(label, start, end):
    raise ValidationError({'schedule': (
        f'Schedule conflict with {label} '
        f'({start.strftime("%I:%M %p")}–{end.strftime("%I:%M %p")}). '
        'Choose another day or a time that does not overlap.'
    )})


def _lock_instructors(*ids):
    # Serialize bookings across subjects, including two simultaneous requests.
    list(get_user_model().objects.select_for_update()
         .filter(pk__in={pk for pk in ids if pk}).order_by('pk'))


def _assert_free(instructor_id, days, start, end, *, date=None,
                 exclude_subject=None, exclude_batch=None):
    from exams.models import AcademicTestSchedule

    if not instructor_id or not days or start is None or end is None:
        return
    if end <= start:
        raise ValidationError({'schedule': 'End time must be later than start time.'})
    subjects = Subject.objects.filter(instructor_id=instructor_id, is_active=True,
        schedule_start_time__lt=end, schedule_end_time__gt=start).exclude(pk=exclude_subject)
    for subject in subjects.order_by('code', 'pk'):
        common = set(days).intersection(subject.schedule_days or [])
        if common:
            day_text = ', '.join(day.title() for day in DAYS if day in common)
            _reject(f'class {subject.code} on {day_text}',
                    subject.schedule_start_time, subject.schedule_end_time)

    # An active batch reserves time even if its exam is unpublished/inactive.
    batches = AcademicTestSchedule.objects.filter(
        test__subject__instructor_id=instructor_id, is_active=True,
        start_time__lt=end, end_time__gt=start).exclude(pk=exclude_batch)
    batches = batches.filter(schedule_date=date) if date else batches.filter(
        schedule_date__gte=timezone.localdate())
    for batch in batches.select_related('test', 'test__subject').order_by('schedule_date', 'pk'):
        if DAYS[batch.schedule_date.weekday()] in days:
            _reject(f'exam {batch.test.title} / {batch.test.subject.code} on {batch.schedule_date}',
                    batch.start_time, batch.end_time)


def _check_subject(subject, *, check_batches=False):
    from exams.models import AcademicTestSchedule

    if subject.is_active:
        _assert_free(subject.instructor_id, subject.schedule_days,
            subject.schedule_start_time, subject.schedule_end_time,
            exclude_subject=subject.pk)
    if not subject.pk or not check_batches:
        return
    # Reassignment must also validate the existing future batches for the new owner.
    batches = AcademicTestSchedule.objects.filter(test__subject_id=subject.pk,
        is_active=True, schedule_date__gte=timezone.localdate()).select_related('test')
    for batch in batches:
        day = DAYS[batch.schedule_date.weekday()]
        if subject.is_active and day in (subject.schedule_days or []) and _overlaps(
                batch.start_time, batch.end_time, subject.schedule_start_time, subject.schedule_end_time):
            _reject(f'class {subject.code} on {day.title()}',
                    subject.schedule_start_time, subject.schedule_end_time)
        _assert_free(subject.instructor_id, [day], batch.start_time, batch.end_time,
            date=batch.schedule_date, exclude_subject=subject.pk, exclude_batch=batch.pk)


class SubjectScheduleSaveMixin:
    @transaction.atomic
    def create(self, validated_data):
        candidate = Subject(**validated_data)
        _lock_instructors(candidate.instructor_id)
        _check_subject(candidate)
        return super().create(validated_data)

    @transaction.atomic
    def update(self, instance, validated_data):
        fresh = Subject.objects.select_for_update().get(pk=instance.pk)
        candidate = copy(fresh)
        for name, value in validated_data.items():
            setattr(candidate, name, value)
        _lock_instructors(fresh.instructor_id, candidate.instructor_id)
        fields = ('instructor_id', 'is_active', 'schedule_days',
                  'schedule_start_time', 'schedule_end_time')
        if any(getattr(fresh, field) != getattr(candidate, field) for field in fields):
            _check_subject(candidate, check_batches=fresh.instructor_id != candidate.instructor_id)
        return super().update(fresh, validated_data)


class AcademicBatchScheduleSaveMixin:
    def _check_batch(self, data, instance=None):
        test = data.get('test', getattr(instance, 'test', None))
        subject = Subject.objects.select_for_update().get(pk=test.subject_id)
        _lock_instructors(subject.instructor_id)
        if not data.get('is_active', getattr(instance, 'is_active', True)):
            return
        date = data.get('schedule_date', getattr(instance, 'schedule_date', None))
        start = data.get('start_time', getattr(instance, 'start_time', None))
        end = data.get('end_time', getattr(instance, 'end_time', None))
        _assert_free(subject.instructor_id, [DAYS[date.weekday()]], start, end,
            date=date, exclude_batch=getattr(instance, 'pk', None))

    @transaction.atomic
    def create(self, validated_data):
        self._check_batch(validated_data)
        return super().create(validated_data)

    @transaction.atomic
    def update(self, instance, validated_data):
        # Lock the parent first, using the same order as subject updates.
        Subject.objects.select_for_update().get(pk=instance.test.subject_id)
        fresh = type(instance).objects.select_for_update().get(pk=instance.pk)
        self._check_batch(validated_data, fresh)
        # Recheck merged time/capacity values after taking the lock.
        self.instance = fresh
        self.validate(validated_data)
        return super().update(fresh, validated_data)
