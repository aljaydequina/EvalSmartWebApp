from django.db.models import Exists, OuterRef
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import ApplicantApplication
from accounts.permissions import IsDepartmentHead
from .models import AdmissionProgram, AdmissionResult


class DepartmentAdmissionReportView(APIView):
    permission_classes = [IsDepartmentHead]

    def get(self, request):
        department = request.user.department
        if department is None:
            return Response(
                {'error': 'Department Head account has no department assigned.'},
                status=403,
            )

        # Match BOTH applicant and the exam's intake. A different application
        # belonging to the same person must never grant access to this result.
        applications = ApplicantApplication.objects.filter(
            applicant_id=OuterRef('applicant_id'),
            intake_id=OuterRef('exam__intake_id'),
            program__department_id=department.pk,
        )
        results = (
            AdmissionResult.objects.filter(Exists(applications))
            .select_related('applicant', 'exam', 'exam__intake')
            .defer('exam__answer_key')
            .order_by('-processed_at', '-pk')
        )
        # Include inactive programs so historical results remain available.
        programs = {
            program.pk: program
            for program in AdmissionProgram.objects.filter(department=department)
        }
        summary = dict(total=0, passed=0, failed=0, pending=0, assessed=0)
        rows = []
        for result in results:
            # Reuse the same qualification rules used by OSAS/applicant results.
            details = result.qualification_details
            program = programs.get(details['program_id'])
            if program is None:
                continue
            qualification = details['status']
            if details.get('is_simulated') or qualification == 'ASSESSED':
                report_status = 'ASSESSED'
            elif qualification == 'QUALIFIED':
                report_status = 'PASSED'
            elif qualification == 'NOT_QUALIFIED':
                report_status = 'FAILED'
            else:
                report_status = 'PENDING'
            summary['total'] += 1
            summary[report_status.lower()] += 1
            rows.append({
                'id': result.pk,
                'applicant_id': result.applicant_id,
                'applicant_name': (
                    result.applicant.get_full_name().strip()
                    or result.applicant.username
                ),
                'applicant_username': result.applicant.username,
                'exam_id': result.exam_id,
                'exam_title': result.exam.title,
                'intake_id': result.exam.intake_id,
                'intake_title': result.exam.intake.title,
                'program_id': program.pk,
                'program_code': program.code,
                'program_name': program.name,
                'status': report_status,
                'qualification_status': qualification,
                'assessment_status': details.get('assessment_status'),
                'reason': details['reason'],
                'overall_stanine': result.overall_stanine,
                'required_stanine': details['required_stanine'],
                'processed_at': result.processed_at,
            })

        # No answers, answer keys, application documents, or other departments.
        return Response({
            'department': {
                'id': department.pk,
                'code': department.code,
                'name': department.name,
            },
            'summary': summary,
            'results': rows,
        })
