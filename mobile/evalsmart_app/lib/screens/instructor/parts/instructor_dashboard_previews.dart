part of '../instructor_dashboard.dart';

extension _InstructorDashboardPreviews on _InstructorDashboardState {
  void _previewInstructor(String title, {Map<String, dynamic>? subject}) {
    final subjects = subject == null
        ? List<Map<String, dynamic>>.of(_subjects)
        : [subject];
    showDashboardPreview(
      context,
      title: title,
      description: title == 'Enrolled Students'
          ? 'One row per subject enrollment. A student in two subjects appears twice.'
          : '',
      load: () async {
        if (title == 'Subjects' || title == 'My Subjects')
          return dashboardRecords(subjects);
        final groups = await Future.wait(
          subjects.map((s) async {
            final id = _toInt(s['id']);
            if (id == null) throw StateError('Subject ID unavailable');
            final students = await InstructorService.getEnrolledStudents(
              token: widget.token,
              subjectId: id,
            );
            return students
                .map(
                  (student) => DashboardPreviewItem(
                    dashboardName(student),
                    subtitle:
                        '${student['student_number'] ?? ''} · ${s['code'] ?? s['name'] ?? ''}',
                    status: 'Enrolled',
                  ),
                )
                .toList();
          }),
        );
        return groups.expand((rows) => rows).toList();
      },
    );
  }

  Widget _enrollmentChart() {
    final subjects = [
      for (final subject in _subjects)
        DashboardBar(
          (subject['code'] ?? subject['name'] ?? 'Subject').toString(),
          _toInt(subject['enrolled_students']) ?? 0,
          onTap: () =>
              _previewInstructor('Enrolled Students', subject: subject),
        ),
    ];
    void showSubjects(String title, List<DashboardBar> rows) {
      showDashboardPreview(
        context,
        title: title,
        description: 'Student enrollments per subject.',
        load: () async => rows
            .map(
              (row) => DashboardPreviewItem(
                row.label,
                subtitle: '${row.value} enrolled students',
              ),
            )
            .toList(),
      );
    }

    return DashboardDonutChart(
      title: 'Enrollment by subject',
      totalLabel: 'Enrollments',
      subtitle: subjects.length > 5
          ? 'Top 5 by enrollment; remaining subjects are grouped as Others.'
          : 'Select a subject below to preview its students.',
      loading: _isLoadingSubjects || _isRefreshingSubjects,
      error: _subjectError,
      items: dashboardTopSubjects(
        subjects,
        onOthers: (rows) => showSubjects('Other subjects', rows),
      ),
      onViewAll: () => showSubjects('All subjects', subjects),
    );
  }

  Widget _dashboardQuickActions(VoidCallback onSchedule) => Container(
    padding: const EdgeInsets.all(16),
    decoration: AdminDesign.panel,
    child: Material(
      type: MaterialType.transparency,
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.menu_book_outlined),
          title: const Text('Manage subjects'),
          subtitle: const Text('Students, exams and results'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => setState(() {
            _selectedMenu = 'My Subjects';
            _selectedSubject = null;
          }),
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.quiz_outlined),
          title: const Text('Open upcoming exam'),
          subtitle: const Text('Go to its subject tests'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _isLoadingDashboardTests || _dashboardTestsError != null
              ? null
              : _openFirstUpcomingTest,
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_today_outlined),
          title: const Text("This week's schedule"),
          subtitle: const Text('Return to the current week'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onSchedule,
        ),
      ],
      ),
    ),
  );

  Widget _examStatusChart() => DashboardDonutChart(
    title: 'Exam availability',
    totalLabel: 'Exams',
    subtitle: 'Select a status below to preview its examinations.',
    loading: _isLoadingDashboardTests,
    error: _dashboardTestsError,
    items: [
      for (final active in [true, false])
        DashboardBar(
          active ? 'Active' : 'Inactive',
          _dashboardTests.where((test) => test['is_active'] == active).length,
          onTap: () => showDashboardPreview(
            context,
            title: active ? 'Active exams' : 'Inactive exams',
            load: () async => _dashboardTests
                .where((test) => test['is_active'] == active)
                .map((test) {
                  final subject = test['_dashboard_subject'];
                  return DashboardPreviewItem(
                    (test['title'] ?? 'Exam').toString(),
                    subtitle: subject is Map
                        ? (subject['code'] ?? subject['name'] ?? '').toString()
                        : '',
                    status: active ? 'Active' : 'Inactive',
                  );
                })
                .toList(),
          ),
        ),
    ],
  );
}
