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
