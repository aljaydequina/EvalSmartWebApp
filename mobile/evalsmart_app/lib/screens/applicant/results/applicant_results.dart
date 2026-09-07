part of '../applicant_dashboard.dart';

extension _ApplicantResultsActions on _ApplicantDashboardState {
  Future<void> _loadMyResults() async {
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
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission result.')),
      );
    }
  }

  Widget _buildResultPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryStart),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Result',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 20),

          if (_myResults.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: const Text(
                'No examination result available yet.',
                style: TextStyle(color: AppColors.textGray),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _myResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final result = _myResults[index];

                  final score = result['score'] ?? 0;

                  final totalItems = result['total_items'] ?? 0;

                  final status =
                      result['qualification_status']?.toString() ?? '-';

                  final isQualified = status == 'QUALIFIED';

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
                          result['exam_title']?.toString() ??
                              'Admission Examination',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Row(
                          children: [
                            _resultInfoBox(
                              'Score',
                              '$score / $totalItems',
                              Icons.grade_outlined,
                            ),

                            const SizedBox(width: 12),

                            _resultInfoBox(
                              'Qualifying Score',
                              result['qualifying_score']?.toString() ?? '0',
                              Icons.flag_outlined,
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isQualified
                                      ? Colors.green.withValues(alpha: 0.08)
                                      : Colors.red.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isQualified
                                          ? 'QUALIFIED'
                                          : 'NOT QUALIFIED',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isQualified
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    const Text(
                                      'Qualification',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _resultInfoBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primaryStart, size: 20),

            const SizedBox(height: 10),

            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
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

  Widget _buildQualificationPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryStart),
      );
    }

    final latestResult = _myResults.isNotEmpty ? _myResults.first : null;

    final status =
        latestResult?['qualification_status']?.toString() ?? 'PENDING';

    final isQualified = status == 'QUALIFIED';

    final hasResult = latestResult != null;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Qualification Status',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE3E7EF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status',
                  style: TextStyle(fontSize: 14, color: AppColors.textGray),
                ),

                const SizedBox(height: 8),

                Text(
                  hasResult
                      ? isQualified
                            ? 'QUALIFIED'
                            : 'NOT QUALIFIED'
                      : 'PENDING',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: !hasResult
                        ? AppColors.textDark
                        : isQualified
                        ? Colors.green
                        : Colors.red,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  !hasResult
                      ? 'Your qualification status will appear here after your admission examination has been processed.'
                      : isQualified
                      ? 'Congratulations. You have met the qualifying score for this admission examination.'
                      : 'You did not meet the qualifying score for this admission examination.',
                  style: const TextStyle(color: AppColors.textGray),
                ),

                if (hasResult) ...[
                  const SizedBox(height: 20),

                  Text(
                    'Exam: ${latestResult['exam_title'] ?? 'Admission Examination'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Score: ${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}',
                    style: const TextStyle(color: AppColors.textGray),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Qualifying Score: ${latestResult['qualifying_score'] ?? 0}',
                    style: const TextStyle(color: AppColors.textGray),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

}
