from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.permissions import IsOSASOrAdmin

from .models import AdmissionExamSchedule
from .omr import (
    OMR_ITEMS_PER_PAGE,
    OMRScanError,
    scan_admission_omr_page,
    total_omr_pages,
)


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
            'applicants': [
                {
                    'id': booking.applicant.id,
                    'username': booking.applicant.username,
                    'first_name': booking.applicant.first_name,
                    'last_name': booking.applicant.last_name,
                    'email': booking.applicant.email,
                }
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

        content_type = (image_file.content_type or '').lower()
        if content_type and not content_type.startswith('image/'):
            return Response(
                {'error': 'The scanner accepts image files only.'},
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
