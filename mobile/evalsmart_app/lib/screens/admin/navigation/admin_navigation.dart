part of '../admin_dashboard.dart';

extension _AdminNavigationActions on _AdminDashboardState {
  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _isLoadingDashboard = true;
        _isLoadingActivity = true;
        _dashboardError = null;
      });
    }

    try {
      List<Map<String, dynamic>> activityLogs = [];

      try {
        activityLogs = await UserService.getActivityLogs(
          widget.token,
          limit: 8,
        );
      } catch (_) {
        activityLogs = [];
      }

      final users = await AuthService.getUsers(widget.token);

      int applicants = 0;

      for (final user in users) {
        final role = (user['role'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

        if (role == 'APPLICANT') {
          applicants++;
        }
      }

      int reportsGenerated = 0;
      int qualified = 0;
      int notQualified = 0;
      int pending = 0;

      try {
        final results = await AuthService.getAdmissionResults(widget.token);

        reportsGenerated = results.length;

        for (final result in results) {
          final rawStatus =
              result['qualification_status'] ??
              result['status'] ??
              result['result_status'] ??
              '';

          final status = rawStatus
              .toString()
              .trim()
              .toUpperCase()
              .replaceAll('_', ' ');

          if (status == 'QUALIFIED' ||
              status == 'PASSED' ||
              status == 'PASS') {
            qualified++;
          } else if (status == 'NOT QUALIFIED' ||
              status == 'FAILED' ||
              status == 'FAIL') {
            notQualified++;
          } else {
            pending++;
          }
        }

        final applicantsWithoutResults = applicants - results.length;

        if (applicantsWithoutResults > 0) {
          pending += applicantsWithoutResults;
        }
      } catch (e) {
        reportsGenerated = 0;
        qualified = 0;
        notQualified = 0;
        pending = applicants;
      }

      if (!mounted) return;

      setState(() {
        _totalUsers = users.length;
        _totalApplicants = applicants;
        _reportsGenerated = reportsGenerated;
        _qualified = qualified;
        _notQualified = notQualified;
        _pendingResults = pending;
        _activityLogs = activityLogs;
        _isLoadingActivity = false;
        _isLoadingDashboard = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingDashboard = false;
        _isLoadingActivity = false;
        _dashboardError = 'Failed to load dashboard data.';
      });
    }
  }

  Widget _buildMobileDashboard() {
    final statistics = <_StatisticData>[
      _StatisticData(
        title: 'Total Users',
        value: _totalUsers.toString(),
        icon: Icons.people_outline_rounded,
      ),
      _StatisticData(
        title: 'Applicants',
        value: _totalApplicants.toString(),
        icon: Icons.person_search_outlined,
      ),
      _StatisticData(
        title: 'Reports',
        value: _reportsGenerated.toString(),
        icon: Icons.bar_chart_outlined,
      ),
      _StatisticData(
        title: 'Qualified',
        value: _qualified.toString(),
        icon: Icons.check_circle_outline_rounded,
      ),
      _StatisticData(
        title: 'Not Qualified',
        value: _notQualified.toString(),
        icon: Icons.cancel_outlined,
      ),
      _StatisticData(
        title: 'Pending',
        value: _pendingResults.toString(),
        icon: Icons.access_time_rounded,
      ),
    ];

    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: AppColors.adminSurface,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.adminPrimary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.fact_check_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EvalSmart',
                          style: TextStyle(
                            color: AppColors.adminText,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Admin Portal',
                          style: TextStyle(
                            color: AppColors.adminTextMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.adminPrimarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: AppColors.adminPrimary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: AppColors.adminBorder),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Welcome back, ${widget.username}.',
                    style: const TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Overview',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.adminText,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed:
                            _isLoadingDashboard ? null : _loadDashboardData,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.adminSurface,
                          foregroundColor: AppColors.adminPrimary,
                          side: const BorderSide(
                            color: AppColors.adminBorder,
                          ),
                        ),
                        icon: _isLoadingDashboard
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.adminPrimary,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingDashboard)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.adminPrimary,
                        ),
                      ),
                    )
                  else ...[
                    if (_dashboardError != null)
                      _mobileErrorCard(_dashboardError!),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: statistics.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.22,
                          ),
                      itemBuilder: (context, index) {
                        final item = statistics[index];
                        return _mobileStatCard(
                          title: item.title,
                          value: item.value,
                          icon: item.icon,
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 26),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Common administrator tasks',
                    style: TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _mobileActionCard(
                    icon: Icons.person_add_alt_1_rounded,
                    title: 'Add New User',
                    subtitle: 'Create a new system account',
                    onTap: () {
                      _openUserManagement(
                        addUser: true,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _mobileActionCard(
                    icon: Icons.people_outline_rounded,
                    title: 'Manage Users',
                    subtitle: 'View, edit, or delete accounts',
                    onTap: () {
                      _openUserManagement();
                    },
                  ),
                  const SizedBox(height: 10),
                  _mobileActionCard(
                    icon: Icons.bar_chart_outlined,
                    title: 'View Reports',
                    subtitle: 'Open the reports section',
                    onTap: () {
                      setState(() {
                        selectedIndex = 2;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  _mobileActionCard(
                    icon: Icons.refresh_rounded,
                    title: 'Refresh Dashboard',
                    subtitle: 'Reload statistics and activity',
                    onTap: _loadDashboardData,
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Recent Activity',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.adminText,
                          ),
                        ),
                      ),
                      if (_activityLogs.isNotEmpty)
                        Text(
                          '${_activityLogs.length} recent',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingActivity)
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 20,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.adminPrimary,
                        ),
                      ),
                    )
                  else if (_activityLogs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.adminSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.adminBorder,
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.history_toggle_off_rounded,
                            size: 30,
                            color: AppColors.adminTextMuted,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No admin activity yet',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.adminText,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'New account actions will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._activityLogs
                        .take(5)
                        .map(
                          (activity) => _activityItem(
                            activity,
                            compact: true,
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

  Widget _buildSidebar() {
    return Container(
      width: 252,
      decoration: const BoxDecoration(
        color: AppColors.adminSurface,
        border: Border(
          right: BorderSide(color: AppColors.adminBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimary,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: Colors.white,
                  size: 20,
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
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'Admin Portal',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          const Padding(
            padding: EdgeInsets.only(left: 11, bottom: 8),
            child: Text(
              'MENU',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          ...List.generate(
            menuItems.length,
            (index) {
              final item = menuItems[index];
              return _buildSidebarItem(
                index: index,
                icon: item.icon,
                title: item.title,
              );
            },
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.adminSurfaceMuted,
              border: Border.all(color: AppColors.adminBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.adminPrimarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: AppColors.adminPrimary,
                    size: 19,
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
                          color: AppColors.adminText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Administrator',
                        style: TextStyle(
                          color: AppColors.adminTextMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _buildLogoutItem(),
        ],
      ),
    );
  }

  Widget _buildLogoutItem() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showLogoutDialog,
        borderRadius: BorderRadius.circular(10),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.logout_rounded,
                size: 18,
                color: AppColors.adminTextMuted,
              ),
              SizedBox(width: 11),
              Text(
                'Logout',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.adminTextMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: AppColors.adminTextMuted),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.adminTextMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/',
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }
}
