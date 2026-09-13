import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/screens/admission/admission_exams.dart';
import 'package:evalsmart_app/screens/admission/applicant_results.dart';
import 'package:evalsmart_app/screens/admission/osas_settings.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:evalsmart_app/screens/admission/applicant_verification.dart';
import 'package:evalsmart_app/screens/admission/admission_intakes.dart';
import 'package:evalsmart_app/screens/admission/admission_programs.dart';
import 'package:evalsmart_app/screens/admission/admission_scanner.dart';

class OsasDashboard extends StatefulWidget {
  final String username;
  final String token;

  const OsasDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<OsasDashboard> createState() => _OsasDashboardState();
}

class _OsasDashboardState extends State<OsasDashboard> {
  String _selectedMenu = 'Dashboard';

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  int _activeExams = 0;
  int _totalApplicants = 0;
  int _qualified = 0;

  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);

      final applicants = await AuthService.getApplicants(widget.token);

      final results = await AuthService.getAdmissionResults(widget.token);

      final activeExams = exams
          .where((exam) => exam['is_active'] == true)
          .length;

      final qualified = results
          .where(
            (result) =>
                result['qualification_status'] == 'QUALIFIED',
          )
          .length;

      if (!mounted) return;

      setState(() {
        _activeExams = activeExams;
        _totalApplicants = applicants.length;
        _qualified = qualified;
        _isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.of(context).size.width < 700;

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.sidebarBg,
          foregroundColor: Colors.white,
          elevation: 0,
          titleSpacing: 0,
          title: Text(
            _selectedMenu,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        drawer: Drawer(
          width: 280,
          backgroundColor: AppColors.sidebarBg,
          child: SafeArea(
            child: _buildSidebar(
              isMobile: true,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: _buildContent(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSidebar(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Admission Applications':
        return AdmissionIntakesScreen(
          token: widget.token,
        );

      case 'Admission Exams':
        return AdmissionExamsScreen(
          token: widget.token,
          embedded: true,
        );

      case 'Admission Programs':
        return AdmissionProgramsScreen(
          token: widget.token,
        );

      case 'Applicant Verification':
        return ApplicantVerificationScreen(
          token: widget.token,
        );

      case 'Applicant Results':
        return ApplicantResultsScreen(
          token: widget.token,
        );

      case 'OMR Scanner':
        if (!_isMobilePlatform) {
          return _buildDashboardHome();
        }
        return AdmissionScannerScreen(token: widget.token);

      case 'Settings':
        return OsasSettingsScreen(
          username: widget.username,
          token: widget.token,
        );

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildSidebar({
    bool isMobile = false,
  }) {
    return Container(
      width: isMobile
          ? double.infinity
          : 240,
      color: AppColors.sidebarBg,
      padding:
          const EdgeInsets.fromLTRB(
        18,
        28,
        18,
        24,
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
                decoration: BoxDecoration(
                  color:
                      AppColors.primaryStart,
                  borderRadius:
                      BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.circle,
                  color: AppColors.amber,
                  size: 14,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'EvalSmart',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight:
                      FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          const Padding(
            padding: EdgeInsets.only(
              left: 10,
              bottom: 8,
            ),
            child: Text(
              'MENU',
              style: TextStyle(
                fontSize: 9,
                fontWeight:
                    FontWeight.w600,
                letterSpacing: 0.9,
                color:
                    AppColors.sidebarText,
              ),
            ),
          ),

          _sidebarItem(Icons.dashboard_outlined, 'Dashboard'),

          _sidebarItem(Icons.assignment_outlined, 'Admission Exams'),

          _sidebarItem(Icons.school_outlined, 'Admission Programs'),

          _sidebarItem(Icons.description_outlined, 'Admission Applications'),

          _sidebarItem(Icons.how_to_reg_outlined, 'Applicant Verification'),

          _sidebarItem(Icons.fact_check_outlined, 'Applicant Results'),

          if (_isMobilePlatform)
            _sidebarItem(Icons.document_scanner_outlined, 'OMR Scanner'),

          _sidebarItem(Icons.settings_outlined, 'Settings'),

          const Spacer(),
          Container(
            height: 1,
            color: Colors.white.withValues(
              alpha: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          _logoutItem(),
        ],
      ),
    );
  }

  Widget _logoutItem() {
    return InkWell(
      onTap: () {
        final isMobile =
            MediaQuery.of(context)
                    .size
                    .width <
                700;

        if (isMobile &&
            Navigator.of(context)
                .canPop()) {
          Navigator.of(context).pop();
          Future.microtask(
            _confirmLogout,
          );
          return;
        }

        _confirmLogout();
      },
      borderRadius:
          BorderRadius.circular(7),
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 10,
        ),
        child: const Row(
          children: [
            Icon(
              Icons.logout,
              size: 18,
              color:
                  AppColors.sidebarText,
            ),
            SizedBox(width: 11),
            Text(
              'Logout',
              style: TextStyle(
                fontSize: 12,
                color:
                    AppColors.sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title:
              const Text('Logout'),
          content: const Text(
            'Are you sure you want to log out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child:
                  const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    AppColors.error,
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

    if (shouldLogout == true &&
        mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const LoginScreen(),
        ),
        (route) => false,
      );
    }
  }

  Widget _buildDashboardHome() {
    final isMobile =
        MediaQuery.of(context).size.width <
            700;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 28,
        16,
        isMobile ? 16 : 28,
        isMobile ? 24 : 32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 22,
              fontWeight:
                  FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Welcome back, ${widget.username}. Here is your admission overview.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 22),
          if (isMobile)
            Column(
              children: [
                _statBox(
                  icon:
                      Icons.assignment_outlined,
                  label: 'Active Exams',
                  value: _isLoadingStats
                      ? '...'
                      : _activeExams
                          .toString(),
                ),
                const SizedBox(height: 10),
                _statBox(
                  icon:
                      Icons.people_outline,
                  label:
                      'Total Applicants',
                  value: _isLoadingStats
                      ? '...'
                      : _totalApplicants
                          .toString(),
                ),
                const SizedBox(height: 10),
                _statBox(
                  icon:
                      Icons.verified_outlined,
                  label: 'Qualified',
                  value: _isLoadingStats
                      ? '...'
                      : _qualified
                          .toString(),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _statBox(
                    icon: Icons
                        .assignment_outlined,
                    label:
                        'Active Exams',
                    value: _isLoadingStats
                        ? '...'
                        : _activeExams
                            .toString(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _statBox(
                    icon: Icons
                        .people_outline,
                    label:
                        'Total Applicants',
                    value: _isLoadingStats
                        ? '...'
                        : _totalApplicants
                            .toString(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _statBox(
                    icon: Icons
                        .verified_outlined,
                    label: 'Qualified',
                    value: _isLoadingStats
                        ? '...'
                        : _qualified
                            .toString(),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 28),
          const Text(
            'Quick Access',
            style: TextStyle(
              fontSize: 14,
              fontWeight:
                  FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Go directly to the tools you use most.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 12),
          if (isMobile)
            Column(
              children: [
                _functionRow(
                  Icons.assignment_outlined,
                  'Admission Exam Management',
                  'Create and manage entrance examinations',
                  'Admission Exams',
                ),
                const SizedBox(height: 10),
                _functionRow(
                  Icons.school_outlined,
                  'Admission Programs',
                  'Manage programs and qualification criteria',
                  'Admission Programs',
                ),
                const SizedBox(height: 10),
                _functionRow(
                  Icons.fact_check_outlined,
                  'Applicant Qualification Results',
                  'View applicant scores and qualification status',
                  'Applicant Results',
                ),
                if (_isMobilePlatform) ...[
                  const SizedBox(height: 10),
                  _functionRow(
                    Icons.document_scanner_outlined,
                    'OMR Scanner',
                    'Scan admission answer sheets and process results',
                    'OMR Scanner',
                  ),
                ],
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _functionRow(
                    Icons
                        .assignment_outlined,
                    'Admission Exam Management',
                    'Create and manage entrance examinations',
                    'Admission Exams',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _functionRow(
                    Icons.school_outlined,
                    'Admission Programs',
                    'Manage programs and qualification criteria',
                    'Admission Programs',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _functionRow(
                    Icons
                        .fact_check_outlined,
                    'Applicant Qualification Results',
                    'View applicant scores and qualification status',
                    'Applicant Results',
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _statBox({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              const Color(0xFFE6E9EF),
        ),
        borderRadius:
            BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryStart
                  .withValues(
                alpha: 0.07,
              ),
              borderRadius:
                  BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 19,
              color:
                  AppColors.primaryStart,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style:
                      const TextStyle(
                    fontSize: 22,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    color:
                        AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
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
      onTap: () {
        setState(() {
          _selectedMenu = targetMenu;
        });
      },
      borderRadius:
          BorderRadius.circular(10),
      child: Container(
        padding:
            const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                const Color(0xFFE6E9EF),
          ),
          borderRadius:
              BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryStart
                    .withValues(
                  alpha: 0.07,
                ),
                borderRadius:
                    BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color:
                    AppColors.primaryStart,
                size: 19,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style:
                        const TextStyle(
                      fontSize: 13,
                      fontWeight:
                          FontWeight.w600,
                      color: AppColors
                          .textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons
                  .arrow_forward_ios_rounded,
              color:
                  AppColors.textGray,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final isSelected =
        _selectedMenu == label;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = label;
        });

        final isMobile =
            MediaQuery.of(context)
                    .size
                    .width <
                700;

        if (isMobile &&
            Navigator.of(context)
                .canPop()) {
          Navigator.of(context).pop();
        }
      },
      borderRadius:
          BorderRadius.circular(7),
      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 5,
        ),
        padding:
            const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryStart
                  .withValues(
                  alpha: 0.20,
                )
              : Colors.transparent,
          borderRadius:
              BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? Colors.white
                  : AppColors
                      .sidebarText,
            ),
            const SizedBox(width: 11),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: isSelected
                    ? Colors.white
                    : AppColors
                        .sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}