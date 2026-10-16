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
          _buildApplicantPageHeader(
            title: 'My Result',
            subtitle: 'View your saved examination scores and section results.',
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
    final status = result['qualification_status']?.toString() ?? 'PENDING';
    final demo = status == 'DEMO';
    final sections = (result['section_scores'] as List?) ?? const [];
    final color = demo
        ? const Color(0xFF92400E)
        : status == 'QUALIFIED'
        ? Colors.green
        : status == 'NOT_QUALIFIED'
        ? Colors.red
        : AppColors.textGray;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result['exam_title']?.toString() ?? 'Admission Examination',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              Text(
                'Score: ${result['score'] ?? 0} / ${result['total_items'] ?? 0}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                demo ? 'DEMO RESULT' : status.replaceAll('_', ' '),
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (sections.isEmpty) ...[
            const SizedBox(height: 8),
            Text('Qualifying Score: ${result['qualifying_score'] ?? 0}'),
          ],
          _savedSectionScores(result),
        ],
      ),
    );
  }

  Widget _savedSectionScores(Map<String, dynamic> result) {
    final sections = ((result['section_scores'] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    if (sections.isEmpty) return const SizedBox.shrink();
    final demo = result['qualification_status'] == 'DEMO';
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (demo) ...[
            const Text(
              'DEMO — Synthetic norms for testing; not an official admission decision.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            '${demo ? "Demo " : ""}Overall Stanine: ${result['overall_stanine'] ?? "—"}'
            ' • Average: ${result['stanine_average'] ?? "—"}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const Text(
            'Section Scores',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final row in sections)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row['section_title']?.toString() ?? 'Section',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Raw: ${row['raw_score'] ?? 0}/${row['total_items'] ?? 0}',
                      ),
                      Text(
                        '${demo ? "Demo " : ""}Percentile: ${row['percentile'] ?? "—"}',
                      ),
                      Text(
                        '${demo ? "Demo " : ""}Stanine: ${row['stanine'] ?? "—"}',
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

  Widget _buildQualificationPage() {
    if (_isLoadingResults && _myResults.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }
    final result = _myResults.isEmpty
        ? null
        : Map<String, dynamic>.from(_myResults.first);
    final status = result?['qualification_status']?.toString() ?? 'PENDING';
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
              reason != null && reason.isNotEmpty
                  ? reason
                  : status == 'QUALIFIED'
                  ? 'You have met the admission requirements for this examination.'
                  : status == 'NOT_QUALIFIED'
                  ? 'You did not meet the admission requirements for this examination.'
                  : status == 'DEMO'
                  ? 'This is a saved demo result, not an official admission decision.'
                  : 'Your qualification is awaiting review.',
              style: const TextStyle(color: AppColors.textGray),
            ),
          ],
        ],
      ),
    );
  }
}
