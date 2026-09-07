part of '../instructor_dashboard.dart';

extension _InstructorSharedActions on _InstructorDashboardState {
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

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool isError = false}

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

}
