part of '../student_dashboard.dart';

extension _StudentSharedActions on _StudentDashboardState {
  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() {
        _isLoadingNotifications = true;
        _notificationsError = null;
      });
    }

    try {
      final items = await StudentService.getNotifications(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _notifications = items;
        _isLoadingNotifications = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingNotifications = false;
        _notificationsError = _cleanErrorMessage(e);
      });
    }
  }

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Enroll Subject':
        content = _buildMobileEnrollSubject();
        break;

      case 'My Subjects':
        content = _buildMobileMySubjects();
        break;

      case 'Calendar':
        content = _buildMobileCalendar();
        break;

      case 'Results':
        content = _buildMobileResults();
        break;

      case 'Notifications':
        content = _buildMobileNotifications();
        break;

      case 'Settings':
        content = _buildMobileSettings();
        break;

      default:
        content = _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor:
          _studentBackground,
      body: SafeArea(
        child: content,
      ),
      bottomNavigationBar:
          _buildMobileBottomNavigation(),
    );
  }

  Widget _buildMobileCalendar() {
    return RefreshIndicator(
      onRefresh:
          _loadAcademicCalendar,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'Academic Calendar',
              subtitle:
                  'Your scheduled academic tests',
              icon: Icons
                  .calendar_month_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingCalendar)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_calendarError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load calendar',
                subtitle:
                    _calendarError!,
              )
            else if (_academicTests.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .calendar_month_outlined,
                title:
                    'No tests posted yet',
                subtitle:
                    'Tests posted by your instructors will appear here.',
              )
            else ...[
              const Text(
                'Upcoming & Ongoing',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_upcomingTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .event_available_outlined,
                  title:
                      'No upcoming tests',
                  subtitle:
                      'You have no upcoming or ongoing academic tests.',
                )
              else
                ..._upcomingTests.map(
                  (test) =>
                      Padding(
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
              const SizedBox(
                height: 20,
              ),
              const Text(
                'Completed',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_completedTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .check_circle_outline,
                  title:
                      'No completed tests',
                  subtitle:
                      'Completed academic tests will appear here.',
                )
              else
                ..._completedTests.map(
                  (test) =>
                      Padding(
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
          ],
        ),
      ),
    );
  }

  Widget _buildMobileNotifications() {
    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title: 'Notifications',
              subtitle: 'Subject invitations from your instructors',
              icon: Icons.notifications_none_rounded,
            ),
            const SizedBox(height: 22),
            if (_isLoadingNotifications)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_notificationsError != null)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load notifications',
                subtitle: _notificationsError!,
              )
            else if (_notifications.isEmpty)
              _mobileEmptyCard(
                icon: Icons.notifications_none_rounded,
                title: 'No pending invitations',
                subtitle:
                    'Invitations sent by your instructors will appear here.',
              )
            else
              ..._notifications.map(
                (invitation) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _mobileInvitationCard(invitation),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotifications() {
    Widget body;

    if (_isLoadingNotifications) {
      body = const Padding(
        padding: EdgeInsets.symmetric(
          vertical: 50,
        ),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    } else if (_notificationsError != null) {
      body = Container(
        width: 760,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFFE3E7EF),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.error,
              size: 34,
            ),
            const SizedBox(
              height: 10,
            ),
            Text(
              _notificationsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.error,
              ),
            ),
            const SizedBox(
              height: 14,
            ),
            OutlinedButton.icon(
              onPressed: _loadNotifications,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text(
                'Try Again',
              ),
            ),
          ],
        ),
      );
    } else if (_notifications.isEmpty) {
      body = SizedBox(
        width: 760,
        child: _placeholderBox(
          icon:
              Icons.notifications_none_rounded,
          title:
              'No pending invitations',
          subtitle:
              'Invitations sent by your instructors will appear here.',
        ),
      );
    } else {
      body = SizedBox(
        width: 760,
        child: Column(
          children: [
            for (final invitation
                in _notifications) ...[
              _mobileInvitationCard(
                invitation,
              ),
              const SizedBox(
                height: 12,
              ),
            ],
          ],
        ),
      );
    }

    return _simplePage(
      title: 'Notifications',
      subtitle:
          'Subject invitations from your instructors',
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pending Invitations',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        AppColors.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip:
                    'Refresh notifications',
                onPressed:
                    _isLoadingNotifications
                        ? null
                        : _loadNotifications,
                icon: const Icon(
                  Icons.refresh,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          body,
        ],
      ),
    );
  }


  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        20,
        18,
        30,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title:
                'Profile',
            subtitle:
                'Student account',
            icon: Icons
                .person_outline_rounded,
          ),
          const SizedBox(
            height: 22,
          ),
          Container(
            width:
                double.infinity,
            padding:
                const EdgeInsets.all(
              18,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                16,
              ),
              border: Border.all(
                color: const Color(
                  0xFFE3E7EF,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .primaryStart
                        .withValues(
                      alpha: 0.10,
                    ),
                    shape:
                        BoxShape.circle,
                  ),
                  child:
                      const Icon(
                    Icons
                        .person_outline_rounded,
                    color: AppColors
                        .primaryStart,
                    size: 28,
                  ),
                ),
                const SizedBox(
                  width: 14,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        widget.username,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 18,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color: AppColors
                              .textDark,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      Text(
                        widget.studentNumber.isNotEmpty
                            ? widget.studentNumber
                            : 'Student',
                        style: const TextStyle(
                          color: AppColors.textGray,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.schoolEmail.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          widget.schoolEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textGray,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          Container(
            width:
                double.infinity,
            padding:
                const EdgeInsets.all(
              16,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              border: Border.all(
                color: const Color(
                  0xFFE3E7EF,
                ),
              ),
            ),
            child:
                const Text(
              'Profile editing will be connected to the existing profile API later.',
              style: TextStyle(
                color:
                    AppColors.textGray,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          InkWell(
            onTap:
                _confirmLogout,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            child: Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius
                        .circular(
                  14,
                ),
                border: Border.all(
                  color: const Color(
                    0xFFE3E7EF,
                  ),
                ),
              ),
              child:
                  const Row(
                children: [
                  Icon(
                    Icons
                        .logout_rounded,
                    color:
                        AppColors.error,
                  ),
                  SizedBox(
                    width: 12,
                  ),
                  Expanded(
                    child: Text(
                      'Logout',
                      style:
                          TextStyle(
                        color: AppColors
                            .textDark,
                        fontWeight:
                            FontWeight
                                .w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons
                        .chevron_right,
                    color: AppColors
                        .textGray,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'My Subjects':
        currentIndex = 1;
        break;

      case 'Settings':
        currentIndex = 2;
        break;

      default:
        currentIndex = 0;
    }

    return Container(
      decoration:
          const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(
              0xFFE8EAF0,
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child:
            BottomNavigationBar(
          currentIndex:
              currentIndex,
          type:
              BottomNavigationBarType
                  .fixed,
          backgroundColor:
              Colors.white,
          elevation: 0,
          selectedItemColor:
              _studentPrimary,
          unselectedItemColor:
              AppColors.textGray,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            final label =
                switch (index) {
              1 =>
                'My Subjects',
              2 =>
                'Settings',
              _ =>
                'Dashboard',
            };

            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                    'Dashboard' ||
                label ==
                    'My Subjects') {
              _loadMySubjects();
            }

            if (label ==
                'Dashboard') {
              _loadAcademicCalendar();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .home_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .home_rounded,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .menu_book_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .menu_book_rounded,
              ),
              label:
                  'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .settings_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .settings_rounded,
              ),
              label:
                  'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadAcademicCalendar() async {
    if (mounted) {
      setState(() {
        _isLoadingCalendar = true;
        _calendarError = null;
      });
    }

    try {
      final tests = await StudentService.getAcademicCalendar(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _academicTests = tests;
        _isLoadingCalendar = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingCalendar = false;
        _calendarError = _cleanErrorMessage(e);
      });
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _prettyStatus(String value) {
    return value
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  String _formatDate(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Schedule to be announced';
    }

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  String _formatTime(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'TBA';
    }

    final parts = value.toString().split(':');
    if (parts.length < 2) return value.toString();
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value.toString();

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  Widget _calendarErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 34),
          const SizedBox(height: 10),
          Text(
            _calendarError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _loadAcademicCalendar,
            style: OutlinedButton.styleFrom(
              foregroundColor: _studentPrimary,
              side: const BorderSide(color: _studentPrimary),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textGray),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: AppColors.textGray),
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _studentPrimary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _prettyStatus(status),
        style: const TextStyle(
          fontSize: 10,
          color: _studentPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildSettings() {
    return _simplePage(
      title: 'Profile',
      subtitle:
          'Manage your personal '
          'information',
      child: Container(
        width: 680,
        padding:
            const EdgeInsets.all(
          24,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: const Color(
              0xFFE3E7EF,
            ),
          ),
          borderRadius:
              BorderRadius.circular(
            10,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment
                  .start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor:
                      AppColors
                          .primaryStart,
                  child: Icon(
                    Icons
                        .person_outline,
                    color: Colors.white,
                    size: 38,
                  ),
                ),

                const SizedBox(
                  width: 18,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        widget.username,
                        style:
                            const TextStyle(
                          fontSize: 20,
                          fontWeight:
                              FontWeight
                                  .bold,
                          color: AppColors
                              .textDark,
                        ),
                      ),

                      const SizedBox(
                        height: 5,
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
                          color: AppColors
                              .primaryStart
                              .withValues(
                            alpha: 0.10,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            20,
                          ),
                        ),
                        child: Text(
                          widget.studentNumber.isNotEmpty
                              ? widget.studentNumber
                              : 'Student',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryStart,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 24,
            ),

            const Divider(),

            const SizedBox(
              height: 18,
            ),

            const Text(
              'Profile editing will '
              'be connected to the '
              'existing profile API '
              'later.',
              style: TextStyle(
                color:
                    AppColors.textGray,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

}
