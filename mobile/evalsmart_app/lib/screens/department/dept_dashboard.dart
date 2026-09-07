import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/services/auth_service.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

class DeptDashboard extends StatefulWidget {
  final String username;
  final String token;

  const DeptDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<DeptDashboard> createState() =>
      _DeptDashboardState();
}

class _DeptDashboardState
    extends State<DeptDashboard> {
  String _selectedMenu =
      'Dashboard';

  List<dynamic> _instructors = [];
  List<dynamic> _students = [];
  List<dynamic> _subjects = [];

  bool _isLoadingInstructors =
      false;

  bool _isLoadingStudents =
      false;

  bool _isLoadingSubjects =
      false;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadDashboardData();
  }

  Future<void>
      _loadDashboardData() async {
    await Future.wait([
      _loadSubjects(),
      _loadInstructors(),
      _loadStudents(),
    ]);
  }

  // =========================================================
  // SUBJECTS
  // =========================================================

  Future<void>
      _loadSubjects() async {
    if (mounted) {
      setState(() {
        _isLoadingSubjects =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getSubjects(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _subjects = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load subjects.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSubjects =
              false;
        });
      }
    }
  }

  // =========================================================
  // INSTRUCTORS
  // =========================================================

  Future<void>
      _loadInstructors() async {
    if (mounted) {
      setState(() {
        _isLoadingInstructors =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getInstructors(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _instructors = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load instructors.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingInstructors =
              false;
        });
      }
    }
  }

  // =========================================================
  // STUDENTS
  // =========================================================

  Future<void>
      _loadStudents() async {
    if (mounted) {
      setState(() {
        _isLoadingStudents =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getStudents(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _students = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load students.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStudents =
              false;
        });
      }
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final isMobile =
        MediaQuery.sizeOf(context).width < 700;

    // Keep the existing web/desktop interface unchanged.
    // Only phones use the dedicated mobile layout.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),

          Expanded(
            child:
                _buildContent(),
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

    switch (_selectedMenu) {
      case 'Subject Management':
        content = _buildMobileSubjectManagement();
        break;

      case 'Instructors':
        content = _buildMobileInstructorsPage();
        break;

      case 'Students':
        content = _buildMobileStudentsPage();
        break;

      case 'Reports':
        content = _buildMobileComingSoon(
          title: 'Reports',
          subtitle:
              'View department examination reports.',
          icon: Icons.bar_chart_outlined,
        );
        break;

      case 'Settings':
        content = _buildMobileSettings();
        break;

      default:
        content = _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: SafeArea(
        child: content,
      ),
      bottomNavigationBar:
          _buildMobileBottomNavigation(),
    );
  }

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

  Widget _buildMobileSubjectManagement() {
    return RefreshIndicator(
      onRefresh:
          _loadSubjects,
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
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Expanded(
                  child:
                      _mobileDeptPageHeader(
                    title:
                        'Subject Management',
                    subtitle:
                        'Create subjects and assign instructors',
                    icon: Icons
                        .menu_book_outlined,
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                IconButton(
                  tooltip:
                      'Add Subject',
                  onPressed:
                      _showAddSubjectDialog,
                  style: IconButton
                      .styleFrom(
                    backgroundColor:
                        AppColors
                            .primaryStart,
                    foregroundColor:
                        Colors.white,
                  ),
                  icon:
                      const Icon(
                    Icons.add,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingSubjects)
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
            else if (_subjects.isEmpty)
              _mobileDeptEmptyCard(
                icon: Icons
                    .menu_book_outlined,
                title:
                    'No subjects yet',
                subtitle:
                    'Create your first subject.',
              )
            else
              ..._subjects.map(
                (subject) =>
                    _mobileDeptSubjectCard(
                  subject,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileInstructorsPage() {
    return RefreshIndicator(
      onRefresh:
          _loadInstructors,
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
            _mobileDeptPageHeader(
              title:
                  'Instructors',
              subtitle:
                  'Instructors assigned to your department',
              icon:
                  Icons.school_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingInstructors)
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
            else if (_instructors.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.school_outlined,
                title:
                    'No instructors found',
                subtitle:
                    'No active instructors are assigned to your department.',
              )
            else
              ..._instructors.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Instructor',
                  Icons.school_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileStudentsPage() {
    return RefreshIndicator(
      onRefresh:
          _loadStudents,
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
            _mobileDeptPageHeader(
              title:
                  'Students',
              subtitle:
                  'Students assigned to your department',
              icon:
                  Icons.groups_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingStudents)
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
            else if (_students.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.groups_outlined,
                title:
                    'No students found',
                subtitle:
                    'No active students are assigned to your department.',
              )
            else
              ..._students.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Student',
                  Icons.person_outline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileComingSoon({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return SingleChildScrollView(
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
          _mobileDeptPageHeader(
            title: title,
            subtitle: subtitle,
            icon: icon,
          ),
          const SizedBox(
            height: 22,
          ),
          _mobileDeptEmptyCard(
            icon: icon,
            title:
                'Coming Soon',
            subtitle:
                'This module will be available later.',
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
          _mobileDeptPageHeader(
            title:
                'Settings',
            subtitle:
                'Department Head account',
            icon:
                Icons.settings_outlined,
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
                      const Text(
                        'Department Head',
                        style:
                            TextStyle(
                          color: AppColors
                              .textGray,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          _mobileDeptAction(
            icon: Icons
                .logout_rounded,
            title:
                'Logout',
            subtitle:
                'Sign out of your EvalSmart account',
            onTap:
                _confirmLogout,
            destructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'Subject Management':
        currentIndex = 1;
        break;

      case 'Instructors':
        currentIndex = 2;
        break;

      case 'Students':
        currentIndex = 3;
        break;

      case 'Settings':
        currentIndex = 4;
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
              AppColors.primaryStart,
          unselectedItemColor:
              AppColors.textGray,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          onTap: (index) async {
            final label =
                switch (index) {
              1 =>
                'Subject Management',
              2 =>
                'Instructors',
              3 =>
                'Students',
              4 =>
                'Settings',
              _ =>
                'Dashboard',
            };

            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                'Dashboard') {
              await _loadDashboardData();
            } else if (label ==
                'Subject Management') {
              await _loadSubjects();
            } else if (label ==
                'Instructors') {
              await _loadInstructors();
            } else if (label ==
                'Students') {
              await _loadStudents();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon:
                  Icon(Icons.home_outlined),
              activeIcon:
                  Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.menu_book_outlined,
              ),
              activeIcon: Icon(
                Icons.menu_book_rounded,
              ),
              label: 'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.school_outlined,
              ),
              activeIcon: Icon(
                Icons.school_rounded,
              ),
              label:
                  'Instructors',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.groups_outlined,
              ),
              activeIcon: Icon(
                Icons.groups_rounded,
              ),
              label:
                  'Students',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.settings_outlined,
              ),
              activeIcon: Icon(
                Icons.settings_rounded,
              ),
              label:
                  'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileDeptPageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration:
              BoxDecoration(
            color: AppColors
                .primaryStart
                .withValues(
              alpha: 0.10,
            ),
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child: Icon(
            icon,
            color:
                AppColors.primaryStart,
            size: 22,
          ),
        ),
        const SizedBox(
          width: 12,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(
                  color: AppColors
                      .textDark,
                  fontSize: 21,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
              const SizedBox(
                height: 3,
              ),
              Text(
                subtitle,
                style:
                    const TextStyle(
                  color: AppColors
                      .textGray,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobileDeptStatCard({
    required String title,
    required String value,
    required IconData icon,
    bool horizontal = false,
  }) {
    if (horizontal) {
      return Container(
        padding:
            const EdgeInsets.all(
          16,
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
              width: 40,
              height: 40,
              decoration:
                  BoxDecoration(
                color: AppColors
                    .primaryStart
                    .withValues(
                  alpha: 0.10,
                ),
                borderRadius:
                    BorderRadius.circular(
                  11,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors
                    .primaryStart,
                size: 20,
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style:
                        const TextStyle(
                      color: AppColors
                          .textDark,
                      fontSize: 22,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  Text(
                    title,
                    style:
                        const TextStyle(
                      color: AppColors
                          .textGray,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding:
          const EdgeInsets.all(
        16,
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
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 19,
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          Text(
            value,
            style:
                const TextStyle(
              color:
                  AppColors.textDark,
              fontSize: 24,
              fontWeight:
                  FontWeight.w800,
            ),
          ),
          const SizedBox(
            height: 2,
          ),
          Text(
            title,
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDeptAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final accent =
        destructive
            ? AppColors.error
            : AppColors.primaryStart;

    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        16,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: Container(
          width:
              double.infinity,
          padding:
              const EdgeInsets.all(
            16,
          ),
          decoration:
              BoxDecoration(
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
                width: 44,
                height: 44,
                decoration:
                    BoxDecoration(
                  color: accent
                      .withValues(
                    alpha: 0.10,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child: Icon(
                  icon,
                  color: accent,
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
                    Text(
                      title,
                      style:
                          const TextStyle(
                        color: AppColors
                            .textDark,
                        fontSize: 14,
                        fontWeight:
                            FontWeight
                                .w700,
                      ),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color: AppColors
                            .textGray,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons
                    .chevron_right_rounded,
                color:
                    AppColors.textGray,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileDeptPersonCard(
    dynamic person,
    String roleLabel,
    IconData icon,
  ) {
    final firstName =
        person['first_name']
                ?.toString()
                .trim() ??
            '';

    final lastName =
        person['last_name']
                ?.toString()
                .trim() ??
            '';

    final username =
        person['username']
                ?.toString() ??
            '';

    final email =
        person['email']
                ?.toString() ??
            '';

    final fullName =
        '$firstName $lastName'
            .trim();

    final displayName =
        fullName.isNotEmpty
            ? fullName
            : username;

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        16,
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
          CircleAvatar(
            radius: 22,
            backgroundColor:
                AppColors
                    .primaryStart
                    .withValues(
              alpha: 0.10,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .textDark,
                  ),
                ),
                if (email
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
                if (username
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 3,
                  ),
                  Text(
                    '@$username',
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 10,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ],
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
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
            ),
            child: Text(
              roleLabel,
              style:
                  const TextStyle(
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
                color: AppColors
                    .primaryStart,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDeptSubjectCard(
    dynamic subject,
  ) {
    final code =
        subject['code']
                ?.toString() ??
            '-';

    final name =
        subject['name']
                ?.toString() ??
            '-';

    final instructor =
        subject[
                        'instructor_name']
                    ?.toString()
                    .trim()
                    .isNotEmpty ==
                true
            ? subject[
                    'instructor_name']
                .toString()
            : subject[
                        'instructor_username']
                    ?.toString() ??
                'Not assigned';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    final invitationCode =
        subject[
                    'invitation_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        16,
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
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child:
                const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  code,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .primaryStart,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  name,
                  maxLines: 2,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .textDark,
                  ),
                ),
                const SizedBox(
                  height: 9,
                ),
                _mobileDeptMeta(
                  Icons
                      .school_outlined,
                  'Instructor: $instructor',
                ),
                if (schedule
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileDeptMeta(
                    Icons
                        .schedule_outlined,
                    schedule,
                  ),
                ],
                if (invitationCode
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileDeptMeta(
                    Icons.key_outlined,
                    'Code: $invitationCode',
                    emphasize: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDeptMeta(
    IconData icon,
    String text, {
    bool emphasize = false,
  }) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: emphasize
              ? AppColors.primaryStart
              : AppColors.textGray,
        ),
        const SizedBox(
          width: 5,
        ),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style: TextStyle(
              color: emphasize
                  ? AppColors.primaryStart
                  : AppColors.textGray,
              fontSize: 11,
              fontWeight: emphasize
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileDeptEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 18,
        vertical: 28,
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
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.08,
              ),
              shape:
                  BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 22,
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          Text(
            title,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  AppColors.textDark,
              fontSize: 14,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CONTENT
  // =========================================================

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Subject Management':
        return _buildSubjectManagement();

      case 'Instructors':
        return _buildInstructorsPage();

      case 'Students':
        return _buildStudentsPage();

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

  // =========================================================
  // SIDEBAR
  // =========================================================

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

  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final selected =
        _selectedMenu == label;

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 6,
      ),
      child: InkWell(
        onTap: () async {
          setState(() {
            _selectedMenu =
                label;
          });

          if (
              label ==
              'Dashboard') {
            await _loadDashboardData();
          }

          if (
              label ==
              'Instructors') {
            await _loadInstructors();
          }

          if (
              label ==
              'Students') {
            await _loadStudents();
          }

          if (
              label ==
              'Subject Management') {
            await _loadSubjects();
          }
        },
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
          decoration:
              BoxDecoration(
            color: selected
                ? Colors.white
                    .withValues(
                    alpha: 0.10,
                  )
                : Colors
                    .transparent,
            borderRadius:
                BorderRadius
                    .circular(
              8,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected
                    ? Colors.white
                    : AppColors
                        .sidebarText,
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        selected
                            ? FontWeight
                                .w600
                            : FontWeight
                                .normal,
                    color: selected
                        ? Colors.white
                        : AppColors
                            .sidebarText,
                  ),
                ),
              ),
            ],
          ),
        ),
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

  // =========================================================
  // DASHBOARD
  // =========================================================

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
            Icons.bar_chart_outlined,
            'Reports',
            'View department examination reports',
            'Reports',
          ),
        ],
      ),
    );
  }

  Widget _statBox(
    String label,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.all(
          18,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                const Color(
              0xFFE3E7EF,
            ),
          ),
          borderRadius:
              BorderRadius.circular(
            8,
          ),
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
                    BorderRadius
                        .circular(
                  8,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors
                    .primaryStart,
                size: 21,
              ),
            ),

            const SizedBox(
              width: 14,
            ),

            Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  value,
                  style:
                      const TextStyle(
                    fontSize: 22,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),

                Text(
                  label,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _functionRow(
    IconData icon,
    String title,
    String subtitle,
    String targetMenu,
  ) {
    return InkWell(
      onTap: () async {
        setState(() {
          _selectedMenu =
              targetMenu;
        });

        if (
            targetMenu ==
            'Instructors') {
          await _loadInstructors();
        }

        if (
            targetMenu ==
            'Students') {
          await _loadStudents();
        }

        if (
            targetMenu ==
            'Subject Management') {
          await _loadSubjects();
        }
      },
      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        padding:
            const EdgeInsets
                .symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                const Color(
              0xFFE3E7EF,
            ),
          ),
          borderRadius:
              BorderRadius.circular(
            8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 20,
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
                    title,
                    style:
                        const TextStyle(
                      fontSize: 13,
                      fontWeight:
                          FontWeight
                              .w600,
                      color: AppColors
                          .textDark,
                    ),
                  ),

                  const SizedBox(
                    height: 2,
                  ),

                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color:
                  AppColors.textGray,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // INSTRUCTORS PAGE
  // =========================================================

  Widget _buildInstructorsPage() {
    return Padding(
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
            'Instructors',
            style: TextStyle(
              fontSize: 22,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          const Text(
            'Instructors assigned to your department.',
            style: TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingInstructors
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _instructors
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .school_outlined,
                            'No instructors found',
                            'No active instructors are assigned '
                                'to your department.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _instructors
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _personCard(
                                _instructors[
                                    index],
                                'Instructor',
                                Icons
                                    .school_outlined,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // STUDENTS PAGE
  // =========================================================

  Widget _buildStudentsPage() {
    return Padding(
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
            'Students',
            style: TextStyle(
              fontSize: 22,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          const Text(
            'Students assigned to your department.',
            style: TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingStudents
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _students
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .groups_outlined,
                            'No students found',
                            'No active students are assigned '
                                'to your department.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _students
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _personCard(
                                _students[
                                    index],
                                'Student',
                                Icons
                                    .person_outline,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _personCard(
    dynamic person,
    String roleLabel,
    IconData icon,
  ) {
    final firstName =
        person['first_name']
                ?.toString()
                .trim() ??
            '';

    final lastName =
        person['last_name']
                ?.toString()
                .trim() ??
            '';

    final username =
        person['username']
                ?.toString() ??
            '';

    final email =
        person['email']
                ?.toString() ??
            '';

    final fullName =
        '$firstName $lastName'
            .trim();

    final displayName =
        fullName.isNotEmpty
            ? fullName
            : username;

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                AppColors
                    .primaryStart
                    .withValues(
              alpha: 0.10,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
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
                  displayName,
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight
                            .w600,
                    color: AppColors
                        .textDark,
                  ),
                ),

                const SizedBox(
                  height: 3,
                ),

                Text(
                  email,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),

                if (username
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 3,
                  ),

                  Text(
                    '@$username',
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ],
            ),
          ),

          Container(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 12,
              vertical: 6,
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
              roleLabel,
              style:
                  const TextStyle(
                fontSize: 11,
                fontWeight:
                    FontWeight.w600,
                color: AppColors
                    .primaryStart,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyList(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        40,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Column(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 48,
            color:
                AppColors.textGray,
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            title,
            style:
                const TextStyle(
              fontSize: 16,
              fontWeight:
                  FontWeight.w600,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              fontSize: 12,
              color:
                  AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SUBJECT MANAGEMENT
  // =========================================================

  Widget _buildSubjectManagement() {
    return Padding(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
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
                      'Subject Management',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight:
                            FontWeight
                                .bold,
                        color: AppColors
                            .textDark,
                      ),
                    ),

                    SizedBox(
                      height: 4,
                    ),

                    Text(
                      'Create subjects and assign existing '
                      'instructors from your department.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors
                            .textGray,
                      ),
                    ),
                  ],
                ),
              ),

              ElevatedButton.icon(
                onPressed:
                    _showAddSubjectDialog,
                icon: const Icon(
                  Icons.add,
                  size: 18,
                ),
                label:
                    const Text(
                  'Add Subject',
                ),
                style:
                    ElevatedButton
                        .styleFrom(
                  backgroundColor:
                      AppColors
                          .primaryStart,
                  foregroundColor:
                      Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingSubjects
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _subjects
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .menu_book_outlined,
                            'No subjects yet',
                            'Create your first subject.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _subjects
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _subjectCard(
                                _subjects[
                                    index],
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ADD SUBJECT
  // =========================================================

  Future<void>
      _showAddSubjectDialog() async {
    await _loadInstructors();

    if (!mounted) return;

    final codeController =
        TextEditingController();

    final nameController =
        TextEditingController();

    final scheduleController =
        TextEditingController();

    int? selectedInstructorId;

    await showDialog(
      context: context,
      builder: (
        dialogContext,
      ) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              backgroundColor:
                  Colors.white,
              title:
                  const Text(
                'Add Subject',
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    TextField(
                      controller:
                          codeController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Subject Code',
                        hintText:
                            'e.g. IT101',
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextField(
                      controller:
                          nameController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Subject Name',
                        hintText:
                            'e.g. Web Development',
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    DropdownButtonFormField<
                        int>(
                      value:
                          selectedInstructorId,
                      isExpanded:
                          true,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Instructor',
                      ),
                      hint: Text(
                        _instructors
                                .isEmpty
                            ? 'No instructors in your department'
                            : 'Select instructor',
                        overflow:
                            TextOverflow
                                .ellipsis,
                      ),
                      items:
                          _instructors
                              .map(
                        (
                          instructor,
                        ) {
                          final firstName =
                              instructor[
                                          'first_name']
                                      ?.toString() ??
                                  '';

                          final lastName =
                              instructor[
                                          'last_name']
                                      ?.toString() ??
                                  '';

                          final username =
                              instructor[
                                          'username']
                                      ?.toString() ??
                                  '';

                          final fullName =
                              '$firstName $lastName'
                                  .trim();

                          return DropdownMenuItem<
                              int>(
                            value:
                                instructor[
                                    'id'],
                            child: Text(
                              fullName
                                      .isEmpty
                                  ? username
                                  : fullName,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                            ),
                          );
                        },
                      ).toList(),
                      onChanged: (
                        value,
                      ) {
                        setDialogState(
                          () {
                            selectedInstructorId =
                                value;
                          },
                        );
                      },
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextField(
                      controller:
                          scheduleController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Schedule',
                        hintText:
                            'e.g. Mon/Wed 10:00 AM',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text(
                    'Cancel',
                  ),
                ),

                ElevatedButton(
                  onPressed:
                      () async {
                    final code =
                        codeController
                            .text
                            .trim();

                    final name =
                        nameController
                            .text
                            .trim();

                    final schedule =
                        scheduleController
                            .text
                            .trim();

                    if (
                        code.isEmpty ||
                        name.isEmpty ||
                        selectedInstructorId ==
                            null) {
                      if (!dialogContext.mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        dialogContext,
                      ).showSnackBar(
                        const SnackBar(
                          content:
                              Text(
                            'Please complete all required fields.',
                          ),
                        ),
                      );

                      return;
                    }

                    try {
                      await AuthService
                          .createSubject(
                        widget.token,
                        code: code,
                        name: name,
                        instructorId:
                            selectedInstructorId!,
                        schedule:
                            schedule,
                      );

                      if (!mounted) {
                        return;
                      }

                      // Refresh the parent page while the dialog is
                      // still mounted. This avoids rebuilding the
                      // dashboard while Flutter is deactivating the
                      // dialog subtree.
                      await _loadSubjects();

                      if (!mounted ||
                          !dialogContext.mounted) {
                        return;
                      }

                      Navigator.of(
                        dialogContext,
                      ).pop();

                      // Let the dialog finish leaving the widget tree
                      // before showing the success message.
                      await Future<void>.delayed(
                        Duration.zero,
                      );

                      if (!mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        this.context,
                      ).showSnackBar(
                        const SnackBar(
                          content:
                              Text(
                            'Subject created successfully.',
                          ),
                          backgroundColor:
                              Colors
                                  .green,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        this.context,
                      ).showSnackBar(
                        SnackBar(
                          content:
                              Text(
                            e
                                .toString()
                                .replaceFirst(
                                  'Exception: ',
                                  '',
                                ),
                          ),
                        ),
                      );
                    }
                  },
                  child:
                      const Text(
                    'Create Subject',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();
    scheduleController.dispose();
  }

  // =========================================================
  // SUBJECT CARD
  // =========================================================

  Widget _subjectCard(
    dynamic subject,
  ) {
    final code =
        subject['code']
                ?.toString() ??
            '-';

    final name =
        subject['name']
                ?.toString() ??
            '-';

    final instructor =
        subject[
                    'instructor_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? subject[
                'instructor_name']
            .toString()
        : subject[
                    'instructor_username']
                ?.toString() ??
            'Not assigned';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    final invitationCode =
        subject[
                    'invitation_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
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
                  BorderRadius
                      .circular(
                8,
              ),
            ),
            child:
                const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),

          const SizedBox(
            width: 16,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  code,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    fontWeight:
                        FontWeight
                            .w600,
                    color: AppColors
                        .primaryStart,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                Text(
                  name,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                Text(
                  'Instructor: '
                  '$instructor',
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),

                if (
                    schedule
                        .isNotEmpty) ...[
                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    'Schedule: '
                    '$schedule',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],

                if (
                    invitationCode
                        .isNotEmpty) ...[
                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    'Invitation Code: '
                    '$invitationCode',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight
                              .w600,
                      color: AppColors
                          .primaryStart,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // COMING SOON
  // =========================================================

  Widget _buildComingSoon(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Padding(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          Text(
            title,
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
            height: 4,
          ),

          Text(
            subtitle,
            style:
                const TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          _emptyList(
            icon,
            'Coming Soon',
            'This module will be available later.',
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void>
      _confirmLogout() async {
    final shouldLogout =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title:
              const Text(
            'Logout',
          ),
          content:
              const Text(
            'Are you sure you want to log out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child:
                  const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppColors
                        .error,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Logout',
              ),
            ),
          ],
        );
      },
    );

    if (
        shouldLogout ==
            true &&
        mounted) {
      Navigator
          .pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const LoginScreen(),
        ),
        (
          route,
        ) =>
            false,
      );
    }
  }
}