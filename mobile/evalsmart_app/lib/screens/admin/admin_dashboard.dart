import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/screens/admin/user_management.dart';

class AdminDashboard extends StatefulWidget {
  final String username;
  final String token;

  const AdminDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<AdminDashboard> createState() =>
      _AdminDashboardState();
}

class _AdminDashboardState
    extends State<AdminDashboard> {
  int selectedIndex = 0;

  bool _isLoadingDashboard = true;
  String? _dashboardError;

  int _totalUsers = 0;
  int _totalApplicants = 0;

  // Admission result statistics
  int _reportsGenerated = 0;
  int _qualified = 0;
  int _notQualified = 0;
  int _pendingResults = 0;

  // =========================================================
  // SIDEBAR MENU
  // =========================================================

  final List<_MenuItem> menuItems = const [
    _MenuItem(
      icon: Icons.dashboard_outlined,
      title: 'Dashboard',
    ),
    _MenuItem(
      icon: Icons.people_outline,
      title: 'User Management',
    ),
    _MenuItem(
      icon: Icons.bar_chart_outlined,
      title: 'Reports',
    ),
  ];

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // =========================================================
  // LOAD DASHBOARD DATA
  // =========================================================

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

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    // Mobile has its own UI. The original desktop/web layout below is
    // intentionally kept unchanged.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),

          Expanded(
            child: AnimatedSwitcher(
              duration:
                  const Duration(milliseconds: 250),
              transitionBuilder: (
                child,
                animation,
              ) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              child: _buildSelectedPage(),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================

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
          const Spacer(),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE3E7EF)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryStart.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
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
                      title,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textGray,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textGray,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileActivityCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.primaryStart,
            ),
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
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textGray,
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

  // =========================================================
  // SIDEBAR
  // =========================================================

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

  // =========================================================
  // SIDEBAR ITEM
  // =========================================================

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required String title,
  }) {
    final bool isActive =
        selectedIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });

        // Refresh dashboard whenever user
        // returns to Dashboard.
        if (index == 0) {
          _loadDashboardData();
        }
      },
      borderRadius:
          BorderRadius.circular(6),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(
          bottom: 6,
        ),
        padding:
            const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryStart
                  .withValues(
                  alpha: 0.18,
                )
              : Colors.transparent,
          borderRadius:
              BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: isActive
                  ? Colors.white
                  : AppColors.sidebarText,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive
                      ? FontWeight.w600
                      : FontWeight.normal,
                  color: isActive
                      ? Colors.white
                      : AppColors
                          .sidebarText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // LOGOUT ITEM
  // =========================================================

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

  // =========================================================
  // SELECTED PAGE
  // =========================================================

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

  // =========================================================
  // DASHBOARD PAGE
  // =========================================================

  Widget _buildDashboardPage({
    required Key key,
  }) {
    return Container(
      key: key,
      color: AppColors.background,
      child: SafeArea(
        child:
            SingleChildScrollView(
          padding:
              const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Text(
                'ADMINISTRATOR',
                style: TextStyle(
                  fontSize: 12,
                  color:
                      AppColors.textGray,
                  fontWeight:
                      FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              const Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      AppColors.textDark,
                ),
              ),

              const SizedBox(
                height: 6,
              ),

              const Text(
                'Welcome to the EvalSmart Admin Portal',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      AppColors.textGray,
                ),
              ),

              const SizedBox(
                height: 28,
              ),

              if (_isLoadingDashboard)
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
              else ...[
                if (_dashboardError != null)
                  Container(
                    width: double.infinity,
                    margin:
                        const EdgeInsets.only(
                      bottom: 16,
                    ),
                    padding:
                        const EdgeInsets.all(
                      14,
                    ),
                    decoration:
                        BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(
                        8,
                      ),
                      border: Border.all(
                        color:
                            const Color(
                          0xFFE3E7EF,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons
                              .error_outline,
                          color: Colors.red,
                        ),
                        const SizedBox(
                          width: 10,
                        ),
                        Expanded(
                          child: Text(
                            _dashboardError!,
                          ),
                        ),
                        TextButton(
                          onPressed:
                              _loadDashboardData,
                          child: const Text(
                            'Retry',
                          ),
                        ),
                      ],
                    ),
                  ),

                _buildStatisticsGrid(),

                const SizedBox(
                  height: 30,
                ),

                _buildRecentActivities(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // STATISTICS
  // =========================================================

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

  // =========================================================
  // STATISTIC CARD
  // =========================================================

  Widget _buildStatisticCard(
    _StatisticData data,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(18),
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
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.08,
              ),
              borderRadius:
                  BorderRadius.circular(
                8,
              ),
            ),
            child: Icon(
              data.icon,
              size: 21,
              color:
                  AppColors.primaryStart,
            ),
          ),

          const SizedBox(
            width: 14,
          ),

          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment
                      .center,
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  data.value,
                  style:
                      const TextStyle(
                    fontSize: 22,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        AppColors
                            .textDark,
                  ),
                ),

                const SizedBox(
                  height: 2,
                ),

                Text(
                  data.title,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    color:
                        AppColors
                            .textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // RECENT ACTIVITIES
  // =========================================================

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

  // =========================================================
  // ACTIVITY ITEM
  // =========================================================

  Widget _activityItem(
    String title,
    String date,
  ) {
    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      padding:
          const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius:
            BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin:
                const EdgeInsets.only(
              top: 5,
              right: 12,
            ),
            decoration:
                const BoxDecoration(
              color:
                  AppColors.primaryStart,
              shape: BoxShape.circle,
            ),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    fontSize: 13,
                    color:
                        AppColors
                            .textDark,
                    fontWeight:
                        FontWeight.w500,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                Text(
                  date,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    color:
                        AppColors
                            .textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // COMING SOON PAGE
  // =========================================================

  Widget _buildComingSoonPage({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      key: key,
      color: AppColors.background,
      child: SafeArea(
        child: Center(
          child: Container(
            width: 550,
            padding:
                const EdgeInsets.all(
              40,
            ),
            margin:
                const EdgeInsets.all(
              30,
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
                12,
              ),
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .primaryStart
                        .withValues(
                      alpha: 0.08,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(
                      14,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 34,
                    color: AppColors
                        .primaryStart,
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                Text(
                  title,
                  style:
                      const TextStyle(
                    fontSize: 22,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        AppColors
                            .textDark,
                  ),
                ),

                const SizedBox(
                  height: 8,
                ),

                Text(
                  subtitle,
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    fontSize: 13,
                    color:
                        AppColors
                            .textGray,
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .primaryStart
                        .withValues(
                      alpha: 0.08,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(
                      20,
                    ),
                  ),
                  child: const Text(
                    'Module coming soon',
                    style: TextStyle(
                      color: AppColors
                          .primaryStart,
                      fontWeight:
                          FontWeight
                              .w600,
                      fontSize: 12,
                    ),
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
  // LOGOUT
  // =========================================================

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

// =========================================================
// MENU MODEL
// =========================================================

class _MenuItem {
  final IconData icon;
  final String title;

  const _MenuItem({
    required this.icon,
    required this.title,
  });
}

// =========================================================
// STATISTIC MODEL
// =========================================================

class _StatisticData {
  final String title;
  final String value;
  final IconData icon;

  const _StatisticData({
    required this.title,
    required this.value,
    required this.icon,
  });
}
