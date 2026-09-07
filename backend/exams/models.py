from django.db import models

from accounts.models import User

# =========================================================
# ADMISSION INTAKE
# =========================================================

class AdmissionIntake(models.Model):

    title = models.CharField(
        max_length=200
    )

    school_year = models.CharField(
        max_length=20
    )

    description = models.TextField(
        blank=True
    )

    application_start = models.DateTimeField(
        null=True,
        blank=True
    )

    application_end = models.DateTimeField(
        null=True,
        blank=True
    )

    requirements = models.ManyToManyField(
        'accounts.AdmissionRequirement',
        blank=True,
        related_name='admission_intakes'
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        related_name='admission_intakes_created',
        limit_choices_to={
            'role': User.Role.OSAS
        }
    )

    is_published = models.BooleanField(
        default=False
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-created_at'
        ]

    def __str__(self):
        return (
            f'{self.title} - '
            f'{self.school_year}'
        )

# =========================================================
# =========================================================
# ADMISSION EXAM
# =========================================================
# =========================================================

class AdmissionExam(models.Model):
    intake = models.ForeignKey(
        AdmissionIntake,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='exams'
    )
    title = models.CharField(
        max_length=200
    )

    description = models.TextField(
        blank=True
    )

    qualifying_score = models.IntegerField(
        default=50
    )

    start_date = models.DateTimeField(
        null=True,
        blank=True
    )

    end_date = models.DateTimeField(
        null=True,
        blank=True
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    is_active = models.BooleanField(
        default=True
    )

    def __str__(self):
        return self.title


# =========================================================
# ADMISSION EXAM SCHEDULE
# =========================================================

class AdmissionExamSchedule(
    models.Model
):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='schedules'
    )

    schedule_date = models.DateField()

    start_time = models.TimeField()

    end_time = models.TimeField()

    capacity = models.PositiveIntegerField(
        default=30
    )

    is_active = models.BooleanField(
        default=True
    )

    # Optional custom deadline.
    # If empty, booking automatically closes
    # when the exam schedule starts.
    booking_deadline = models.DateTimeField(
        null=True,
        blank=True
    )

    def __str__(self):
        return (
            f'{self.exam.title} - '
            f'{self.schedule_date} '
            f'{self.start_time}'
        )

# =========================================================
# ADMISSION EXAM BOOKING
# =========================================================

class AdmissionExamBooking(
    models.Model
):
    schedule = models.ForeignKey(
        AdmissionExamSchedule,
        on_delete=models.CASCADE,
        related_name='bookings'
    )

    applicant = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='admission_bookings',
        limit_choices_to={
            'role': User.Role.APPLICANT
        }
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'schedule',
                    'applicant'
                ],
                name=(
                    'unique_'
                    'applicant_schedule'
                )
            )
        ]

    def __str__(self):
        return (
            f'{self.applicant.username} - '
            f'{self.schedule}'
        )

class AdmissionExamSection(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='sections',
    )

    title = models.CharField(
        max_length=150
    )

    instructions = models.TextField(
        blank=True
    )

    order = models.PositiveIntegerField(
        default=1
    )

    def __str__(self):
        return (
            f'{self.exam.title} - '
            f'{self.title}'
        )

    class Meta:
        ordering = ['order']

# =========================================================
# ADMISSION QUESTION
# =========================================================

class Question(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='questions'
    )
    section = models.ForeignKey(
        AdmissionExamSection,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='questions',
    )

    question_text = models.TextField()

    choice_a = models.CharField(
        max_length=255
    )

    choice_b = models.CharField(
        max_length=255
    )

    choice_c = models.CharField(
        max_length=255
    )

    choice_d = models.CharField(
        max_length=255
    )

    correct_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ]
    )

    order = models.IntegerField(
        default=0
    )

    class Meta:
        ordering = [
            'order'
        ]

    def __str__(self):
        return (
            f'Q{self.order}: '
            f'{self.question_text[:50]}'
        )


# =========================================================
# ADMISSION RESULT
# =========================================================

class AdmissionResult(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='results'
    )

    applicant = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='admission_results',
        limit_choices_to={
            'role':
                User.Role.APPLICANT
        }
    )

    score = models.PositiveIntegerField(
        default=0
    )

    total_items = models.PositiveIntegerField(
        default=0
    )

    processed_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-processed_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'exam',
                    'applicant'
                ],
                name=(
                    'unique_admission_'
                    'result_per_'
                    'applicant_exam'
                )
            )
        ]

    @property
    def qualification_status(self):
        if (
            self.score
            >=
            self.exam.qualifying_score
        ):
            return 'QUALIFIED'

        return 'NOT_QUALIFIED'

    def __str__(self):
        return (
            f'{self.applicant.username} - '
            f'{self.exam.title}: '
            f'{self.score}'
        )

class AdmissionResultAnswer(models.Model):
    result = models.ForeignKey(
        AdmissionResult,
        on_delete=models.CASCADE,
        related_name='answers',
    )

    question = models.ForeignKey(
        Question,
        on_delete=models.CASCADE,
        related_name='admission_result_answers',
    )

    selected_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ],
        null=True,
        blank=True,
    )

    is_correct = models.BooleanField(
        default=False,
    )

    class Meta:
        ordering = [
            'question__order',
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'result',
                    'question',
                ],
                name='unique_answer_per_result_question',
            )
        ]

    def __str__(self):
        return (
            f'{self.result.applicant.username} - '
            f'Q{self.question.order}: '
            f'{self.selected_answer or "BLANK"}'
        )
    
# =========================================================
# =========================================================
# ACADEMIC TEST
# =========================================================
# =========================================================

class AcademicTest(models.Model):
    subject = models.ForeignKey(
        'subjects.Subject',
        on_delete=models.CASCADE,
        related_name='academic_tests'
    )

    title = models.CharField(
        max_length=200
    )

    description = models.TextField(
        blank=True,
        default=''
    )

    qualifying_score = models.IntegerField(
        default=50
    )

    start_date = models.DateTimeField(
        null=True,
        blank=True
    )

    end_date = models.DateTimeField(
        null=True,
        blank=True
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='academic_tests_created',
        limit_choices_to={
            'role':
                User.Role.INSTRUCTOR
        }
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    is_active = models.BooleanField(
        default=True
    )

    class Meta:
        ordering = [
            '-created_at'
        ]

    def __str__(self):
        return (
            f'{self.subject.code} - '
            f'{self.title}'
        )

class AcademicTestSection(models.Model):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='sections',
    )

    title = models.CharField(
        max_length=150,
    )

    instructions = models.TextField(
        blank=True,
    )

    order = models.PositiveIntegerField(
        default=1,
    )

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.title}'
        )

    class Meta:
        ordering = ['order']

# =========================================================
# ACADEMIC BLOOM BLUEPRINT / TRACKER
# =========================================================

class AcademicBloomBlueprint(models.Model):
    class BloomLevel(models.TextChoices):
        REMEMBER = 'REMEMBER', 'Remember'
        UNDERSTAND = 'UNDERSTAND', 'Understand'
        APPLY = 'APPLY', 'Apply'
        ANALYZE = 'ANALYZE', 'Analyze'
        EVALUATE = 'EVALUATE', 'Evaluate'
        CREATE = 'CREATE', 'Create'

    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='bloom_blueprints',
    )

    bloom_level = models.CharField(
        max_length=20,
        choices=BloomLevel.choices,
    )

    target_count = models.PositiveIntegerField(
        default=0,
    )

    class Meta:
        ordering = ['id']
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'test',
                    'bloom_level',
                ],
                name='unique_bloom_level_per_academic_test',
            )
        ]

    @property
    def actual_count(self):
        return self.test.questions.filter(
            bloom_level=self.bloom_level,
        ).count()

    @property
    def remaining_count(self):
        return max(
            self.target_count - self.actual_count,
            0,
        )

    @property
    def is_complete(self):
        return self.actual_count >= self.target_count

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.get_bloom_level_display()}: '
            f'{self.actual_count}/{self.target_count}'
        )


# =========================================================
# ACADEMIC QUESTION
# =========================================================

class AcademicQuestion(models.Model):
    class BloomLevel(models.TextChoices):
        REMEMBER = 'REMEMBER', 'Remember'
        UNDERSTAND = 'UNDERSTAND', 'Understand'
        APPLY = 'APPLY', 'Apply'
        ANALYZE = 'ANALYZE', 'Analyze'
        EVALUATE = 'EVALUATE', 'Evaluate'
        CREATE = 'CREATE', 'Create'

    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='questions'
    )

    section = models.ForeignKey(
    AcademicTestSection,
    on_delete=models.SET_NULL,
    null=True,
    blank=True,
    related_name='questions',
)

    question_text = models.TextField()

    choice_a = models.CharField(
        max_length=255
    )

    choice_b = models.CharField(
        max_length=255
    )

    choice_c = models.CharField(
        max_length=255
    )

    choice_d = models.CharField(
        max_length=255
    )

    correct_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ]
    )

    bloom_level = models.CharField(
        max_length=20,
        choices=BloomLevel.choices,
        default=BloomLevel.REMEMBER,
    )

    bloom_confidence = models.PositiveSmallIntegerField(
        default=0,
    )

    order = models.PositiveIntegerField(
        default=1
    )

    class Meta:
        ordering = [
            'order'
        ]

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'Q{self.order}'
        )


# =========================================================
# ACADEMIC TEST SCHEDULE / BATCH
# =========================================================

class AcademicTestSchedule(
    models.Model
):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='schedules'
    )

    schedule_date = models.DateField()

    start_time = models.TimeField()

    end_time = models.TimeField()

    capacity = models.PositiveIntegerField(
        default=30
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            'schedule_date',
            'start_time'
        ]

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.schedule_date} '
            f'{self.start_time}'
        )


# =========================================================
# ACADEMIC TEST PARTICIPANT
#
# IMPORTANT:
# Student must be enrolled in the SUBJECT before the API
# will allow the instructor to put them in a batch.
# =========================================================

class AcademicTestParticipant(
    models.Model
):
    schedule = models.ForeignKey(
        AcademicTestSchedule,
        on_delete=models.CASCADE,
        related_name='participants'
    )

    student = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='academic_test_batches',
        limit_choices_to={
            'role':
                User.Role.STUDENT
        }
    )

    added_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            'student__last_name',
            'student__first_name'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'schedule',
                    'student'
                ],
                name=(
                    'unique_student_'
                    'academic_test_schedule'
                )
            )
        ]

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.schedule}'
        )


# =========================================================
# ACADEMIC RESULT
# =========================================================

class AcademicResult(models.Model):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='results'
    )

    student = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='academic_results',
        limit_choices_to={
            'role':
                User.Role.STUDENT
        }
    )

    score = models.PositiveIntegerField(
        default=0
    )

    total_items = models.PositiveIntegerField(
        default=0
    )

    processed_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-processed_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'test',
                    'student'
                ],
                name=(
                    'unique_academic_'
                    'result_per_'
                    'student_test'
                )
            )
        ]

    @property
    def status(self):
        if (
            self.score
            >=
            self.test.qualifying_score
        ):
            return 'PASSED'

        return 'FAILED'

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.test.title}: '
            f'{self.score}'
        )