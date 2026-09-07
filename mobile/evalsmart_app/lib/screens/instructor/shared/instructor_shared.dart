part of '../instructor_dashboard.dart';

extension _InstructorSharedActions on _InstructorDashboardState {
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
