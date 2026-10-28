import 'package:flutter/material.dart';

class DashboardPreviewItem {
  const DashboardPreviewItem(
    this.title, {
    this.subtitle = '',
    this.status = '',
  });
  final String title, subtitle, status;
}

String dashboardName(Map item) {
  final name =
      '${item['first_name'] ?? item['student_first_name'] ?? ''} ${item['last_name'] ?? item['student_last_name'] ?? ''}'
          .trim();
  for (final value in [
    item['full_name'],
    name,
    item['name'],
    item['student_username'],
    item['username'],
    item['applicant_username'],
    item['title'],
    item['program_name'],
    item['code'],
  ]) {
    if (value != null && value.toString().trim().isNotEmpty)
      return value.toString().trim();
  }
  return 'Record ${item['id'] ?? ''}'.trim();
}

List<DashboardPreviewItem> dashboardRecords(Iterable records) => records
    .whereType<Map>()
    .map(
      (item) => DashboardPreviewItem(
        dashboardName(item),
        subtitle: [
          item['code'],
          item['student_number'],
          item['email'] ?? item['student_email'],
          item['department_name'],
        ].where((v) => v != null && v.toString().isNotEmpty).join(' · '),
        status: item['is_active'] == true
            ? 'Active'
            : item['is_active'] == false
            ? 'Inactive'
            : '',
      ),
    )
    .toList();

List<dynamic> dashboardActive(Iterable records) =>
    records.whereType<Map>().where((r) => r['is_active'] == true).toList();

/// Cards and previews use these same groups, including applicants with no result.
Map<String, List<DashboardPreviewItem>> admissionDashboardGroups(
  List exams,
  List applicants,
  List results,
) {
  final groups = <String, List<DashboardPreviewItem>>{
    'Active exams': dashboardRecords(dashboardActive(exams)),
    'Applicants': dashboardRecords(applicants),
    'Qualified': [],
    'Not qualified': [],
    'Recorded results': [],
    'Pending results': [],
  };
  final seen = <String>{};
  for (final result in results.whereType<Map>()) {
    final applicant = result['applicant'] ?? result['applicant_id'];
    final id = applicant is Map ? applicant['id'] : applicant;
    if (id != null) seen.add(id.toString());
    final details = result['qualification_details'];
    final sections = result['section_scores'];
    final demo = result['qualification_status'] == 'DEMO' ||
        (details is Map && details['is_simulated'] == true) ||
        (sections is List &&
            sections.whereType<Map>().any((s) => s['is_simulated'] == true));
    // Match the Applicant Results page: demo is provenance, not a pending result.
    final rawStatus = demo
        ? (details is Map ? details['assessment_status'] : null) ?? 'DEMO'
        : result['qualification_status'] ??
            (details is Map ? details['status'] : null) ??
            result['status'] ?? result['result_status'] ?? '';
    final status = rawStatus.toString().trim().toUpperCase().replaceAll('_', ' ');
    final group = const ['QUALIFIED', 'PASSED', 'PASS'].contains(status)
        ? 'Qualified'
        : const ['NOT QUALIFIED', 'FAILED', 'FAIL'].contains(status)
        ? 'Not qualified'
        : 'Recorded results';
    groups[group]!.add(
      DashboardPreviewItem(
        dashboardName(result),
        subtitle: [
          result['exam_title'],
          if (result['score'] != null)
            'Score: ${result['score']}/${result['total_items'] ?? '—'}',
          if (demo) 'Demonstration assessment',
        ].where((v) => v != null).join(' · '),
        status: status.isEmpty ? 'Pending' : status,
      ),
    );
  }
  for (final applicant in applicants.whereType<Map>()) {
    if (!seen.contains(applicant['id']?.toString())) {
      groups['Pending results']!.add(
        DashboardPreviewItem(
          dashboardName(applicant),
          subtitle: 'No recorded result',
          status: 'Pending',
        ),
      );
    }
  }
  return groups;
}

/// Adds mouse, touch and keyboard activation without changing the card layout.
class DashboardPreviewCard extends StatelessWidget {
  const DashboardPreviewCard({
    super.key,
    required this.child,
    required this.label,
    this.onTap,
    this.fillHeight = false,
  });
  final bool fillHeight;
  final Widget child;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      SizedBox(width: double.infinity, child: child),
      if (onTap != null)
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: Tooltip(
              message: 'Preview $label',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onTap,
                child: Semantics(
                  button: true,
                  label: 'Preview $label',
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

Future<void> showDashboardPreview(
  BuildContext context, {
  required String title,
  required Future<List<DashboardPreviewItem>> Function() load,
  String description = '',
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _PreviewDialog(title: title, load: load, description: description),
);

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({
    required this.title,
    required this.load,
    required this.description,
  });
  final String title, description;
  final Future<List<DashboardPreviewItem>> Function() load;
  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  late Future<List<DashboardPreviewItem>> _items;
  String _search = '';
  @override
  void initState() {
    super.initState();
    _items = Future.sync(widget.load);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(18),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700, maxHeight: 620),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close preview',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (widget.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(widget.description),
              ),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search this list',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _search = value.toLowerCase().trim()),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<List<DashboardPreviewItem>>(
                future: _items,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done)
                    return const SizedBox(
                      height: 150,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  if (snapshot.hasError)
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not load this preview. Please try again.',
                        ),
                        TextButton(
                          onPressed: () {
                            final next = Future.sync(widget.load);
                            setState(() {
                              _items = next;
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    );
                  final all = snapshot.data ?? [];
                  final items = all
                      .where(
                        (r) => '${r.title} ${r.subtitle} ${r.status}'
                            .toLowerCase()
                            .contains(_search),
                      )
                      .toList();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${items.length} of ${all.length} records',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            all.isEmpty
                                ? 'No records in this category yet.'
                                : 'No matching records.',
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (item.subtitle.isNotEmpty)
                                      Text(item.subtitle),
                                    if (item.status.isNotEmpty)
                                      Text(
                                        item.status,
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class DashboardBar {
  const DashboardBar(this.label, this.value, {this.onTap});
  final String label;
  final int value;
  final VoidCallback? onTap;
}

class DashboardBarChart extends StatelessWidget {
  const DashboardBarChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.bars,
    this.loading = false,
    this.error,
  });
  final String title, subtitle;
  final List<DashboardBar> bars;
  final bool loading;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final maximum = bars.fold<int>(
      0,
      (value, bar) => bar.value > value ? bar.value : value,
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: .2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle),
          const SizedBox(height: 16),
          if (loading)
            const LinearProgressIndicator()
          else if (error != null)
            Text(error!)
          else if (bars.isEmpty)
            const Text('No data available yet.')
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final bar in bars)
                    Semantics(
                      label: '${bar.label}: ${bar.value}',
                      child: InkWell(
                        onTap: bar.onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(bar.label)),
                                  const SizedBox(width: 12),
                                  Text(
                                    '${bar.value}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: maximum == 0 ? 0 : bar.value / maximum,
                                  minHeight: 8,
                                ),
                              ),
                            ],
                          ),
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
}
