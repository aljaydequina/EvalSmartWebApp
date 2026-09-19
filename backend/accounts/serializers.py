from rest_framework import serializers

from .models import (
    User,
    Department,
    ApplicantApplication,
    AdmissionRequirement,
    ApplicantRequirementSubmission,
    ActivityLog,
)

from subjects.models import (
    Subject,
    Enrollment,
)


# =========================================================
# REGISTER
# =========================================================

class UserRegisterSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'email',
            'password',
        ]

        read_only_fields = [
            'id',
        ]

        extra_kwargs = {
            'password': {
                'write_only': True
            }
        }

    def create(
        self,
        validated_data
    ):
        user = User.objects.create_user(
            username=validated_data[
                'username'
            ],
            email=validated_data.get(
                'email',
                ''
            ),
            password=validated_data[
                'password'
            ],
            role=User.Role.APPLICANT
        )

        return user


# =========================================================
# USER
# =========================================================

class UserSerializer(
    serializers.ModelSerializer
):
    department_name = (
        serializers.CharField(
            source='department.name',
            read_only=True
        )
    )

    department_code = (
        serializers.CharField(
            source='department.code',
            read_only=True
        )
    )

    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'first_name',
            'last_name',
            'email',
            'role',

            'department',
            'department_name',
            'department_code',

            'is_active',
        ]

        read_only_fields = [
            'id',
        ]




# =========================================================
# ADMIN ACTIVITY LOG
# =========================================================

class ActivityLogSerializer(
    serializers.ModelSerializer
):
    actor_username = serializers.CharField(
        source='actor.username',
        read_only=True,
        allow_null=True,
    )

    actor_name = serializers.SerializerMethodField()

    action_label = serializers.CharField(
        source='get_action_type_display',
        read_only=True,
    )

    class Meta:
        model = ActivityLog

        fields = [
            'id',
            'actor',
            'actor_username',
            'actor_name',
            'action_type',
            'action_label',
            'target_type',
            'target_id',
            'target_name',
            'description',
            'metadata',
            'created_at',
        ]

        read_only_fields = fields

    def get_actor_name(
        self,
        obj
    ):
        if obj.actor is None:
            return 'System'

        first_name = (
            obj.actor.first_name or ''
        ).strip()

        last_name = (
            obj.actor.last_name or ''
        ).strip()

        full_name = (
            f'{first_name} {last_name}'
        ).strip()

        if full_name:
            return full_name

        if obj.actor.email:
            return obj.actor.email

        return obj.actor.username


# =========================================================
# ADMIN CREATE USER
# =========================================================

class AdminUserCreateSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'first_name',
            'last_name',
            'email',
            'password',
            'role',
            'department',
            'is_active',
        ]

        extra_kwargs = {
            'password': {
                'write_only': True
            },
            'username': {
                'required': False
            },
        }

    def validate_role(
        self,
        value
    ):
        valid_roles = [
            User.Role.ADMIN,
            User.Role.OSAS,
            User.Role.DEPT_HEAD,
            User.Role.INSTRUCTOR,
            User.Role.STUDENT,
            User.Role.APPLICANT,
        ]

        if value not in valid_roles:
            raise serializers.ValidationError(
                'Invalid user role.'
            )

        return value

    def validate(
        self,
        attrs
    ):
        role = attrs.get(
            'role'
        )

        department = attrs.get(
            'department'
        )

        required_roles = [
            User.Role.DEPT_HEAD,
            User.Role.INSTRUCTOR,
            User.Role.STUDENT,
        ]

        if (
            role in required_roles
            and department is None
        ):
            raise serializers.ValidationError({
                'department':
                    'A department is required '
                    'for this role.'
            })

        return attrs

    def create(
        self,
        validated_data
    ):
        if not validated_data.get(
            'username'
        ):
            email = validated_data.get(
                'email',
                ''
            )

            if email:
                validated_data[
                    'username'
                ] = email.split('@')[0]

        password = validated_data.pop(
            'password'
        )

        user = User.objects.create_user(
            password=password,
            **validated_data
        )

        return user


# =========================================================
# SUBJECT
# =========================================================

class SubjectSerializer(
    serializers.ModelSerializer
):
    instructor_username = (
        serializers.CharField(
            source='instructor.username',
            read_only=True
        )
    )

    instructor_email = (
        serializers.CharField(
            source='instructor.email',
            read_only=True
        )
    )

    instructor_name = (
        serializers.SerializerMethodField()
    )

    department_name = (
        serializers.CharField(
            source='department.name',
            read_only=True
        )
    )

    department_code = (
        serializers.CharField(
            source='department.code',
            read_only=True
        )
    )

    enrolled_students = (
        serializers.SerializerMethodField()
    )

    class Meta:
        model = Subject

        fields = [
            'id',
            'code',
            'name',

            'department',
            'department_name',
            'department_code',

            'instructor',
            'instructor_username',
            'instructor_email',
            'instructor_name',

            'schedule',
            'invitation_code',
            'is_active',

            'enrolled_students',

            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'department',
            'department_name',
            'department_code',
            'invitation_code',
            'enrolled_students',
            'created_at',
            'updated_at',
        ]

    def get_instructor_name(
        self,
        obj
    ):
        if not obj.instructor:
            return ''

        first_name = (
            obj.instructor.first_name
            or ''
        ).strip()

        last_name = (
            obj.instructor.last_name
            or ''
        ).strip()

        full_name = (
            f'{first_name} '
            f'{last_name}'
        ).strip()

        if full_name:
            return full_name

        return obj.instructor.username

    def get_enrolled_students(
        self,
        obj
    ):
        return (
            obj.enrollments.count()
        )

    def validate_code(
        self,
        value
    ):
        return (
            value
            .strip()
            .upper()
        )

    def validate_instructor(
        self,
        value
    ):
        if value is None:
            raise serializers.ValidationError(
                'An instructor is required.'
            )

        if (
            value.role
            != User.Role.INSTRUCTOR
        ):
            raise serializers.ValidationError(
                'Selected user is not '
                'an instructor.'
            )

        if not value.is_active:
            raise serializers.ValidationError(
                'Selected instructor '
                'account is inactive.'
            )

        request = self.context.get(
            'request'
        )

        if (
            request
            and request.user.is_authenticated
            and request.user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                request.user.department_id
                is None
            ):
                raise serializers.ValidationError(
                    'Your Department Head '
                    'account has no department.'
                )

            if (
                value.department_id
                !=
                request.user.department_id
            ):
                raise serializers.ValidationError(
                    'You can only assign '
                    'instructors from your '
                    'own department.'
                )

        return value


# =========================================================
# ENROLLMENT
# =========================================================

class EnrollmentSerializer(
    serializers.ModelSerializer
):
    subject = SubjectSerializer(
        read_only=True
    )

    class Meta:
        model = Enrollment

        fields = [
            'id',
            'student',
            'subject',
            'enrolled_at',
        ]

        read_only_fields = [
            'id',
            'student',
            'subject',
            'enrolled_at',
        ]


# =========================================================
# DEPARTMENT
# =========================================================

class DepartmentSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = Department

        fields = [
            'id',
            'name',
            'code',
        ]


# =========================================================
# ADMISSION REQUIREMENT
# =========================================================

class AdmissionRequirementSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = AdmissionRequirement

        fields = [
            'id',
            'name',
            'description',
            'is_required',
            'is_active',
        ]

        read_only_fields = [
            'id',
        ]


# =========================================================
# APPLICANT REQUIREMENT SUBMISSION
# =========================================================

class ApplicantRequirementSubmissionSerializer(
    serializers.ModelSerializer
):
    requirement_name = serializers.CharField(
        source='requirement.name',
        read_only=True
    )

    class Meta:
        model = ApplicantRequirementSubmission

        fields = [
            'id',
            'requirement',
            'requirement_name',
            'file',
            'review_status',
            'remarks',
            'submitted_at',
            'reviewed_at',
        ]

        read_only_fields = [
            'id',
            'review_status',
            'remarks',
            'submitted_at',
            'reviewed_at',
        ]


# =========================================================
# APPLICANT APPLICATION
# =========================================================

class ApplicantApplicationSerializer(
    serializers.ModelSerializer
):
    username = serializers.CharField(
        source='applicant.username',
        read_only=True
    )

    email = serializers.CharField(
        source='applicant.email',
        read_only=True
    )

    intake_title = serializers.CharField(
        source='intake.title',
        read_only=True
    )

    school_year = serializers.CharField(
        source='intake.school_year',
        read_only=True
    )

    program_code = serializers.CharField(
        source='program.code',
        read_only=True,
        allow_null=True,
    )

    program_name = serializers.CharField(
        source='program.name',
        read_only=True,
        allow_null=True,
    )

    program_department_name = serializers.CharField(
        source='program.department.name',
        read_only=True,
        allow_null=True,
    )

    program_department_code = serializers.CharField(
        source='program.department.code',
        read_only=True,
        allow_null=True,
    )

    requirements = (
        ApplicantRequirementSubmissionSerializer(
            source='requirement_submissions',
            many=True,
            read_only=True
        )
    )

    class Meta:
        model = ApplicantApplication

        fields = [
            'id',

            'applicant',
            'username',
            'email',

            'intake',
            'intake_title',
            'school_year',

            'program',
            'program_code',
            'program_name',
            'program_department_name',
            'program_department_code',

            'verification_status',
            'remarks',
            'submitted_at',
            'verified_at',

            'requirements',
        ]

        read_only_fields = [
            'id',

            'applicant',
            'username',
            'email',

            'intake',
            'intake_title',
            'school_year',

            'program',
            'program_code',
            'program_name',
            'program_department_name',
            'program_department_code',

            'verification_status',
            'remarks',
            'submitted_at',
            'verified_at',

            'requirements',
        ]
