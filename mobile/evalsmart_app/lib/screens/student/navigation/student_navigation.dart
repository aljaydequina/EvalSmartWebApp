part of '../student_dashboard.dart';

extension _StudentNavigationActions on _StudentDashboardState {
  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadMySubjects(),
      _loadAcademicCalendar(),
      _loadNotifications(),
    ]);
  }

  Widget _buildMobileDashboard() {
    final visibleSubjects =
        _mySubjects.take(3).toList();
    final visibleUpcoming =
        _upcomingTests.take(2).toList();

    return RefreshIndicator(
      onRefresh:
          _refreshMobileDashboard,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                26,
              ),
              decoration:
                  const BoxDecoration(
                color:
                    _studentPrimary,
                borderRadius:
                    BorderRadius.only(
                  bottomLeft:
                      Radius.circular(26),
                  bottomRight:
                      Radius.circular(26),
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration:
                            BoxDecoration(
                          color: AppColors
                              .primaryStart,
                          borderRadius:
                              BorderRadius
                                  .circular(11),
                        ),
                        child:
                            const Icon(
                          Icons
                              .school_outlined,
                          color:
                              Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(
                        width: 11,
                      ),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'EvalSmart',
                              style:
                                  TextStyle(
                                color: Colors
                                    .white,
                                fontSize: 18,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                            Text(
                              'Student Portal',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .sidebarText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip:
                                'Notifications',
                            onPressed: () {
                              setState(() {
                                _selectedMenu =
                                    'Notifications';
                              });
                              _loadNotifications();
                            },
                            style: IconButton
                                .styleFrom(
                              backgroundColor:
                                  Colors.white
                                      .withValues(
                                alpha: 0.10,
                              ),
                              foregroundColor:
                                  Colors.white,
                            ),
                            icon:
                                const Icon(
                              Icons
                                  .notifications_none_rounded,
                              size: 21,
                            ),
                          ),
                          if (_notifications.isNotEmpty)
                            Positioned(
                              right: -1,
                              top: -2,
                              child: Container(
                                constraints:
                                    const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                decoration:
                                    const BoxDecoration(
                                  color: AppColors.error,
                                  shape: BoxShape.circle,
                                ),
                                alignment:
                                    Alignment.center,
                                child: Text(
                                  _notifications.length > 9
                                      ? '9+'
                                      : '${_notifications.length}',
                                  style:
                                      const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight:
                                        FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip:
                            'Refresh',
                        onPressed:
                            () {
                          _refreshMobileDashboard();
                        },
                        style: IconButton
                            .styleFrom(
                          backgroundColor:
                              Colors.white
                                  .withValues(
                            alpha: 0.10,
                          ),
                          foregroundColor:
                              Colors.white,
                        ),
                        icon:
                            const Icon(
                          Icons
                              .refresh_rounded,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 26,
                  ),
                  Text(
                    'Welcome back,',
                    style: TextStyle(
                      color: Colors.white
                          .withValues(
                        alpha: 0.72,
                      ),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    widget.username,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.1,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration:
                        BoxDecoration(
                      color: Colors.white
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(20),
                    ),
                    child: Text(
                      widget.studentNumber.isNotEmpty
                          ? widget.studentNumber
                          : 'Student',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets
                      .fromLTRB(
                18,
                22,
                18,
                28,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child:
                            _mobileStatCard(
                          title:
                              'Subjects',
                          value:
                              '${_mySubjects.length}',
                          icon: Icons
                              .menu_book_outlined,
                        ),
                      ),
                      const SizedBox(
                        width: 12,
                      ),
                      Expanded(
                        child:
                            _mobileStatCard(
                          title:
                              'Upcoming',
                          value:
                              '${_upcomingTests.length}',
                          icon: Icons
                              .event_note_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 26,
                  ),
                  const Text(
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                          FontWeight.w800,
                      color:
                          AppColors.textDark,
                    ),
                  ),
                  const SizedBox(
                    height: 3,
                  ),
                  const Text(
                    'Common student actions',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  _mobileQuickAction(
                    icon: Icons
                        .add_circle_outline_rounded,
                    title:
                        'Enroll Subject',
                    subtitle:
                        'Use an invitation code to join a subject',
                    onTap: () {
                      setState(() {
                        _selectedMenu =
                            'Enroll Subject';
                      });
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child:
                            _mobileMiniAction(
                          icon: Icons
                              .calendar_month_outlined,
                          label:
                              'Calendar',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child:
                            _mobileMiniAction(
                          icon: Icons
                              .bar_chart_outlined,
                          label:
                              'Results',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Results';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 28,
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'My Subjects',
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Your enrolled classes',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_mySubjects.length >
                          3)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'My Subjects';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingSubjects)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 36,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_subjectsError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .cloud_off_outlined,
                      title:
                          'Unable to load subjects',
                      subtitle:
                          _subjectsError!,
                    )
                  else if (_mySubjects.isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .menu_book_outlined,
                      title:
                          'No enrolled subjects yet',
                      subtitle:
                          'Enroll using the invitation code provided by your instructor.',
                    )
                  else
                    ...visibleSubjects
                        .map(
                      (enrollment) =>
                          Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileStudentSubjectCard(
                          enrollment,
                          showUnenroll:
                              false,
                        ),
                      ),
                    ),
                  const SizedBox(
                    height: 20,
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Upcoming Exams',
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Tests scheduled for you',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_upcomingTests.length >
                          2)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingCalendar)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 30,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_calendarError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .calendar_month_outlined,
                      title:
                          'Unable to load exams',
                      subtitle:
                          _calendarError!,
                    )
                  else if (visibleUpcoming
                      .isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .event_available_outlined,
                      title:
                          'No upcoming exams',
                      subtitle:
                          'Your upcoming and ongoing tests will appear here.',
                    )
                  else
                    ...visibleUpcoming
                        .map(
                      (test) => Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileExamCard(
                          test,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
        color: _studentPrimary,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(30),
          bottomRight: Radius.circular(30),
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
                        'EvalSmart',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Student Portal',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFFEDC8D0),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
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
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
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
                            color: Colors.white.withValues(alpha: 0.70),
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
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Logout',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFFE3E7EF),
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
        22,
        18,
        22,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              minHeight: 126,
            ),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _studentPrimary,
                  _studentPrimaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -30,
                  top: -50,
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.055),
                    ),
                  ),
                ),
                Positioned(
                  right: 90,
                  bottom: -74,
                  child: Container(
                    width: 145,
                    height: 145,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.035),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STUDENT PORTAL',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Welcome back, ${widget.username}!',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 27,
                                height: 1.05,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Track your subjects, upcoming academic exams, and latest results in one place.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip: 'Notifications',
                            onPressed: () {
                              setState(() {
                                _selectedMenu = 'Notifications';
                              });
                              _loadNotifications();
                            },
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(46, 46),
                            ),
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              size: 22,
                            ),
                          ),
                          if (_notifications.isNotEmpty)
                            Positioned(
                              right: -2,
                              top: -3,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppColors.error,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  _notifications.length > 9
                                      ? '9+'
                                      : '${_notifications.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
                        child: _statCard(
                          title: card.$1,
                          value: card.$2,
                          icon: card.$3,
                        ),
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
                child: _buildSubjectsContent(
                  compact: true,
                ),
              );

              final upcoming = _sectionCard(
                title: 'Upcoming Exams',
                child: _isLoadingCalendar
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
                    upcoming,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: subjects,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: upcoming,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Latest Results',
            child: _isLoadingCalendar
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
                    : Column(
                        children: visibleResults
                            .map(_examCard)
                            .toList(),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarContent() {
    if (_isLoadingCalendar) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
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
            color: AppColors.textDark,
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
            color: AppColors.textDark,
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
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.school_rounded,
        color: Colors.white,
        size: 24,
      ),
    );
  }
}
