part of '../instructor_dashboard.dart';

extension _InstructorNavigationActions on _InstructorDashboardState {
  Widget _buildMobileScaffold() {
    if (_selectedSubject != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _buildMobileSubjectDetails()),
      );
    }

    Widget content;

    switch (_selectedMenu) {
      case 'My Subjects':
        content = _buildMobileMySubjects();
        break;
      case 'OMR Scanner':
        content = InstructorAcademicScannerScreen(token: widget.token);
        break;
      case 'Settings':
        content = _buildMobileSettings();
        break;
      default:
        content = _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: content),
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Widget _buildMobileDashboard() {
    final visibleSubjects = _subjects.take(3).toList();

    return RefreshIndicator(
      onRefresh: () => _loadSubjects(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
              decoration: const BoxDecoration(
                color: AppColors.sidebarBg,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(26),
                  bottomRight: Radius.circular(26),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primaryStart,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.school_outlined,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EvalSmart',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Instructor Portal',
                              style: TextStyle(
                                color: AppColors.sidebarText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: _isRefreshingSubjects
                            ? null
                            : () => _loadSubjects(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                          foregroundColor: Colors.white,
                        ),
                        icon: _isRefreshingSubjects
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 21),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Welcome back,',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Instructor',
                      style: TextStyle(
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
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _mobileStatCard(
                          title: 'Subjects',
                          value: '${_subjects.length}',
                          icon: Icons.menu_book_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _mobileStatCard(
                          title: 'Students',
                          value: '${_totalStudents()}',
                          icon: Icons.people_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Subjects',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Your assigned classes',
                              style: TextStyle(
                                color: AppColors.textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_subjects.length > 3)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedMenu = 'My Subjects';
                            });
                          },
                          child: const Text('View all'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingSubjects)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_subjectError != null && _subjects.isEmpty)
                    _mobileEmptyCard(
                      icon: Icons.cloud_off_outlined,
                      title: 'Unable to load subjects',
                      subtitle: _subjectError!,
                    )
                  else if (_subjects.isEmpty)
                    _mobileEmptyCard(
                      icon: Icons.menu_book_outlined,
                      title: 'No assigned subjects',
                      subtitle: 'Your assigned subjects will appear here.',
                    )
                  else
                    ...visibleSubjects.map(
                      (subject) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _mobileSubjectCard(subject),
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

  Widget _buildMobileMySubjects() {
    return RefreshIndicator(
      onRefresh: () => _loadSubjects(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title: 'My Subjects',
              subtitle: 'Subjects assigned to you',
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 22),
            if (_isLoadingSubjects)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_subjectError != null && _subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load subjects',
                subtitle: _subjectError!,
              )
            else if (_subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.menu_book_outlined,
                title: 'No assigned subjects',
                subtitle: 'Your assigned subjects will appear here.',
              )
            else
              ..._subjects.map(
                (subject) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _mobileSubjectCard(subject),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title: 'Profile',
            subtitle: 'Instructor account',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE3E7EF)),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryStart,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Instructor',
                        style: TextStyle(
                          color: AppColors.textGray,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: _confirmLogout,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.logout_rounded, color: AppColors.error),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Logout',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textGray),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileSubjectDetails() {
    final subject = _selectedSubject!;
    final code = subject['code']?.toString() ?? '';
    final name = subject['name']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedSubject = null;
                    _selectedSubjectTab = 'Overview';
                  });
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE3E7EF)),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      code,
                      style: const TextStyle(
                        color: AppColors.primaryStart,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF1F6),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _mobileSubjectTab(
                    'Overview',
                    Icons.dashboard_outlined,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Students',
                    Icons.people_outline,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Tests',
                    Icons.assignment_outlined,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Question Bank',
                    Icons.inventory_2_outlined,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Results',
                    Icons.bar_chart_outlined,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),
          if (_selectedSubjectTab == 'Students') _buildStudents(subject),
          if (_selectedSubjectTab == 'Tests') _buildTests(subject),
          if (_selectedSubjectTab == 'Question Bank')
            _buildQuestionBank(subject),
          if (_selectedSubjectTab == 'Results')
            _buildAcademicResults(subject),
        ],
      ),
    );
  }

  Widget _mobileSubjectTab(String label, IconData icon) {
    final selected = _selectedSubjectTab == label;

    return InkWell(
      onTap: () => _selectSubjectTab(label),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primaryStart : AppColors.textGray,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? AppColors.primaryStart : AppColors.textGray,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'My Subjects':
        currentIndex = 1;
        break;
      case 'OMR Scanner':
        currentIndex = 2;
        break;
      case 'Settings':
        currentIndex = 3;
        break;
      default:
        currentIndex = 0;
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE8EAF0))),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: AppColors.primaryStart,
          unselectedItemColor: AppColors.textGray,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            final label = switch (index) {
              1 => 'My Subjects',
              2 => 'OMR Scanner',
              3 => 'Settings',
              _ => 'Dashboard',
            };

            setState(() {
              _selectedMenu = label;
              _selectedSubject = null;
              _selectedSubjectTab = 'Overview';
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.document_scanner_outlined),
              activeIcon: Icon(Icons.document_scanner_rounded),
              label: 'Scanner',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobilePageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryStart.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryStart, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textGray,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobileStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryStart, size: 19),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileSubjectCard(Map<String, dynamic> subject) {
    final code = subject['code']?.toString() ?? '';
    final name = subject['name']?.toString() ?? '';
    final schedule = subject['schedule']?.toString() ?? '';
    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openSubject(subject),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE3E7EF)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryStart.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: AppColors.primaryStart,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      code,
                      style: const TextStyle(
                        color: AppColors.primaryStart,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 7,
                      children: [
                        _mobileMeta(
                          Icons.people_outline_rounded,
                          '$enrolled student${enrolled == 1 ? '' : 's'}',
                        ),
                        if (schedule.isNotEmpty)
                          _mobileMeta(Icons.schedule_outlined, schedule),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileMeta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textGray),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryStart, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // DESKTOP / WEB CONTENT
  // =========================================================

  Widget _buildContent() {
    Widget page;
    String pageKey;

    if (_selectedSubject != null) {
      final subjectId =
          _selectedSubject?['id']?.toString() ?? 'selected';

      page = _buildSubjectDetails();
      pageKey = 'subject-$subjectId-$_selectedSubjectTab';
    } else {
      switch (_selectedMenu) {
        case 'My Subjects':
          page = _buildMySubjects();
          pageKey = 'my-subjects';
          break;

        case 'OMR Scanner':
          page = InstructorAcademicScannerScreen(token: widget.token);
          pageKey = 'omr-scanner';
          break;

        case 'Settings':
          page = _buildSettings();
          pageKey = 'settings';
          break;

        default:
          page = _buildDashboard();
          pageKey = 'dashboard';
      }
    }

    return AnimatedSwitcher(
      duration: const Duration(
        milliseconds: 250,
      ),
      reverseDuration: const Duration(
        milliseconds: 180,
      ),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (
        currentChild,
        previousChildren,
      ) {
        return Stack(
          alignment: Alignment.topLeft,
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (
        child,
        animation,
      ) {
        final slideAnimation =
            Tween<Offset>(
          begin: const Offset(
            0.012,
            0,
          ),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
        );

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slideAnimation,
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>(
          pageKey,
        ),
        child: page,
      ),
    );
  }

  // =========================================================
  // DESKTOP / WEB SIDEBAR
  // =========================================================

  Widget _buildSidebar() {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: Color(0xFF7A0019),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 18, 0, 16),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 10,
                right: 18,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(
                        12,
                      ),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EvalSmart',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                        SizedBox(
                          height: 2,
                        ),
                        Text(
                          'Instructor Portal',
                          style: TextStyle(
                            color: Color(0xFFEDC8D0),
                            fontSize: 10.5,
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
              Icons.dashboard_rounded,
              'Dashboard',
            ),

            _sidebarItem(
              Icons.menu_book_rounded,
              'My Subjects',
            ),

            _sidebarItem(
              Icons.document_scanner_rounded,
              'OMR Scanner',
            ),

            _sidebarItem(
              Icons.settings_rounded,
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
                          'Instructor',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),
            InkWell(
              onTap: _confirmLogout,
              borderRadius: BorderRadius.circular(9),
              child: const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Logout',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    const primaryMaroon = Color(0xFF7A0019);

    final selected =
        _selectedMenu == label &&
        _selectedSubject == null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 4,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius:
            BorderRadius.circular(
          11,
        ),
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedMenu = label;
              _selectedSubject = null;
              _selectedSubjectTab =
                  'Overview';
            });

            if (label == 'Dashboard' ||
                label == 'My Subjects') {
              _loadSubjects();
            }
          },
          borderRadius:
              BorderRadius.circular(
            11,
          ),
          child: AnimatedContainer(
            duration: const Duration(
              milliseconds: 220,
            ),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white
                  : Colors.transparent,
              borderRadius:
                  BorderRadius.circular(
                11,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black
                            .withValues(
                          alpha: 0.05,
                        ),
                        blurRadius: 10,
                        offset:
                            const Offset(
                          0,
                          2,
                        ),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(
                    milliseconds: 180,
                  ),
                  transitionBuilder: (
                    child,
                    animation,
                  ) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: Icon(
                    icon,
                    key: ValueKey<bool>(
                      selected,
                    ),
                    size: 20,
                    color: selected
                        ? primaryMaroon
                        : const Color(
                            0xFFE7CED4,
                          ),
                  ),
                ),
                const SizedBox(
                  width: 12,
                ),
                AnimatedDefaultTextStyle(
                  duration: const Duration(
                    milliseconds: 200,
                  ),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    color: selected
                        ? primaryMaroon
                        : const Color(
                            0xFFF7EDEF,
                          ),
                    fontSize: 13,
                    fontWeight: selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                  child: Text(
                    label,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // DESKTOP / WEB DASHBOARD
  // =========================================================

  Widget _buildDashboard() {
    const primaryMaroon = Color(0xFF7A0019);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);
    const background = Color(0xFFF7F8FA);

    return Container(
      color: background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          34,
          26,
          34,
          40,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 1480,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 124,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: primaryMaroon,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0.20,
                          child: Image.asset(
                            'assets/images/enverga_login_background.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primaryMaroon,
                                primaryMaroon.withValues(alpha: 0.88),
                                Colors.transparent,
                              ],
                              stops: const [0, 0.48, 1],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 17,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'INSTRUCTOR PORTAL',
                                    style: TextStyle(
                                      color: Color(0xFFEDC8D0),
                                      fontSize: 10.5,
                                      letterSpacing: 0.7,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Welcome back, ${widget.username}!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      height: 1.05,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Manage your subjects, students, and assessments in one place.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 18),
                            OutlinedButton.icon(
                              onPressed: _isRefreshingSubjects
                                  ? null
                                  : () {
                                      _loadSubjects();
                                    },
                              icon: _isRefreshingSubjects
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.refresh_rounded,
                                      size: 17,
                                    ),
                              label: const Text('Refresh'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                Row(
                  children: [
                    Expanded(
                      child:
                          _desktopMetricCard(
                        title: 'My Subjects',
                        value:
                            '${_subjects.length}',
                        subtitle:
                            'Subjects you currently manage',
                        icon: Icons
                            .menu_book_rounded,
                      ),
                    ),
                    const SizedBox(
                      width: 16,
                    ),
                    Expanded(
                      child:
                          _desktopMetricCard(
                        title:
                            'Enrolled Students',
                        value:
                            '${_totalStudents()}',
                        subtitle:
                            'Students across your subjects',
                        icon: Icons
                            .groups_2_rounded,
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 22,
                ),

                LayoutBuilder(
                  builder: (
                    context,
                    constraints,
                  ) {
                    final isWide =
                        constraints.maxWidth >=
                        1050;

                    if (!isWide) {
                      return Column(
                        children: [
                          _desktopWeeklyTimetable(),
                          const SizedBox(
                            height: 16,
                          ),
                          _desktopUpcomingActivities(),
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child:
                              _desktopWeeklyTimetable(),
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                        Expanded(
                          flex: 2,
                          child:
                              _desktopUpcomingActivities(),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(
                  height: 22,
                ),

                _desktopSubjectSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    const primaryMaroon = Color(0xFF7A0019);
    const softMaroon = Color(0xFFF8E8EC);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);
    const border = Color(0xFFE5E7EB);

    return Container(
      constraints: const BoxConstraints(
        minHeight: 132,
      ),
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
            blurRadius: 14,
            offset: const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: softMaroon,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              icon,
              color: primaryMaroon,
              size: 24,
            ),
          ),
          const SizedBox(
            width: 16,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    color: mutedText,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  value,
                  style:
                      const TextStyle(
                    color: darkText,
                    fontSize: 27,
                    height: 1,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
                const SizedBox(
                  height: 7,
                ),
                Text(
                  subtitle,
                  style:
                      const TextStyle(
                    color: mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _dashboardScheduleDays(
    Map<String, dynamic> subject,
  ) {
    final raw =
        subject['schedule_days'];

    if (raw is! List) {
      return [];
    }

    return raw
        .map(
          (item) =>
              item.toString().trim().toUpperCase(),
        )
        .where(
          (day) => day.isNotEmpty,
        )
        .toList();
  }

  int? _dashboardTimeMinutes(
    dynamic value,
  ) {
    final text =
        value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final parts =
        text.split(':');

    if (parts.length < 2) {
      return null;
    }

    final hour =
        int.tryParse(
      parts[0],
    );

    final minute =
        int.tryParse(
      parts[1],
    );

    if (
      hour == null ||
      minute == null
    ) {
      return null;
    }

    return (
      hour * 60 +
      minute
    );
  }

  String _dashboardFriendlyTime(
    dynamic value,
  ) {
    final minutes =
        _dashboardTimeMinutes(
      value,
    );

    if (minutes == null) {
      return (
        value?.toString().trim() ??
        ''
      );
    }

    final hour =
        minutes ~/ 60;

    final minute =
        minutes % 60;

    final displayHour =
        hour % 12 == 0
            ? 12
            : hour % 12;

    final period =
        hour < 12
            ? 'AM'
            : 'PM';

    return (
      '$displayHour:'
      '${minute.toString().padLeft(2, '0')} '
      '$period'
    );
  }

  String _dashboardScheduleTime(
    Map<String, dynamic> subject,
  ) {
    final start =
        _dashboardFriendlyTime(
      subject[
          'schedule_start_time'],
    );

    final end =
        _dashboardFriendlyTime(
      subject[
          'schedule_end_time'],
    );

    if (
      start.isNotEmpty &&
      end.isNotEmpty
    ) {
      return '$start - $end';
    }

    return (
      subject['schedule']
              ?.toString()
              .trim() ??
          ''
    );
  }

  String _dashboardMonthShort(
    int month,
  ) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[
      month - 1
    ];
  }

  String _dashboardWeekRangeLabel() {
    final end =
        _dashboardWeekStart.add(
      const Duration(
        days: 4,
      ),
    );

    if (
      _dashboardWeekStart.month ==
          end.month &&
      _dashboardWeekStart.year ==
          end.year
    ) {
      return (
        '${_dashboardMonthShort(_dashboardWeekStart.month)} '
        '${_dashboardWeekStart.day} - '
        '${end.day}, '
        '${end.year}'
      );
    }

    return (
      '${_dashboardMonthShort(_dashboardWeekStart.month)} '
      '${_dashboardWeekStart.day} - '
      '${_dashboardMonthShort(end.month)} '
      '${end.day}, '
      '${end.year}'
    );
  }

  bool _dashboardSameDate(
    DateTime a,
    DateTime b,
  ) {
    return (
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day
    );
  }

  List<({
    String code,
    String label,
    DateTime date,
  })> _dashboardVisibleDays() {
    final hasSaturday =
        _subjects.any(
      (subject) {
        return _dashboardScheduleDays(
          subject,
        ).contains(
          'SAT',
        );
      },
    );

    final count =
        hasSaturday
            ? 6
            : 5;

    const codes = [
      'MON',
      'TUE',
      'WED',
      'THU',
      'FRI',
      'SAT',
    ];

    const labels = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
    ];

    return List.generate(
      count,
      (index) {
        return (
          code: codes[index],
          label: labels[index],
          date:
              _dashboardWeekStart.add(
            Duration(
              days: index,
            ),
          ),
        );
      },
    );
  }

  Widget _desktopWeeklyTimetable() {
    const primaryMaroon =
        Color(0xFF7A0019);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);

    final days =
        _dashboardVisibleDays();

    return Container(
      height: 430,
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: const Color(
                    0xFFF8E8EC,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .calendar_month_outlined,
                  color:
                      primaryMaroon,
                  size: 20,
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
                      'Weekly Schedule',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Your scheduled classes for this week',
                      style: TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _dashboardWeekRangeLabel(),
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
              const SizedBox(
                width: 9,
              ),
              _dashboardWeekArrow(
                Icons
                    .chevron_left_rounded,
                () {
                  setState(() {
                    _dashboardWeekStart =
                        _dashboardWeekStart
                            .subtract(
                      const Duration(
                        days: 7,
                      ),
                    );
                  });
                },
              ),
              const SizedBox(
                width: 6,
              ),
              _dashboardWeekArrow(
                Icons
                    .chevron_right_rounded,
                () {
                  setState(() {
                    _dashboardWeekStart =
                        _dashboardWeekStart
                            .add(
                      const Duration(
                        days: 7,
                      ),
                    );
                  });
                },
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            children: [
              const SizedBox(
                width: 50,
              ),
              for (final day
                  in days)
                Expanded(
                  child:
                      _dashboardDayHeader(
                    day,
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 8,
          ),

          Expanded(
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 50,
                  child:
                      _dashboardTimeAxis(),
                ),
                Expanded(
                  child:
                      _dashboardCalendarGrid(
                    days,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardWeekArrow(
    IconData icon,
    VoidCallback onPressed,
  ) {
    return InkWell(
      onTap: onPressed,
      borderRadius:
          BorderRadius.circular(
        8,
      ),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            8,
          ),
          border: Border.all(
            color: const Color(
              0xFFE5E7EB,
            ),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: const Color(
            0xFF667085,
          ),
        ),
      ),
    );
  }

  Widget _dashboardDayHeader(
    ({
      String code,
      String label,
      DateTime date,
    }) day,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);

    final now =
        DateTime.now();

    final isToday =
        _dashboardSameDate(
      day.date,
      now,
    );

    return Container(
      margin:
          const EdgeInsets.symmetric(
        horizontal: 3,
      ),
      padding:
          const EdgeInsets.symmetric(
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: isToday
            ? const Color(
                0xFFF8E8EC,
              )
            : const Color(
                0xFFF8F9FB,
              ),
        borderRadius:
            BorderRadius.circular(
          7,
        ),
      ),
      child: Column(
        children: [
          Text(
            day.label,
            style: TextStyle(
              color: isToday
                  ? primaryMaroon
                  : const Color(
                      0xFF344054,
                    ),
              fontSize: 10,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 2,
          ),
          Text(
            '${_dashboardMonthShort(day.date.month)} ${day.date.day}',
            style: TextStyle(
              color: isToday
                  ? primaryMaroon
                  : const Color(
                      0xFF667085,
                    ),
              fontSize: 9,
              fontWeight:
                  isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardTimeAxis() {
    const labels = [
      (8, '8:00'),
      (10, '10:00'),
      (12, '12:00'),
      (14, '14:00'),
      (16, '16:00'),
    ];

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        const startHour = 8;
        const endHour = 18;

        final height =
            constraints.maxHeight;

        return Stack(
          clipBehavior:
              Clip.none,
          children: [
            for (final item
                in labels)
              Positioned(
                top:
                    ((item.$1 -
                                startHour) /
                            (endHour -
                                startHour)) *
                        height -
                    6,
                right: 8,
                child: Text(
                  item.$2,
                  style:
                      const TextStyle(
                    color:
                        Color(
                      0xFF667085,
                    ),
                    fontSize: 9,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _dashboardCalendarGrid(
    List<({
      String code,
      String label,
      DateTime date,
    })> days,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        const startMinutes =
            8 * 60;
        const endMinutes =
            18 * 60;

        final totalMinutes =
            endMinutes -
            startMinutes;

        final gridHeight =
            constraints.maxHeight;

        final columnWidth =
            constraints.maxWidth /
            days.length;

        final children = <
            Widget>[];

        // Vertical column separators.
        for (
          int index = 0;
          index <= days.length;
          index++
        ) {
          children.add(
            Positioned(
              left:
                  columnWidth *
                  index,
              top: 0,
              bottom: 0,
              child: Container(
                width: 1,
                color: const Color(
                  0xFFE7E9EE,
                ),
              ),
            ),
          );
        }

        // Horizontal time lines every 2 hours.
        for (
          int hour = 8;
          hour <= 18;
          hour += 2
        ) {
          final top =
              ((hour * 60 -
                          startMinutes) /
                      totalMinutes) *
                  gridHeight;

          children.add(
            Positioned(
              left: 0,
              right: 0,
              top: top,
              child: Container(
                height: 1,
                color: const Color(
                  0xFFE7E9EE,
                ),
              ),
            ),
          );
        }

        for (
          int dayIndex = 0;
          dayIndex < days.length;
          dayIndex++
        ) {
          final day =
              days[dayIndex];

          final daySubjects =
              _subjects.where(
            (subject) {
              return _dashboardScheduleDays(
                subject,
              ).contains(
                day.code,
              );
            },
          ).toList();

          for (final subject
              in daySubjects) {
            final start =
                _dashboardTimeMinutes(
              subject[
                  'schedule_start_time'],
            );

            final end =
                _dashboardTimeMinutes(
              subject[
                  'schedule_end_time'],
            );

            if (
              start == null ||
              end == null ||
              end <= start
            ) {
              continue;
            }

            final visibleStart =
                start.clamp(
              startMinutes,
              endMinutes,
            );

            final visibleEnd =
                end.clamp(
              startMinutes,
              endMinutes,
            );

            if (
              visibleEnd <=
              visibleStart
            ) {
              continue;
            }

            // Calendar rows are displayed in 2-hour boxes
            // (8-10, 10-12, 12-14, etc.). For the compact event
            // card, center the card inside the box that contains
            // the class start time instead of anchoring the card
            // directly to the exact minute. This keeps the visual
            // card perfectly centered between the horizontal lines.
            const slotMinutes = 120;

            final relativeStart =
                visibleStart -
                startMinutes;

            final slotIndex =
                relativeStart ~/
                slotMinutes;

            final slotStart =
                startMinutes +
                (slotIndex *
                    slotMinutes);

            final slotEnd =
                (slotStart +
                        slotMinutes)
                    .clamp(
              startMinutes,
              endMinutes,
            );

            final slotTop =
                ((slotStart -
                            startMinutes) /
                        totalMinutes) *
                    gridHeight;

            final slotBottom =
                ((slotEnd -
                            startMinutes) /
                        totalMinutes) *
                    gridHeight;

            final slotHeight =
                slotBottom -
                slotTop;

            const eventHeight =
                34.0;

            final centeredTop =
                slotTop +
                ((slotHeight -
                            eventHeight) /
                        2);

            children.add(
              Positioned(
                left:
                    dayIndex *
                        columnWidth +
                    6,
                width:
                    columnWidth -
                    12,
                top: centeredTop,
                height:
                    eventHeight,
                child:
                    _dashboardScheduleBlock(
                  subject,
                ),
              ),
            );
          }
        }

        return Stack(
          clipBehavior:
              Clip.none,
          children: children,
        );
      },
    );
  }

  Widget _dashboardScheduleBlock(
    Map<String, dynamic> subject,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);

    final code =
        subject['code']
                ?.toString() ??
            '';

    final name =
        subject['name']
                ?.toString() ??
            '';

    final time =
        _dashboardScheduleTime(
      subject,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _openSubject(
            subject,
          );
        },
        borderRadius:
            BorderRadius.circular(
          7,
        ),
        child: LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            final compact =
                constraints.maxHeight <
                58;

            if (compact) {
              return Container(
                decoration: BoxDecoration(
                  color: const Color(
                    0xFFF8E8EC,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    7,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFFEFC8D2,
                    ),
                  ),
                ),
                child: Stack(
                  alignment:
                      Alignment.center,
                  children: [
                    Positioned(
                      left: 5,
                      top: 5,
                      bottom: 5,
                      child: Container(
                        width: 3,
                        decoration:
                            BoxDecoration(
                          color:
                              primaryMaroon,
                          borderRadius:
                              BorderRadius.circular(
                            10,
                          ),
                        ),
                      ),
                    ),
                    // Center the label in the usable area AFTER the
                    // maroon accent bar. Equal left/right padding centers
                    // it geometrically in the whole card, but the accent
                    // makes it look left-heavy. This shifts the visual
                    // center slightly to the right.
                    Positioned.fill(
                      left: 24,
                      right: 8,
                      child: Center(
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            code,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            textAlign:
                                TextAlign.center,
                            style:
                                const TextStyle(
                              color:
                                  primaryMaroon,
                              fontSize: 8,
                              height: 1,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Container(
              padding:
                  const EdgeInsets.fromLTRB(
                10,
                7,
                8,
                7,
              ),
              decoration: BoxDecoration(
                color: const Color(
                  0xFFF8E8EC,
                ),
                borderRadius:
                    BorderRadius.circular(
                  7,
                ),
                border: Border.all(
                  color: const Color(
                    0xFFEFC8D2,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    decoration:
                        BoxDecoration(
                      color:
                          primaryMaroon,
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 7,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Text(
                          code,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                primaryMaroon,
                            fontSize: 9,
                            height: 1,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        const SizedBox(
                          height: 2,
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                Color(
                              0xFF1F2937,
                            ),
                            fontSize: 10,
                            height: 1,
                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                        if (time
                            .isNotEmpty) ...[
                          const SizedBox(
                            height: 3,
                          ),
                          Text(
                            time,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              color:
                                  Color(
                                0xFF667085,
                              ),
                              fontSize: 8,
                              height: 1,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  const Align(
                    alignment:
                        Alignment.topCenter,
                    child: Icon(
                      Icons
                          .school_outlined,
                      color:
                          primaryMaroon,
                      size: 14,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }


  DateTime? _dashboardParseDate(
    dynamic value,
  ) {
    final text =
        value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    try {
      return DateTime.parse(
        text,
      ).toLocal();
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>>
      _dashboardUpcomingTests() {
    final todayRaw =
        DateTime.now();

    final today =
        DateTime(
      todayRaw.year,
      todayRaw.month,
      todayRaw.day,
    );

    final tests =
        _dashboardTests.where(
      (test) {
        if (
          test['is_active'] ==
          false
        ) {
          return false;
        }

        final end =
            _dashboardParseDate(
          test['end_date'],
        );

        if (end == null) {
          return true;
        }

        final endDay =
            DateTime(
          end.year,
          end.month,
          end.day,
        );

        return !endDay.isBefore(
          today,
        );
      },
    ).toList();

    tests.sort(
      (a, b) {
        final aDate =
            _dashboardParseDate(
          a['start_date'],
        );

        final bDate =
            _dashboardParseDate(
          b['start_date'],
        );

        if (
          aDate == null &&
          bDate == null
        ) {
          return 0;
        }

        if (aDate == null) {
          return 1;
        }

        if (bDate == null) {
          return -1;
        }

        return aDate.compareTo(
          bDate,
        );
      },
    );

    return tests;
  }

  String _dashboardTestStatus(
    Map<String, dynamic> test,
  ) {
    final nowRaw =
        DateTime.now();

    final today =
        DateTime(
      nowRaw.year,
      nowRaw.month,
      nowRaw.day,
    );

    final start =
        _dashboardParseDate(
      test['start_date'],
    );

    final end =
        _dashboardParseDate(
      test['end_date'],
    );

    if (start != null) {
      final startDay =
          DateTime(
        start.year,
        start.month,
        start.day,
      );

      if (
        today.isBefore(
          startDay,
        )
      ) {
        return 'Upcoming';
      }
    }

    if (end != null) {
      final endDay =
          DateTime(
        end.year,
        end.month,
        end.day,
      );

      if (
        !today.isAfter(
          endDay,
        )
      ) {
        return 'Ongoing';
      }
    }

    return 'Active';
  }

  String _dashboardTestDateRange(
    Map<String, dynamic> test,
  ) {
    final start =
        _dashboardParseDate(
      test['start_date'],
    );

    final end =
        _dashboardParseDate(
      test['end_date'],
    );

    if (
      start == null &&
      end == null
    ) {
      return 'No date set';
    }

    String oneDate(
      DateTime value,
    ) {
      return (
        '${_dashboardMonthShort(value.month)} '
        '${value.day}, '
        '${value.year}'
      );
    }

    if (
      start != null &&
      end != null
    ) {
      if (
        start.year == end.year &&
        start.month == end.month
      ) {
        return (
          '${_dashboardMonthShort(start.month)} '
          '${start.day} - '
          '${end.day}, '
          '${end.year}'
        );
      }

      return (
        '${oneDate(start)} - '
        '${oneDate(end)}'
      );
    }

    return oneDate(
      start ?? end!,
    );
  }

  void _openDashboardTest(
    Map<String, dynamic> test,
  ) {
    final subject =
        test[
            '_dashboard_subject'];

    if (
      subject
          is Map<String, dynamic>
    ) {
      _openSubject(
        subject,
      );

      _selectSubjectTab(
        'Tests',
      );
    }
  }

  void _openFirstUpcomingTest() {
    final upcoming =
        _dashboardUpcomingTests();

    if (upcoming.isEmpty) {
      setState(() {
        _selectedMenu =
            'My Subjects';
        _selectedSubject =
            null;
      });

      return;
    }

    _openDashboardTest(
      upcoming.first,
    );
  }

  Widget _desktopUpcomingActivities() {
    const primaryMaroon =
        Color(0xFF7A0019);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);

    final upcoming =
        _dashboardUpcomingTests();

    return Container(
      height: 430,
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: const Color(
                    0xFFF8E8EC,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .campaign_outlined,
                  color:
                      primaryMaroon,
                  size: 20,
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
                      'Upcoming Activities',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Your upcoming tests, exams, and important dates',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style: TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed:
                    _openFirstUpcomingTest,
                icon: const Icon(
                  Icons
                      .arrow_forward_rounded,
                  size: 15,
                ),
                iconAlignment:
                    IconAlignment.end,
                label: const Text(
                  'View Tests',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      primaryMaroon,
                  textStyle:
                      const TextStyle(
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          if (
            _isLoadingDashboardTests
          )
            const Expanded(
              child: Center(
                child:
                    CircularProgressIndicator(
                  color:
                      primaryMaroon,
                ),
              ),
            )
          else if (
            _dashboardTestsError !=
            null
          )
            Expanded(
              child: Center(
                child: Text(
                  _dashboardTestsError!,
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    color:
                        Color(
                      0xFFDC2626,
                    ),
                    fontSize: 11,
                  ),
                ),
              ),
            )
          else if (
            upcoming.isEmpty
          )
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    Icon(
                      Icons
                          .event_available_outlined,
                      color:
                          Color(
                        0xFF98A2B3,
                      ),
                      size: 30,
                    ),
                    SizedBox(
                      height: 9,
                    ),
                    Text(
                      'No upcoming activities',
                      style:
                          TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child:
                  SingleChildScrollView(
                child: Column(
                  children: [
                    for (final test
                        in upcoming.take(
                      4,
                    )) ...[
                      _dashboardActivityCard(
                        test,
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dashboardActivityCard(
    Map<String, dynamic> test,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);

    final title =
        test['title']
                ?.toString() ??
            'Academic Test';

    final subject =
        test[
            '_dashboard_subject'];

    final subjectCode =
        subject is Map
            ? subject['code']
                    ?.toString() ??
                ''
            : test[
                        'subject_code']
                    ?.toString() ??
                '';

    final questionCount =
        _toInt(
          test[
              'question_count'],
        ) ??
        0;

    final status =
        _dashboardTestStatus(
      test,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _openDashboardTest(
            test,
          );
        },
        borderRadius:
            BorderRadius.circular(
          11,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(
            14,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              11,
            ),
            border: Border.all(
              color: const Color(
                0xFFE5E7EB,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: const Color(
                    0xFFF8E8EC,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    9,
                  ),
                ),
                child: const Icon(
                  Icons
                      .assignment_outlined,
                  color:
                      primaryMaroon,
                  size: 19,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              color:
                                  Color(
                                0xFF1F2937,
                              ),
                              fontSize: 14,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                const Color(
                              0xFFF8E8EC,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child: Text(
                            status,
                            style:
                                const TextStyle(
                              color:
                                  primaryMaroon,
                              fontSize: 9,
                              fontWeight:
                                  FontWeight
                                      .w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subjectCode
                        .isNotEmpty) ...[
                      const SizedBox(
                        height: 3,
                      ),
                      Text(
                        subjectCode,
                        style:
                            const TextStyle(
                          color:
                              Color(
                            0xFF667085,
                          ),
                          fontSize: 10,
                          fontWeight:
                              FontWeight
                                  .w600,
                        ),
                      ),
                    ],
                    const SizedBox(
                      height: 10,
                    ),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _dashboardActivityMeta(
                          Icons
                              .calendar_today_outlined,
                          _dashboardTestDateRange(
                            test,
                          ),
                        ),
                        _dashboardActivityMeta(
                          Icons
                              .description_outlined,
                          '$questionCount Questions',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboardActivityMeta(
    IconData icon,
    String text,
  ) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: const Color(
            0xFF667085,
          ),
        ),
        const SizedBox(
          width: 5,
        ),
        Text(
          text,
          style: const TextStyle(
            color: Color(
              0xFF667085,
            ),
            fontSize: 9,
          ),
        ),
      ],
    );
  }


  Widget _desktopSubjectSection() {
    const primaryMaroon = Color(0xFF7A0019);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);
    const border = Color(0xFFE5E7EB);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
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
                      style: TextStyle(
                        color: darkText,
                        fontSize: 18,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 4,
                    ),
                    Text(
                      'Open a subject to manage students, tests, questions, schedules, and results.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedMenu =
                        'My Subjects';
                    _selectedSubject =
                        null;
                  });
                },
                icon: const Icon(
                  Icons
                      .arrow_forward_rounded,
                  size: 17,
                ),
                label: const Text(
                  'View all',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      primaryMaroon,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 18,
          ),

          if (_isLoadingSubjects)
            const SizedBox(
              height: 170,
              child: Center(
                child:
                    CircularProgressIndicator(
                  color:
                      primaryMaroon,
                ),
              ),
            )
          else if (_subjectError != null &&
              _subjects.isEmpty)
            _desktopSubjectEmptyState(
              icon: Icons
                  .cloud_off_rounded,
              title:
                  'Unable to load subjects',
              subtitle:
                  _subjectError!,
              buttonLabel:
                  'Try Again',
              onPressed: () {
                _loadSubjects();
              },
            )
          else if (_subjects.isEmpty)
            _desktopSubjectEmptyState(
              icon: Icons
                  .menu_book_outlined,
              title:
                  'No subjects yet',
              subtitle:
                  'Create your first subject from the My Subjects page.',
              buttonLabel:
                  'Go to My Subjects',
              onPressed: () {
                setState(() {
                  _selectedMenu =
                      'My Subjects';
                  _selectedSubject =
                      null;
                });
              },
            )
          else
            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                final width =
                    constraints.maxWidth;

                final columns =
                    width >= 1120
                        ? 3
                        : width >= 720
                            ? 2
                            : 1;

                final gap = 14.0;

                final cardWidth =
                    (width -
                            (gap *
                                (columns -
                                    1))) /
                        columns;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final subject
                        in _subjects.take(
                      6,
                    ))
                      SizedBox(
                        width: cardWidth,
                        child:
                            _desktopSubjectCard(
                          subject,
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _desktopSubjectCard(
    Map<String, dynamic> subject,
  ) {
    const primaryMaroon = Color(0xFF7A0019);
    const softMaroon = Color(0xFFF8E8EC);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);
    const border = Color(0xFFE5E7EB);

    final code =
        subject['code']?.toString() ??
            '';
    final name =
        subject['name']?.toString() ??
            'Unnamed Subject';
    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';
    final departmentCode =
        subject['department_code']
                ?.toString()
                .trim() ??
            '';
    final enrolled =
        _toInt(
          subject['enrolled_students'],
        ) ??
        0;

    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        12,
      ),
      child: InkWell(
        onTap: () {
          _openSubject(
            subject,
          );
        },
        borderRadius:
            BorderRadius.circular(
          12,
        ),
        child: Container(
          padding: const EdgeInsets.all(
            17,
          ),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              12,
            ),
            border: Border.all(
              color: border,
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius
                          .circular(
                    11,
                  ),
                ),
                child: const Icon(
                  Icons
                      .menu_book_rounded,
                  color: primaryMaroon,
                  size: 21,
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment:
                          WrapCrossAlignment
                              .center,
                      children: [
                        Text(
                          code,
                          style:
                              const TextStyle(
                            color:
                                primaryMaroon,
                            fontSize: 11,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        if (departmentCode
                            .isNotEmpty)
                          Container(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  const Color(
                                0xFFF3F4F6,
                              ),
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                20,
                              ),
                            ),
                            child: Text(
                              departmentCode,
                              style:
                                  const TextStyle(
                                color:
                                    mutedText,
                                fontSize: 9,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    Text(
                      name,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        color: darkText,
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(
                      height: 11,
                    ),
                    Wrap(
                      spacing: 13,
                      runSpacing: 7,
                      children: [
                        _desktopSubjectMeta(
                          Icons
                              .groups_2_outlined,
                          '$enrolled student${enrolled == 1 ? '' : 's'}',
                        ),
                        if (schedule
                            .isNotEmpty)
                          _desktopSubjectMeta(
                            Icons
                                .schedule_rounded,
                            schedule,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 8,
              ),
              const Padding(
                padding:
                    EdgeInsets.only(
                  top: 11,
                ),
                child: Icon(
                  Icons
                      .chevron_right_rounded,
                  color: Color(
                    0xFF98A2B3,
                  ),
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _desktopSubjectMeta(
    IconData icon,
    String text,
  ) {
    const mutedText = Color(0xFF667085);

    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: mutedText,
        ),
        const SizedBox(
          width: 5,
        ),
        Text(
          text,
          style: const TextStyle(
            color: mutedText,
            fontSize: 10,
            fontWeight:
                FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _desktopSubjectEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    const primaryMaroon = Color(0xFF7A0019);
    const softMaroon = Color(0xFFF8E8EC);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 34,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFAFAFB,
        ),
        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration:
                const BoxDecoration(
              color: softMaroon,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: primaryMaroon,
              size: 23,
            ),
          ),
          const SizedBox(
            height: 13,
          ),
          Text(
            title,
            textAlign:
                TextAlign.center,
            style: const TextStyle(
              color: darkText,
              fontSize: 15,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 500,
            ),
            child: Text(
              subtitle,
              textAlign:
                  TextAlign.center,
              style: const TextStyle(
                color: mutedText,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(
            height: 15,
          ),
          OutlinedButton(
            onPressed: onPressed,
            style:
                OutlinedButton.styleFrom(
              foregroundColor:
                  primaryMaroon,
              side: const BorderSide(
                color: primaryMaroon,
              ),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius
                        .circular(
                  9,
                ),
              ),
            ),
            child: Text(
              buttonLabel,
            ),
          ),
        ],
      ),
    );
  }

  int _totalStudents() {
    int total = 0;

    for (final subject
        in _subjects) {
      total +=
          _toInt(
            subject[
                'enrolled_students'],
          ) ??
          0;
    }

    return total;
  }

  // =========================================================
  // MY SUBJECTS
  // =========================================================

}
