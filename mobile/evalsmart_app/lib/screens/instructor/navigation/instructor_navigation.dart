part of '../instructor_dashboard.dart';

extension _InstructorNavigationActions on _InstructorDashboardState {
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

  Widget _buildContent() {
    if (_selectedSubject != null) {
      return _buildSubjectDetails();
    }

    switch (_selectedMenu) {
      case 'My Subjects':
        return _buildMySubjects();

      case 'Settings':
        return _buildSettings();

      default:
        return _buildDashboard();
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

            padding: const EdgeInsets.fromLTRB(30, 30, 20, 26),

            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,

                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryStart, AppColors.primaryEnd],
                    ),

                    borderRadius: BorderRadius.circular(8),
                  ),

                  child: const Icon(
                    Icons.school_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(width: 12),

                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'EvalSmart',

                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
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
              ],
            ),
          ),

          const SizedBox(height: 12),

          _sidebarItem(Icons.dashboard_outlined, 'Dashboard'),

          _sidebarItem(Icons.menu_book_outlined, 'My Subjects'),

          _sidebarItem(Icons.settings_outlined, 'Settings'),

          const Spacer(),

          Padding(
            padding: const EdgeInsets.all(24),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Logged in as:',

                  style: TextStyle(color: AppColors.sidebarText, fontSize: 11),
                ),

                const SizedBox(height: 6),

                Text(
                  widget.username,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 16),

                InkWell(
                  onTap: _confirmLogout,

                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),

                    child: Row(
                      children: [
                        Icon(Icons.logout, color: Colors.white, size: 19),

                        SizedBox(width: 10),

                        Text('Logout', style: TextStyle(color: Colors.white)),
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

  Widget _sidebarItem(IconData icon, String label) {
    final selected = _selectedMenu == label && _selectedSubject == null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),

      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu = label;
            _selectedSubject = null;
            _selectedSubjectTab = 'Overview';
          });
        },

        borderRadius: BorderRadius.circular(10),

        child: Container(
          width: double.infinity,

          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),

          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryStart.withValues(alpha: 0.25)
                : Colors.transparent,

            borderRadius: BorderRadius.circular(10),
          ),

          child: Row(
            children: [
              Icon(
                icon,

                size: 20,

                color: selected ? Colors.white : AppColors.sidebarText,
              ),

              const SizedBox(width: 13),

              Text(
                label,

                style: TextStyle(
                  color: selected ? Colors.white : AppColors.sidebarText,

                  fontSize: 14,

                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'INSTRUCTOR',

                      style: TextStyle(
                        fontSize: 12,

                        fontWeight: FontWeight.w600,

                        color: AppColors.textGray,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Instructor Dashboard',

                      style: TextStyle(
                        fontSize: 26,

                        fontWeight: FontWeight.bold,

                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Welcome back, '
                      '${widget.username}!',

                      style: const TextStyle(color: AppColors.textGray),
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Refresh',

                onPressed: _isRefreshingSubjects
                    ? null
                    : () {
                        _loadSubjects();
                      },

                icon: _isRefreshingSubjects
                    ? const SizedBox(
                        width: 20,
                        height: 20,

                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: _statCard(
                  title: 'Assigned Subjects',

                  value: '${_subjects.length}',

                  icon: Icons.menu_book_outlined,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: _statCard(
                  title: 'Enrolled Students',

                  value: '${_totalStudents()}',

                  icon: Icons.people_outline,
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          _sectionCard(
            title: 'My Subjects',

            child: _buildSubjects(dashboardMode: true),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),

          content: const Text('Are you sure you want to logout?'),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,

      MaterialPageRoute(builder: (_) => const LoginScreen()),

      (route) => false,
    );
  }

}
