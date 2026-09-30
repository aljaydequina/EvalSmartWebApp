import 'package:flutter/material.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class AcademicAnswerReviewDialog extends StatefulWidget {
  final Map<String, dynamic> result;
  final Future<Map<String, dynamic>> Function() loadResult;

  const AcademicAnswerReviewDialog({
    super.key,
    required this.result,
    required this.loadResult,
  });

  @override
  State<AcademicAnswerReviewDialog> createState() =>
      _AcademicAnswerReviewDialogState();
}

class _AcademicAnswerReviewDialogState
    extends State<AcademicAnswerReviewDialog> {
  late Future<Map<String, dynamic>> _details;
  bool _incorrectOnly = true;

  @override
  void initState() {
    super.initState();
    _details = widget.loadResult();
  }

  int _number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  String _status(Map<String, dynamic> answer) =>
      (answer['detection_status'] ?? '').toString().trim().toUpperCase();

  String _outcome(Map<String, dynamic> answer) {
    if (answer['is_correct'] == true) return 'Correct';
    final status = _status(answer);
    if (status == 'UNCLEAR') return 'UNCLEAR - needs review';
    if (status == 'MULTIPLE') return 'MULTIPLE - needs review';
    if (status == 'BLANK' ||
        (answer['selected_answer'] ?? '').toString().trim().isEmpty) {
      return 'BLANK - no answer detected';
    }
    return 'Incorrect';
  }

  @override
  Widget build(BuildContext context) {
    final student =
        widget.result['student_name'] ??
        widget.result['student_username'] ??
        'Student';
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SizedBox(
        width: 720,
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Saved Answer Review',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.adminText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$student',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future: _details,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Unable to load item answers. Check the connection and try again.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => setState(() {
                                _details = widget.loadResult();
                              }),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return _buildAnswers(snapshot.data ?? widget.result);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswers(Map<String, dynamic> result) {
    final raw = result['answers'];
    final answers = raw is List
        ? raw
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
        : <Map<String, dynamic>>[];
    answers.sort(
      (a, b) =>
          _number(a['question_order']).compareTo(_number(b['question_order'])),
    );

    if (answers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Item answers are not available for this result. Scan and save the paper again to record the question-by-question answers.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final incorrect = answers
        .where((answer) => answer['is_correct'] != true)
        .toList();
    final correctCount = answers.length - incorrect.length;
    final reviewCount = incorrect
        .where((answer) => {'UNCLEAR', 'MULTIPLE'}.contains(_status(answer)))
        .length;
    final blankCount = incorrect
        .where((answer) => _outcome(answer).startsWith('BLANK'))
        .length;
    final wrongCount = incorrect.length - reviewCount - blankCount;
    final score = _number(result['score']);
    final total = _number(result['total_items']);
    final complete = answers.length == total;
    final displayed = _incorrectOnly ? incorrect : answers;
    final itemNumbers = incorrect
        .map((answer) => 'Q${answer['question_order']}')
        .join(', ');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('Not credited (${incorrect.length})'),
                selected: _incorrectOnly,
                onSelected: (_) => setState(() => _incorrectOnly = true),
              ),
              ChoiceChip(
                label: Text('All answers (${answers.length})'),
                selected: !_incorrectOnly,
                onSelected: (_) => setState(() => _incorrectOnly = false),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              Text(
                'Recorded score: $score / $total',
                style: const TextStyle(
                  color: AppColors.adminPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Correct: $correctCount  |  Incorrect: $wrongCount  |  Blank: $blankCount  |  Needs review: $reviewCount',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              if (complete && score != correctCount)
                _notice(
                  'Score mismatch: the saved item answers show $correctCount correct, but the recorded score is $score. Review the saved result and rescan before confirming the grade.',
                ),
              if (!complete)
                _notice(
                  'Only ${answers.length} of $total item answers are available. Scan and save every page again for a complete review.',
                ),
              Text(
                incorrect.isEmpty
                    ? 'All recorded item answers are correct.'
                    : 'Items not credited: $itemNumbers',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Selected answers and answer keys below are from the saved scan. UNCLEAR and MULTIPLE items need checking against the shaded paper.',
                style: TextStyle(color: AppColors.adminTextMuted, fontSize: 11),
              ),
              const SizedBox(height: 14),
              for (final answer in displayed) ...[
                _answerCard(answer),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _notice(String message) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7ED),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      message,
      style: const TextStyle(color: Color(0xFF9A3412), fontSize: 12),
    ),
  );

  Widget _answerCard(Map<String, dynamic> answer) {
    final correct = answer['is_correct'] == true;
    final outcome = _outcome(answer);
    final review = outcome.contains('needs review');
    final color = correct
        ? AppColors.adminSuccess
        : review
        ? const Color(0xFF9A3412)
        : AppColors.adminDanger;
    final selected = (answer['selected_answer'] ?? '').toString().trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: correct
            ? AppColors.adminSuccessSoft
            : review
            ? const Color(0xFFFFF7ED)
            : AppColors.adminDangerSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Q${answer['question_order']}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  outcome,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Selected: ${selected.isEmpty ? '-' : selected}    Correct: ${answer['correct_answer'] ?? '-'}',
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
