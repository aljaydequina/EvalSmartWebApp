"""Create the login first; complete the admission profile after authentication."""
from django.db import transaction
from rest_framework import permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import ApplicantProfile, User
from .serializers import UserRegisterSerializer, UserSerializer


class ApplicantAccountSerializer(UserRegisterSerializer):
    def get_fields(self):
        fields = super().get_fields()
        return {key: fields[key] for key in ('id', 'username', 'email', 'password')}

    def create(self, validated_data):
        return User.objects.create_user(role=User.Role.APPLICANT, **validated_data)


class ApplicantDetailsSerializer(UserRegisterSerializer):
    def get_fields(self):
        fields = super().get_fields()
        for key in ('id', 'username', 'email', 'password', 'applicant_profile'):
            fields.pop(key, None)
        return fields


def applicant_profile_complete(user):
    try:
        profile = user.applicant_profile
    except ApplicantProfile.DoesNotExist:
        return False
    fields = ApplicantDetailsSerializer().fields
    for name, field in fields.items():
        if field.required:
            value = getattr(user if name in ('first_name', 'last_name') else profile, name, None)
            if value is None or not str(value).strip():
                return False
    return True


class ApplicantDetailsView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        if request.user.role != User.Role.APPLICANT:
            return Response({'error': 'Only applicants can access this profile.'}, status=403)
        return Response({
            'profile_complete': applicant_profile_complete(request.user),
            'user': UserSerializer(request.user).data,
        })

    @transaction.atomic
    def put(self, request):
        user = User.objects.select_for_update().get(pk=request.user.pk)
        if user.role != User.Role.APPLICANT:
            return Response({'error': 'Only applicants can complete this profile.'}, status=403)
        if applicant_profile_complete(user):
            return Response({'error': 'Your applicant profile is already complete.'}, status=409)
        serializer = ApplicantDetailsSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = dict(serializer.validated_data)
        user.first_name = data.pop('first_name')
        user.last_name = data.pop('last_name')
        user.save(update_fields=['first_name', 'last_name'])
        ApplicantProfile.objects.update_or_create(user=user, defaults=data)
        return Response({'profile_complete': True}, status=status.HTTP_200_OK)
