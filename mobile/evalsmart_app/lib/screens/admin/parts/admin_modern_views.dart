part of '../admin_dashboard.dart';

extension _AdminModernViews on _AdminDashboardState {
  Widget _modernPage({required String title, required String subtitle,
    required List<Widget> children, List<Widget> actions = const [], Key? key}) {
    return LayoutBuilder(key: key, builder: (context, box) => RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(box.maxWidth < 600 ? 18 : 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AdminPageHeading(title: title, subtitle: subtitle, actions: actions),
          const SizedBox(height: 26),
          if (_isLoadingDashboard) ...[const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 20)],
          if (_dashboardError != null) ...[
            AdminPanel(child: Row(children: [
              const Icon(Icons.error_outline, color: AdminColors.adminDanger),
              const SizedBox(width: 12), Expanded(child: Text(_dashboardError!)),
              TextButton(onPressed: _loadDashboardData, child: const Text('Retry'))])),
            const SizedBox(height: 18)], ...children]))));
  }

  Widget _modernRefresh() => OutlinedButton.icon(
    onPressed: _isLoadingDashboard ? null : _loadDashboardData,
    icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Refresh'));

  String _metricValue(int value) => (_isLoadingDashboard && !_hasDashboardData) || _dashboardError != null ? '—' : '$value';

  String _qualifiedMetricDetail() => 'Applicants awaiting conversion';

  String _resultMetricValue(int value) => _resultsLoadError != null ? '—' : _metricValue(value);

  Widget _resultsNotice() => AdminPanel(child: Row(children: [
    const Icon(Icons.info_outline, color: AdminColors.adminWarning),
    const SizedBox(width: 12), Expanded(child: Text(_resultsLoadError!)),
  ]));

  Widget _buildModernDashboard({Key? key}) => SizedBox.expand(key: key,
    child: _modernPage(
    title: 'Dashboard', subtitle: 'Welcome, ${widget.username}. Here is your system overview.',
    actions: [_modernRefresh(), FilledButton.icon(
      onPressed: () => _openUserManagement(addUser: true),
      icon: const Icon(Icons.person_add_alt_1_outlined, size: 18), label: const Text('Add user'))],
    children: [
      if (_resultsLoadError != null) ...[_resultsNotice(), const SizedBox(height: 18)],
      _conversionDashboardMetrics([
        DashboardPreviewCard(label: 'Total users', onTap: _isLoadingDashboard || _dashboardError != null ? null : () => _previewAdmin('Total users'), child: AdminMetricCard(title: 'Total users', value: _metricValue(_totalUsers),
          icon: Icons.people_outline, detail: 'Registered accounts')),
        DashboardPreviewCard(label: 'Applicants', onTap: _isLoadingDashboard || _dashboardError != null ? null : () => _previewAdmin('Applicants'), child: AdminMetricCard(title: 'Applicants', value: _metricValue(_totalApplicants),
          icon: Icons.person_search_outlined, detail: 'Admission applicants')),
        Tooltip(
          message: _qualifiedAssessments == 0
              ? 'Applicants with a passed result whose accounts are still Applicants.'
              : 'Includes $_qualifiedAssessments result${_qualifiedAssessments == 1 ? '' : 's'} calculated using sample scoring data.',
          child: DashboardPreviewCard(label: 'Qualified', onTap: _isLoadingDashboard || _dashboardError != null || _resultsLoadError != null ? null : () => _previewAdmin('Qualified'), child: AdminMetricCard(title: 'Qualified', value: _resultMetricValue(_qualified),
            icon: Icons.check_circle_outline, detail: _qualifiedMetricDetail(), accent: AdminColors.adminSuccess))),
      ]),
      const SizedBox(height: 22),
      LayoutBuilder(builder: (context, box) {
        final conversion = _modernConversionQueue();
        final side = Column(children: [_modernQuickActions(),
          const SizedBox(height: 18), _modernActivityPanel()]);
        if (box.maxWidth < 950) return Column(children: [conversion,
          const SizedBox(height: 18), side]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 6, child: conversion), const SizedBox(width: 20),
          Expanded(flex: 4, child: side)]);
      }),
    ]));

  Widget _modernActivityPanel() {
    final activities = _activityLogs.take(6).toList();
    return _AdminRecentActivityTimeline(
      loading: _isLoadingActivity && _activityLogs.isEmpty,
      error: _activityLoadError != null || _dashboardError != null
          ? _activityLoadError ?? 'Refresh to load recent activity.' : null,
      entries: [for (var i = 0; i < activities.length; i++)
        _timelineActivityEntry(activities[i], i)],
    );
  }

  _AdminTimelineEntry _timelineActivityEntry(Map<String, dynamic> activity, int index) {
    final name = (activity['target_name'] ?? '').toString().trim();
    final title = _activityTitle(activity);
    final description = (activity['description'] ?? '').toString().trim();
    final type = (activity['action_type'] ?? '').toString().trim().toUpperCase();
    final action = switch (type) {
      'CREATED_ACCOUNT' => 'Created',
      'EDITED_ACCOUNT' => 'Edited',
      'DELETED_ACCOUNT' => 'Deleted',
      'CHANGED_ACCOUNT_STATUS' => 'Status changed',
      'UPDATED_SYSTEM_SETTINGS' => 'Settings updated',
      'CREATED_RECORD' => 'Created',
      'UPDATED_RECORD' => 'Updated',
      'DELETED_RECORD' => 'Deleted',
      _ => title,
    };
    return _AdminTimelineEntry(
      id: activity['id']?.toString() ?? '$index:$type:$name:${activity['created_at']}:$description',
      name: name.isEmpty ? title : name,
      action: action,
      time: _relativeActivityTime(activity['created_at']),
      description: description.isEmpty ? title : description,
      accent: _activityAccent(activity),
      softColor: _activitySoftColor(activity),
    );
  }

  Widget _modernQuickActions() => AdminPanel(title: 'Quick actions', child: Column(children: [
    _modernAction(Icons.manage_accounts_outlined, 'Manage users',
      'Roles, departments and account access', () => _openUserManagement()),
    const Divider(height: 18),
    _modernAction(Icons.person_outline, 'My profile',
      'Administrator account', () => setState(() => selectedIndex = 2)),
  ]));

  Widget _modernAction(IconData icon, String title, String subtitle, VoidCallback onTap) =>
    Material(color: Colors.transparent, child: InkWell(onTap: onTap,
      borderRadius: BorderRadius.circular(10), child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
          Icon(icon, size: 20, color: AdminColors.adminPrimary), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3), Text(subtitle, style: const TextStyle(
              fontSize: 12, color: AdminColors.adminTextMuted))])),
          const SizedBox(width: 6), const Icon(Icons.chevron_right, size: 18,
            color: AdminColors.adminTextMuted)]))));

  Widget _conversionDashboardMetrics(List<Widget> cards) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = box.maxWidth >= 950 && scale <= 1.3 ? 3
          : box.maxWidth >= 500 ? 2 : 1;
      final width = (box.maxWidth - (columns - 1) * 14) / columns;
      return Wrap(spacing: 14, runSpacing: 14, children: [
        for (final card in cards) SizedBox(width: width, child: card),
      ]);
    });

  Widget _modernConversionQueue() {
    final unavailable = _dashboardError != null || _resultsLoadError != null;
    final total = _awaitingConversionApplicants.length;
    final pageCount = total == 0 ? 1
        : (total + _AdminDashboardState._conversionPageSize - 1)
            ~/ _AdminDashboardState._conversionPageSize;
    final start = _conversionPage * _AdminDashboardState._conversionPageSize;
    final rows = _awaitingConversionApplicants.skip(start)
        .take(_AdminDashboardState._conversionPageSize).toList();
    return AdminPanel(
      key: const ValueKey('applicants-awaiting-conversion'),
      title: 'Applicants Awaiting Conversion',
      subtitle: 'Passed applicants with Applicant accounts.',
      action: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: AdminColors.adminPrimarySoft,
          borderRadius: BorderRadius.circular(20)),
        child: Text(_resultMetricValue(total), style: const TextStyle(
          fontWeight: FontWeight.w600, color: AdminColors.adminPrimary))),
      child: _isLoadingDashboard
          ? const Padding(padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()))
          : unavailable
              ? const AdminEmptyState(icon: Icons.cloud_off_outlined,
                  title: 'Applicants unavailable',
                  message: 'Refresh the dashboard to load qualified applicants.')
              : total == 0
                  ? const AdminEmptyState(icon: Icons.check_circle_outline,
                      title: 'No applicants awaiting conversion',
                      message: 'Passed applicants will appear here until their accounts are converted to Student.')
                  : Column(children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _conversionApplicantRow(rows[i]),
                      ],
                      const Divider(height: 24),
                      Text('${start + 1}–${start + rows.length} of $total applicants',
                        style: const TextStyle(fontSize: 12,
                          color: AdminColors.adminTextMuted)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            key: const ValueKey('conversion-previous'),
                            onPressed: _conversionPage == 0 ? null
                                : () => setState(() => _conversionPage--),
                            icon: const Icon(Icons.chevron_left, size: 18),
                            label: const Text('Previous')),
                          Text('Page ${_conversionPage + 1} of $pageCount',
                            style: const TextStyle(fontSize: 12,
                              color: AdminColors.adminTextMuted)),
                          TextButton.icon(
                            key: const ValueKey('conversion-next'),
                            onPressed: _conversionPage + 1 >= pageCount ? null
                                : () => setState(() => _conversionPage++),
                            label: const Text('Next'),
                            icon: const Icon(Icons.chevron_right, size: 18)),
                        ]),
                    ]));
  }

  Widget _conversionApplicantRow(Map<String, dynamic> entry) {
    final user = entry['user'] as Map<String, dynamic>;
    final result = entry['result'] as Map<String, dynamic>;
    final details = result['qualification_details'];
    final fullName = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
    final name = fullName.isEmpty ? (user['username'] ?? 'Applicant').toString() : fullName;
    final code = (details is Map ? details['program_code'] ?? '' : '').toString();
    final program = (details is Map ? details['program_name'] ?? '' : '').toString();
    final programLabel = [code, program].where((value) => value.isNotEmpty).join(' · ');
    final initials = name.split(RegExp(r'\s+')).where((word) => word.isNotEmpty)
        .take(2).map((word) => word[0].toUpperCase()).join();
    return Padding(
      key: ValueKey('conversion-applicant-${user['id']}'),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 19, backgroundColor: AdminColors.adminPrimarySoft,
            foregroundColor: AdminColors.adminPrimary,
            child: Text(initials, style: const TextStyle(fontSize: 12,
              fontWeight: FontWeight.w600))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(name, style: const TextStyle(fontSize: 14,
              fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              const Text('Applicant account', style: TextStyle(fontSize: 11,
                color: AdminColors.adminTextMuted))])),
          const SizedBox(width: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AdminColors.adminSuccess.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(20)),
            child: const Text('Passed', style: TextStyle(fontSize: 11,
              fontWeight: FontWeight.w600, color: AdminColors.adminSuccess))),
        ]),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, box) {
          final programText = Text(programLabel.isEmpty ? 'Program not specified' : programLabel,
            style: const TextStyle(fontSize: 12, height: 1.5,
              color: AdminColors.adminTextMuted));
          final button = FilledButton(
            key: ValueKey('view-conversion-account-${user['id']}'),
            onPressed: () => _openUserManagement(
              initialSearch: (user['email'] ?? '').toString(),
              initialUserId: user['id'].toString()),
            child: const Text('View Account'));
          if (box.maxWidth < 330) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [programText, const SizedBox(height: 8), button]);
          }
          return Row(children: [Expanded(child: programText),
            const SizedBox(width: 12), button]);
        }),
      ]));
  }

  Widget _buildModernReports({Key? key}) => _modernPage(key: key,
    title: 'Reports', subtitle: 'A clear summary of recorded admission results.',
    actions: [_modernRefresh()], children: [
      if (_resultsLoadError != null) ...[_resultsNotice(), const SizedBox(height: 18)],
      AdminMetricGrid(children: [
        AdminMetricCard(title: 'Results recorded', value: _resultMetricValue(_reportsGenerated), icon: Icons.assessment_outlined),
        DashboardPreviewCard(label: 'Qualified', onTap: _isLoadingDashboard || _dashboardError != null || _resultsLoadError != null ? null : () => _previewAdmin('Qualified'), child: AdminMetricCard(title: 'Qualified', value: _resultMetricValue(_qualified), icon: Icons.check_circle_outline,
          accent: AdminColors.adminSuccess)),
        AdminMetricCard(title: 'Not qualified', value: _resultMetricValue(_notQualified), icon: Icons.cancel_outlined,
          accent: AdminColors.adminDanger),
        AdminMetricCard(title: 'Pending results', value: _resultMetricValue(_pendingResults), icon: Icons.schedule,
          accent: AdminColors.adminWarning)]),
      const SizedBox(height: 22),
      AdminPanel(title: 'Result status', subtitle: 'Counts from the current system overview', child: Column(children: [
        _modernStatusRow('Qualified', _qualified, AdminColors.adminSuccess),
        const Divider(height: 28), _modernStatusRow('Not qualified', _notQualified, AdminColors.adminDanger),
        const Divider(height: 28), _modernStatusRow('Pending results', _pendingResults, AdminColors.adminWarning)])),
      const SizedBox(height: 20),
      const AdminPanel(child: AdminEmptyState(icon: Icons.description_outlined,
        title: 'Report downloads are coming soon',
        message: 'The summary above is available now. Detailed report generation and downloads are not available yet.')),
    ]);

  Widget _modernStatusRow(String title, int count, Color color) {
    final total = _qualified + _notQualified + _pendingResults;
    final available = !_isLoadingDashboard && _dashboardError == null && _resultsLoadError == null;
    return Column(children: [Row(children: [Container(width: 8, height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 9),
      Expanded(child: Text(title)), Text(_resultMetricValue(count),
        style: const TextStyle(fontWeight: FontWeight.w600))]), const SizedBox(height: 10),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: available && total > 0 ? count / total : 0,
        minHeight: 6, color: color, backgroundColor: AdminColors.adminSurfaceMuted))]);
  }

  Widget _buildModernProfile() => _modernPage(
    key: const ValueKey('admin-profile'),
    title: 'My profile',
    subtitle: 'Manage your personal email and account security.',
    children: [
      AccountProfileSection(
        token: widget.token,
        fallbackUsername: widget.username,
        roleLabel: 'Administrator',
      ),
      const SizedBox(height: 20),
      AdminPanel(
        title: 'Session',
        subtitle: 'Sign out when you finish using this device.',
        child: OutlinedButton.icon(
          onPressed: _showLogoutDialog,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Log out'),
        ),
      ),
    ],
  );
}

class _AdminTimelineEntry {
  const _AdminTimelineEntry({required this.id, required this.name,
    required this.action, required this.time, required this.description,
    required this.accent, required this.softColor});
  final String id, name, action, time, description;
  final Color accent, softColor;
}

class _AdminRecentActivityTimeline extends StatefulWidget {
  const _AdminRecentActivityTimeline({required this.entries,
    required this.loading, required this.error});
  final List<_AdminTimelineEntry> entries;
  final bool loading;
  final String? error;

  @override
  State<_AdminRecentActivityTimeline> createState() => _AdminRecentActivityTimelineState();
}

class _AdminRecentActivityTimelineState extends State<_AdminRecentActivityTimeline> {
  String? _expandedEntry;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('admin-recent-activity-timeline'),
    width: double.infinity,
    decoration: AdminDesign.panel.copyWith(
      border: Border.all(color: AdminColors.adminBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 34, height: 34,
            decoration: BoxDecoration(color: AdminColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.history_rounded, size: 18,
              color: AdminColors.adminPrimary)),
          const SizedBox(width: 11),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text('Recent activity', style: TextStyle(fontSize: 16,
              fontWeight: FontWeight.w600, color: AdminColors.adminText)),
              SizedBox(height: 4),
              Text('Account changes recorded by OptiQ',
                style: TextStyle(fontSize: 12, height: 1.5,
                  color: AdminColors.adminTextMuted))])),
          if (!widget.loading && widget.error == null) ...[
            const SizedBox(width: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: AdminColors.adminSurfaceMuted,
                borderRadius: BorderRadius.circular(7)),
              child: Text('${widget.entries.length} ${widget.entries.length == 1 ? 'update' : 'updates'}',
                style: const TextStyle(fontSize: 11,
                  color: AdminColors.adminTextMuted))),
          ],
        ])),
      if (widget.loading)
        const Padding(padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()))
      else if (widget.error != null)
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AdminEmptyState(icon: Icons.cloud_off_outlined,
            title: 'Activity unavailable', message: widget.error!))
      else if (widget.entries.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: AdminEmptyState(icon: Icons.history_outlined,
            title: 'No recent activity',
            message: 'Account updates will appear here as your team works.'))
      else ...[
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: LayoutBuilder(builder: (context, box) {
            final narrow = box.maxWidth < 430 || MediaQuery.textScalerOf(context).scale(14) > 19;
            return Column(children: [
              for (var i = 0; i < widget.entries.length; i++)
                _timelineRow(widget.entries[i],
                  showTime: i == 0 || widget.entries[i - 1].time != widget.entries[i].time,
                  narrow: narrow),
            ]);
          })),
        Container(width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: AdminColors.adminSurfaceMuted,
            border: Border(top: BorderSide(color: AdminColors.adminBorder)),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(17))),
          child: const Row(children: [
            Icon(Icons.schedule_outlined, size: 14, color: AdminColors.adminTextMuted),
            SizedBox(width: 6),
            Text('Most recent first', style: TextStyle(fontSize: 11,
              color: AdminColors.adminTextMuted)),
          ])),
      ],
    ]));

  Widget _timelineRow(_AdminTimelineEntry entry, {required bool showTime, required bool narrow}) {
    final expanded = _expandedEntry == entry.id;
    final time = entry.time.isEmpty ? '—' : entry.time;
    final timeLabel = Text(time, key: ValueKey('activity-time-${entry.id}'),
      style: const TextStyle(fontSize: 11, height: 1.5,
        color: AdminColors.adminTextMuted));
    final badge = Container(
      key: ValueKey('activity-badge-${entry.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: entry.softColor,
        borderRadius: BorderRadius.circular(5)),
      child: Text(entry.action, style: TextStyle(fontSize: 11,
        height: 1.3, color: entry.accent)));
    final name = Text(entry.name, style: const TextStyle(fontSize: 13,
      height: 1.45, fontWeight: FontWeight.w600, color: AdminColors.adminText));
    final line = IntrinsicHeight(child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!narrow) SizedBox(width: 84,
          child: Padding(padding: const EdgeInsets.only(top: 20),
            child: showTime ? timeLabel : const SizedBox.shrink())),
        SizedBox(width: 24, child: Stack(children: [
          const Positioned(left: 7, top: 0, bottom: 0,
            child: SizedBox(width: 1,
              child: ColoredBox(color: AdminColors.adminBorder))),
          Positioned(left: 4, top: 25,
            child: Container(width: 7, height: 7,
              decoration: BoxDecoration(color: entry.accent,
                shape: BoxShape.circle))),
        ])),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(color: Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: Semantics(button: true, expanded: expanded,
                label: '${entry.action}: ${entry.name}. $time',
                child: InkWell(
                  key: ValueKey('activity-toggle-${entry.id}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() {
                    _expandedEntry = expanded ? null : entry.id;
                  }),
                  child: Container(constraints: const BoxConstraints(minHeight: 58),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
                    child: Row(children: [
                      if (narrow) Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [name, const SizedBox(height: 6), badge]))
                      else ...[Expanded(child: name), const SizedBox(width: 12),
                        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 180), child: badge)],
                      const SizedBox(width: 8),
                      Icon(expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        size: 16, color: AdminColors.adminTextMuted),
                    ]))))),
            if (expanded) Padding(padding: const EdgeInsets.fromLTRB(7, 0, 7, 12),
              child: Container(width: double.infinity,
                key: ValueKey('activity-details-${entry.id}'),
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AdminColors.adminSurfaceMuted,
                  border: Border(left: BorderSide(color: AdminColors.adminBorder, width: 2)),
                  borderRadius: BorderRadius.horizontal(right: Radius.circular(8))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Activity details', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w500, color: AdminColors.adminText)),
                  const SizedBox(height: 4),
                  Text(entry.description, style: const TextStyle(fontSize: 12,
                    height: 1.5, color: AdminColors.adminTextMuted)),
                ]))),
          ])),
      ]));
    return Column(key: ValueKey('activity-entry-${entry.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (narrow && showTime) Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 2), child: timeLabel),
        line,
      ]);
  }
}
