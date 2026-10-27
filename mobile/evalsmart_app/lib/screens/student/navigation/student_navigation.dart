part of '../student_dashboard.dart';

extension _StudentNavigationActions on _StudentDashboardState {
  void _previewStudent(String title) {
    final subjects = title == 'Subjects' || title == 'Enrolled Subjects';
    final records = subjects ? _mySubjects : title.toLowerCase() == 'upcoming exams' ? _upcomingTests : title == 'Completed Exams' ? _completedTests : _availableResults;
    showDashboardPreview(context, title: title, load: () async => records.map((item) {
      final record = Map<String, dynamic>.from(item);
      final subject = record['subject'];
      if (subjects && subject is Map) return dashboardRecords([subject]).first;
      return DashboardPreviewItem((record['title'] ?? record['test_title'] ?? record['exam_title'] ?? dashboardName(record)).toString(),
        subtitle: [record['subject_name'], record['start_date'], if (record['score'] != null) 'Score: ${record['score']}/${record['total_items'] ?? '—'}'].where((v) => v != null).join(' · '));
    }).toList());
  }

  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadMySubjects(),
      _loadAcademicCalendar(),
      _loadNotifications(),
    ]);
  }

  Widget _buildMobileDashboard() => MobileDashboardPage(
    role: 'Student', name: _studentProfileUsername,
    subtitle: widget.studentNumber.isNotEmpty ? widget.studentNumber : 'Your classes, exams and results.',
    onRefresh: _refreshMobileDashboard,
    metrics: [
      DashboardPreviewCard(label: 'Subjects', onTap: _isLoadingSubjects || _isLoadingCalendar || _subjectsError != null || _calendarError != null ? null : () => _previewStudent('Subjects'), child: MobileMetricCard(title: 'Subjects', value: (_isLoadingSubjects && _mySubjects.isEmpty) || _subjectsError != null ? '—' : '${_mySubjects.length}', icon: Icons.menu_book_outlined)),
      DashboardPreviewCard(label: 'Upcoming exams', onTap: _isLoadingSubjects || _isLoadingCalendar || _subjectsError != null || _calendarError != null ? null : () => _previewStudent('Upcoming exams'), child: MobileMetricCard(title: 'Upcoming exams', value: (_isLoadingCalendar && _academicTests.isEmpty) || _calendarError != null ? '—' : '${_upcomingTests.length}', icon: Icons.event_note_outlined)),
    ],
    primaryAction: MobilePrimaryAction(title: 'My subjects',
      subtitle: 'Open your enrolled classes and learning activities.',
      icon: Icons.menu_book_outlined,
      onTap: () => setState(() => _selectedMenu = 'My Subjects')),
    actions: [
      MobileActionTile(title: 'Enroll', subtitle: 'Join with an invitation code',
        icon: Icons.add_circle_outline_rounded,
        onTap: () => setState(() => _selectedMenu = 'Enroll Subject')),
      MobileActionTile(title: 'Calendar', subtitle: 'Your exam schedule',
        icon: Icons.calendar_month_outlined, onTap: () {
          setState(() => _selectedMenu = 'Calendar'); _loadAcademicCalendar();
        }),
      MobileActionTile(title: 'Results', subtitle: 'Scores and performance',
        icon: Icons.bar_chart_outlined, onTap: () {
          setState(() => _selectedMenu = 'Results'); _loadAcademicCalendar();
        }),
      MobileActionTile(title: 'Notifications', subtitle: 'Invitations and updates',
        icon: Icons.notifications_none_rounded, onTap: () {
          setState(() => _selectedMenu = 'Notifications'); _loadNotifications();
        }),
    ],
    sections: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MobileSectionHeading(title: 'My subjects', action: TextButton(
          onPressed: () => setState(() => _selectedMenu = 'My Subjects'),
          child: const Text('View all'))),
        const SizedBox(height: 12),
        if (_isLoadingSubjects && _mySubjects.isEmpty) const LinearProgressIndicator()
        else if (_subjectsError != null) MobileEmptyCard(icon: Icons.cloud_off_outlined,
          title: 'Unable to load subjects', subtitle: _subjectsError!)
        else if (_mySubjects.isEmpty) const MobileEmptyCard(icon: Icons.menu_book_outlined,
          title: 'No enrolled subjects yet', subtitle: 'Join a subject with an invitation code.')
        else for (final enrollment in _mySubjects.take(3))
          Padding(padding: const EdgeInsets.only(bottom: 12),
            child: _mobileStudentSubjectCard(enrollment, showUnenroll: false)),
      ]),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MobileSectionHeading(title: 'Upcoming exams', action: TextButton(onPressed: () {
          setState(() => _selectedMenu = 'Calendar'); _loadAcademicCalendar();
        }, child: const Text('View all'))),
        const SizedBox(height: 12),
        if (_isLoadingCalendar && _academicTests.isEmpty) const LinearProgressIndicator()
        else if (_calendarError != null) MobileEmptyCard(icon: Icons.cloud_off_outlined,
          title: 'Unable to load exams', subtitle: _calendarError!)
        else if (_upcomingTests.isEmpty) const MobileEmptyCard(icon: Icons.event_available_outlined,
          title: 'No upcoming exams', subtitle: 'Scheduled tests will appear here.')
        else for (final exam in _upcomingTests.take(2))
          Padding(padding: const EdgeInsets.only(bottom: 12), child: _mobileExamCard(exam)),
      ]),
    ],
  );

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Enroll Subject':
        return _buildEnrollSubject();

      case 'My Subjects':
        return _buildMySubjects();

      case 'Calendar':
        return _buildExams();

      case 'Results':
        return _buildResults();

      case 'Notifications':
        return _buildNotifications();

      case 'Settings':
        return _buildSettings();

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: AdminColors.navigationPrimary,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        12,
        18,
        0,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(
              left: 10,
              right: 18,
            ),
            child: Row(
              children: [
                _StudentBrandMark(),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OptiQ',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AdminColors.adminText,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Student Portal',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AdminColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sidebarItem(
            Icons.dashboard_outlined,
            'Dashboard',
          ),
          _sidebarItem(
            Icons.add_circle_outline,
            'Enroll Subject',
          ),
          _sidebarItem(
            Icons.menu_book_outlined,
            'My Subjects',
          ),
          _sidebarItem(
            Icons.calendar_month_outlined,
            'Calendar',
          ),
          _sidebarItem(
            Icons.bar_chart_outlined,
            'Results',
          ),
          _sidebarItem(
            Icons.settings_outlined,
            'Settings',
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(
              left: 8,
              right: 16,
              bottom: 10,
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.adminText.withValues(alpha: 0.10),
                border: Border.all(
                  color: AdminColors.adminText.withValues(alpha: 0.12),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AdminColors.adminText.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: AdminColors.adminText,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _studentProfileUsername,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminColors.adminText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.studentNumber.isNotEmpty
                              ? widget.studentNumber
                              : 'Student',
                          style: TextStyle(
                            color: AdminColors.adminText.withValues(alpha: 0.68),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: 8,
              right: 16,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _confirmLogout,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        color: AdminColors.adminText,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Logout',
                        style: TextStyle(
                          color: AdminColors.adminText.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopNotificationBell() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AdminColors.adminSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AdminColors.adminBorder,
            ),
          ),
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              setState(() {
                _selectedMenu = 'Notifications';
              });

              _loadNotifications();
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _studentPrimary,
            ),
          ),
        ),
        if (_notifications.isNotEmpty)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              constraints: const BoxConstraints(
                minWidth: 20,
                minHeight: 20,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 5,
              ),
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _notifications.length > 9
                    ? '9+'
                    : '${_notifications.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }


  Widget _buildDashboardHome() {
    final visibleUpcoming = _upcomingTests.take(3).toList();
    final visibleResults = _availableResults.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeading(
            title: 'Dashboard',
            subtitle:
                'Welcome back, $_studentProfileUsername. Track your subjects, upcoming exams, and results here.',
            actions: [_buildDesktopNotificationBell()],
          ),
          const SizedBox(height: 26),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 980 ? 4 : 2;
              final spacing = 12.0;
              final width = (constraints.maxWidth -
                      (spacing * (columns - 1))) /
                  columns;

              final cards = [
                (
                  'Enrolled Subjects',
                  '${_mySubjects.length}',
                  Icons.menu_book_outlined,
                ),
                (
                  'Upcoming Exams',
                  '${_upcomingTests.length}',
                  Icons.event_note_outlined,
                ),
                (
                  'Completed Exams',
                  '${_completedTests.length}',
                  Icons.check_circle_outline_rounded,
                ),
                (
                  'Available Results',
                  '${_availableResults.length}',
                  Icons.bar_chart_rounded,
                ),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: cards
                    .map(
                      (card) => SizedBox(
                        width: width,
                        child: DashboardPreviewCard(label: card.$1,
                          onTap: _isLoadingSubjects || _isLoadingCalendar || _subjectsError != null || _calendarError != null ? null : () => _previewStudent(card.$1),
                          child: _statCard(title: card.$1, value: card.$2, icon: card.$3)),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final useColumns = constraints.maxWidth >= 980;

              final subjects = _sectionCard(
                title: 'My Subjects',
                child: _buildDashboardSubjectsGrid(),
              );

              final latestResults = _sectionCard(
                title: 'Latest Results',
                child: _isLoadingCalendar && _academicTests.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 24,
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _studentPrimary,
                          ),
                        ),
                      )
                    : visibleResults.isEmpty
                        ? _placeholderBox(
                            icon: Icons.bar_chart_outlined,
                            title: 'No exam results yet',
                            subtitle:
                                'Your completed exam results will appear here after processing.',
                          )
                        : LayoutBuilder(
                            builder: (context, resultConstraints) {
                              final availableWidth = resultConstraints.hasBoundedWidth
                                  ? resultConstraints.maxWidth
                                  : MediaQuery.sizeOf(context).width;
                              final columns = availableWidth >= 760
                                  ? 3
                                  : availableWidth >= 430
                                      ? 2
                                      : 1;
                              const gap = 10.0;
                              final cardWidth =
                                  (availableWidth - (gap * (columns - 1))) /
                                      columns;

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: visibleResults
                                    .map(
                                      (test) => SizedBox(
                                        width: cardWidth,
                                        child: _dashboardResultCard(test),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
              );

              final upcoming = _sectionCard(
                title: 'Upcoming Exams',
                child: _isLoadingCalendar && _academicTests.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 28,
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _studentPrimary,
                          ),
                        ),
                      )
                    : _calendarError != null
                        ? _placeholderBox(
                            icon: Icons.cloud_off_outlined,
                            title: 'Unable to load exams',
                            subtitle: _calendarError!,
                          )
                        : visibleUpcoming.isEmpty
                            ? _placeholderBox(
                                icon: Icons.event_available_outlined,
                                title: 'No upcoming exams',
                                subtitle:
                                    'Your upcoming and ongoing tests will appear here.',
                              )
                            : Column(
                                children: visibleUpcoming
                                    .map(_examCard)
                                    .toList(),
                              ),
              );

              if (!useColumns) {
                return Column(
                  children: [
                    subjects,
                    const SizedBox(height: 16),
                    latestResults,
                    const SizedBox(height: 16),
                    upcoming,
                  ],
                );
              }

              const gap = 16.0;
              final leftWidth = (constraints.maxWidth - gap) * 0.60;
              final rightWidth = constraints.maxWidth - gap - leftWidth;

              return Row(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: leftWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        subjects,
                        const SizedBox(height: 16),
                        latestResults,
                      ],
                    ),
                  ),
                  const SizedBox(width: gap),
                  SizedBox(
                    width: rightWidth,
                    child: upcoming,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardSubjectsGrid() {
    if (_isLoadingSubjects && _mySubjects.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            color: _studentPrimary,
          ),
        ),
      );
    }

    if (_subjectsError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _studentBorder),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              _subjectsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadMySubjects,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_mySubjects.isEmpty) {
      return _placeholderBox(
        icon: Icons.menu_book_outlined,
        title: 'No enrolled subjects yet',
        subtitle:
            'Enter the invitation code provided by your instructor to enroll.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final columns = availableWidth >= 760
            ? 3
            : availableWidth >= 430
                ? 2
                : 1;
        const gap = 10.0;
        final cardWidth = (availableWidth - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: _mySubjects
              .map(
                (enrollment) => SizedBox(
                  width: cardWidth,
                  child: _dashboardSubjectCard(enrollment),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _dashboardSubjectCard(
    Map<String, dynamic> enrollment,
  ) {
    final subject = _getSubject(enrollment);
    final code = subject['code']?.toString() ?? 'SUBJECT';
    final name = subject['name']?.toString() ?? 'Unnamed Subject';
    final instructor = subject['instructor_name']?.toString() ?? '';
    final schedule = subject['schedule']?.toString() ?? '';
    final departmentCode = subject['department_code']?.toString() ?? '';

    return Container(
      constraints: const BoxConstraints(minHeight: 136),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _studentBorder),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _studentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: _studentPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _studentTextDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: _studentSoft,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _studentPrimary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (departmentCode.isNotEmpty)
                Text(
                  departmentCode,
                  style: const TextStyle(
                    color: _studentTextMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          if (instructor.isNotEmpty)
            _studentSubjectMeta(
              Icons.person_outline_rounded,
              instructor,
            ),
          if (schedule.isNotEmpty) ...[
            const SizedBox(height: 5),
            _studentSubjectMeta(
              Icons.schedule_outlined,
              schedule,
            ),
          ],
        ],
      ),
    );
  }

  Widget _dashboardResultCard(
    Map<String, dynamic> test,
  ) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus =
        (test['score_status'] ?? 'NOT_AVAILABLE').toString().toUpperCase();

    final scheduleText = hasBatch
        ? '${_formatDate(test['schedule_date'])} • '
            '${_formatTime(test['start_time'])} - '
            '${_formatTime(test['end_time'])}'
        : 'Schedule to be announced';

    final scoreText = scoreStatus == 'PENDING'
        ? 'Score pending'
        : scoreStatus == 'AVAILABLE'
            ? '${test['score'] ?? '-'} / ${test['total_items'] ?? '-'}'
            : 'Score not available yet';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: () => _showTestInformation(test),
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 136),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: _studentBorder),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _studentSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: _studentPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _studentTextDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  _statusChip(status),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                [subjectCode, subjectName]
                    .where((value) => value.isNotEmpty)
                    .join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textGray,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              _smallInfo(Icons.schedule_outlined, scheduleText),
              const SizedBox(height: 5),
              _smallInfo(Icons.bar_chart_outlined, scoreText),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarContent() {
    if (_isLoadingCalendar && _academicTests.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_studentPrimary),
          ),
        ),
      );
    }

    if (_calendarError != null) {
      return _calendarErrorBox();
    }

    if (_academicTests.isEmpty) {
      return _placeholderBox(
        icon: Icons.calendar_month_outlined,
        title: 'No tests posted yet',
        subtitle: 'Tests posted by instructors in your enrolled subjects will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming & Ongoing',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _studentTextDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_upcomingTests.isEmpty)
          _placeholderBox(
            icon: Icons.event_available_outlined,
            title: 'No upcoming tests',
            subtitle: 'You have no upcoming or ongoing academic tests.',
          )
        else
          ..._upcomingTests.map(_examCard),
        const SizedBox(height: 28),
        const Text(
          'Completed',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _studentTextDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_completedTests.isEmpty)
          _placeholderBox(
            icon: Icons.check_circle_outline,
            title: 'No completed tests',
            subtitle: 'Completed academic tests will appear here.',
          )
        else
          ..._completedTests.map(_examCard),
      ],
    );
  }

}


class _StudentBrandMark extends StatelessWidget {
  const _StudentBrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AdminColors.adminText.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.school_rounded,
        color: AdminColors.adminText,
        size: 24,
      ),
    );
  }
}
