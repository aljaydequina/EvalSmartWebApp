part of '../applicant_dashboard.dart';

extension _ApplicantResultsActions on _ApplicantDashboardState {
  Widget _buildApplicantPageHeader({
    required String title,
    required String subtitle,
  }) {
    return PortalHeader(
      portalLabel: 'APPLICANT PORTAL',
      title: title,
      subtitle: subtitle,
    );
  }

  Future<void> _loadMyResults() async {
    if (!mounted) return;
    setState(() {
      _isLoadingResults = true;
      _dashboardResultsError = false;
    });
    try {
      final results = await AuthService.getMyAdmissionResults(widget.token);

      if (!mounted) {
        return;
      }

      setState(() {
        _myResults = results;
        _isLoadingResults = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingResults = false;
        _dashboardResultsError = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission result.')),
      );
    }
  }

  Widget _buildResultPage() {
    if (_isLoadingResults && _myResults.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }
    final mobile = MediaQuery.sizeOf(context).width < 700;
    return Padding(
      padding: mobile
          ? const EdgeInsets.fromLTRB(16, 18, 16, 14)
          : PortalHeader.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildApplicantPageHeader(
                  title: 'My Result',
                  subtitle:
                      'View your saved examination scores and section results.',
                ),
              ),
              IconButton(
                onPressed: _loadMyResults,
                tooltip: 'Refresh results',
                icon: const Icon(Icons.refresh, color: AppColors.adminPrimary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadMyResults,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _myResults.isEmpty ? 1 : _myResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _myResults.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No examination result available yet.'),
                      )
                    : _savedApplicantResultCard(
                        Map<String, dynamic>.from(_myResults[index]),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _savedApplicantResultCard(Map<String, dynamic> result) {
    final status = _resultStatus(result);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.adminPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EXAMINATION RESULT',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${result['exam_title'] ?? 'Admission Examination'}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _resultStatusBadge(status, demo: _isDemoResult(result)),
          const SizedBox(height: 18),
          _scoreOverview(result),
          _qualificationExplanation(result),
          _savedSectionScores(result),
        ],
      ),
    );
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

  Widget _buildQualificationPage() {
    if (_isLoadingResults && _myResults.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }
    final result = _myResults.isEmpty
        ? null
        : Map<String, dynamic>.from(_myResults.first);
    final status = result == null ? 'PENDING' : _resultStatus(result);
    final details = result?['qualification_details'] is Map
        ? Map<String, dynamic>.from(result!['qualification_details'] as Map)
        : <String, dynamic>{};
    final reason = details['reason']?.toString();
    return SingleChildScrollView(
      padding: MediaQuery.sizeOf(context).width < 700
          ? const EdgeInsets.fromLTRB(16, 18, 16, 24)
          : PortalHeader.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildApplicantPageHeader(
            title: 'Qualification Status',
            subtitle: 'View your current admission qualification status.',
          ),
          const SizedBox(height: 16),
          if (result == null)
            const Text(
              'Your qualification status will appear after your examination has been processed.',
            )
          else ...[
            _savedApplicantResultCard(result),
            const SizedBox(height: 12),
            Text(
              _isDemoResult(result)
                  ? (reason ?? 'Assessment is awaiting program criteria.')
                  : reason != null && reason.isNotEmpty
                  ? reason
                  : status == 'QUALIFIED'
                  ? 'You have met the admission requirements for this examination.'
                  : status == 'NOT_QUALIFIED'
                  ? 'You did not meet the admission requirements for this examination.'
                  : 'Your qualification is awaiting review.',
              style: const TextStyle(color: AppColors.textGray),
            ),
          ],
        ],
      ),
    );
  }
}
