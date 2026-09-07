part of '../admin_dashboard.dart';

extension _AdminNavigationActions on _AdminDashboardState {
  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _isLoadingDashboard = true;
        _dashboardError = null;
      });
    }

    try {
      // =========================
      // USERS
      // =========================

      final users =
          await AuthService.getUsers(widget.token);

      int applicants = 0;

      for (final user in users) {
        final role =
            (user['role'] ?? '')
                .toString()
                .trim()
                .toUpperCase();

        if (role == 'APPLICANT') {
          applicants++;
        }
      }

      // =========================
      // ADMISSION RESULTS
      // =========================

      int reportsGenerated = 0;
      int qualified = 0;
      int notQualified = 0;
      int pending = 0;

      try {
        final results =
            await AuthService.getAdmissionResults(
          widget.token,
        );

        reportsGenerated = results.length;

        for (final result in results) {
          final rawStatus =
              result['qualification_status'] ??
              result['status'] ??
              result['result_status'] ??
              '';

          final status =
              rawStatus
                  .toString()
                  .trim()
                  .toUpperCase()
                  .replaceAll('_', ' ');

          if (status == 'QUALIFIED' ||
              status == 'PASSED' ||
              status == 'PASS') {
            qualified++;
          } else if (
              status == 'NOT QUALIFIED' ||
              status == 'FAILED' ||
              status == 'FAIL') {
            notQualified++;
          } else {
            pending++;
          }
        }

        // Applicants without a result are still pending.
        final applicantsWithoutResults =
            applicants - results.length;

        if (applicantsWithoutResults > 0) {
          pending += applicantsWithoutResults;
        }
      } catch (e) {
        // If results API is not available yet,
        // keep result statistics at zero.
        reportsGenerated = 0;
        qualified = 0;
        notQualified = 0;
        pending = applicants;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _totalUsers = users.length;
        _totalApplicants = applicants;

        _reportsGenerated = reportsGenerated;
        _qualified = qualified;
        _notQualified = notQualified;
        _pendingResults = pending;

        _isLoadingDashboard = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingDashboard = false;
        _dashboardError =
            'Failed to load dashboard data.';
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
      onRefresh: _loadDashboardData,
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
                          Icons.admin_panel_settings_outlined,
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
                              'Admin Portal',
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
                        onPressed: _isLoadingDashboard
                            ? null
                            : _loadDashboardData,
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.10),
                          foregroundColor: Colors.white,
                        ),
                        icon: _isLoadingDashboard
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
                      'Administrator',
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
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Admission and account summary',
                    style: TextStyle(
                      color: AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_isLoadingDashboard)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(child: CircularProgressIndicator()),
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
                        childAspectRatio: 1.25,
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
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Manage the most-used admin tools',
                    style: TextStyle(
                      color: AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _mobileActionCard(
                    icon: Icons.people_outline_rounded,
                    title: 'User Management',
                    subtitle: 'View and manage system accounts',
                    onTap: () {
                      setState(() {
                        selectedIndex = 1;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _mobileActionCard(
                    icon: Icons.bar_chart_outlined,
                    title: 'Reports',
                    subtitle: 'View examination reports and results',
                    onTap: () {
                      setState(() {
                        selectedIndex = 2;
                      });
                    },
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'Recent Activity',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _mobileActivityCard(
                    title: 'User ${widget.username} logged in',
                    subtitle: 'Current session',
                    icon: Icons.login_rounded,
                  ),
                  const SizedBox(height: 10),
                  _mobileActivityCard(
                    title: '$_totalUsers total users registered',
                    subtitle: 'Database',
                    icon: Icons.people_outline_rounded,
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
      width: 240,
      color: AppColors.sidebarBg,
      padding: const EdgeInsets.symmetric(
        vertical: 32,
        horizontal: 20,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // LOGO
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient:
                      const LinearGradient(
                    colors: [
                      AppColors.primaryStart,
                      AppColors.primaryEnd,
                    ],
                  ),
                  borderRadius:
                      BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.circle,
                  color: AppColors.amber,
                  size: 16,
                ),
              ),

              const SizedBox(width: 10),

              const Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'EvalSmart',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Admin Portal',
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          AppColors.sidebarText,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 40),

          // MENU
          ...List.generate(
            menuItems.length,
            (index) {
              final item =
                  menuItems[index];

              return _buildSidebarItem(
                index: index,
                icon: item.icon,
                title: item.title,
              );
            },
          ),

          const Spacer(),

          // USER INFO
          const Text(
            'Logged in as',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.sidebarText,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            widget.username,
            overflow:
                TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight:
                  FontWeight.w600,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 18),

          _buildLogoutItem(),
        ],
      ),
    );
  }

  Widget _buildLogoutItem() {
    return InkWell(
      onTap: _showLogoutDialog,
      borderRadius:
          BorderRadius.circular(6),
      child: const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        child: Row(
          children: [
            Icon(
              Icons.logout,
              size: 19,
              color:
                  AppColors.sidebarText,
            ),

            SizedBox(width: 12),

            Text(
              'Logout',
              style: TextStyle(
                fontSize: 13,
                color:
                    AppColors.sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),
          content: const Text(
            'Are you sure you want to logout?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );
              },
              child:
                  const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );

                Navigator.of(context)
                    .pushNamedAndRemoveUntil(
                  '/',
                  (route) => false,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppColors
                        .primaryStart,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

}
