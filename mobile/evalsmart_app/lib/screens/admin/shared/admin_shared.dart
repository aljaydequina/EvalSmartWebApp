part of '../admin_dashboard.dart';

extension _AdminSharedActions on _AdminDashboardState {
  Widget _buildMobileScaffold() {
    Widget content;

    switch (selectedIndex) {
      case 1:
        content = UserManagement(
          key: const ValueKey('mobile-user-management'),
          username: widget.username,
          token: widget.token,
        );
        break;
      case 2:
        content = _buildMobileReports();
        break;
      case 3:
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

  Widget _buildMobileReports() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title: 'Reports',
            subtitle: 'Examination results and reports',
            icon: Icons.bar_chart_outlined,
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE3E7EF)),
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.bar_chart_outlined,
                    color: AppColors.primaryStart,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reports Module',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'View examination results and system reports.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Module coming soon',
                    style: TextStyle(
                      color: AppColors.primaryStart,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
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

  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title: 'Profile',
            subtitle: 'Administrator account',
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
                    Icons.admin_panel_settings_outlined,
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
                        'Administrator',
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
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: _showLogoutDialog,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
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
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE8EAF0))),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: selectedIndex >= 0 && selectedIndex <= 3 ? selectedIndex : 0,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: AppColors.primaryStart,
          unselectedItemColor: AppColors.textGray,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            setState(() {
              selectedIndex = index;
            });

            if (index == 0) {
              _loadDashboardData();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline_rounded),
              activeIcon: Icon(Icons.people_rounded),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart_rounded),
              label: 'Reports',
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

  Widget _mobileErrorCard(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadDashboardData,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      // DASHBOARD
      case 0:
        return _buildDashboardPage(
          key: const ValueKey(
            'dashboard',
          ),
        );

      // USER MANAGEMENT
      case 1:
        return UserManagement(
          key: const ValueKey(
            'user-management',
          ),
          username: widget.username,
          token: widget.token,
        );

      // REPORTS
      case 2:
        return _buildComingSoonPage(
          key: const ValueKey(
            'reports',
          ),
          icon:
              Icons.bar_chart_outlined,
          title: 'Reports',
          subtitle:
              'View examination results and system reports.',
        );

      default:
        return _buildDashboardPage(
          key: const ValueKey(
            'dashboard-default',
          ),
        );
    }
  }

  Widget _buildStatisticsGrid() {
    final statistics = [
      _StatisticData(
        title: 'Total Users',
        value: _totalUsers.toString(),
        icon: Icons.people_outline,
      ),

      _StatisticData(
        title: 'Reports Generated',
        value:
            _reportsGenerated.toString(),
        icon:
            Icons.bar_chart_outlined,
      ),

      _StatisticData(
        title: 'Total Applicants',
        value:
            _totalApplicants.toString(),
        icon:
            Icons.person_search_outlined,
      ),

      _StatisticData(
        title: 'Qualified',
        value: _qualified.toString(),
        icon:
            Icons.check_circle_outline,
      ),

      _StatisticData(
        title: 'Not Qualified',
        value:
            _notQualified.toString(),
        icon: Icons.cancel_outlined,
      ),

      _StatisticData(
        title: 'Pending Results',
        value:
            _pendingResults.toString(),
        icon: Icons.access_time,
      ),
    ];

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        int columns = 3;

        if (constraints.maxWidth <
            900) {
          columns = 2;
        }

        if (constraints.maxWidth <
            600) {
          columns = 1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics:
              const NeverScrollableScrollPhysics(),
          itemCount:
              statistics.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.65,
          ),
          itemBuilder: (
            context,
            index,
          ) {
            return _buildStatisticCard(
              statistics[index],
            );
          },
        );
      },
    );
  }

  Widget _buildRecentActivities() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Activities',
            style: TextStyle(
              fontSize: 16,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          _activityItem(
            'User ${widget.username} logged in',
            'Current session',
          ),

          _activityItem(
            '$_totalUsers total users registered',
            'Database',
          ),
        ],
      ),
    );
  }

}
