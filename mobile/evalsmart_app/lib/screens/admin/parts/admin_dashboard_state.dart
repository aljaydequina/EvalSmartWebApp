part of '../admin_dashboard.dart';

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  bool _isLoadingDashboard = true;
  String? _dashboardError;

  int _totalUsers = 0;
  int _totalApplicants = 0;

  int _reportsGenerated = 0;
  int _qualified = 0;
  int _notQualified = 0;
  int _pendingResults = 0;

  List<Map<String, dynamic>> _activityLogs = [];
  bool _isLoadingActivity = true;
  bool _openAddUserOnLoad = false;

  final List<_MenuItem> menuItems = const [
    _MenuItem(
      icon: Icons.dashboard_outlined,
      title: 'Dashboard',
    ),
    _MenuItem(
      icon: Icons.people_outline_rounded,
      title: 'User Management',
    ),
    _MenuItem(
      icon: Icons.bar_chart_outlined,
      title: 'Reports',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 700;

    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) {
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
            color: AppColors.adminPrimarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppColors.adminPrimary,
            size: 22,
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
                  color: AppColors.adminText,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.adminTextMuted,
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.adminBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: AppColors.adminPrimary,
              size: 19,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.adminText,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 10.5,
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
      color: AppColors.adminSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.adminBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: AppColors.adminPrimary,
                  size: 20,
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
                        color: AppColors.adminText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.adminTextMuted,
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
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.adminPrimary,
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
                    color: AppColors.adminText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.adminTextMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required String title,
  }) {
    final isActive = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              selectedIndex = index;
            });

            if (index == 0) {
              _loadDashboardData();
            }
          },
          borderRadius: BorderRadius.circular(30),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 230),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(30),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isActive
                      ? AppColors.adminPrimary
                      : Colors.white.withValues(alpha: 0.88),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isActive ? FontWeight.w800 : FontWeight.w600,
                      color: isActive
                          ? AppColors.adminPrimary
                          : Colors.white.withValues(alpha: 0.88),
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

  Widget _desktopProfileCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.adminPrimarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              size: 18,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.username,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.adminText,
                ),
              ),
              const Text(
                'Administrator',
                style: TextStyle(
                  fontSize: 9.5,
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardPage({
    required Key key,
  }) {
    return Container(
      key: key,
      color: AppColors.adminBackground,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            30,
            20,
            30,
            34,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Home',
                    style: TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      color: AppColors.adminPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _todayLabel(),
                    style: const TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.adminSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.adminBorder,
                      ),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 18,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _desktopProfileCard(),
                ],
              ),
              const SizedBox(height: 28),
              const Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Monitor system accounts, admission results, and recent administrator activity.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'System Overview',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _isLoadingDashboard
                            ? null
                            : _loadDashboardData,
                    icon: _isLoadingDashboard
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.adminPrimary,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            size: 17,
                          ),
                    label: const Text(
                      'Refresh',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          AppColors.adminPrimary,
                      side: const BorderSide(
                        color: AppColors.adminBorder,
                      ),
                      backgroundColor:
                          AppColors.adminSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_isLoadingDashboard)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 56,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  ),
                )
              else ...[
                if (_dashboardError != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(
                      bottom: 16,
                    ),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.adminDangerSoft,
                      borderRadius:
                          BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.adminDanger
                            .withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.adminDanger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _dashboardError!,
                            style: const TextStyle(
                              color: AppColors.adminText,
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
                              color:
                                  AppColors.adminPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                _buildStatisticsGrid(),
                const SizedBox(height: 22),
                _buildDesktopActivityAndActions(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticCard(
    _StatisticData data,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.022),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              data.icon,
              size: 20,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _activityTitle(
    Map<String, dynamic> activity,
  ) {
    final label = (activity['action_label'] ?? '')
        .toString()
        .trim();

    if (label.isNotEmpty) {
      return label;
    }

    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
        return 'Created account';
      case 'EDITED_ACCOUNT':
        return 'Edited account';
      case 'DELETED_ACCOUNT':
        return 'Deleted account';
      case 'CHANGED_ACCOUNT_STATUS':
        return 'Changed account status';
      case 'UPDATED_SYSTEM_SETTINGS':
        return 'Updated system settings';
      case 'CREATED_RECORD':
        return 'Created record';
      case 'UPDATED_RECORD':
        return 'Updated record';
      case 'DELETED_RECORD':
        return 'Deleted record';
      default:
        return 'Admin activity';
    }
  }

  IconData _activityIcon(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
        return Icons.person_add_alt_1_rounded;
      case 'EDITED_ACCOUNT':
        return Icons.manage_accounts_outlined;
      case 'DELETED_ACCOUNT':
        return Icons.person_remove_alt_1_outlined;
      case 'CHANGED_ACCOUNT_STATUS':
        return Icons.toggle_on_outlined;
      case 'UPDATED_SYSTEM_SETTINGS':
        return Icons.settings_outlined;
      case 'CREATED_RECORD':
        return Icons.add_circle_outline_rounded;
      case 'UPDATED_RECORD':
        return Icons.edit_note_rounded;
      case 'DELETED_RECORD':
        return Icons.delete_outline_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color _activityAccent(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
      case 'CREATED_RECORD':
        return AppColors.adminSuccess;

      case 'DELETED_ACCOUNT':
      case 'DELETED_RECORD':
        return AppColors.adminDanger;

      case 'CHANGED_ACCOUNT_STATUS':
        return AppColors.adminWarning;

      default:
        return AppColors.adminPrimary;
    }
  }

  Color _activitySoftColor(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
      case 'CREATED_RECORD':
        return AppColors.adminSuccessSoft;

      case 'DELETED_ACCOUNT':
      case 'DELETED_RECORD':
        return AppColors.adminDangerSoft;

      case 'CHANGED_ACCOUNT_STATUS':
        return AppColors.adminWarningSoft;

      default:
        return AppColors.adminPrimarySoft;
    }
  }

  String _relativeActivityTime(
    dynamic rawValue,
  ) {
    if (rawValue == null) {
      return '';
    }

    try {
      final createdAt = DateTime.parse(
        rawValue.toString(),
      ).toLocal();

      final difference = DateTime.now().difference(
        createdAt,
      );

      if (difference.isNegative) {
        return 'Just now';
      }

      if (difference.inSeconds < 45) {
        return 'Just now';
      }

      if (difference.inMinutes < 60) {
        final minutes = difference.inMinutes;
        return '$minutes minute${minutes == 1 ? '' : 's'} ago';
      }

      if (difference.inHours < 24) {
        final hours = difference.inHours;
        return '$hours hour${hours == 1 ? '' : 's'} ago';
      }

      if (difference.inDays < 7) {
        final days = difference.inDays;
        return '$days day${days == 1 ? '' : 's'} ago';
      }

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${months[createdAt.month - 1]} '
          '${createdAt.day}, ${createdAt.year}';
    } catch (_) {
      return rawValue.toString();
    }
  }

  String _todayLabel() {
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

    final now = DateTime.now();

    return '${months[now.month - 1]} '
        '${now.day}, ${now.year}';
  }

  void _openUserManagement({
    bool addUser = false,
  }) {
    setState(() {
      _openAddUserOnLoad = addUser;
      selectedIndex = 1;
    });
  }

  Widget _activityItem(
    Map<String, dynamic> activity, {
    bool compact = false,
  }) {
    final title = _activityTitle(activity);

    final description = (
      activity['description'] ??
      activity['target_name'] ??
      ''
    ).toString();

    final actor = (
      activity['actor_name'] ??
      activity['actor_username'] ??
      'System'
    ).toString();

    final time = _relativeActivityTime(
      activity['created_at'],
    );

    final accent = _activityAccent(activity);
    final softColor = _activitySoftColor(activity);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 11 : 13,
      ),
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: compact ? 34 : 38,
            height: compact ? 34 : 38,
            decoration: BoxDecoration(
              color: softColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _activityIcon(activity),
              size: compact ? 17 : 18,
              color: accent,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: compact ? 12 : 12.5,
                    color: AppColors.adminText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    description,
                    maxLines: compact ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 3,
                  children: [
                    Text(
                      actor,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.adminTextMuted,
                      ),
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

  Widget _dashboardQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? background,
    Color? foreground,
  }) {
    final cardBackground =
        background ?? AppColors.adminPrimarySoft;

    final cardForeground =
        foreground ?? AppColors.adminPrimary;

    return Material(
      color: cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.adminBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.adminSurface
                      .withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: cardForeground,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.adminText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 9.8,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: cardForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsPanel() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.018,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.bolt_rounded,
                size: 19,
                color: AppColors.adminPrimary,
              ),
              SizedBox(width: 8),
              Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Common administrator tasks',
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 14),
          _dashboardQuickAction(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Add New User',
            subtitle: 'Create a new system account',
            background: AppColors.adminPrimarySoft,
            foreground: AppColors.adminPrimary,
            onTap: () {
              _openUserManagement(
                addUser: true,
              );
            },
          ),
          const SizedBox(height: 10),
          _dashboardQuickAction(
            icon: Icons.people_outline_rounded,
            title: 'Manage Users',
            subtitle: 'View, edit, or delete accounts',
            background: AppColors.adminSuccessSoft,
            foreground: AppColors.adminSuccess,
            onTap: () {
              _openUserManagement();
            },
          ),
          const SizedBox(height: 10),
          _dashboardQuickAction(
            icon: Icons.bar_chart_outlined,
            title: 'View Reports',
            subtitle: 'Open the reports section',
            background: AppColors.adminWarningSoft,
            foreground: AppColors.adminWarning,
            onTap: () {
              setState(() {
                selectedIndex = 2;
              });
            },
          ),
          const SizedBox(height: 10),
          _dashboardQuickAction(
            icon: Icons.refresh_rounded,
            title: 'Refresh Dashboard',
            subtitle: 'Reload statistics and activity',
            background: AppColors.adminSurfaceMuted,
            foreground: AppColors.adminPrimary,
            onTap: _loadDashboardData,
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopActivityAndActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 960;

        final recent = _buildRecentActivities();

        final actions = _buildQuickActionsPanel();

        if (stacked) {
          return Column(
            children: [
              recent,
              const SizedBox(height: 18),
              actions,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: recent,
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 3,
              child: actions,
            ),
          ],
        );
      },
    );
  }

  Widget _buildComingSoonPage({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      key: key,
      color: AppColors.adminBackground,
      child: SafeArea(
        child: Center(
          child: Container(
            width: 520,
            padding: const EdgeInsets.all(38),
            margin: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              border: Border.all(color: AppColors.adminBorder),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 31,
                    color: AppColors.adminPrimary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Module coming soon',
                    style: TextStyle(
                      color: AppColors.adminPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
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
}

class _MenuItem {
  final IconData icon;
  final String title;

  const _MenuItem({
    required this.icon,
    required this.title,
  });
}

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
