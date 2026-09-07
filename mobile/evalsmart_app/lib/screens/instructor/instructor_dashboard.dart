import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/instructor_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/utils/download_helper.dart';
import 'package:printing/printing.dart';
import 'package:evalsmart_app/screens/auth/login.dart';

class InstructorDashboard extends StatefulWidget {
  final String username;
  final String token;

  const InstructorDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}

class _InstructorDashboardState extends State<InstructorDashboard> {
  String _selectedMenu = 'Dashboard';
  String _selectedSubjectTab = 'Overview';

  bool _isLoadingSubjects = true;
  bool _isRefreshingSubjects = false;

  bool _isLoadingEnrolledStudents = false;
  bool _isLoadingAvailableStudents = false;

  bool _isGeneratingCode = false;
  bool _isSendingInvitations = false;

  bool _isLoadingTests = false;
  bool _isCreatingTest = false;

  String? _subjectError;

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _enrolledStudents = [];
  List<Map<String, dynamic>> _availableStudents = [];
  List<Map<String, dynamic>> _tests = [];

  final Map<int, List<Map<String, dynamic>>> _questionsByTest = {};
  final Map<int, List<Map<String, dynamic>>> _schedulesByTest = {};
  final Map<int, List<dynamic>> _sectionsByTest = {};
  final Map<int, Map<String, dynamic>> _bloomBlueprintByTest = {};
  final Set<int> _loadingTestDetails = {};

  Map<String, dynamic>? _selectedSubject;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadSubjects(showMainLoader: true);
  }

  // =========================================================
  // LOAD SUBJECTS
  // =========================================================

  Future<void> _loadSubjects({bool showMainLoader = false}) async {
    if (showMainLoader) {
      setState(() {
        _isLoadingSubjects = true;
        _subjectError = null;
      });
    } else {
      setState(() {
        _isRefreshingSubjects = true;
        _subjectError = null;
      });
    }

    try {
      final subjects = await InstructorService.getMySubjects(
        token: widget.token,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _subjects = subjects;

        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;
      });

      _refreshSelectedSubject();
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;

        _subjectError = _cleanError(e);
      });
    }
  }

  void _refreshSelectedSubject() {
    final selected = _selectedSubject;

    if (selected == null) {
      return;
    }

    final selectedId = _toInt(selected['id']);

    if (selectedId == null) {
      return;
    }

    for (final subject in _subjects) {
      if (_toInt(subject['id']) == selectedId) {
        setState(() {
          _selectedSubject = subject;
        });

        return;
      }
    }
  }

  // =========================================================
  // OPEN SUBJECT
  // =========================================================

  void _openSubject(Map<String, dynamic> subject) {
    setState(() {
      _selectedSubject = subject;

      _selectedSubjectTab = 'Overview';

      _enrolledStudents = [];
      _availableStudents = [];
      _tests = [];
    });
  }

  // =========================================================
  // SELECT SUBJECT TAB
  // =========================================================

  void _selectSubjectTab(String tab) {
    setState(() {
      _selectedSubjectTab = tab;
    });

    final subjectId = _toInt(_selectedSubject?['id']);

    if (subjectId == null) {
      return;
    }

    if (tab == 'Students') {
      _loadEnrolledStudents(subjectId);
    }

    if (tab == 'Tests') {
      _loadTests(subjectId);
    }
  }

  // =========================================================
  // ENROLLED STUDENTS
  // =========================================================

  Future<void> _loadEnrolledStudents(int subjectId) async {
    if (_isLoadingEnrolledStudents) {
      return;
    }

    setState(() {
      _isLoadingEnrolledStudents = true;
    });

    try {
      final students = await InstructorService.getEnrolledStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _enrolledStudents = students;

        _isLoadingEnrolledStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingEnrolledStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // AVAILABLE STUDENTS
  // =========================================================

  Future<void> _loadAvailableStudents(int subjectId) async {
    setState(() {
      _isLoadingAvailableStudents = true;
    });

    try {
      final students = await InstructorService.getAvailableStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _availableStudents = students;

        _isLoadingAvailableStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingAvailableStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TESTS
  // =========================================================

  Future<void> _loadTests(int subjectId) async {
    if (_isLoadingTests) {
      return;
    }

    setState(() {
      _isLoadingTests = true;
    });

    try {
      final tests = await InstructorService.getTests(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _tests = tests;
        _isLoadingTests = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingTests = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    // Mobile gets its own layout. The existing web layout below is kept
    // unchanged so desktop/web users continue to see the original portal.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AppColors.background,

      body: Row(
        children: [
          _buildSidebar(),

          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================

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
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),
          if (_selectedSubjectTab == 'Students') _buildStudents(subject),
          if (_selectedSubjectTab == 'Tests') _buildTests(subject),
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
      case 'Settings':
        currentIndex = 2;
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
              2 => 'Settings',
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

  // =========================================================
  // SIDEBAR
  // =========================================================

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

  // =========================================================
  // DASHBOARD
  // =========================================================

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

  int _totalStudents() {
    int total = 0;

    for (final subject in _subjects) {
      total += _toInt(subject['enrolled_students']) ?? 0;
    }

    return total;
  }

  // =========================================================
  // MY SUBJECTS
  // =========================================================

  Widget _buildMySubjects() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'My Subjects',

                      style: TextStyle(
                        fontSize: 25,

                        fontWeight: FontWeight.bold,

                        color: AppColors.textDark,
                      ),
                    ),

                    SizedBox(height: 6),

                    Text(
                      'Subjects assigned to you by your Department Head.',

                      style: TextStyle(color: AppColors.textGray),
                    ),
                  ],
                ),
              ),

              IconButton(
                onPressed: _isRefreshingSubjects
                    ? null
                    : () {
                        _loadSubjects();
                      },

                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          const SizedBox(height: 28),

          _buildSubjects(dashboardMode: false),
        ],
      ),
    );
  }

  Widget _buildSubjects({required bool dashboardMode}) {
    if (_isLoadingSubjects) {
      return const Padding(
        padding: EdgeInsets.all(30),

        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_subjectError != null && _subjects.isEmpty) {
      return _emptyState(
        icon: Icons.error_outline,

        title: 'Unable to load subjects',

        subtitle: _subjectError!,
      );
    }

    if (_subjects.isEmpty) {
      return _emptyState(
        icon: Icons.menu_book_outlined,

        title: 'No assigned subjects',

        subtitle: 'Your assigned subjects will appear here.',
      );
    }

    final list = dashboardMode ? _subjects.take(4).toList() : _subjects;

    return Wrap(
      spacing: 16,
      runSpacing: 16,

      children: list.map((subject) {
        return SizedBox(width: 420, child: _subjectCard(subject));
      }).toList(),
    );
  }

  Widget _subjectCard(Map<String, dynamic> subject) {
    final code = subject['code']?.toString() ?? '';

    final name = subject['name']?.toString() ?? '';

    final schedule = subject['schedule']?.toString() ?? '';

    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return InkWell(
      onTap: () {
        _openSubject(subject);
      },

      borderRadius: BorderRadius.circular(12),

      child: Container(
        padding: const EdgeInsets.all(20),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,

                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.10),

                    borderRadius: BorderRadius.circular(10),
                  ),

                  child: const Icon(
                    Icons.menu_book_outlined,

                    color: AppColors.primaryStart,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        code,

                        style: const TextStyle(
                          color: AppColors.primaryStart,

                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        name,

                        style: const TextStyle(
                          fontSize: 17,

                          fontWeight: FontWeight.bold,

                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(Icons.chevron_right, color: AppColors.textGray),
              ],
            ),

            if (schedule.isNotEmpty) ...[
              const SizedBox(height: 15),

              _infoRow(Icons.schedule_outlined, schedule),
            ],

            const SizedBox(height: 10),

            _infoRow(Icons.people_outline, '$enrolled enrolled student(s)'),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SUBJECT DETAILS
  // =========================================================

  Widget _buildSubjectDetails() {
    final subject = _selectedSubject!;

    final code = subject['code']?.toString() ?? '';

    final name = subject['name']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          TextButton.icon(
            onPressed: () {
              setState(() {
                _selectedSubject = null;

                _selectedSubjectTab = 'Overview';
              });
            },

            icon: const Icon(Icons.arrow_back),

            label: const Text('Back to My Subjects'),
          ),

          const SizedBox(height: 15),

          Text(
            code,

            style: const TextStyle(
              color: AppColors.primaryStart,

              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            name,

            style: const TextStyle(
              fontSize: 27,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              _subjectTab('Overview', Icons.dashboard_outlined),

              _subjectTab('Students', Icons.people_outline),

              _subjectTab('Tests', Icons.assignment_outlined),
            ],
          ),

          const Divider(height: 1),

          const SizedBox(height: 28),

          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),

          if (_selectedSubjectTab == 'Students') _buildStudents(subject),

          if (_selectedSubjectTab == 'Tests') _buildTests(subject),
        ],
      ),
    );
  }

  Widget _subjectTab(String label, IconData icon) {
    final selected = _selectedSubjectTab == label;

    return InkWell(
      onTap: () {
        _selectSubjectTab(label);
      },

      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),

        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 3,

              color: selected ? AppColors.primaryStart : Colors.transparent,
            ),
          ),
        ),

        child: Row(
          children: [
            Icon(
              icon,

              size: 18,

              color: selected ? AppColors.primaryStart : AppColors.textGray,
            ),

            const SizedBox(width: 8),

            Text(
              label,

              style: TextStyle(
                color: selected ? AppColors.primaryStart : AppColors.textGray,

                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // OVERVIEW
  // =========================================================

  Widget _buildOverview(Map<String, dynamic> subject) {
    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                title: 'Enrolled Students',

                value: '$enrolled',

                icon: Icons.people_outline,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: _statCard(
                title: 'Tests',

                value: '${_tests.length}',

                icon: Icons.assignment_outlined,
              ),
            ),
          ],
        ),

        const SizedBox(height: 25),

        _sectionCard(
          title: 'Subject Information',

          child: Column(
            children: [
              _detailRow('Subject Code', subject['code']?.toString() ?? '-'),

              const Divider(),

              _detailRow('Subject Name', subject['name']?.toString() ?? '-'),

              const Divider(),

              _detailRow(
                'Department',
                subject['department_name']?.toString() ?? '-',
              ),

              const Divider(),

              _detailRow(
                'Schedule',
                subject['schedule']?.toString().isNotEmpty == true
                    ? subject['schedule'].toString()
                    : '-',
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // STUDENTS
  // =========================================================

  Widget _buildStudents(Map<String, dynamic> subject) {
    final subjectId = _toInt(subject['id']);

    final code = subject['invitation_code']?.toString();

    final expiration = subject['invitation_code_expires_at']?.toString();

    final valid = subject['invitation_code_valid'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Students',

                style: TextStyle(
                  fontSize: 21,

                  fontWeight: FontWeight.bold,

                  color: AppColors.textDark,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: subjectId == null
                  ? null
                  : () {
                      _showInviteStudentsDialog(subjectId);
                    },

              icon: const Icon(Icons.person_add_outlined),

              label: const Text('Invite Students'),
            ),
          ],
        ),

        const SizedBox(height: 22),

        Container(
          width: double.infinity,

          padding: const EdgeInsets.all(22),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius: BorderRadius.circular(10),

            border: Border.all(color: const Color(0xFFE3E7EF)),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Text(
                'Subject Invitation Code',

                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 15),

              if (code != null && code.isNotEmpty) ...[
                Text(
                  code,

                  style: const TextStyle(
                    fontSize: 25,

                    letterSpacing: 4,

                    fontWeight: FontWeight.bold,

                    color: AppColors.primaryStart,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  valid ? 'ACTIVE' : 'EXPIRED',

                  style: TextStyle(
                    color: valid ? Colors.green : AppColors.error,

                    fontWeight: FontWeight.bold,

                    fontSize: 11,
                  ),
                ),

                if (expiration != null && expiration.isNotEmpty) ...[
                  const SizedBox(height: 7),

                  Text(
                    'Expires: '
                    '${_formatDateTime(expiration)}',

                    style: const TextStyle(color: AppColors.textGray),
                  ),
                ],
              ] else
                const Text('No invitation code generated yet.'),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: subjectId == null || _isGeneratingCode
                    ? null
                    : () {
                        _generateCode(subjectId);
                      },

                icon: const Icon(Icons.key_outlined),

                label: Text(
                  _isGeneratingCode ? 'Generating...' : 'Generate New Code',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Enrolled Students',

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),

            IconButton(
              onPressed: subjectId == null
                  ? null
                  : () {
                      _loadEnrolledStudents(subjectId);
                    },

              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (_isLoadingEnrolledStudents)
          const Center(child: CircularProgressIndicator())
        else if (_enrolledStudents.isEmpty)
          _emptyState(
            icon: Icons.people_outline,

            title: 'No enrolled students',

            subtitle: 'Students will appear here after enrollment.',
          )
        else
          ..._enrolledStudents.map((student) => _studentCard(student)),
      ],
    );
  }

  Widget _studentCard(Map<String, dynamic> student) {
    final first =
        student['first_name']?.toString() ??
        student['student_first_name']?.toString() ??
        '';

    final last =
        student['last_name']?.toString() ??
        student['student_last_name']?.toString() ??
        '';

    final username =
        student['username']?.toString() ??
        student['student_username']?.toString() ??
        '';

    final email =
        student['email']?.toString() ??
        student['student_email']?.toString() ??
        '';

    final name = '$first $last'.trim().isNotEmpty
        ? '$first $last'.trim()
        : username;

    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(8),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Row(
        children: [
          CircleAvatar(child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),

                if (email.isNotEmpty)
                  Text(
                    email,

                    style: const TextStyle(
                      fontSize: 12,

                      color: AppColors.textGray,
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
  // GENERATE CODE
  // =========================================================

  Future<void> _generateCode(int subjectId) async {
    setState(() {
      _isGeneratingCode = true;
    });

    try {
      final result = await InstructorService.generateCode(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      final newCode = result['invitation_code']?.toString();

      final expires =
          result['invitation_code_expires_at']?.toString() ??
          result['expires_at']?.toString();

      setState(() {
        for (int i = 0; i < _subjects.length; i++) {
          if (_toInt(_subjects[i]['id']) == subjectId) {
            _subjects[i] = {
              ..._subjects[i],

              'invitation_code': newCode,

              'invitation_code_expires_at': expires,

              'invitation_code_valid': true,

              'invitation_code_expired': false,
            };

            _selectedSubject = _subjects[i];

            break;
          }
        }

        _isGeneratingCode = false;
      });

      _showMessage('Invitation code generated.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isGeneratingCode = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // INVITE STUDENTS
  // =========================================================

  Future<void> _showInviteStudentsDialog(int subjectId) async {
    await _loadAvailableStudents(subjectId);

    if (!mounted) {
      return;
    }

    final selectedIds = <int>{};

    await showDialog(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Invite Students'),

              content: SizedBox(
                width: 550,
                height: 430,

                child: _isLoadingAvailableStudents
                    ? const Center(child: CircularProgressIndicator())
                    : _availableStudents.isEmpty
                    ? const Center(child: Text('No available students.'))
                    : ListView.builder(
                        itemCount: _availableStudents.length,

                        itemBuilder: (context, index) {
                          final student = _availableStudents[index];

                          final id = _toInt(student['id']);

                          if (id == null) {
                            return const SizedBox();
                          }

                          final first = student['first_name']?.toString() ?? '';

                          final last = student['last_name']?.toString() ?? '';

                          final username =
                              student['username']?.toString() ?? '';

                          final name = '$first $last'.trim().isNotEmpty
                              ? '$first $last'.trim()
                              : username;

                          return CheckboxListTile(
                            value: selectedIds.contains(id),

                            title: Text(name),

                            subtitle: Text(student['email']?.toString() ?? ''),

                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  selectedIds.add(id);
                                } else {
                                  selectedIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },

                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: selectedIds.isEmpty || _isSendingInvitations
                      ? null
                      : () async {
                          setDialogState(() {
                            _isSendingInvitations = true;
                          });

                          try {
                            await InstructorService.inviteStudents(
                              token: widget.token,

                              subjectId: subjectId,

                              studentIds: selectedIds.toList(),
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            setState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage('Invitation sent successfully.');
                          } catch (e) {
                            setDialogState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(
                    _isSendingInvitations ? 'Sending...' : 'Send Invitation',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // TESTS TAB
  // =========================================================

  Widget _buildTests(Map<String, dynamic> subject) {
    final subjectId = _toInt(subject['id']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tests',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Create tests, manage questions, batches, and generate OMR papers.',
                    style: TextStyle(color: AppColors.textGray),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Refresh Tests',
              onPressed: subjectId == null
                  ? null
                  : () async {
                      _questionsByTest.clear();
                      _sectionsByTest.clear();
                      _schedulesByTest.clear();
                      await _loadTests(subjectId);
                    },
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _showAddTestDialog(subject),
              icon: const Icon(Icons.add),
              label: const Text('Add Test'),
            ),
          ],
        ),
        const SizedBox(height: 25),
        if (_isLoadingTests)
          const Center(child: CircularProgressIndicator())
        else if (_tests.isEmpty)
          _emptyState(
            icon: Icons.assignment_outlined,
            title: 'No tests yet',
            subtitle: 'Click Add Test to create your first test.',
          )
        else
          ..._tests.map(_testCard),
      ],
    );
  }

  // =========================================================
  // LOAD TEST QUESTIONS + SCHEDULES
  // =========================================================

  Future<void> _loadTestDetails(int testId, {bool force = false}) async {
    if (_loadingTestDetails.contains(testId)) return;

    if (!force &&
        _questionsByTest.containsKey(testId) &&
        _sectionsByTest.containsKey(testId) &&
        _schedulesByTest.containsKey(testId) &&
        _bloomBlueprintByTest.containsKey(testId)) {
      return;
    }

    setState(() {
      _loadingTestDetails.add(testId);
    });

    try {
      final results = await Future.wait<Object?>([
        InstructorService.getTestQuestions(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getAcademicTestSections(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getTestSchedules(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getBloomBlueprint(
          token: widget.token,
          testId: testId,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _questionsByTest[testId] = List<Map<String, dynamic>>.from(
          results[0] as List,
        );

        _sectionsByTest[testId] = List<dynamic>.from(
          results[1] as List,
        );

        _schedulesByTest[testId] = List<Map<String, dynamic>>.from(
          results[2] as List,
        );

        _bloomBlueprintByTest[testId] = Map<String, dynamic>.from(
          results[3] as Map,
        );

        _loadingTestDetails.remove(testId);
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingTestDetails.remove(testId);
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST CARD / DROPDOWN
  // =========================================================

  Widget _testCard(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);
    final title = test['title']?.toString() ?? 'Untitled Test';
    final description = test['description']?.toString() ?? '';
    final score = test['qualifying_score']?.toString() ?? '0';
    final questionCount = test['question_count']?.toString() ?? '0';
    final scheduleCount = test['schedule_count']?.toString() ?? '0';
    final startDate = test['start_date']?.toString();
    final endDate = test['end_date']?.toString();

    if (testId == null) {
      return const SizedBox();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: ExpansionTile(
        onExpansionChanged: (expanded) {
          if (expanded) {
            _loadTestDetails(testId);
          }
        },
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryStart.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.assignment_outlined,
            color: AppColors.primaryStart,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (description.isNotEmpty) ...[
                Text(
                  description,
                  style: const TextStyle(color: AppColors.textGray),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 14,
                runSpacing: 7,
                children: [
                  _miniInfo(
                    Icons.check_circle_outline,
                    'Qualifying Score: $score',
                  ),
                  _miniInfo(Icons.quiz_outlined, '$questionCount Questions'),
                  _miniInfo(Icons.schedule_outlined, '$scheduleCount Batches'),
                  if (startDate != null)
                    _miniInfo(
                      Icons.calendar_today_outlined,
                      'Start: ${_formatDateOnly(startDate)}',
                    ),
                  if (endDate != null)
                    _miniInfo(
                      Icons.event_outlined,
                      'End: ${_formatDateOnly(endDate)}',
                    ),
                ],
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Test Actions',
          onSelected: (value) {
            if (value == 'edit') {
              _showEditTestDialog(test);
            } else if (value == 'replace') {
              _replaceQuestionnaire(testId);
            } else if (value == 'delete') {
              _deleteTest(testId, title);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Edit Test'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'replace',
              child: Row(
                children: [
                  Icon(Icons.upload_file_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Replace Questionnaire'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 18),
                  SizedBox(width: 10),
                  Text('Delete Test'),
                ],
              ),
            ),
          ],
        ),
        children: [
          const Divider(),

          if (_loadingTestDetails.contains(testId))
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      _generateTestPaper(testId);
                    },
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Generate Paper'),
                  ),

                  OutlinedButton.icon(
                    onPressed: () {
                      _printTestPaper(testId);
                    },
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print Directly'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            _buildExpandedSections(test),

            const SizedBox(height: 22),

            _buildBloomTracker(test),

            const SizedBox(height: 22),

            _buildExpandedQuestions(test),

            const SizedBox(height: 22),

            _buildExpandedSchedules(test),
          ],
        ],
      ),
    );
  }

  Widget _miniInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textGray),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
      ],
    );
  }

  Widget _buildExpandedSections(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final sections = _sectionsByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Sections',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: () {
                _showAddSectionDialog(testId);
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Section'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (sections.isEmpty)
          _emptyState(
            icon: Icons.view_list_outlined,
            title: 'No sections yet',
            subtitle: 'Add sections to organize the test questions.',
          )
        else
          ...sections.map((section) {
            final sectionId = _toInt(section['id']);

            final title = section['title']?.toString() ?? 'Untitled Section';

            final instructions = section['instructions']?.toString() ?? '';

            final questionCount = _toInt(section['question_count']) ?? 0;

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          '$questionCount question(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        if (instructions.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            instructions,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (sectionId != null)
                    PopupMenuButton<String>(
                      tooltip: 'Section Actions',
                      onSelected: (value) {
                        if (value == 'assign') {
                          _showAssignSectionDialog(testId, section);
                        } else if (value == 'edit') {
                          _showEditSectionDialog(testId, section);
                        } else if (value == 'delete') {
                          _deleteSection(testId, sectionId, title);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'assign',
                          child: Text('Assign Questions'),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit Section'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete Section'),
                        ),
                      ],
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showAddSectionDialog(int testId) async {
    final titleController = TextEditingController();

    final instructionsController = TextEditingController();

    final orderController = TextEditingController(text: '1');

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Section'),

              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Section Title',
                        hintText: 'Example: Mathematics',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: instructionsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Instructions',
                        hintText: 'Example: Solve each item carefully.',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: orderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Section Order',
                        hintText: '1',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a section title.',
                              isError: true,
                            );
                            return;
                          }

                          if (order == null || order <= 0) {
                            _showMessage(
                              'Please enter a valid section order.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.createAcademicTestSection(
                              token: widget.token,
                              testId: testId,
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Section added successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Saving...' : 'Add Section'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _showAssignSectionDialog(int testId, dynamic section) async {
    final sectionId = _toInt(section['id']);

    if (sectionId == null) {
      _showMessage('Invalid section.', isError: true);
      return;
    }

    final startController = TextEditingController();

    final endController = TextEditingController();

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Assign Questions - '
                '${section['title'] ?? 'Section'}',
              ),

              content: SizedBox(
                width: 450,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: startController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Start Item',
                        hintText: '1',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: endController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'End Item',
                        hintText: '25',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final startItem = int.tryParse(
                            startController.text.trim(),
                          );

                          final endItem = int.tryParse(
                            endController.text.trim(),
                          );

                          if (startItem == null ||
                              endItem == null ||
                              startItem <= 0 ||
                              endItem <= 0 ||
                              endItem < startItem) {
                            _showMessage(
                              'Please enter a valid item range.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.assignQuestionsToAcademicSection(
                              token: widget.token,
                              sectionId: sectionId,
                              startItem: startItem,
                              endItem: endItem,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Questions assigned successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Assigning...' : 'Assign'),
                ),
              ],
            );
          },
        );
      },
    );

    startController.dispose();
    endController.dispose();
  }

  Future<void> _showEditSectionDialog(int testId, dynamic section) async {
    final sectionId = _toInt(section['id']);

    if (sectionId == null) {
      _showMessage('Invalid section.', isError: true);
      return;
    }

    final titleController = TextEditingController(
      text: section['title']?.toString() ?? '',
    );

    final instructionsController = TextEditingController(
      text: section['instructions']?.toString() ?? '',
    );

    final orderController = TextEditingController(
      text: section['order']?.toString() ?? '1',
    );

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Section'),

              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Section Title',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: instructionsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Instructions',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: orderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Section Order',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a section title.',
                              isError: true,
                            );
                            return;
                          }

                          if (order == null || order <= 0) {
                            _showMessage(
                              'Please enter a valid section order.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.updateAcademicTestSection(
                              token: widget.token,
                              sectionId: sectionId,
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Section updated successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _deleteSection(int testId, int sectionId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Section'),
          content: Text('Are you sure you want to delete "$title"?'),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await InstructorService.deleteAcademicTestSection(
        token: widget.token,
        sectionId: sectionId,
      );

      if (!mounted) {
        return;
      }

      await _loadTestDetails(testId, force: true);

      _showMessage('Section deleted successfully.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }
  // =========================================================
  // BLOOM'S TAXONOMY TRACKER
  // =========================================================

  Widget _buildBloomTracker(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final tracker = _bloomBlueprintByTest[testId];

    if (tracker == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: const Text(
          'Bloom taxonomy tracker is loading.',
          style: TextStyle(color: AppColors.textGray),
        ),
      );
    }

    final levelsRaw = tracker['levels'];
    final levels = levelsRaw is List
        ? levelsRaw
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
        : <Map<String, dynamic>>[];

    final totalTarget = _toInt(tracker['total_target']) ?? 0;
    final totalActual = _toInt(tracker['total_actual']) ?? 0;
    final remainingTotal = _toInt(tracker['remaining_total']) ?? 0;
    final isComplete = tracker['is_complete'] == true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Bloom's Taxonomy Progress",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Set the planned number of questions for each cognitive level.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showBloomTargetsDialog(testId),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Edit Targets'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: levels.map((level) {
              final label =
                  level['bloom_label']?.toString() ??
                  _formatBloomLevel(
                    level['bloom_level']?.toString() ?? '',
                  );
              final target = _toInt(level['target_count']) ?? 0;
              final actual = _toInt(level['actual_count']) ?? 0;
              final remaining = _toInt(level['remaining_count']) ?? 0;
              final complete = level['is_complete'] == true;

              return Container(
                width: 205,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: complete
                        ? const Color(0xFFB9DEC5)
                        : const Color(0xFFE3E7EF),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Icon(
                          complete
                              ? Icons.check_circle_outline
                              : Icons.pending_outlined,
                          size: 18,
                          color: complete
                              ? const Color(0xFF2E7D32)
                              : AppColors.textGray,
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '$actual / $target questions',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryStart,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      target == 0
                          ? 'No target set'
                          : remaining == 0
                              ? 'Target reached'
                              : '$remaining remaining',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total: $totalActual / $totalTarget questions',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Text(
                  totalTarget == 0
                      ? 'Set targets first'
                      : isComplete
                          ? 'Complete'
                          : '$remainingTotal remaining',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isComplete
                        ? const Color(0xFF2E7D32)
                        : AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBloomTargetsDialog(int testId) async {
    final tracker = _bloomBlueprintByTest[testId];

    const bloomLevels = <String>[
      'REMEMBER',
      'UNDERSTAND',
      'APPLY',
      'ANALYZE',
      'EVALUATE',
      'CREATE',
    ];

    final currentTargets = <String, int>{
      for (final level in bloomLevels) level: 0,
    };

    final levelsRaw = tracker?['levels'];
    if (levelsRaw is List) {
      for (final raw in levelsRaw) {
        if (raw is! Map) {
          continue;
        }

        final item = Map<String, dynamic>.from(raw);
        final level = item['bloom_level']?.toString().toUpperCase();

        if (level != null && currentTargets.containsKey(level)) {
          currentTargets[level] = _toInt(item['target_count']) ?? 0;
        }
      }
    }

    final controllers = <String, TextEditingController>{
      for (final level in bloomLevels)
        level: TextEditingController(
          text: currentTargets[level].toString(),
        ),
    };

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Set Bloom's Taxonomy Targets"),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Enter the planned number of questions for each Bloom level.',
                        style: TextStyle(
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...bloomLevels.map((level) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: controllers[level],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: _formatBloomLevel(level),
                              hintText: '0',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final targets = <String, int>{};

                          for (final level in bloomLevels) {
                            final raw =
                                controllers[level]?.text.trim() ?? '';
                            final value = int.tryParse(raw);

                            if (value == null || value < 0) {
                              _showMessage(
                                'Enter a valid non-negative target for ${_formatBloomLevel(level)}.',
                                isError: true,
                              );
                              return;
                            }

                            targets[level] = value;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final updated =
                                await InstructorService.saveBloomBlueprint(
                              token: widget.token,
                              testId: testId,
                              targets: targets,
                            );

                            if (!mounted) {
                              return;
                            }

                            setState(() {
                              _bloomBlueprintByTest[testId] =
                                  Map<String, dynamic>.from(updated);
                            });

                            Navigator.pop(dialogContext);

                            _showMessage(
                              "Bloom's Taxonomy targets saved successfully.",
                            );
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(
                              _cleanError(e),
                              isError: true,
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Targets'),
                ),
              ],
            );
          },
        );
      },
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  // =========================================================
  // EXPANDED QUESTIONS
  // =========================================================

  Widget _buildExpandedQuestions(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) return const SizedBox();

    final questions = _questionsByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Questions',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _replaceQuestionnaire(testId),
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Replace .txt'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _showAddQuestionDialog(testId),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Question'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (questions.isEmpty)
          _emptyState(
            icon: Icons.quiz_outlined,
            title: 'No questions',
            subtitle: 'Upload a .txt questionnaire or add a question manually.',
          )
        else
          ...questions.map(
            (question) => _academicQuestionCard(testId, question),
          ),
      ],
    );
  }

  Widget _academicQuestionCard(int testId, Map<String, dynamic> question) {
    final questionId = _toInt(question['id']);
    final order = question['order']?.toString() ?? '';
    final text = question['question_text']?.toString() ?? '';
    final answer = question['correct_answer']?.toString() ?? '';
    final bloomLevel =
        question['bloom_level']?.toString().trim().toUpperCase() ?? 'REMEMBER';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '$order. $text',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (questionId != null) ...[
                IconButton(
                  tooltip: 'Edit Question',
                  onPressed: () => _showEditQuestionDialog(testId, question),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Delete Question',
                  onPressed: () => _deleteQuestion(testId, questionId),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                    size: 19,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text('A. ${question['choice_a'] ?? ''}'),
          const SizedBox(height: 4),
          Text('B. ${question['choice_b'] ?? ''}'),
          const SizedBox(height: 4),
          Text('C. ${question['choice_c'] ?? ''}'),
          const SizedBox(height: 4),
          Text('D. ${question['choice_d'] ?? ''}'),
          const SizedBox(height: 8),
          Text(
            'Correct Answer: $answer',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primaryStart,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bloom Level: ${_formatBloomLevel(bloomLevel)}'
            '${_toInt(question['bloom_confidence']) != null ? ' • ${_toInt(question['bloom_confidence'])}% confidence' : ''}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // EXPANDED SCHEDULES / BATCHES
  // =========================================================

  Widget _buildExpandedSchedules(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) return const SizedBox();

    final schedules = _schedulesByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Schedules / Batches',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showCreateScheduleDialog(testId),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Batch'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (schedules.isEmpty)
          _emptyState(
            icon: Icons.schedule_outlined,
            title: 'No batches yet',
            subtitle: 'Create a schedule/batch for this test.',
          )
        else
          ...schedules.map((schedule) => _scheduleCard(test, schedule)),
      ],
    );
  }

  Widget _scheduleCard(
    Map<String, dynamic> test,
    Map<String, dynamic> schedule,
  ) {
    final testId = _toInt(test['id']);
    final scheduleId = _toInt(schedule['id']);
    final participantCount = _toInt(schedule['participant_count']) ?? 0;
    final capacity = _toInt(schedule['capacity']) ?? 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.groups_outlined,
              color: AppColors.primaryStart,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${schedule['schedule_date'] ?? ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_friendlyTime(schedule['start_time'])} - ${_friendlyTime(schedule['end_time'])}',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$participantCount / $capacity students',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (testId != null && scheduleId != null) ...[
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditScheduleDialog(testId, schedule);
                } else if (value == 'delete') {
                  _deleteSchedule(testId, scheduleId);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit Batch')),
                PopupMenuItem(value: 'delete', child: Text('Delete Batch')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // ADD TEST
  // =========================================================

  Future<void> _showAddTestDialog(Map<String, dynamic> subject) async {
    final subjectId = _toInt(subject['id']);

    if (subjectId == null) {
      _showMessage('Invalid subject.', isError: true);
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final scoreController = TextEditingController(text: '50');

    DateTime? startDate;
    DateTime? endDate;
    PlatformFile? questionsFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      questionsFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            questionsFile == null
                                ? 'Attach Questions File (.txt)'
                                : questionsFile!.name,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a test title.',
                              isError: true,
                            );
                            return;
                          }

                          if (score == null || score < 0) {
                            _showMessage(
                              'Please enter a valid qualifying score.',
                              isError: true,
                            );
                            return;
                          }

                          if (startDate != null &&
                              endDate != null &&
                              endDate!.isBefore(startDate!)) {
                            _showMessage(
                              'End date cannot be earlier than start date.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final test = await InstructorService.createTest(
                              token: widget.token,
                              subjectId: subjectId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            final testId = _toInt(test['id']);

                            if (testId != null && questionsFile != null) {
                              final bytes = questionsFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: questionsFile!.name,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              questionsFile == null
                                  ? 'Test created successfully.'
                                  : 'Test and questionnaire created successfully.',
                            );

                            await _loadTests(subjectId);
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // EDIT TEST + OPTIONAL REPLACE QUESTIONNAIRE
  // =========================================================

  Future<void> _showEditTestDialog(Map<String, dynamic> test) async {
    final testId = _toInt(test['id']);

    if (testId == null) return;

    final titleController = TextEditingController(
      text: test['title']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: test['description']?.toString() ?? '',
    );
    final scoreController = TextEditingController(
      text: test['qualifying_score']?.toString() ?? '50',
    );

    DateTime? startDate = _tryParseDate(test['start_date']);
    DateTime? endDate = _tryParseDate(test['end_date']);
    PlatformFile? replacementFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      replacementFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            replacementFile == null
                                ? 'Replace Questions File (.txt)'
                                : replacementFile!.name,
                          ),
                        ),
                      ),
                      if (replacementFile != null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'The new file will replace all existing questions in this test.',
                          style: TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty || score == null || score < 0) {
                            _showMessage(
                              'Please complete the test details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.updateTest(
                              token: widget.token,
                              testId: testId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            if (replacementFile != null) {
                              final bytes = replacementFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: replacementFile!.name,
                              );
                            }

                            final subjectId = _toInt(_selectedSubject?['id']);

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage('Test updated successfully.');

                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            await _loadTestDetails(testId, force: true);
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // REPLACE QUESTIONNAIRE ONLY
  // =========================================================

  Future<void> _replaceQuestionnaire(int testId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;

    if (file.bytes == null) {
      _showMessage('Unable to read selected file.', isError: true);
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Replace Questionnaire?'),
          content: const Text(
            'Uploading this file will replace all existing questions for this test.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Replace'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.uploadTestQuestions(
        token: widget.token,
        testId: testId,
        bytes: file.bytes!,
        filename: file.name,
      );

      if (!mounted) return;

      _showMessage('Questionnaire replaced successfully.');

      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // ADD QUESTION
  // =========================================================

  Future<void> _showAddQuestionDialog(int testId) async {
    await _showQuestionEditorDialog(testId: testId, title: 'Add Question');
  }

  // =========================================================
  // EDIT QUESTION
  // =========================================================

  Future<void> _showEditQuestionDialog(
    int testId,
    Map<String, dynamic> question,
  ) async {
    await _showQuestionEditorDialog(
      testId: testId,
      title: 'Edit Question',
      question: question,
    );
  }

  Future<void> _showQuestionEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? question,
  }) async {
    final questionController = TextEditingController(
      text: question?['question_text']?.toString() ?? '',
    );
    final aController = TextEditingController(
      text: question?['choice_a']?.toString() ?? '',
    );
    final bController = TextEditingController(
      text: question?['choice_b']?.toString() ?? '',
    );
    final cController = TextEditingController(
      text: question?['choice_c']?.toString() ?? '',
    );
    final dController = TextEditingController(
      text: question?['choice_d']?.toString() ?? '',
    );

    String answer = question?['correct_answer']?.toString() ?? 'A';
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isMobile = MediaQuery.sizeOf(context).width < 700;

            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 40,
                vertical: isMobile ? 20 : 24,
              ),
              title: Text(title),
              content: SizedBox(
                width: isMobile
                    ? MediaQuery.sizeOf(context).width - 64
                    : 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: questionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: aController,
                        decoration: const InputDecoration(
                          labelText: 'Choice A',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: bController,
                        decoration: const InputDecoration(
                          labelText: 'Choice B',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: cController,
                        decoration: const InputDecoration(
                          labelText: 'Choice C',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: dController,
                        decoration: const InputDecoration(
                          labelText: 'Choice D',
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: answer,
                        decoration: const InputDecoration(
                          labelText: 'Correct Answer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('A')),
                          DropdownMenuItem(value: 'B', child: Text('B')),
                          DropdownMenuItem(value: 'C', child: Text('C')),
                          DropdownMenuItem(value: 'D', child: Text('D')),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    answer = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFE3E7EF),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_awesome_outlined,
                              size: 20,
                              color: AppColors.primaryStart,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Automatic Bloom's Taxonomy",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    question == null
                                        ? 'EvalSmart will automatically classify this question after saving.'
                                        : 'EvalSmart will automatically reclassify this question when the question text is changed and saved.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGray,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final questionText = questionController.text.trim();
                          final choiceA = aController.text.trim();
                          final choiceB = bController.text.trim();
                          final choiceC = cController.text.trim();
                          final choiceD = dController.text.trim();

                          if (questionText.isEmpty ||
                              choiceA.isEmpty ||
                              choiceB.isEmpty ||
                              choiceC.isEmpty ||
                              choiceD.isEmpty) {
                            _showMessage(
                              'Complete all question fields.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final questionId = _toInt(question?['id']);
                            late final Map<String, dynamic> savedQuestion;

                            if (questionId == null) {
                              savedQuestion = await InstructorService.createQuestion(
                                token: widget.token,
                                testId: testId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                              );
                            } else {
                              savedQuestion = await InstructorService.updateQuestion(
                                token: widget.token,
                                questionId: questionId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                order: _toInt(question?['order']),
                              );
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            // Refresh while the dialog is still mounted. This avoids
                            // calling the dialog's StateSetter after Navigator.pop().
                            await _loadTestDetails(testId, force: true);

                            if (!mounted || !dialogContext.mounted) return;

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            final detectedLevel =
                                savedQuestion['bloom_level']?.toString().trim();
                            final detectedConfidence =
                                _toInt(savedQuestion['bloom_confidence']);

                            Navigator.of(dialogContext).pop();

                            if (!mounted) return;

                            final detectedMessage =
                                detectedLevel != null && detectedLevel.isNotEmpty
                                    ? ' Detected: ${_formatBloomLevel(detectedLevel)}${detectedConfidence != null ? ' ($detectedConfidence%)' : ''}.'
                                    : '';

                            _showMessage(
                              questionId == null
                                  ? 'Question added successfully.$detectedMessage'
                                  : 'Question updated successfully.$detectedMessage',
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                saving = false;
                              });
                            }

                            if (mounted) {
                              _showMessage(_cleanError(e), isError: true);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          question == null ? 'Add Question' : 'Save Changes',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    questionController.dispose();
    aController.dispose();
    bController.dispose();
    cController.dispose();
    dController.dispose();
  }

  Future<void> _loadTestSections(int testId) async {
    try {
      final sections = await InstructorService.getAcademicTestSections(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;

      setState(() {
        _sectionsByTest[testId] = sections;
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // DELETE QUESTION
  // =========================================================

  Future<void> _deleteQuestion(int testId, int questionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: const Text('Are you sure you want to delete this question?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteQuestion(
        token: widget.token,
        questionId: questionId,
      );

      if (!mounted) return;

      _showMessage('Question deleted.');
      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // CREATE BATCH
  // =========================================================

  Future<void> _showCreateScheduleDialog(int testId) async {
    await _showScheduleEditorDialog(testId: testId, title: 'Add Batch');
  }

  // =========================================================
  // EDIT BATCH
  // =========================================================

  Future<void> _showEditScheduleDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    await _showScheduleEditorDialog(
      testId: testId,
      title: 'Edit Batch',
      schedule: schedule,
    );
  }

  Future<void> _showScheduleEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? schedule,
  }) async {
    DateTime? scheduleDate = _tryParseDate(schedule?['schedule_date']);
    TimeOfDay? startTime = _tryParseTime(schedule?['start_time']);
    TimeOfDay? endTime = _tryParseTime(schedule?['end_time']);
    final capacityController = TextEditingController(
      text: schedule?['capacity']?.toString() ?? '30',
    );
    bool isActive = schedule?['is_active'] != false;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: scheduleDate ?? DateTime.now(),
                                  firstDate: DateTime(2025),
                                  lastDate: DateTime(2035),
                                );

                                if (picked != null) {
                                  setDialogState(() {
                                    scheduleDate = picked;
                                  });
                                }
                              },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          scheduleDate == null
                              ? 'Schedule Date'
                              : _formatPickerDate(scheduleDate!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          startTime ??
                                          const TimeOfDay(hour: 8, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        startTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              startTime == null
                                  ? 'Start Time'
                                  : startTime!.format(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          endTime ??
                                          const TimeOfDay(hour: 10, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        endTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              endTime == null
                                  ? 'End Time'
                                  : endTime!.format(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: capacityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Capacity'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: isActive,
                      onChanged: saving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isActive = value;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (scheduleDate == null ||
                              startTime == null ||
                              endTime == null ||
                              capacity == null ||
                              capacity <= 0) {
                            _showMessage(
                              'Complete the batch details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          if (_minutesOfDay(endTime!) <=
                              _minutesOfDay(startTime!)) {
                            _showMessage(
                              'End time must be later than start time.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final scheduleId = _toInt(schedule?['id']);

                            if (scheduleId == null) {
                              await InstructorService.createTestSchedule(
                                token: widget.token,
                                testId: testId,
                                scheduleDate: scheduleDate!,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            } else {
                              await InstructorService.updateTestSchedule(
                                token: widget.token,
                                scheduleId: scheduleId,
                                scheduleDate: scheduleDate,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              scheduleId == null
                                  ? 'Batch created successfully.'
                                  : 'Batch updated successfully.',
                            );

                            await _loadTestDetails(testId, force: true);

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  // =========================================================
  // DELETE BATCH
  // =========================================================

  Future<void> _deleteSchedule(int testId, int scheduleId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Batch'),
          content: const Text(
            'Deleting this batch will also remove its student assignments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteTestSchedule(
        token: widget.token,
        scheduleId: scheduleId,
      );

      if (!mounted) return;

      _showMessage('Batch deleted.');
      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // BATCH STUDENTS
  // =========================================================

  Future<void> _showBatchStudentsDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    final scheduleId = _toInt(schedule['id']);

    if (scheduleId == null) return;

    List<Map<String, dynamic>> available = [];
    List<Map<String, dynamic>> participants = [];
    final selectedIds = <int>{};
    bool loading = true;
    bool saving = false;

    Future<void> loadData(void Function(void Function()) setDialogState) async {
      try {
        final results = await Future.wait([
          InstructorService.getBatchAvailableStudents(
            token: widget.token,
            scheduleId: scheduleId,
          ),
          InstructorService.getBatchParticipants(
            token: widget.token,
            scheduleId: scheduleId,
          ),
        ]);

        setDialogState(() {
          available = List<Map<String, dynamic>>.from(results[0]);
          participants = List<Map<String, dynamic>>.from(results[1]);
          selectedIds.clear();
          loading = false;
        });
      } catch (e) {
        setDialogState(() {
          loading = false;
        });
        _showMessage(_cleanError(e), isError: true);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (loading && available.isEmpty && participants.isEmpty) {
              Future.microtask(() => loadData(setDialogState));
            }

            final selectable = available.where((student) {
              final alreadyAssigned = student['already_assigned'] == true;
              final assignedHere = student['assigned_to_this_batch'] == true;
              return !alreadyAssigned || assignedHere;
            }).toList();

            return AlertDialog(
              title: const Text('Batch Students'),
              content: SizedBox(
                width: 760,
                height: 560,
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Available Enrolled Students',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: selectable.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No available enrolled students.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: selectable.length,
                                          itemBuilder: (context, index) {
                                            final student = selectable[index];
                                            final id = _toInt(student['id']);
                                            if (id == null) {
                                              return const SizedBox();
                                            }

                                            final assignedHere =
                                                student['assigned_to_this_batch'] ==
                                                true;

                                            return CheckboxListTile(
                                              dense: true,
                                              value: assignedHere
                                                  ? true
                                                  : selectedIds.contains(id),
                                              onChanged: assignedHere
                                                  ? null
                                                  : (checked) {
                                                      setDialogState(() {
                                                        if (checked == true) {
                                                          selectedIds.add(id);
                                                        } else {
                                                          selectedIds.remove(
                                                            id,
                                                          );
                                                        }
                                                      });
                                                    },
                                              title: Text(
                                                student['full_name']
                                                        ?.toString() ??
                                                    student['username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                assignedHere
                                                    ? 'Already in this batch'
                                                    : student['email']
                                                              ?.toString() ??
                                                          '',
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const VerticalDivider(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Students in Batch (${participants.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: participants.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No students assigned yet.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: participants.length,
                                          itemBuilder: (context, index) {
                                            final participant =
                                                participants[index];
                                            final studentId = _toInt(
                                              participant['student'],
                                            );

                                            return ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(
                                                participant['student_name']
                                                        ?.toString() ??
                                                    participant['student_username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                participant['student_email']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              trailing: studentId == null
                                                  ? null
                                                  : Wrap(
                                                      spacing: 2,
                                                      children: [
                                                        IconButton(
                                                          tooltip:
                                                              'Remove from Batch',
                                                          onPressed: () async {
                                                            try {
                                                              await InstructorService.removeStudentFromBatch(
                                                                token: widget
                                                                    .token,
                                                                scheduleId:
                                                                    scheduleId,
                                                                studentId:
                                                                    studentId,
                                                              );
                                                              await loadData(
                                                                setDialogState,
                                                              );
                                                              await _loadTestDetails(
                                                                testId,
                                                                force: true,
                                                              );
                                                            } catch (e) {
                                                              _showMessage(
                                                                _cleanError(e),
                                                                isError: true,
                                                              );
                                                            }
                                                          },
                                                          icon: const Icon(
                                                            Icons.close,
                                                            color:
                                                                AppColors.error,
                                                            size: 19,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty || saving
                      ? null
                      : () async {
                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.addStudentsToBatch(
                              token: widget.token,
                              scheduleId: scheduleId,
                              studentIds: selectedIds.toList(),
                            );

                            await loadData(setDialogState);
                            await _loadTestDetails(testId, force: true);

                            if (!mounted) return;
                            _showMessage(
                              'Students added to batch successfully.',
                            );
                          } catch (e) {
                            _showMessage(_cleanError(e), isError: true);
                          } finally {
                            setDialogState(() {
                              saving = false;
                            });
                          }
                        },
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Add Selected'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // GENERATE SINGLE / BATCH PAPER
  // =========================================================

  Future<void> _generateTestPaper(int testId) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;

      downloadPdf(pdfBytes, 'academic_test_${testId}_paper.pdf');

      _showMessage('Test paper generated successfully.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _printTestPaper(int testId) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) {
        return;
      }

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'academic_test_${testId}_paper.pdf',
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // DELETE TEST
  // =========================================================

  Future<void> _deleteTest(int testId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Test'),
          content: Text(
            'Delete "$title"? All questions, batches, and assignments under this test will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteTest(token: widget.token, testId: testId);

      if (!mounted) return;

      _questionsByTest.remove(testId);
      _schedulesByTest.remove(testId);

      _showMessage('Test deleted.');

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST HELPERS
  // =========================================================

  DateTime? _tryParseDate(dynamic value) {
    if (value == null) return null;

    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _tryParseTime(dynamic value) {
    if (value == null) return null;

    final text = value.toString();
    final parts = text.split(':');

    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return TimeOfDay(hour: hour, minute: minute);
  }

  String _apiTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  int _minutesOfDay(TimeOfDay time) {
    return (time.hour * 60) + time.minute;
  }

  String _friendlyTime(dynamic value) {
    final time = _tryParseTime(value);
    if (time == null) return value?.toString() ?? '';

    final hour = time.hour == 0
        ? 12
        : time.hour > 12
        ? time.hour - 12
        : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  // =========================================================
  // SETTINGS
  // =========================================================

  Widget _buildSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Profile',

            style: TextStyle(
              fontSize: 25,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 25),

          Container(
            width: 650,

            padding: const EdgeInsets.all(24),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(10),
            ),

            child: Row(
              children: [
                const CircleAvatar(
                  radius: 34,

                  backgroundColor: AppColors.primaryStart,

                  child: Icon(
                    Icons.person_outline,

                    color: Colors.white,

                    size: 34,
                  ),
                ),

                const SizedBox(width: 18),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      widget.username,

                      style: const TextStyle(
                        fontSize: 19,

                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Text(
                      'Instructor',

                      style: TextStyle(color: AppColors.textGray),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // FORMATTERS
  // =========================================================

  String _formatPickerDate(DateTime date) {
    return '${date.month}/'
        '${date.day}/'
        '${date.year}';
  }

  String _formatDateOnly(String value) {
    try {
      final date = DateTime.parse(value).toLocal();

      return '${date.month}/'
          '${date.day}/'
          '${date.year}';
    } catch (_) {
      return value;
    }
  }

  String _formatDateTime(String value) {
    try {
      final date = DateTime.parse(value).toLocal();

      const months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];

      final hour = date.hour == 0
          ? 12
          : date.hour > 12
          ? date.hour - 12
          : date.hour;

      final minute = date.minute.toString().padLeft(2, '0');

      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '${months[date.month - 1]} '
          '${date.day}, '
          '${date.year} at '
          '$hour:$minute $period';
    } catch (_) {
      return value;
    }
  }

  // =========================================================
  // HELPERS
  // =========================================================

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '');
  }

  String _formatBloomLevel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'REMEMBER':
        return 'Remember';
      case 'UNDERSTAND':
        return 'Understand';
      case 'APPLY':
        return 'Apply';
      case 'ANALYZE':
        return 'Analyze';
      case 'EVALUATE':
        return 'Evaluate';
      case 'CREATE':
        return 'Create';
      default:
        return value;
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),

        backgroundColor: isError ? AppColors.error : AppColors.primaryStart,
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textGray),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            text,

            style: const TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),

      child: Row(
        children: [
          SizedBox(
            width: 150,

            child: Text(
              title,

              style: const TextStyle(color: AppColors.textGray),
            ),
          ),

          Expanded(
            child: Text(
              value,

              style: const TextStyle(
                color: AppColors.textDark,

                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      height: 110,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Text(title, style: const TextStyle(color: AppColors.textGray)),

                const SizedBox(height: 7),

                Text(
                  value,

                  style: const TextStyle(
                    fontSize: 24,

                    fontWeight: FontWeight.bold,

                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),

          Icon(icon, size: 32, color: AppColors.primaryStart),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 18,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 16),

          child,
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(8),
      ),

      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.textGray),

          const SizedBox(height: 12),

          Text(
            title,

            style: const TextStyle(
              fontWeight: FontWeight.w600,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            subtitle,

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LOGOUT
  // =========================================================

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
