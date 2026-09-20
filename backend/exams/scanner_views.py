from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.permissions import IsOSASOrAdmin
from accounts.models import ApplicantApplication

from .models import AdmissionExamSchedule
from .omr import (
    OMR_ITEMS_PER_PAGE,
    OMRScanError,
    scan_admission_omr_page,
    total_omr_pages,
)

from .standardized_omr import (
    DAT_LEVEL_2_FORM_C,
    StandardizedOMRScanError,
    scan_standardized_omr_page,
)


def _uploaded_scan_is_image(image_file):
    """
    Browser/Web Flutter multipart uploads created from raw bytes may arrive as
    application/octet-stream even when the captured bytes are a JPEG. Accept
    that generic MIME type only when the filename has a supported image
    extension. The OMR decoder still validates the actual image bytes later.
    """
    content_type = (getattr(image_file, 'content_type', '') or '').lower().strip()
    filename = (getattr(image_file, 'name', '') or '').lower().strip()

    if content_type.startswith('image/'):
        return True

    if content_type in {
        'application/octet-stream',
        'binary/octet-stream',
        'application/binary',
        '',
    }:
        return filename.endswith(('.jpg', '.jpeg', '.png', '.webp'))

    return False


class AdmissionScannerContextView(APIView):
    permission_classes = [IsOSASOrAdmin]

    def get(self, request, exam_id, schedule_id):
        try:
            schedule = (
                AdmissionExamSchedule.objects
                .select_related('exam')
                .get(
                    id=schedule_id,
                    exam_id=exam_id,
                )
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        exam = schedule.exam
        questions = list(
            exam.questions
            .all()
            .order_by('order')
        )

        bookings = list(
            schedule.bookings
            .select_related('applicant')
            .all()
            .order_by(
                'applicant__last_name',
                'applicant__first_name',
                'applicant__username',
            )
        )

        applications_by_applicant = {}
        if exam.intake_id and bookings:
            applications = (
                ApplicantApplication.objects
                .filter(
                    intake_id=exam.intake_id,
                    applicant_id__in=[
                        booking.applicant_id
                        for booking in bookings
                    ],
                )
                .select_related('program')
            )
            applications_by_applicant = {
                application.applicant_id: application
                for application in applications
            }

        def applicant_payload(booking):
            application = applications_by_applicant.get(booking.applicant_id)
            program_payload = None

            if application is not None and application.program_id:
                program = application.program
                required_sections = list(
                    program.required_standardized_sections or []
                )
                program_payload = {
                    'id': program.id,
                    'code': program.code,
                    'name': program.name,
                    'required_stanine': program.required_stanine,
                    'required_sections': required_sections,
                    'sections_configured': bool(required_sections),
                    'qualification_configured': bool(
                        required_sections
                        and program.required_stanine is not None
                    ),
                }

            return {
                'id': booking.applicant.id,
                'username': booking.applicant.username,
                'first_name': booking.applicant.first_name,
                'last_name': booking.applicant.last_name,
                'email': booking.applicant.email,
                'program': program_payload,
            }

        total_pages = total_omr_pages(len(questions))

        return Response({
            'exam': {
                'id': exam.id,
                'title': exam.title,
                'question_count': len(questions),
            },
            'schedule': {
                'id': schedule.id,
                'schedule_date': schedule.schedule_date,
                'start_time': schedule.start_time,
                'end_time': schedule.end_time,
            },
            'items_per_page': OMR_ITEMS_PER_PAGE,
            'total_pages': total_pages,
            'booked_count': len(bookings),
            'standardized_templates': [
                {
                    'code': DAT_LEVEL_2_FORM_C['code'],
                    'name': DAT_LEVEL_2_FORM_C['name'],
                    'page_count': DAT_LEVEL_2_FORM_C['page_count'],
                },
            ],
            'applicants': [
                applicant_payload(booking)
                for booking in bookings
            ],
        })


class AdmissionOMRScanView(APIView):
    permission_classes = [IsOSASOrAdmin]

    def post(self, request, exam_id, schedule_id):
        try:
            schedule = (
                AdmissionExamSchedule.objects
                .select_related('exam')
                .get(
                    id=schedule_id,
                    exam_id=exam_id,
                )
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        image_file = request.FILES.get('image')
        if image_file is None:
            return Response(
                {'error': 'A scanned answer-sheet image is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _uploaded_scan_is_image(image_file):
            return Response(
                {
                    'error': (
                        'The scanner accepts JPG, JPEG, PNG, or WEBP image '
                        'files only.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if image_file.size > 15 * 1024 * 1024:
            return Response(
                {'error': 'The scan image must be 15 MB or smaller.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        questions = list(
            schedule.exam.questions
            .all()
            .order_by('order')
        )

        try:
            scan = scan_admission_omr_page(
                image_file.read(),
                exam_id=exam_id,
                schedule_id=schedule_id,
                questions=questions,
            )
        except OMRScanError as exc:
            return Response(
                {
                    'error': exc.message,
                    'code': exc.code,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The sheet could not be processed. '
                        'Retake the photo with the whole page visible.'
                    ),
                    'code': 'SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            schedule.bookings
            .select_related('applicant')
            .filter(applicant_id=scan['applicant_id'])
            .first()
        )

        if booking is None:
            return Response(
                {
                    'error': (
                        'The detected applicant is not booked '
                        'for the selected exam batch.'
                    ),
                    'code': 'APPLICANT_NOT_IN_BATCH',
                    'detected_applicant_id': scan['applicant_id'],
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant = booking.applicant
        full_name = (
            f'{(applicant.first_name or "").strip()} '
            f'{(applicant.last_name or "").strip()}'
        ).strip() or applicant.username

        scan['applicant'] = {
            'id': applicant.id,
            'username': applicant.username,
            'name': full_name,
            'email': applicant.email,
        }
        scan['exam_title'] = schedule.exam.title
        scan['can_accept_page'] = True

        return Response(scan, status=status.HTTP_200_OK)

class AdmissionStandardizedOMRScanView(APIView):
    """
    Scan the institution's approved standardized answer document without
    modifying the paper. The applicant is selected by OSAS before scanning,
    because the standardized DAT answer document has no EvalSmart applicant-ID
    bubbles or machine code.

    This endpoint intentionally does NOT save a final result yet. It returns
    detected answers for review. Final scoring/integration is the next layer.
    """

    permission_classes = [IsOSASOrAdmin]

    def post(self, request, exam_id, schedule_id):
        try:
            schedule = (
                AdmissionExamSchedule.objects
                .select_related('exam')
                .get(
                    id=schedule_id,
                    exam_id=exam_id,
                )
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        image_file = request.FILES.get('image')
        if image_file is None:
            return Response(
                {'error': 'A standardized answer-sheet image is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _uploaded_scan_is_image(image_file):
            return Response(
                {
                    'error': (
                        'The scanner accepts JPG, JPEG, PNG, or WEBP image '
                        'files only.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if image_file.size > 15 * 1024 * 1024:
            return Response(
                {'error': 'The scan image must be 15 MB or smaller.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant_id = request.data.get('applicant')
        if not applicant_id:
            return Response(
                {
                    'error': (
                        'Select the applicant before scanning the '
                        'standardized answer sheet.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            schedule.bookings
            .select_related('applicant')
            .filter(applicant_id=applicant_id)
            .first()
        )
        if booking is None:
            return Response(
                {
                    'error': (
                        'The selected applicant is not booked for this '
                        'exam schedule.'
                    ),
                    'code': 'APPLICANT_NOT_IN_BATCH',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        page_number = request.data.get('page_number')
        template_code = (
            request.data.get('template_code')
            or DAT_LEVEL_2_FORM_C['code']
        )

        try:
            scan = scan_standardized_omr_page(
                image_file.read(),
                template_code=template_code,
                page_number=page_number,
            )
        except StandardizedOMRScanError as exc:
            return Response(
                {
                    'error': exc.message,
                    'code': exc.code,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The standardized answer sheet could not be '
                        'processed. Keep the complete page visible and '
                        'retake the image.'
                    ),
                    'code': 'STANDARDIZED_SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant = booking.applicant
        full_name = (
            f'{(applicant.first_name or "").strip()} '
            f'{(applicant.last_name or "").strip()}'
        ).strip() or applicant.username

        scan['applicant'] = {
            'id': applicant.id,
            'username': applicant.username,
            'name': full_name,
            'email': applicant.email,
        }
        scan['exam'] = {
            'id': schedule.exam.id,
            'title': schedule.exam.title,
        }
        scan['schedule'] = {
            'id': schedule.id,
            'schedule_date': schedule.schedule_date,
            'start_time': schedule.start_time,
            'end_time': schedule.end_time,
        }
        scan['can_accept_page'] = True

        return Response(scan, status=status.HTTP_200_OK)

