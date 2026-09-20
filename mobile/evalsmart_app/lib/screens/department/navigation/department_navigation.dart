part of '../dept_dashboard.dart';

extension _DepartmentNavigationActions on _DeptDashboardState {
  Widget _buildMobileDashboard() {
    final loading =
        _isLoadingSubjects ||
        _isLoadingInstructors ||
        _isLoadingStudents;

    return RefreshIndicator(
      onRefresh:
          _loadDashboardData,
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
                              .account_tree_outlined,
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
                              'Department Head Portal',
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
                      IconButton(
                        tooltip:
                            'Refresh',
                        onPressed:
                            () {
                          _loadDashboardData();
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
                      'Department Head',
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
                30,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  if (loading)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 28,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child:
                              _mobileDeptStatCard(
                            title:
                                'Subjects',
                            value:
                                _subjects.length
                                    .toString(),
                            icon: Icons
                                .menu_book_outlined,
                          ),
                        ),
                        const SizedBox(
                          width: 12,
                        ),
                        Expanded(
                          child:
                              _mobileDeptStatCard(
                            title:
                                'Instructors',
                            value:
                                _instructors
                                    .length
                                    .toString(),
                            icon: Icons
                                .school_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    SizedBox(
                      width:
                          double.infinity,
                      child:
                          _mobileDeptStatCard(
                        title:
                            'Students',
                        value:
                            _students.length
                                .toString(),
                        icon: Icons
                            .groups_outlined,
                        horizontal: true,
                      ),
                    ),
                  ],
                  const SizedBox(
                    height: 28,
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
                    'Manage your department',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  _mobileDeptAction(
                    icon: Icons
                        .menu_book_outlined,
                    title:
                        'Subject Management',
                    subtitle:
                        'Create subjects and assign instructors',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Subject Management';
                      });
                      await _loadSubjects();
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _mobileDeptAction(
                    icon:
                        Icons.school_outlined,
                    title:
                        'Instructors',
                    subtitle:
                        'View instructors in your department',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Instructors';
                      });
                      await _loadInstructors();
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _mobileDeptAction(
                    icon:
                        Icons.groups_outlined,
                    title:
                        'Students',
                    subtitle:
                        'View students in your department',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Students';
                      });
                      await _loadStudents();
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _mobileDeptAction(
                    icon: Icons.rule_folder_outlined,
                    title: 'Admission Stanine',
                    subtitle: 'Set required stanine for your programs',
                    onTap: () async {
                      setState(() {
                        _selectedMenu = 'Admission Stanine';
                      });
                      await this._loadProgramStanines();
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _mobileDeptAction(
                    icon: Icons
                        .bar_chart_outlined,
                    title:
                        'Reports',
                    subtitle:
                        'View department examination reports',
                    onTap: () {
                      setState(() {
                        _selectedMenu =
                            'Reports';
                      });
                    },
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
      case 'Subject Management':
        return _buildSubjectManagement();

      case 'Instructors':
        return _buildInstructorsPage();

      case 'Students':
        return _buildStudentsPage();

      case 'Admission Stanine':
        return this._buildProgramStaninesPage();

      case 'Reports':
        return _buildComingSoon(
          'Reports',
          'View department examination reports.',
          Icons.bar_chart_outlined,
        );

      case 'Settings':
        return _buildComingSoon(
          'Settings',
          'Manage your account settings.',
          Icons.settings_outlined,
        );

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildSidebar() {
    return Container(
      width: 240,
      color: AppColors.sidebarBg,
      padding:
          const EdgeInsets.symmetric(
        vertical: 32,
        horizontal: 20,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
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
                      BorderRadius.circular(
                    8,
                  ),
                ),
                child: const Icon(
                  Icons.circle,
                  color: AppColors.amber,
                  size: 16,
                ),
              ),

              const SizedBox(
                width: 10,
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
                        fontSize: 18,
                        fontWeight:
                            FontWeight
                                .bold,
                        color:
                            Colors.white,
                      ),
                    ),
                    Text(
                      'Department Head Portal',
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors
                            .sidebarText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 40,
          ),

          _sidebarItem(
            Icons.dashboard_outlined,
            'Dashboard',
          ),

          _sidebarItem(
            Icons.menu_book_outlined,
            'Subject Management',
          ),

          _sidebarItem(
            Icons.school_outlined,
            'Instructors',
          ),

          _sidebarItem(
            Icons.groups_outlined,
            'Students',
          ),

          _sidebarItem(
            Icons.rule_folder_outlined,
            'Admission Stanine',
          ),

          _sidebarItem(
            Icons.bar_chart_outlined,
            'Reports',
          ),

          _sidebarItem(
            Icons.settings_outlined,
            'Settings',
          ),

          const Spacer(),

          const Text(
            'Logged in as',
            style: TextStyle(
              fontSize: 11,
              color:
                  AppColors.sidebarText,
            ),
          ),

          const SizedBox(
            height: 5,
          ),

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

          const SizedBox(
            height: 16,
          ),

          _logoutItem(),
        ],
      ),
    );
  }

  Widget _logoutItem() {
    return InkWell(
      onTap:
          _confirmLogout,
      borderRadius:
          BorderRadius.circular(
        8,
      ),
      child: Container(
        width:
            double.infinity,
        padding:
            const EdgeInsets
                .symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        child: const Row(
          children: [
            Icon(
              Icons.logout,
              size: 19,
              color:
                  AppColors
                      .sidebarText,
            ),

            SizedBox(
              width: 12,
            ),

            Text(
              'Logout',
              style: TextStyle(
                fontSize: 13,
                color:
                    AppColors
                        .sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHome() {
    final loading =
        _isLoadingSubjects ||
        _isLoadingInstructors ||
        _isLoadingStudents;

    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          const Text(
            'DEPARTMENT HEAD',
            style: TextStyle(
              fontSize: 12,
              color:
                  AppColors.textGray,
              fontWeight:
                  FontWeight.w600,
              letterSpacing:
                  0.5,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            'Welcome, '
            '${widget.username}',
            style:
                const TextStyle(
              fontSize: 22,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          const Text(
            'Manage your department subjects, '
            'instructors, and students.',
            style: TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          if (loading)
            const Center(
              child:
                  CircularProgressIndicator(
                color:
                    AppColors
                        .primaryStart,
              ),
            )
          else
            Row(
              children: [
                _statBox(
                  'Subjects',
                  _subjects.length
                      .toString(),
                  Icons
                      .menu_book_outlined,
                ),

                const SizedBox(
                  width: 16,
                ),

                _statBox(
                  'Instructors',
                  _instructors.length
                      .toString(),
                  Icons
                      .school_outlined,
                ),

                const SizedBox(
                  width: 16,
                ),

                _statBox(
                  'Students',
                  _students.length
                      .toString(),
                  Icons
                      .groups_outlined,
                ),
              ],
            ),

          const SizedBox(
            height: 32,
          ),

          const Text(
            'Functions',
            style: TextStyle(
              fontSize: 15,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          _functionRow(
            Icons.menu_book_outlined,
            'Subject Management',
            'Create subjects and assign instructors',
            'Subject Management',
          ),

          _functionRow(
            Icons.school_outlined,
            'Instructors',
            'View instructors in your department',
            'Instructors',
          ),

          _functionRow(
            Icons.groups_outlined,
            'Students',
            'View students in your department',
            'Students',
          ),

          _functionRow(
            Icons.rule_folder_outlined,
            'Admission Stanine',
            'Set the required overall stanine for each program',
            'Admission Stanine',
          ),

          _functionRow(
            Icons.bar_chart_outlined,
            'Reports',
            'View department examination reports',
            'Reports',
          ),
        ],
      ),
    );
  }

}
