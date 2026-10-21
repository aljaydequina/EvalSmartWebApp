import re

def normalize_student_number(value):
    return value.strip().upper() if isinstance(value, str) else ''


def student_number_error(student_number):
    if not student_number:
        return 'Enter the official student number issued by the school.'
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


def next_student_number(numbers):
    """Use the newest valid record's series, then its highest numeric suffix.

    The caller supplies numbers ordered newest account first. This is only a
    suggestion; the administrator must confirm the school's official number.
    """
    valid = [normalize_student_number(value) for value in numbers]
    valid = [value for value in valid if student_number_error(value) is None]
    if not valid:
        return ''
    prefix = valid[0].split('-')[0]
    suffixes = [value.split('-')[1] for value in valid
                if value.startswith(prefix + '-')]
    highest = max(int(value) for value in suffixes)
    width = max(len(value) for value in suffixes)
    suggestion = f'{prefix}-{str(highest + 1).zfill(width)}'
    return suggestion if len(suggestion) <= 20 else ''
