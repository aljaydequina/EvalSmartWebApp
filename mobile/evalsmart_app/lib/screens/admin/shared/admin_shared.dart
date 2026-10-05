part of '../admin_dashboard.dart';

extension _AdminSharedActions
    on _AdminDashboardState {
  Widget _buildMobileScaffold() {
    Widget content;

    switch (selectedIndex) {
      case 1:
        content = UserManagement(
          key: const ValueKey(
            'mobile-user-management',
          ),
          username: widget.username,
          token: widget.token,
          openAddUserOnLoad:
              _openAddUserOnLoad,
          onAddUserAutoOpened: () {
            if (mounted) {
              setState(() {
                _openAddUserOnLoad =
                    false;
              });
            }
          },
        );
        break;

      case 2:
        content =
            _buildMobileReports();
        break;

      case 3:
        content =
            _buildMobileSettings();
        break;

      default:
        content =
            _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor:
          AppColors.adminBackground,

      appBar: AppBar(
        backgroundColor:
            AppColors.adminPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        title: Row(
          children: [
            const Icon(
              Icons.school_rounded,
              size: 21,
              color: Colors.white,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                switch (selectedIndex) {
                  1 =>
                    'User Management',
                  3 => 'Settings',
                  _ => 'EvalSmart Admin',
                },
                overflow:
                    TextOverflow.ellipsis,
                style:
                    const TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),

      drawer: Drawer(
        width: 290,
        backgroundColor:
            AppColors.adminPrimary,
        shape:
            const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.only(
            topRight:
                Radius.circular(26),
            bottomRight:
                Radius.circular(26),
          ),
        ),
        child: SafeArea(
          child:
              _buildAdminMobileDrawer(),
        ),
      ),

      body: SafeArea(
        top: false,
        child: content,
      ),

      bottomNavigationBar:
          _buildMobileBottomNavigation(),
    );
  }

  Widget _buildAdminMobileDrawer() {
    return Container(
      color: AppColors.adminPrimary,
      padding:
          const EdgeInsets.fromLTRB(
        16,
        20,
        16,
        16,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration:
                      BoxDecoration(
                    color: Colors.white
                        .withValues(
                      alpha: 0.14,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(12),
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
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'EvalSmart',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color:
                              Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Admin Portal',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(
                            0xFFEDC8D0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          _adminMobileDrawerItem(
            icon:
                Icons.dashboard_outlined,
            activeIcon:
                Icons.dashboard_rounded,
            title: 'Dashboard',
            destination: 0,
          ),

          const SizedBox(height: 4),

          _adminMobileDrawerItem(
            icon:
                Icons.people_outline_rounded,
            activeIcon:
                Icons.people_rounded,
            title: 'User Management',
            destination: 1,
          ),

          const SizedBox(height: 4),

          _adminMobileDrawerItem(
            icon:
                Icons.settings_outlined,
            activeIcon:
                Icons.settings_rounded,
            title: 'Settings',
            destination: 3,
          ),

          const Spacer(),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.of(context)
                    .pop();

                _showLogoutDialog();
              },
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              child: Padding(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: Colors.white
                          .withValues(
                        alpha: 0.92,
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Text(
                      'Log Out',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight
                                .w600,
                        color: Colors.white
                            .withValues(
                          alpha: 0.92,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminMobileDrawerItem({
    required IconData icon,
    required IconData activeIcon,
    required String title,
    required int destination,
  }) {
    final selected =
        selectedIndex == destination;

    return Material(
      color: selected
          ? Colors.white
          : Colors.transparent,
      borderRadius:
          BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop();

          setState(() {
            selectedIndex =
                destination;
          });

          if (destination == 0) {
            _loadDashboardData();
          }
        },
        borderRadius:
            BorderRadius.circular(14),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? activeIcon
                    : icon,
                size: 20,
                color: selected
                    ? AppColors
                        .adminPrimary
                    : Colors.white,
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        selected
                            ? FontWeight
                                .w700
                            : FontWeight
                                .w600,
                    color: selected
                        ? AppColors
                            .adminPrimary
                        : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileReports() {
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
            title: 'Reports',
            subtitle:
                'Examination results and reports',
            icon:
                Icons.bar_chart_outlined,
          ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 34,
            ),
            decoration: BoxDecoration(
              color:
                  AppColors.adminSurface,
              borderRadius:
                  BorderRadius.circular(
                16,
              ),
              border: Border.all(
                color:
                    AppColors.adminBorder,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .adminPrimarySoft,
                    borderRadius:
                        BorderRadius
                            .circular(16),
                  ),
                  child: const Icon(
                    Icons
                        .bar_chart_outlined,
                    color: AppColors
                        .adminPrimary,
                    size: 28,
                  ),
                ),
                const SizedBox(
                  height: 16,
                ),
                const Text(
                  'Reports Module',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.w800,
                    color:
                        AppColors.adminText,
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                const Text(
                  'View examination results and system reports.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .adminTextMuted,
                  ),
                ),
                const SizedBox(
                  height: 16,
                ),
                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .adminPrimarySoft,
                    borderRadius:
                        BorderRadius
                            .circular(20),
                  ),
                  child: const Text(
                    'Module coming soon',
                    style: TextStyle(
                      color: AppColors
                          .adminPrimary,
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w700,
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
            title: 'Profile',
            subtitle:
                'Administrator account',
            icon:
                Icons.person_outline_rounded,
          ),

          const SizedBox(height: 22),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.all(
              18,
            ),
            decoration: BoxDecoration(
              color:
                  AppColors.adminSurface,
              borderRadius:
                  BorderRadius.circular(
                16,
              ),
              border: Border.all(
                color:
                    AppColors.adminBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration:
                      const BoxDecoration(
                    color: AppColors
                        .adminPrimarySoft,
                    shape:
                        BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons
                        .admin_panel_settings_outlined,
                    color: AppColors
                        .adminPrimary,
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
                              .adminText,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      const Text(
                        'Administrator',
                        style: TextStyle(
                          color: AppColors
                              .adminTextMuted,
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
            color:
                AppColors.adminSurface,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            child: InkWell(
              onTap:
                  _showLogoutDialog,
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration:
                    BoxDecoration(
                  borderRadius:
                      BorderRadius
                          .circular(14),
                  border: Border.all(
                    color: AppColors
                        .adminBorder,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      color: AppColors
                          .adminDanger,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Logout',
                        style:
                            TextStyle(
                          color: AppColors
                              .adminText,
                          fontWeight:
                              FontWeight
                                  .w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors
                          .adminTextMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget
      _buildMobileBottomNavigation() {
    final mobileIndex =
        switch (selectedIndex) {
      1 => 1,
      3 => 2,
      _ => 0,
    };

    return Container(
      decoration:
          const BoxDecoration(
        color: AppColors.adminSurface,
        border: Border(
          top: BorderSide(
            color:
                AppColors.adminBorder,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: mobileIndex,
          type: BottomNavigationBarType
              .fixed,
          backgroundColor:
              AppColors.adminSurface,
          elevation: 0,
          selectedItemColor:
              AppColors.adminPrimary,
          unselectedItemColor:
              AppColors.adminTextMuted,
          selectedFontSize: 10.5,
          unselectedFontSize: 10.5,
          onTap: (index) {
            final destination =
                switch (index) {
              1 => 1,
              2 => 3,
              _ => 0,
            };

            setState(() {
              selectedIndex =
                  destination;
            });

            if (destination == 0) {
              _loadDashboardData();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons.home_outlined,
              ),
              activeIcon: Icon(
                Icons.home_rounded,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .people_outline_rounded,
              ),
              activeIcon: Icon(
                Icons.people_rounded,
              ),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .settings_outlined,
              ),
              activeIcon: Icon(
                Icons.settings_rounded,
              ),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileErrorCard(
    String message,
  ) {
    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 14,
      ),
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons
                .error_outline_rounded,
            color:
                AppColors.adminDanger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style:
                  const TextStyle(
                color:
                    AppColors.adminText,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed:
                _loadDashboardData,
            child: const Text(
              'Retry',
              style: TextStyle(
                color: AppColors
                    .adminPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return _buildDashboardPage(
          key: const ValueKey(
            'dashboard',
          ),
        );

      case 1:
        return UserManagement(
          key: const ValueKey(
            'user-management',
          ),
          username: widget.username,
          token: widget.token,
          openAddUserOnLoad:
              _openAddUserOnLoad,
          onAddUserAutoOpened: () {
            if (mounted) {
              setState(() {
                _openAddUserOnLoad =
                    false;
              });
            }
          },
        );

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
        icon:
            Icons.people_outline_rounded,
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
        icon: Icons
            .check_circle_outline_rounded,
      ),
      _StatisticData(
        title: 'Not Qualified',
        value:
            _notQualified.toString(),
        icon:
            Icons.cancel_outlined,
      ),
      _StatisticData(
        title: 'Pending Results',
        value:
            _pendingResults.toString(),
        icon:
            Icons.access_time_rounded,
      ),
    ];

    return LayoutBuilder(
      builder:
          (context, constraints) {
        int columns = 3;

        if (constraints.maxWidth <
            980) {
          columns = 2;
        }

        if (constraints.maxWidth <
            620) {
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
            crossAxisCount:
                columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent:
                columns == 1
                    ? 82
                    : columns == 2
                    ? 96
                    : 108,
          ),
          itemBuilder:
              (context, index) {
            return _buildStatisticCard(
              statistics[index],
            );
          },
        );
      },
    );
  }

  Widget
      _buildRecentActivities() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha: 0.018,
            ),
            blurRadius: 14,
            offset:
                const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 19,
                color: AppColors
                    .adminPrimary,
              ),

              const SizedBox(
                width: 8,
              ),

              const Expanded(
                child: Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w800,
                    color: AppColors
                        .adminText,
                  ),
                ),
              ),

              IconButton(
                tooltip:
                    'Refresh activity',
                onPressed:
                    _isLoadingDashboard
                        ? null
                        : _loadDashboardData,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                ),
                color: AppColors
                    .adminTextMuted,
              ),
            ],
          ),

          const SizedBox(
            height: 4,
          ),

          const Text(
            'Latest administrator actions recorded by EvalSmart',
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors
                  .adminTextMuted,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          if (_isLoadingActivity)
            const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 28,
              ),
              child: Center(
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                  color:
                      AppColors.adminPrimary,
                ),
              ),
            )
          else if (_activityLogs.isEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 28,
              ),
              decoration:
                  BoxDecoration(
                color: AppColors
                    .adminSurfaceMuted,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
                border: Border.all(
                  color: AppColors
                      .adminBorder,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons
                        .history_toggle_off_rounded,
                    size: 34,
                    color: AppColors
                        .adminTextMuted,
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No admin activity yet',
                    style: TextStyle(
                      color: AppColors
                          .adminText,
                      fontSize: 12.5,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Create, edit, change status, or delete an account '
                    'and the action will appear here.',
                    textAlign:
                        TextAlign.center,
                    style: TextStyle(
                      color: AppColors
                          .adminTextMuted,
                      fontSize: 10.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._activityLogs
                .take(6)
                .map(
                  (activity) =>
                      _activityItem(
                    activity,
                  ),
                ),
        ],
      ),
    );
  }
}