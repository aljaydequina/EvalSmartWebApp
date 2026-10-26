part of '../applicant_results.dart';

class _ApplicantResultsScreenState extends State<ApplicantResultsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _results = [];

  bool _isLoading = true;
  String _statusFilter = 'ALL';
  String? _error;

  @override
  void initState() {
    super.initState();

    _loadResults();

    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await AuthService.getAdmissionResults(widget.token);

      if (!mounted) return;

      setState(() {
        _results = data;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load applicant results.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _filteredResults {
    final query = _searchController.text.trim().toLowerCase();

    return _results.where((item) {
      final status = _resultStatus(item);

      final matchesStatus =
          _statusFilter == 'ALL' ||
          status == _statusFilter ||
          (_statusFilter == 'PENDING' && status.startsWith('PENDING'));

      final applicant = (item['applicant_username'] ?? '')
          .toString()
          .toLowerCase();

      final email = (item['applicant_email'] ?? '').toString().toLowerCase();

      final exam = (item['exam_title'] ?? '').toString().toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          applicant.contains(query) ||
          email.contains(query) ||
          exam.contains(query);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  int get _qualifiedCount {
    return _results.where((item) => _resultStatus(item) == 'QUALIFIED').length;
  }

  int get _notQualifiedCount {
    return _results
        .where((item) => _resultStatus(item) == 'NOT_QUALIFIED')
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 1000;
        if (compact) return _buildCompactResults();
        final unavailable = _isLoading || _error != null;
        return Padding(
          padding: EdgeInsets.all(box.maxWidth < 600 ? 18 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OsasPageHeading(
                title: 'Applicant Results',
                subtitle: 'Review scores and applicant qualification status.',
              ),
              const SizedBox(height: 12),
              ResultsExportButton(token: widget.token, enabled: !unavailable),
              const SizedBox(height: 22),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _modernResultCount(
                    'Results',
                    unavailable ? '—' : '${_results.length}',
                    AppColors.adminPrimary,
                  ),
                  _modernResultCount(
                    'Passed',
                    unavailable ? '—' : '$_qualifiedCount',
                    AppColors.adminSuccess,
                  ),
                  _modernResultCount(
                    'Failed',
                    unavailable ? '—' : '$_notQualifiedCount',
                    AppColors.adminDanger,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              OsasPanel(
                padding: const EdgeInsets.all(14),
                child: compact
                    ? Column(
                        children: [
                          _buildSearchField(),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: _buildStatusFilter()),
                              const SizedBox(width: 10),
                              _buildRefreshButton(),
                            ],
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: _buildSearchField()),
                          const SizedBox(width: 14),
                          SizedBox(width: 200, child: _buildStatusFilter()),
                          const SizedBox(width: 10),
                          _buildRefreshButton(),
                        ],
                      ),
              ),
              const SizedBox(height: 20),
              Expanded(child: _buildBody()),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompactResults() {
    final results = _filteredResults;
    final unavailable = _isLoading || _error != null;
    return RefreshIndicator(
      onRefresh: _loadResults,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OsasPageHeading(
                    title: 'Applicant Results',
                    subtitle: 'Review scores and qualification status.',
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ResultsExportButton(
                      token: widget.token,
                      enabled: !unavailable,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _modernResultCount(
                        'Results',
                        unavailable ? '—' : '${_results.length}',
                        AppColors.adminPrimary,
                      ),
                      _modernResultCount(
                        'Passed',
                        unavailable ? '—' : '$_qualifiedCount',
                        AppColors.adminSuccess,
                      ),
                      _modernResultCount(
                        'Failed',
                        unavailable ? '—' : '$_notQualifiedCount',
                        AppColors.adminDanger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSearchField(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildStatusFilter()),
                      const SizedBox(width: 10),
                      _buildRefreshButton(),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if ((_isLoading && _results.isEmpty) ||
              _error != null ||
              results.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: _isLoading && _results.isEmpty
                    ? const CircularProgressIndicator()
                    : _error != null
                    ? TextButton(onPressed: _loadResults, child: Text(_error!))
                    : const Text('No applicant results found.'),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = Map<String, dynamic>.from(results[index]);
                  final status = _resultStatus(item);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OsasPanel(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['applicant_username']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item['exam_title']?.toString() ?? '-',
                            style: const TextStyle(color: AppColors.textGray),
                          ),
                          const SizedBox(height: 14),
                          _resultStatusBadge(status, demo: _isDemoResult(item)),
                          const SizedBox(height: 14),
                          _scoreOverview(item),
                          const SizedBox(height: 6),
                          Text(
                            _formatDate(item['processed_at']?.toString()),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _showResultDetails(item),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: const Text('Details'),
                              ),
                              if (_hasItemAnalysis(item))
                                TextButton.icon(
                                  onPressed: () => _showItemAnalysis(item),
                                  icon: const Icon(
                                    Icons.analytics_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Item analysis'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }, childCount: results.length),
              ),
            ),
        ],
      ),
    );
  }

  Widget _modernResultCount(String title, String value, Color color) {
    return Container(
      constraints: const BoxConstraints(minWidth: 100),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: AppColors.textGray),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 12, color: AppColors.adminText),
        decoration: InputDecoration(
          hintText: 'Search applicant, email, or exam...',
          hintStyle: const TextStyle(
            fontSize: 12,
            color: AppColors.adminTextMuted,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: AppColors.adminTextMuted,
          ),
          filled: true,
          fillColor: AppColors.adminSurface,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilter() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHighlight, AppColors.surfaceTint],
        ),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: OptiqDropdownButton<String>(
          value: _statusFilter,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          style: const TextStyle(fontSize: 12, color: AppColors.adminText),
          items: const [
            DropdownMenuItem(value: 'ALL', child: Text('All Status')),
            DropdownMenuItem(value: 'DEMO', child: Text('Recorded')),
            DropdownMenuItem(value: 'PENDING', child: Text('Awaiting review')),
            DropdownMenuItem(value: 'QUALIFIED', child: Text('Passed')),
            DropdownMenuItem(value: 'NOT_QUALIFIED', child: Text('Failed')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _statusFilter = value;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildRefreshButton() {
    return SizedBox(
      width: 42,
      height: 42,
      child: OutlinedButton(
        onPressed: _loadResults,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: AppColors.adminPrimary,
          side: const BorderSide(color: AppColors.adminBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Icon(Icons.refresh, size: 18),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _results.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }

    if (_error != null) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surfaceHighlight, AppColors.surfaceTint],
          ),
          border: Border.all(color: AppColors.adminBorder),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 34,
                color: AppColors.adminDanger,
              ),

              const SizedBox(height: 8),

              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.adminTextMuted,
                ),
              ),

              const SizedBox(height: 6),

              TextButton(
                onPressed: _loadResults,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final results = _filteredResults;

    if (results.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surfaceHighlight, AppColors.surfaceTint],
          ),
          border: Border.all(color: AppColors.adminBorder),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 34,
                color: AppColors.adminTextMuted,
              ),

              SizedBox(height: 10),

              Text(
                'No applicant results found.',
                style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHighlight, AppColors.surfaceTint],
        ),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, tableBox) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: tableBox.maxWidth),
              child: SingleChildScrollView(
                child: DataTable(
                  headingRowHeight: 46,
                  dataRowMinHeight: 48,
                  dataRowMaxHeight: 54,
                  horizontalMargin: 18,
                  columnSpacing: 30,
                  headingRowColor: WidgetStateProperty.all(
                    AppColors.adminSurfaceMuted,
                  ),
                  headingTextStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.adminTextMuted,
                  ),
                  dataTextStyle: const TextStyle(
                    fontSize: 11,
                    color: AppColors.adminText,
                  ),
                  dividerThickness: 0.5,
                  columns: const [
                    DataColumn(label: Text('Applicant')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Exam')),
                    DataColumn(label: Text('Score')),
                    DataColumn(label: Text('Stanine')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Processed')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: results.map<DataRow>((item) {
                    final resultStatus = _resultStatus(item);

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(item['applicant_username']?.toString() ?? '-'),
                        ),

                        DataCell(
                          Text(item['applicant_email']?.toString() ?? '-'),
                        ),

                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Text(
                              item['exam_title']?.toString() ?? '-',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),

                        DataCell(
                          Text(
                            '${item['score'] ?? 0}/'
                            '${item['total_items'] ?? 0}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),

                        DataCell(Text('${item['overall_stanine'] ?? '—'}')),

                        DataCell(
                          _resultStatusBadge(
                            resultStatus,
                            demo: _isDemoResult(item),
                          ),
                        ),

                        DataCell(
                          Text(_formatDate(item['processed_at']?.toString())),
                        ),

                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Result Details',
                                onPressed: () {
                                  _showResultDetails(
                                    Map<String, dynamic>.from(item),
                                  );
                                },
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                  color: AppColors.primaryStart,
                                ),
                              ),

                              if (_hasItemAnalysis(item))
                                IconButton(
                                  tooltip: 'Item Analysis',
                                  onPressed: () {
                                    _showItemAnalysis(
                                      Map<String, dynamic>.from(item),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.analytics_outlined,
                                    size: 18,
                                    color: AppColors.textGray,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showResultDetails(Map<String, dynamic> item) async {
    final resultId = item['id'];

    if (resultId == null) {
      return;
    }

    try {
      final result = await AuthService.getAdmissionResultDetail(
        widget.token,
        resultId,
      );

      if (!mounted) return;

      final answers = List<dynamic>.from(result['answers'] ?? []);

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.adminSurface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
            contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
            actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
            title: const Row(
              children: [
                Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 20,
                  color: AppColors.adminPrimary,
                ),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Admission Result Details',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminText,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(dialogContext).size.width < 700
                  ? double.maxFinite
                  : 750,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${result['applicant_first_name'] ?? ''} ${result['applicant_last_name'] ?? ''}'
                              .trim()
                              .isEmpty
                          ? '${result['applicant_username'] ?? 'Applicant'}'
                          : '${result['applicant_first_name'] ?? ''} ${result['applicant_last_name'] ?? ''}'
                                .trim(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${result['exam_title'] ?? ''}',
                      style: const TextStyle(color: AppColors.textGray),
                    ),
                    const SizedBox(height: 12),
                    _resultStatusBadge(
                      _resultStatus(result),
                      demo: _isDemoResult(result),
                    ),
                    const SizedBox(height: 18),
                    _scoreOverview(result),
                    _qualificationExplanation(result),
                    _savedSectionScores(result),
                    if (((result['section_scores'] as List?) ?? const [])
                        .isEmpty) ...[
                      const SizedBox(height: 22),

                      const Text(
                        'Answer Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        'Review the selected and correct answer for each item.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.adminTextMuted,
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (answers.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE6E9EF)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'No answer details available.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE6E9EF)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                const Color(0xFFF8F9FB),
                              ),
                              headingTextStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textGray,
                              ),
                              dataTextStyle: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textDark,
                              ),
                              columns: const [
                                DataColumn(label: Text('#')),
                                DataColumn(label: Text('Selected')),
                                DataColumn(label: Text('Correct')),
                                DataColumn(label: Text('Result')),
                              ],
                              rows: answers.map((answer) {
                                final isCorrect = answer['is_correct'] == true;

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text('${answer['question_order'] ?? ''}'),
                                    ),
                                    DataCell(
                                      Text(
                                        answer['selected_answer']?.toString() ??
                                            'BLANK',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        answer['correct_answer']?.toString() ??
                                            '',
                                      ),
                                    ),
                                    DataCell(
                                      Icon(
                                        isCorrect
                                            ? Icons.check_circle_outline
                                            : Icons.cancel_outlined,
                                        size: 18,
                                        color: isCorrect
                                            ? AppColors.adminSuccess
                                            : AppColors.adminDanger,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load result details: $e')),
      );
    }
  }

  bool _hasItemAnalysis(Map item) {
    final sections = item['section_scores'];
    // Standardized results store section scores, not the custom Question rows
    // consumed by the existing per-item analysis endpoint.
    return sections is! List || sections.isEmpty;
  }

  Future<void> _showItemAnalysis(Map<String, dynamic> item) async {
    if (!_hasItemAnalysis(item)) return;
    final examId = item['exam'];

    if (examId == null) {
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.adminPrimary),
        );
      },
    );

    try {
      final data = await AuthService.getAdmissionItemAnalysis(
        widget.token,
        int.parse(examId.toString()),
      );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      final analysis = (data['analysis'] as List<dynamic>?) ?? [];
      if (analysis.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No item analysis data available yet.')),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: AppColors.adminSurface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
            contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
            actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
            title: Row(
              children: [
                const Icon(
                  Icons.analytics_outlined,
                  size: 20,
                  color: AppColors.adminPrimary,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    data['exam_title']?.toString() ?? 'Item Analysis',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminText,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 700
                  ? double.maxFinite
                  : 850,
              height: MediaQuery.of(context).size.width < 700
                  ? MediaQuery.of(context).size.height * 0.62
                  : 500,
              child: analysis.isEmpty
                  ? const Center(
                      child: Text(
                        'No item analysis data available.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE6E9EF)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFF8F9FB),
                            ),
                            headingTextStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textGray,
                            ),
                            dataTextStyle: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textDark,
                            ),
                            columns: const [
                              DataColumn(label: Text('Item')),
                              DataColumn(label: Text('Question')),
                              DataColumn(label: Text('A')),
                              DataColumn(label: Text('B')),
                              DataColumn(label: Text('C')),
                              DataColumn(label: Text('D')),
                              DataColumn(label: Text('Correct')),
                              DataColumn(label: Text('Incorrect')),
                              DataColumn(label: Text('Blank')),
                              DataColumn(label: Text('Difficulty')),
                            ],
                            rows: analysis.map<DataRow>((question) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      question['question_order']?.toString() ??
                                          '-',
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 250,
                                      child: Text(
                                        question['question_text']?.toString() ??
                                            '-',
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['answer_distribution']?['A']
                                              ?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['answer_distribution']?['B']
                                              ?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['answer_distribution']?['C']
                                              ?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['answer_distribution']?['D']
                                              ?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['correct_count']?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['incorrect_count']?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      question['blank_count']?.toString() ??
                                          '0',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      '${question['difficulty_percentage'] ?? 0}% '
                                      '(${question['difficulty_level'] ?? 'NO DATA'})',
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load item analysis.')),
      );
    }
  }

  bool _isDemoResult(Map result) {
    final sections = result['section_scores'];
    final details = result['qualification_details'];
    return result['qualification_status'] == 'DEMO' ||
        (details is Map && details['is_simulated'] == true) ||
        (sections is List &&
            sections.whereType<Map>().any((s) => s['is_simulated'] == true));
  }

  String _resultStatus(Map result) {
    final details = result['qualification_details'];
    if (_isDemoResult(result)) {
      final assessment = details is Map ? details['assessment_status'] : null;
      return assessment?.toString().toUpperCase() ?? 'DEMO';
    }
    final raw =
        result['qualification_status'] ??
        (details is Map ? details['status'] : null);
    final value =
        raw?.toString().trim().toUpperCase().replaceAll(' ', '_') ?? '';
    return value.isEmpty ? 'PENDING' : value;
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'DEMO':
        return 'Recorded';
      case 'QUALIFIED':
        return 'Passed';
      case 'NOT_QUALIFIED':
        return 'Failed';
      case 'PENDING_STANINE':
        return 'Awaiting stanine';
      case 'PENDING_CRITERIA':
        return 'Awaiting criteria';
      case 'PENDING_PROGRAM':
        return 'Awaiting program';
      case 'PENDING_APPLICATION':
        return 'Awaiting application';
      case 'PENDING_CONFIGURATION':
        return 'Awaiting setup';
      default:
        return 'Pending review';
    }
  }

  Color _resultColor(String status) => status == 'QUALIFIED'
      ? AppColors.adminSuccess
      : status == 'NOT_QUALIFIED'
      ? AppColors.adminDanger
      : status == 'DEMO'
      ? AppColors.adminPrimary
      : AppColors.adminWarning;

  Widget _resultStatusBadge(String status, {bool demo = false}) {
    final color = _resultColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        border: Border.all(color: color.withValues(alpha: .18)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == 'QUALIFIED'
                ? Icons.check_circle_outline
                : status == 'NOT_QUALIFIED'
                ? Icons.cancel_outlined
                : status == 'DEMO'
                ? Icons.task_alt
                : Icons.schedule,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _statusLabel(status),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreOverview(Map<String, dynamic> result) {
    final score = num.tryParse('${result['score']}') ?? 0;
    final total = num.tryParse('${result['total_items']}') ?? 0;
    final percentage = total > 0
        ? '${(100 * score / total).toStringAsFixed(1)}%'
        : '—';
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth < 520 ? 2 : 3;
        final width = (box.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _scoreTile(
              'Raw score',
              '${result['score'] ?? 0} / ${result['total_items'] ?? 0}',
              Icons.fact_check_outlined,
              width,
              primary: true,
            ),
            _scoreTile('Correct answers', percentage, Icons.percent, width),
            _scoreTile(
              'Overall stanine',
              '${result['overall_stanine'] ?? '—'}',
              Icons.insights_outlined,
              columns == 2 ? box.maxWidth : width,
            ),
          ],
        );
      },
    );
  }

  Widget _scoreTile(
    String label,
    String value,
    IconData icon,
    double width, {
    bool primary = false,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: primary ? AppColors.adminPrimarySoft : const Color(0xFFF5F9FC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.adminPrimary),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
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

  Widget _savedSectionScores(Map<String, dynamic> result) {
    final sections = ((result['section_scores'] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    if (sections.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 600;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Section breakdown',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    '${sections.length} sections',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Stanine average: ${result['stanine_average'] ?? '—'}',
                style: const TextStyle(fontSize: 12, color: AppColors.textGray),
              ),
              const SizedBox(height: 14),
              if (wide)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    children: const [
                      Expanded(flex: 5, child: Text('Section')),
                      Expanded(
                        flex: 2,
                        child: Text('Raw score', textAlign: TextAlign.center),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('Percentile', textAlign: TextAlign.center),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('Stanine', textAlign: TextAlign.center),
                      ),
                    ],
                  ),
                ),
              for (final row in sections)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F9FC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                '${row['section_title'] ?? 'Section'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${row['raw_score'] ?? 0}/${row['total_items'] ?? 0}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${row['percentile'] ?? '—'}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${row['stanine'] ?? '—'}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.adminPrimary,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${row['section_title'] ?? 'Section'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 18,
                              runSpacing: 8,
                              children: [
                                _sectionMetric(
                                  'Raw score',
                                  '${row['raw_score'] ?? 0}/${row['total_items'] ?? 0}',
                                ),
                                _sectionMetric(
                                  'Percentile',
                                  '${row['percentile'] ?? '—'}',
                                ),
                                _sectionMetric(
                                  'Stanine',
                                  '${row['stanine'] ?? '—'}',
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              if (_isDemoResult(result))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Synthetic test data',
                    style: TextStyle(fontSize: 11, color: AppColors.textGray),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionMetric(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: AppColors.textGray),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
    ],
  );

  Widget _qualificationExplanation(Map<String, dynamic> result) {
    final details = result['qualification_details'];
    final reason = details is Map ? details['reason']?.toString().trim() : null;
    if (reason == null || reason.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(
        reason,
        style: const TextStyle(
          fontSize: 12,
          height: 1.5,
          color: AppColors.textGray,
        ),
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) {
      return '-';
    }

    try {
      final date = DateTime.parse(value).toLocal();

      return '${date.month}/'
          '${date.day}/'
          '${date.year}';
    } catch (_) {
      return value;
    }
  }
}
