"""Read-only alternatives evaluated from an applicant's saved section metrics."""
from .models import AdmissionProgram
from .standardized_scoring import (
    STANDARDIZED_SECTION_TITLES, StandardizedScoringError,
    _normalize, attach_percentile_and_stanine,
)


def program_suggestions(result):
    details = result.qualification_details
    status = details.get('assessment_status', details.get('status'))
    response = {'status': 'NOT_APPLICABLE', 'departments': [],
                'is_simulated': bool(details.get('is_simulated')),
                'unassessable_programs': 0}
    if status != 'NOT_QUALIFIED':
        return response
    if not result.section_scores:
        return {**response, 'status': 'NO_STANINE_DATA'}

    # Do not reuse the selected program's overall stanine for programs requiring
    # different aptitude sections. Missing/ambiguous evidence is never a match.
    rows = {}
    duplicates = set()
    for row in result.section_scores:
        if not isinstance(row, dict):
            continue
        name = _normalize(row.get('section_title'))
        if name in rows:
            duplicates.add(name)
        rows[name] = row
    known = {_normalize(name) for name in STANDARDIZED_SECTION_TITLES}
    groups = {}
    programs = (AdmissionProgram.objects.filter(is_active=True)
                .exclude(pk=details.get('program_id'))
                .select_related('department').order_by('department__name', 'name', 'pk'))
    for program in programs:
        required = program.required_standardized_sections
        if not isinstance(required, list) or not required or program.required_stanine not in range(1, 10):
            response['unassessable_programs'] += 1
            continue
        names = [_normalize(name) for name in required]
        if len(set(names)) != len(names) or any(
                name not in known or name not in rows or name in duplicates for name in names):
            response['unassessable_programs'] += 1
            continue
        sections = [rows[name] for name in names]
        try:
            if any(int(row.get('total_items') or 0) <= 0 for row in sections):
                raise ValueError('No scored items')
            # Reuse saved metrics validation and the existing half-up rounding rule.
            _, average, overall = attach_percentile_and_stanine(sections, sections)
        except (StandardizedScoringError, ValueError, TypeError, OverflowError):
            response['unassessable_programs'] += 1
            continue
        if overall < program.required_stanine:
            continue
        group = groups.setdefault(program.department_id, {
            'department_id': program.department_id,
            'department_code': program.department.code,
            'department_name': program.department.name,
            'programs': [],
        })
        group['programs'].append({
            'id': program.pk, 'code': program.code, 'name': program.name,
            'required_stanine': program.required_stanine,
            'assessed_stanine': overall, 'stanine_average': float(average),
            'required_sections': required,
        })
    response['departments'] = list(groups.values())
    response['status'] = 'MATCHES' if groups else 'NO_MATCHES'
    return response
