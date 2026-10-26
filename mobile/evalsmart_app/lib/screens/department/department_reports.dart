import 'package:evalsmart_app/widgets/optiq_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;
import 'package:evalsmart_app/screens/admin/admin_design.dart';

class DepartmentReportsPage extends StatefulWidget {
  final String token;
  final Future<Map<String, dynamic>> Function(String) loadReport;

  const DepartmentReportsPage({
    super.key,
    required this.token,
    this.loadReport = AuthService.getDepartmentAdmissionReport,
  });

  @override
  State<DepartmentReportsPage> createState() => _DepartmentReportsPageState();
}

class _DepartmentReportsPageState extends State<DepartmentReportsPage> {
  final _search = TextEditingController();
  final _tableScroll = ScrollController();
  List<Map<String, dynamic>> _results = [];
  String _department = '';
  String? _error;
  bool _loading = true;
  String _status = 'ALL';
  int? _program;
  int? _exam;
  int _page = 0;
  static const _pageSize = 10;
  static const _statuses = {
    'ALL': 'All results',
    'PASSED': 'Passed',
    'FAILED': 'Failed',
    'PENDING': 'Pending',
    'ASSESSED': 'Assessments',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _tableScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
      _department = '';
    });
    try {
      final data = await widget.loadReport(widget.token);
      if (!mounted) return;
      setState(() {
        _results = (data['results'] as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        final department = Map<String, dynamic>.from(data['department'] as Map);
        _department = '${department['code']} · ${department['name']}';
        if (!_results.any((row) => row['program_id'] == _program)) {
          _program = null;
        }
        if (!_results.any((row) => row['exam_id'] == _exam)) _exam = null;
        _page = 0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _matchingResults {
    final query = _search.text.trim().toLowerCase();
    return _results.where((row) {
      return (_program == null || row['program_id'] == _program) &&
          (_exam == null || row['exam_id'] == _exam) &&
          (query.isEmpty ||
              [
                row['applicant_name'],
                row['applicant_username'],
                row['program_code'],
                row['program_name'],
                row['exam_title'],
                row['intake_title'],
              ].join(' ').toLowerCase().contains(query));
    }).toList();
  }

  void _changeFilter(VoidCallback change) => setState(() {
    change();
    _page = 0;
  });

  bool _matchesStatus(Map<String, dynamic> row, String status) {
    if (status == 'ALL') return true;
    if (status == 'ASSESSED') return row['status'] == 'ASSESSED';
    if (row['status'] == 'ASSESSED') {
      final outcome = switch (row['assessment_status']) {
        'QUALIFIED' => 'PASSED',
        'NOT_QUALIFIED' => 'FAILED',
        _ => 'PENDING',
      };
      return outcome == status;
    }
    return row['status'] == status;
  }

  @override
  Widget build(BuildContext context) {
    final matching = _matchingResults;
    final visible = matching
        .where((row) => _matchesStatus(row, _status))
        .toList();
    final pageCount = (visible.length / _pageSize).ceil();
    final pageRows = visible.skip(_page * _pageSize).take(_pageSize).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        return SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 18 : 30),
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
                          'Reports',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Admission results for your department’s programs.',
                          style: TextStyle(
                            color: AppColors.textGray,
                            fontSize: 13,
                          ),
                        ),
                        if (_department.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            _department,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh reports',
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                _panel(
                  Column(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent),
                      const SizedBox(height: 10),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else ...[
                LayoutBuilder(
                  builder: (context, bounds) {
                    final columns = bounds.maxWidth >= 950
                        ? 5
                        : bounds.maxWidth >= 600
                        ? 3
                        : 2;
                    final width =
                        (bounds.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final entry in _statuses.entries)
                          SizedBox(
                            width: width,
                            child: _summaryCard(
                              entry.key == 'ALL' ? 'Exam results' : entry.value,
                              entry.key == 'ALL'
                                  ? matching.length
                                  : matching
                                        .where(
                                          (row) => _matchesStatus(row, entry.key),
                                        )
                                        .length,
                              entry.key,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                _panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Applicant results',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'One record per applicant and exam. Counts follow search, program and exam filters.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _search,
                        onChanged: (_) => _changeFilter(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Search applicant, program or exam',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _selection(
                            compact ? double.infinity : 240,
                            'Program',
                            _program,
                            'All programs',
                            'program_id',
                            (row) =>
                                '${row['program_code']} · ${row['program_name']}',
                            (value) => _changeFilter(() => _program = value),
                          ),
                          _selection(
                            compact ? double.infinity : 240,
                            'Exam',
                            _exam,
                            'All exams',
                            'exam_id',
                            (row) =>
                                '${row['exam_title']} · ${row['intake_title']}',
                            (value) => _changeFilter(() => _exam = value),
                          ),
                          SizedBox(
                            width: compact ? double.infinity : 170,
                            child: OptiqDropdownFormField<String>(
                              key: ValueKey('status-$_status'),
                              initialValue: _status,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: _statuses.entries
                                  .map(
                                    (entry) => DropdownMenuItem(
                                      value: entry.key,
                                      child: Text(entry.value),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  _changeFilter(() => _status = value!),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _changeFilter(() {
                              _search.clear();
                              _program = null;
                              _exam = null;
                              _status = 'ALL';
                            }),
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (visible.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 35),
                          child: Center(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.assignment_outlined,
                                  size: 36,
                                  color: AppColors.textGray,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _results.isEmpty
                                      ? 'No admission results for your department yet.'
                                      : 'No results match the selected filters.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (compact)
                        ...pageRows.map(_resultCard)
                      else
                        LayoutBuilder(
                          builder: (context, tableBounds) => Scrollbar(
                            controller: _tableScroll,
                            thumbVisibility: true,
                            child: SingleChildScrollView(
                              controller: _tableScroll,
                              scrollDirection: Axis.horizontal,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: tableBounds.maxWidth,
                                ),
                                child: DataTable(
                                  headingRowColor: const WidgetStatePropertyAll(
                                    AdminColors.adminSurfaceMuted,
                                  ),
                                  columnSpacing: 24,
                                  horizontalMargin: 12,
                                  dataRowMinHeight: 70,
                                  dataRowMaxHeight: 85,
                                  columns: const [
                                    DataColumn(label: Text('Applicant')),
                                    DataColumn(label: Text('Program')),
                                    DataColumn(label: Text('Exam / Intake')),
                                    DataColumn(
                                      label: Text('Stanine / Required'),
                                    ),
                                    DataColumn(label: Text('Result')),
                                    DataColumn(label: Text('Processed')),
                                  ],
                                  rows: pageRows
                                      .map(
                                        (row) => DataRow(
                                          cells: [
                                            DataCell(
                                              _twoLines(
                                                row['applicant_name'],
                                                row['applicant_username'],
                                                170,
                                              ),
                                            ),
                                            DataCell(
                                              _twoLines(
                                                row['program_code'],
                                                row['program_name'],
                                                170,
                                              ),
                                            ),
                                            DataCell(
                                              _twoLines(
                                                row['exam_title'],
                                                row['intake_title'],
                                                200,
                                              ),
                                            ),
                                            DataCell(Text(_stanine(row))),
                                            DataCell(_statusBadge(row)),
                                            DataCell(
                                              Text(_date(row['processed_at'])),
                                            ),
                                          ],
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (visible.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_page * _pageSize + 1}–'
                                '${_page * _pageSize + pageRows.length} of ${visible.length} results',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Previous page',
                              onPressed: _page > 0
                                  ? () => setState(() => _page--)
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Text('${_page + 1} / $pageCount'),
                            IconButton(
                              tooltip: 'Next page',
                              onPressed: _page + 1 < pageCount
                                  ? () => setState(() => _page++)
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Passed, Failed and Pending include official results and simulated assessment outcomes. '
                  'Assessments is a subset of the total. Assessment badges identify simulated results, '
                  'which are not official admission decisions.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _selection(
    double width,
    String label,
    int? value,
    String allLabel,
    String field,
    String Function(Map<String, dynamic>) title,
    ValueChanged<int?> onChanged,
  ) {
    final options = <int, String>{};
    for (final row in _results) {
      options[row[field] as int] = title(row);
    }
    final entries = options.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return SizedBox(
      width: width,
      child: OptiqDropdownFormField<int>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        hint: Text(allLabel),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          DropdownMenuItem<int>(value: null, child: Text(allLabel)),
          ...entries.map(
            (entry) => DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _panel(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AdminColors.adminBorder),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );

  Color _color(String status) => switch (status) {
    'PASSED' => const Color(0xFF20764C),
    'FAILED' => const Color(0xFFB53838),
    'PENDING' => const Color(0xFF906311),
    'ASSESSED' => const Color(0xFF6E529B),
    _ => AppColors.textDark,
  };

  Widget _summaryCard(String title, int count, String status) => _panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
        const SizedBox(height: 8),
        Text(
          '$count',
          key: ValueKey('count-$status'),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: _color(status),
          ),
        ),
      ],
    ),
  );

  String _statusLabel(Map<String, dynamic> row) {
    if (row['status'] == 'ASSESSED') {
      return switch (row['assessment_status']) {
        'QUALIFIED' => 'Assessment: Passed',
        'NOT_QUALIFIED' => 'Assessment: Failed',
        _ => 'Assessment: Pending',
      };
    }
    return _statuses[row['status']] ?? 'Pending';
  }

  Color _statusBadgeColor(Map<String, dynamic> row) {
    if (_matchesStatus(row, 'PASSED')) return _color('PASSED');
    if (_matchesStatus(row, 'FAILED')) return _color('FAILED');
    return _color(row['status']);
  }

  Widget _statusBadge(Map<String, dynamic> row) => Tooltip(
    message: row['reason']?.toString() ?? '',
    triggerMode: TooltipTriggerMode.tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _statusBadgeColor(row).withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(row),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _statusBadgeColor(row),
        ),
      ),
    ),
  );

  Widget _twoLines(dynamic title, dynamic subtitle, double width) => SizedBox(
    width: width,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        Text(
          '$subtitle',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textGray),
        ),
      ],
    ),
  );

  String _stanine(Map<String, dynamic> row) =>
      '${row['overall_stanine'] ?? '—'} / ${row['required_stanine'] ?? '—'}';

  String _date(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return '—';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Widget _resultCard(Map<String, dynamic> row) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      border: Border.all(color: AdminColors.adminBorder),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${row['applicant_name']}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        Text(
          '${row['applicant_username']}',
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
        const SizedBox(height: 10),
        Text('${row['program_code']} · ${row['program_name']}'),
        Text(
          '${row['exam_title']} · ${row['intake_title']}',
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
        const SizedBox(height: 10),
        _statusBadge(row),
        const SizedBox(height: 8),
        Text(
          'Stanine / Required: ${_stanine(row)}',
          style: const TextStyle(fontSize: 12),
        ),
        Text(
          'Processed: ${_date(row['processed_at'])}',
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
      ],
    ),
  );
}
