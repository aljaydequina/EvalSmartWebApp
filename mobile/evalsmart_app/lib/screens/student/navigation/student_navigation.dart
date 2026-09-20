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
                    AppColors.sidebarBg,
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
                    child:
                        const Text(
                      'Student',
                      style:
                          TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight:
                            FontWeight
                                .w600,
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
      width: 255,
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .fromLTRB(
              32,
              32,
              20,
              28,
            ),
            decoration:
                BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.white
                      .withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration:
                      BoxDecoration(
                    gradient:
                        const LinearGradient(
                      colors: [
                        AppColors
                            .primaryStart,
                        AppColors
                            .primaryEnd,
                      ],
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(8),
                  ),
                  child: const Icon(
                    Icons
                        .school_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(
                  width: 12,
                ),

                const Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'EvalSmart',
                      style: TextStyle(
                        color:
                            Colors.white,
                        fontSize: 19,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),
                    Text(
                      'Student Portal',
                      style: TextStyle(
                        color: AppColors
                            .sidebarText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 16,
          ),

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

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .fromLTRB(
              32,
              22,
              20,
              22,
            ),
            decoration:
                BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white
                      .withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                const Text(
                  'Logged in as:',
                  style: TextStyle(
                    color: AppColors
                        .sidebarText,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(
                  height: 7,
                ),

                Text(
                  widget.username,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight:
                        FontWeight
                            .w600,
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                InkWell(
                  onTap:
                      _confirmLogout,
                  borderRadius:
                      BorderRadius
                          .circular(8),
                  child:
                      const Padding(
                    padding:
                        EdgeInsets
                            .symmetric(
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout,
                          size: 20,
                          color:
                              Colors.white,
                        ),
                        SizedBox(
                          width: 12,
                        ),
                        Text(
                          'Logout',
                          style:
                              TextStyle(
                            color: Colors
                                .white,
                            fontSize: 14,
                            fontWeight:
                                FontWeight
                                    .w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
              color: AppColors.primaryStart,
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
    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STUDENT',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            FontWeight.w600,
                        letterSpacing: 0.5,
                        color:
                            AppColors.textGray,
                      ),
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    const Text(
                      'Student Dashboard',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            AppColors.textDark,
                      ),
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    Text(
                      'Welcome back, '
                      '${widget.username}!',
                      style:
                          const TextStyle(
                        fontSize: 14,
                        color:
                            AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              _buildDesktopNotificationBell(),
            ],
          ),

          const SizedBox(
            height: 28,
          ),

          Row(
            children: [
              Expanded(
                child: _statCard(
                  title:
                      'Enrolled Subjects',
                  value:
                      '${_mySubjects.length}',
                  icon: Icons
                      .menu_book_outlined,
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: _statCard(
                  title:
                      'Upcoming Exams',
                  value: '0',
                  icon: Icons
                      .description_outlined,
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: _statCard(
                  title:
                      'Completed Exams',
                  value: '0',
                  icon: Icons
                      .check_circle_outline,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 28,
          ),

          _sectionCard(
            title: 'My Subjects',
            child:
                _buildSubjectsContent(
              compact: true,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          _sectionCard(
            title:
                'Latest Results',
            child: _availableResults.isEmpty
                ? _placeholderBox(
                    icon: Icons.bar_chart_outlined,
                    title: 'No exam results yet',
                    subtitle: 'Your completed exam results will appear here after processing.',
                  )
                : Column(
                    children: _availableResults
                        .take(3)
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
