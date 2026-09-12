part of '../applicant_dashboard.dart';

extension _ApplicantNavigationActions on _ApplicantDashboardState {
  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Admission Requirements':
        return Align(
          alignment: Alignment.topLeft,
          child: _buildAdmissionRequirementsPage(),
        );

      case 'Exam Schedule':
        return _buildExamSchedulePage();

      case 'My Result':
        return _buildResultPage();

      case 'Qualification':
        return _buildQualificationPage();

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Admission Requirements':
        content = _buildAdmissionRequirementsPage();
        break;
      case 'Exam Schedule':
        content = _buildExamSchedulePage();
        break;
      case 'My Result':
        content = _buildResultPage();
        break;
      case 'Qualification':
        content = _buildQualificationPage();
        break;
      default:
        content = _buildMobileDashboardHome();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: content),
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadAdmissionExams(),
      _loadMyBooking(),
      _loadMyResults(),
      _loadApplicantAdmissionIntakes(),
    ]);
  }

  Widget _buildMobileDashboardHome() {
    final latestResult = _myResults.isNotEmpty ? _myResults.first : null;
    final hasResult = latestResult != null;
    final status =
        latestResult?['qualification_status']?.toString() ?? 'PENDING';
    final isQualified = status == 'QUALIFIED';

    final stats = <Map<String, dynamic>>[
      {
        'label': 'Exam Status',
        'value': hasResult ? 'Processed' : 'Not Available',
        'icon': Icons.assignment_outlined,
      },
      {
        'label': 'Score',
        'value': hasResult
            ? '${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}'
            : '--',
        'icon': Icons.grade_outlined,
      },
      {
        'label': 'Qualification',
        'value': hasResult
            ? (isQualified ? 'Qualified' : 'Not Qualified')
            : 'Pending',
        'icon': Icons.verified_outlined,
      },
      {
        'label': 'Schedule',
        'value': _myBooking == null ? 'Not Selected' : 'Selected',
        'icon': Icons.calendar_month_outlined,
      },
    ];

    return RefreshIndicator(
      onRefresh: _refreshMobileDashboard,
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
                          Icons.person_outline_rounded,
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
                              'Applicant Portal',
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
                        onPressed: _refreshMobileDashboard,
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.10),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 21),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Logout',
                        onPressed: _confirmLogout,
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.10),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 20),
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
                      'Applicant',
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
                    'Admission examination summary',
                    style: TextStyle(
                      color: AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: stats.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) {
                      final item = stats[index];
                      return _mobileStatCard(
                        label: item['label'] as String,
                        value: item['value'] as String,
                        icon: item['icon'] as IconData,
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'My Schedule',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMyScheduleCard(),
                  const SizedBox(height: 24),
                  const Text(
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Open the tools you use most.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _functionCard(
                    Icons.assignment_outlined,
                    'View Exam Result',
                    'Check your admission examination score.',
                    'My Result',
                  ),
                  _functionCard(
                    Icons.verified_outlined,
                    'Qualification Status',
                    'Check whether you qualified for admission.',
                    'Qualification',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileStatCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 18, color: AppColors.primaryStart),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'Admission Requirements':
        currentIndex = 1;
        break;
      case 'Exam Schedule':
        currentIndex = 2;
        break;
      case 'My Result':
        currentIndex = 3;
        break;
      case 'Qualification':
        currentIndex = 4;
        break;
      default:
        currentIndex = 0;
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE8EAF0)),
        ),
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
          selectedFontSize: 9.5,
          unselectedFontSize: 9.5,
          onTap: (index) {
            final label = switch (index) {
              1 => 'Admission Requirements',
              2 => 'Exam Schedule',
              3 => 'My Result',
              4 => 'Qualification',
              _ => 'Dashboard',
            };

            setState(() {
              _selectedMenu = label;
            });

            if (label == 'Dashboard') {
              _loadMyResults();
              _loadMyBooking();
            }

            if (label == 'Admission Requirements') {
              _loadApplicantAdmissionIntakes();
            }

            if (label == 'Exam Schedule') {
              _loadAdmissionExams();
              _loadMyBooking();
            }

            if (label == 'My Result' || label == 'Qualification') {
              _loadMyResults();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.folder_open_outlined),
              activeIcon: Icon(Icons.folder_rounded),
              label: 'Requirements',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month_rounded),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment_rounded),
              label: 'Result',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_outlined),
              activeIcon: Icon(Icons.verified_rounded),
              label: 'Status',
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
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryStart, AppColors.primaryEnd],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.circle,
                  color: AppColors.amber,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'EvalSmart',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
          _sidebarItem(Icons.dashboard_outlined, 'Dashboard'),
          _sidebarItem(Icons.folder_open_outlined, 'Admission Requirements'),
          _sidebarItem(Icons.calendar_month_outlined, 'Exam Schedule'),
          _sidebarItem(Icons.assignment_outlined, 'My Result'),
          _sidebarItem(Icons.verified_outlined, 'Qualification'),
          const Spacer(),
          _logoutItem(),
        ],
      ),
    );
  }

  Widget _sidebarItem(IconData icon, String label) {
    final isSelected = _selectedMenu == label;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = label;
        });

        if (label == 'My Result' ||
            label == 'Qualification' ||
            label == 'Dashboard') {
          _loadMyResults();
        }

        if (label == 'Admission Requirements') {
          _loadApplicantAdmissionIntakes();
        }
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryStart.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: isSelected ? Colors.white : AppColors.sidebarText,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : AppColors.sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHome() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Applicant Portal',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Welcome, ${widget.username}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'View your admission exam result and qualification status.',
            style: TextStyle(fontSize: 14, color: AppColors.textGray),
          ),
          const SizedBox(height: 32),
          _buildMyScheduleCard(),
          const SizedBox(height: 24),
          Builder(
            builder: (context) {
              final latestResult = _myResults.isNotEmpty
                  ? _myResults.first
                  : null;
              final hasResult = latestResult != null;
              final status =
                  latestResult?['qualification_status']?.toString() ??
                  'PENDING';
              final isQualified = status == 'QUALIFIED';

              return Row(
                children: [
                  _statBox(
                    'Exam Status',
                    hasResult ? 'Processed' : 'Not Available',
                    Icons.assignment_outlined,
                  ),
                  const SizedBox(width: 16),
                  _statBox(
                    'Score',
                    hasResult
                        ? '${latestResult['score'] ?? 0} / '
                              '${latestResult['total_items'] ?? 0}'
                        : '--',
                    Icons.grade_outlined,
                  ),
                  const SizedBox(width: 16),
                  _statBox(
                    'Qualification',
                    hasResult
                        ? isQualified
                              ? 'Qualified'
                              : 'Not Qualified'
                        : 'Pending',
                    Icons.verified_outlined,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'Quick Access',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _functionCard(
            Icons.assignment_outlined,
            'View Exam Result',
            'Check your admission examination score.',
            'My Result',
          ),
          _functionCard(
            Icons.verified_outlined,
            'Qualification Status',
            'Check whether you qualified for admission.',
            'Qualification',
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primaryStart),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logoutItem() {
    return InkWell(
      onTap: _confirmLogout,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Icon(Icons.logout, size: 19, color: AppColors.sidebarText),
            SizedBox(width: 12),
            Text(
              'Logout',
              style: TextStyle(fontSize: 13, color: AppColors.sidebarText),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}
