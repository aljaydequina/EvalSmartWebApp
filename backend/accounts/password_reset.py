"""Email recovery using Django's signed, expiring password-reset tokens."""
import hashlib
import logging
from urllib.parse import urlsplit

from django.conf import settings
from django.contrib.auth.tokens import PasswordResetTokenGenerator
from django.contrib.auth.views import PasswordResetConfirmView, INTERNAL_RESET_SESSION_TOKEN
from django.core.mail import send_mail
from django.db import transaction
from django.db.models import Q
from django.http import HttpResponseRedirect
from django.urls import reverse, reverse_lazy
from django.utils.decorators import method_decorator
from django.utils.encoding import force_bytes
from django.utils.http import urlsafe_base64_encode
from django.views.decorators.cache import never_cache
from django.views.decorators.csrf import csrf_protect
from django.views.decorators.debug import sensitive_post_parameters
from django.views.generic import TemplateView
from rest_framework import permissions, serializers
from rest_framework.response import Response
from rest_framework.throttling import SimpleRateThrottle
from rest_framework.views import APIView

from .models import User

logger = logging.getLogger(__name__)
GENERIC_MESSAGE = (
    'If this account is eligible, a reset link will be sent to its registered personal email. '
    'Please check your inbox and spam folder.'
)


class RecoveryTokenGenerator(PasswordResetTokenGenerator):
    def _make_hash_value(self, user, timestamp):
        # Django includes password, last login and personal email already.
        # Also revoke links after the school email is changed.
        return super()._make_hash_value(user, timestamp) + (user.school_email or '')


recovery_tokens = RecoveryTokenGenerator()


class ResetIPThrottle(SimpleRateThrottle):
    scope = 'password_reset_ip'
    rate = '10/hour'

    def get_cache_key(self, request, view):
        # Matches the current direct-to-Django development setup.
        return self.cache_format % {'scope': self.scope, 'ident': request.META.get('REMOTE_ADDR', '')}


class ResetIdentityThrottle(SimpleRateThrottle):
    scope = 'password_reset_identity'
    rate = '3/hour'

    def get_cache_key(self, request, view):
        raw = request.data.get('identifier', '')
        normalized = raw.strip().casefold() if isinstance(raw, str) else ''
        digest = hashlib.sha256(normalized.encode()).hexdigest()
        return self.cache_format % {'scope': self.scope, 'ident': digest}


class ResetRequestSerializer(serializers.Serializer):
    identifier = serializers.EmailField(max_length=254, trim_whitespace=True)


class RequestPasswordResetView(APIView):
    authentication_classes = []
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ResetIPThrottle, ResetIdentityThrottle]

    def post(self, request):
        serializer = ResetRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        identifier = serializer.validated_data['identifier']
        # Use a configured origin, never an incoming Host header or client URL.
        origin = settings.PASSWORD_RESET_BASE_URL.rstrip('/')
        parsed = urlsplit(origin)
        if (parsed.scheme not in ('http', 'https') or not parsed.netloc
                or parsed.username or parsed.password or parsed.path or parsed.query or parsed.fragment
                or (not settings.DEBUG and parsed.scheme != 'https')):
            return Response({'detail': 'Password recovery is not configured. Please contact the administrator.'}, status=503)

        if (settings.EMAIL_BACKEND == 'django.core.mail.backends.smtp.EmailBackend'
                and settings.EMAIL_HOST == 'smtp.gmail.com'
                and (not settings.EMAIL_HOST_USER or not settings.EMAIL_HOST_PASSWORD)):
            return Response({'detail': 'Password recovery is not configured. Please contact the administrator.'}, status=503)

        users = User.objects.filter(is_active=True).filter(
            Q(email__iexact=identifier) | Q(school_email__iexact=identifier)
        ).exclude(email='').order_by('pk')
        # Duplicate personal emails are allowed in the existing model. Each
        # eligible account gets its own named link, sent only to its stored email.
        for user in users:
            if not user.has_usable_password():
                continue
            uid = urlsafe_base64_encode(force_bytes(user.pk))
            token = recovery_tokens.make_token(user)
            path = reverse('password-reset-confirm', kwargs={'uidb64': uid, 'token': token})
            body = (
                f'A password reset was requested for your EvalSmart account ({user.username}).\n\n'
                f'Open this link to choose a new password:\n{origin}{path}\n\n'
                'This link expires in 15 minutes and stops working after a successful reset.\n'
                'If you did not request this, ignore this email. Your password has not changed.\n'
                'Do not share this link with anyone.\n'
            )
            try:
                sent = send_mail('Reset your EvalSmart password', body,
                                 settings.DEFAULT_FROM_EMAIL, [user.email], fail_silently=False)
                if sent != 1:
                    logger.error('Password-reset email was not accepted by the email backend.')
            except Exception:
                # No recipient, token, password, or mail-server credentials in logs.
                logger.error('Password-reset email delivery failed; check email configuration.')
        response = Response({'detail': GENERIC_MESSAGE})
        response['Cache-Control'] = 'no-store'
        return response


@method_decorator([csrf_protect, never_cache, sensitive_post_parameters()], name='dispatch')
class ConfirmPasswordResetView(PasswordResetConfirmView):
    token_generator = recovery_tokens
    template_name = 'accounts/password_reset.html'
    success_url = reverse_lazy('password-reset-complete')
    post_reset_login = False

    def get_user(self, uidb64):
        user = super().get_user(uidb64)
        return user if user and user.is_active and user.has_usable_password() else None

    def form_valid(self, form):
        # Recheck under a row lock so concurrent uses cannot reset twice on
        # PostgreSQL, and intervening account/password changes invalidate links.
        with transaction.atomic():
            user = User.objects.select_for_update().filter(pk=self.user.pk, is_active=True).first()
            token = self.request.session.get(INTERNAL_RESET_SESSION_TOKEN)
            if not user or not recovery_tokens.check_token(user, token):
                self.validlink = False
                return self.render_to_response(self.get_context_data())
            form.user = user
            form.save()
            self.request.session.pop(INTERNAL_RESET_SESSION_TOKEN, None)
        return HttpResponseRedirect(self.success_url)

    def dispatch(self, *args, **kwargs):
        response = super().dispatch(*args, **kwargs)
        response['Referrer-Policy'] = 'no-referrer'
        response['Cache-Control'] = 'no-store'
        return response


@method_decorator(never_cache, name='dispatch')
class PasswordResetCompleteView(TemplateView):
    template_name = 'accounts/password_reset.html'
    extra_context = {'complete': True}
