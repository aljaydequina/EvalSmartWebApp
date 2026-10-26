"""Controlled downloads for applicant requirement documents."""
import hmac
import logging
from pathlib import Path

from django.core import signing
from django.http import FileResponse, Http404, HttpResponseNotFound
from django.shortcuts import get_object_or_404
from django.urls import reverse
from django.utils._os import safe_join
from django.utils.crypto import salted_hmac
from django.views.static import serve
from rest_framework import permissions
from rest_framework.response import Response
from rest_framework.throttling import UserRateThrottle
from rest_framework.views import APIView

from .models import ApplicantRequirementSubmission, User


DOCUMENT_LINK_MAX_AGE = 60
DOCUMENT_SIGNING_SALT = 'applicant-requirement-download-v1'
logger = logging.getLogger('optiq.documents')


def _document_not_found(pk, reason, storage=None):
    # Keep tickets, names, paths and document contents out of diagnostic logs.
    logger.warning(
        'requirement_document denied submission_id=%s reason=%s storage=%s',
        pk, reason, type(storage).__name__ if storage is not None else 'not_opened',
    )
    raise Http404


def _preview_content_type(handle):
    # Only known document/image formats may render on the backend origin.
    # Never trust an uploaded filename or serve HTML/SVG inline.
    header = handle.read(16)
    handle.seek(0)
    if header.startswith(b'%PDF-'):
        return 'application/pdf'
    if header.startswith(b'\xff\xd8\xff'):
        return 'image/jpeg'
    if header.startswith(b'\x89PNG\r\n\x1a\n'):
        return 'image/png'
    if header.startswith((b'GIF87a', b'GIF89a')):
        return 'image/gif'
    if header[:4] == b'RIFF' and header[8:12] == b'WEBP':
        return 'image/webp'
    return None


class DocumentLinkThrottle(UserRateThrottle):
    scope = 'requirement_document_link'
    rate = '30/min'


def _can_read_document(user, submission):
    return user.is_active and (
        user.pk == submission.application.applicant_id
        or user.role in (User.Role.ADMIN, User.Role.OSAS)
    )


def _document_version(submission):
    value = f'{submission.file.name}:{submission.submitted_at.isoformat()}'
    return salted_hmac('requirement-document-version', value).hexdigest()


def _user_session(user):
    return salted_hmac('requirement-document-session', user.password).hexdigest()


class RequirementDocumentLinkView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    throttle_classes = [DocumentLinkThrottle]

    def post(self, request, pk):
        submission = get_object_or_404(
            ApplicantRequirementSubmission.objects.select_related('application'), pk=pk)
        if not _can_read_document(request.user, submission) or not submission.file:
            raise Http404
        ticket = signing.dumps({
            'submission': submission.pk,
            'user': request.user.pk,
            'session': _user_session(request.user),
            'version': _document_version(submission),
        }, salt=DOCUMENT_SIGNING_SALT)
        path = reverse('requirement-document-download', args=[pk, ticket])
        response = Response({
            'url': request.build_absolute_uri(path),
            'expires_in': DOCUMENT_LINK_MAX_AGE,
        })
        response['Cache-Control'] = 'private, no-store'
        return response


class RequirementDocumentDownloadView(APIView):
    # External viewers cannot send the app's Authorization header. A signed,
    # short-lived bearer ticket authorizes this one file instead. Treat the
    # link as confidential while it is valid; it is not a permanent public URL.
    authentication_classes = []
    permission_classes = [permissions.AllowAny]

    def get(self, request, pk, ticket):
        try:
            payload = signing.loads(ticket, salt=DOCUMENT_SIGNING_SALT,
                                    max_age=DOCUMENT_LINK_MAX_AGE)
        except signing.SignatureExpired:
            _document_not_found(pk, 'expired_link')
        except signing.BadSignature:
            _document_not_found(pk, 'invalid_signature')
        except (ValueError, TypeError):
            _document_not_found(pk, 'invalid_payload')

        if (not isinstance(payload, dict)
                or type(payload.get('submission')) is not int
                or type(payload.get('user')) is not int
                or not isinstance(payload.get('session'), str)
                or not isinstance(payload.get('version'), str)
                or not payload['session'].isascii()
                or not payload['version'].isascii()):
            _document_not_found(pk, 'invalid_payload')
        if payload['submission'] != pk:
            _document_not_found(pk, 'submission_mismatch')
        try:
            user = get_object_or_404(User, pk=payload['user'], is_active=True)
        except Http404:
            _document_not_found(pk, 'user_missing_or_inactive')
        try:
            submission = get_object_or_404(
                ApplicantRequirementSubmission.objects.select_related('application'), pk=pk)
        except Http404:
            _document_not_found(pk, 'submission_missing')
        if not submission.file:
            _document_not_found(pk, 'file_reference_missing')
        if not _can_read_document(user, submission):
            _document_not_found(pk, 'access_denied')
        if not hmac.compare_digest(payload['session'], _user_session(user)):
            _document_not_found(pk, 'session_changed')
        if not hmac.compare_digest(payload['version'], _document_version(submission)):
            _document_not_found(pk, 'document_changed')
        try:
            handle = submission.file.open('rb')
        except FileNotFoundError:
            _document_not_found(pk, 'file_missing', submission.file.storage)
        except (KeyError, ValueError, TypeError):
            _document_not_found(pk, 'file_open_error', submission.file.storage)
        content_type = _preview_content_type(handle)
        response = FileResponse(handle, as_attachment=content_type is None,
                                filename=Path(submission.file.name).name,
                                content_type=content_type or 'application/octet-stream')
        response['Cache-Control'] = 'private, no-store'
        response['Referrer-Policy'] = 'no-referrer'
        response['X-Content-Type-Options'] = 'nosniff'
        return response


def deny_public_requirements(request, path=''):
    return HttpResponseNotFound()


def serve_public_media(request, path, document_root=None, **kwargs):
    """Keep development branding public while denying private paths/aliases.

    A production static server or object store must also deny public access to
    admission_requirements; this Django guard cannot control another server.
    """
    root = Path(document_root).resolve()
    private_root = (root / 'admission_requirements').resolve()
    candidate = Path(safe_join(root, path)).resolve()
    if not candidate.is_relative_to(root) or candidate.is_relative_to(private_root):
        raise Http404
    return serve(request, path, document_root=document_root, **kwargs)
