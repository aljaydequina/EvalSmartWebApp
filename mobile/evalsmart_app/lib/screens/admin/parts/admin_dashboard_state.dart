part of '../admin_dashboard.dart';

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




  // =========================================================
  // SIDEBAR
  // =========================================================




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




  // =========================================================
  // SELECTED PAGE
  // =========================================================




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
