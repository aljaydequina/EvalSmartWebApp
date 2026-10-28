import re

def normalize_student_number(value):
    return value.strip().upper() if isinstance(value, str) else ''


def student_number_error(student_number):
    if not student_number:
        return 'Enter thAe official student number issued by the school.'
    # The school assigns the numeric suffix. Preserve its leading zeros and
    # length; the existing database field supports up to 20 characters total.
    if len(student_number) > 20 or not re.fullmatch(
        r'[ABCT][0-9]{2}-[0-9]+', student_number,
    ):
        return (
            'Use A, B, C, or T, followed by the two-digit entry year, '
            'a hyphen, and the school-assigned numeric ID '
            '(example: A26-00001; maximum 20 characters).'
        )
    return None


def next_student_number(numbers, occupied_numbers=None, *, required_prefix=None):
    """Suggest the first unused positive suffix in the newest saved series.

    ``numbers`` supplies the series and padding, newest account first.
    Only current Students belong in ``occupied_numbers``; an old number left
    on an Applicant does not reserve it. Reading a suggestion reserves nothing.
    """
    valid = [normalize_student_number(value) for value in numbers]
    valid = [value for value in valid if student_number_error(value) is None]
    if not valid:
        return ''
    prefix = valid[0].split('-')[0]
    if required_prefix is not None:
        if required_prefix not in 'ABCT' or len(required_prefix) != 1:
            raise ValueError('Invalid student-number prefix')
        prefix = required_prefix + prefix[1:]
    suffixes = [value.split('-')[1] for value in valid
                if value.startswith(prefix + '-')]
    width = max((len(value) for value in suffixes),
                default=len(valid[0].split('-')[1]))
    occupied = valid if occupied_numbers is None else (
        normalize_student_number(value) for value in occupied_numbers
    )
    used = {
        int(value.split('-')[1]) for value in occupied
        if student_number_error(value) is None and value.startswith(prefix + '-')
    }
    available = 1
    while available in used:
        available += 1
    suggestion = f'{prefix}-{str(available).zfill(width)}'
    return suggestion if len(suggestion) <= 20 else ''


def release_nonstudent_number(student_number, school_email=None):
    """Release stale identity fields only when a number is actually assigned.

    Call inside the assignment transaction so a failed save rolls this back.
    Current Students, including inactive ones, are never modified here.
    """
    from django.db.models import Q
    from .models import User

    matching = Q(student_number__iexact=student_number)
    if school_email:
        matching |= Q(school_email__iexact=school_email)
    User.objects.exclude(role=User.Role.STUDENT).filter(matching).update(
        student_number=None, school_email=None,
    )
