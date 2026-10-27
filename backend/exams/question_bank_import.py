"""Additive QTI 3 imports for the instructor's own Question Bank."""

from django.db import transaction
from rest_framework import permissions, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import User
from subjects.models import Subject
from .qti_import import parse_qti_upload
from .models import AcademicQuestionBankItem
from .serializers import AcademicQuestionBankItemSerializer

CONTENT_FIELDS = (
    'question_text', 'choice_a', 'choice_b', 'choice_c', 'choice_d',
    'correct_answer',
)


def _fingerprint(item):
    # Preserve case: code and case-sensitive answer choices may differ.
    return tuple(str(item[field]).strip().replace('\r\n', '\n') for field in CONTENT_FIELDS)


class AcademicQuestionBankImportView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request, subject_id):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response({'error': 'Only the assigned instructor can import questions.'}, status=403)
        # The subject lock serializes imports to this subject on PostgreSQL.
        with transaction.atomic():
            subject = Subject.objects.select_for_update().filter(
                pk=subject_id, instructor=request.user, is_active=True,
            ).first()
            if subject is None:
                return Response({'error': 'Subject not found or not assigned to you.'}, status=403)
            uploaded = request.FILES.get('file')
            if uploaded is None or not uploaded.name.lower().endswith(('.xml', '.zip')):
                return Response({'error': 'Choose a QTI 3 .xml item or .zip item-bank package.'}, status=400)
            try:
                questions = parse_qti_upload(uploaded)
            except ValueError as exc:
                return Response({'error': str(exc)}, status=400)

            metadata = {
                'usage_type': request.data.get('usage_type', 'BOTH'),
                'difficulty': request.data.get('difficulty', 'MEDIUM'),
                'topic': request.data.get('topic', ''),
                'source_reference': request.data.get('source_reference', ''),
            }
            validated = []
            for index, question in enumerate(questions, 1):
                serializer = AcademicQuestionBankItemSerializer(data={**question, **metadata})
                if not serializer.is_valid():
                    errors = '; '.join(
                        f"{field}: {' '.join(map(str, messages))}"
                        for field, messages in serializer.errors.items()
                    )
                    return Response({'error': f'Item {index}: {errors} Nothing was imported.'}, status=400)
                validated.append(serializer)

            existing = set(_fingerprint(item) for item in
                           AcademicQuestionBankItem.objects.filter(
                               subject=subject, created_by=request.user,
                           ).values(*CONTENT_FIELDS))
            imported = skipped = 0
            bloom_counts = {}
            for serializer in validated:
                key = _fingerprint(serializer.validated_data)
                if key in existing:
                    skipped += 1
                    continue
                item = serializer.save(subject=subject, created_by=request.user)
                existing.add(key)
                imported += 1
                bloom_counts[item.bloom_level] = bloom_counts.get(item.bloom_level, 0) + 1

            return Response({
                'imported_count': imported,
                'skipped_count': skipped,
                'total_count': len(questions),
                'bloom_counts': bloom_counts,
            }, status=status.HTTP_201_CREATED if imported else status.HTTP_200_OK)
