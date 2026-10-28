"""Read-only program options compared with the saved overall stanine."""
from .models import AdmissionProgram



def program_suggestions(result):
    details = result.qualification_details
    status = details.get('assessment_status', details.get('status'))
    response = {'status': 'NOT_APPLICABLE', 'departments': [],
                'is_simulated': bool(details.get('is_simulated')),
                'unassessable_programs': 0, 'basis': 'SAVED_OVERALL_STANINE',
                'overall_stanine': None}
    if status != 'NOT_QUALIFIED':
        return response
    overall = result.overall_stanine
    if isinstance(overall, bool) or not isinstance(overall, int) or not 1 <= overall <= 9:
        return {**response, 'status': 'NO_STANINE_DATA'}
    response['overall_stanine'] = overall
    # Suggestions compare the saved overall stanine with each program minimum.
    # They do not recalculate qualification or change the selected program.
    groups = {}
    programs = (AdmissionProgram.objects.filter(is_active=True)
                .exclude(pk=details.get('program_id'))
                .select_related('department').order_by('department__name', 'name', 'pk'))
    for program in programs:
        if program.required_stanine is None or not 1 <= program.required_stanine <= 9:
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
            'assessed_stanine': overall,
            'required_sections': program.required_standardized_sections or [],
        })
    response['departments'] = list(groups.values())
    response['status'] = 'MATCHES' if groups else 'NO_MATCHES'
    return response
