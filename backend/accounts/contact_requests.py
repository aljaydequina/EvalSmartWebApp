import logging
from django.conf import settings
from django.core.mail import EmailMessage
from rest_framework import serializers
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.throttling import AnonRateThrottle
from rest_framework.views import APIView

logger = logging.getLogger(__name__)

class ContactThrottle(AnonRateThrottle):
    rate = '3/hour'
    scope = 'contact_request'

class ContactSerializer(serializers.Serializer):
    reason = serializers.ChoiceField(choices=['instructor', 'concern'])
    name = serializers.CharField(max_length=120)
    email = serializers.EmailField(max_length=254)
    school = serializers.CharField(max_length=120, required=False, allow_blank=True)
    department = serializers.CharField(max_length=120, required=False, allow_blank=True)
    employee_id = serializers.CharField(max_length=40, required=False, allow_blank=True)
    message = serializers.CharField(max_length=1000, required=False, allow_blank=True)

    def validate(self, data):
        required = ['school', 'department'] if data['reason'] == 'instructor' else ['message']
        for field in required:
            if not data.get(field):
                raise serializers.ValidationError({field: 'This field is required.'})
        return data

class ContactRequestView(APIView):
    authentication_classes = []
    permission_classes = [AllowAny]
    throttle_classes = [ContactThrottle]

    def post(self, request):
        form = ContactSerializer(data=request.data)
        form.is_valid(raise_exception=True)
        data = form.validated_data
        subject = 'OptiQ - Instructor account request' if data['reason'] == 'instructor' else 'OptiQ - User concern'
        body = '\n'.join(f'{key.replace("_", " ").title()}: {value}' for key, value in data.items())
        body += '\n\nSubmitted through OptiQ. Verify faculty affiliation before creating an account. The reply email is supplied by the requester and is not verified.'
        try:
            if settings.EMAIL_BACKEND in ('django.core.mail.backends.console.EmailBackend', 'django.core.mail.backends.dummy.EmailBackend', 'django.core.mail.backends.filebased.EmailBackend'):
                raise RuntimeError('Non-delivery backend')
            sent = EmailMessage(subject, body, settings.DEFAULT_FROM_EMAIL,
                [getattr(settings, 'OPTIQ_SUPPORT_EMAIL', 'optiq.helpdesk@gmail.com')],
                reply_to=[data['email']]).send(fail_silently=False)
            if sent != 1:
                raise RuntimeError('Unconfirmed delivery')
        except Exception:
            logger.error('Contact request email delivery could not be confirmed.')
            return Response({'detail': 'Email delivery could not be confirmed. Contact support before retrying to avoid duplicates.'}, status=503)
        return Response({'detail': 'Your request was accepted by the email service for delivery to the admin. Account creation requires admin review.'}, status=200)
