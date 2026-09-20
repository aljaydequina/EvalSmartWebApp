part of '../admission_exams.dart';

class _AdmissionExamsScreenState extends State<AdmissionExamsScreen> {
  List<dynamic> _exams = [];
  bool _isLoading = true;
  int? _expandedExamId;
  List<dynamic> _questionsForExpanded = []; // legacy question UI kept for compatibility
  Map<String, dynamic> _answerKeyForExpanded = {};
  List<dynamic> _applicants = [];
  bool _isLoadingApplicants = false;
  Map<int, List<dynamic>> _schedulesByExam = {};
  Map<int, bool> _loadingSchedules = {};
  final Map<int, List<dynamic>> _sectionsByExam = {};

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    final content = Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 28,
        isMobile ? 16 : 24,
        isMobile ? 16 : 28,
        isMobile ? 20 : 28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (!widget.embedded)
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.adminText,
                        ),
                      ),
                    if (!widget.embedded) const SizedBox(width: 6),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Admission Exam Management',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.adminText,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Create, manage, and organize admission examinations.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _showCreateExamDialog,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New Exam'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.adminPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
          Row(
            children: [
              if (!widget.embedded)
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: AppColors.adminText),
                ),

              if (!widget.embedded) const SizedBox(width: 6),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admission Exam Management',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.adminText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Create, manage, and organize admission examinations.',
                      style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
                    ),
                  ],
                ),
              ),

              ElevatedButton.icon(
                onPressed: _showCreateExamDialog,
                icon: const Icon(Icons.add, size: 17),
                label: const Text('New Exam'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  )
                : _exams.isEmpty
                ? const Center(
                    child: Text(
                      'No admission exams yet.',
                      style: TextStyle(color: AppColors.adminTextMuted),
                    ),
                  )
                : ListView.builder(
                    itemCount: _exams.length,
                    itemBuilder: (context, index) {
                      final exam = _exams[index];
                      final isExpanded = _expandedExamId == exam['id'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.adminSurface,
                          border: Border.all(color: AppColors.adminBorder),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _toggleExpand(exam['id']),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 16,
                                ),
                                child: isMobile
                                    ? SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: SizedBox(
                                          width: 860,
                                          child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: AppColors.adminBorder,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                        size: 20,
                                        color: AppColors.adminPrimary,
                                      ),
                                    ),

                                    const SizedBox(width: 14),

                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            exam['title']?.toString() ??
                                                'Admission Exam',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.adminText,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            exam['description']?.toString() ??
                                                '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.adminTextMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 15,
                                            color: AppColors.adminTextMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              '${_formatDate(exam['start_date'])} - '
                                              '${_formatDate(exam['end_date'])}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.adminTextMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    SizedBox(
                                      width: 92,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Passing Score',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.adminTextMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${exam['qualifying_score']}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.adminText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.adminSuccess.withOpacity(
                                          0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'Active',
                                        style: TextStyle(
                                          color: AppColors.adminSuccess,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    IconButton(
                                      tooltip: 'Edit Exam',
                                      onPressed: () =>
                                          _showEditExamDialog(exam),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.adminTextMuted,
                                      ),
                                    ),

                                    IconButton(
                                      tooltip: 'Delete Exam',
                                      onPressed: () => _confirmDeleteExam(exam),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.adminDanger,
                                      ),
                                    ),
                                  ],
                                ),
                                        ),
                                      )
                                    : Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: AppColors.adminBorder,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                        size: 20,
                                        color: AppColors.adminPrimary,
                                      ),
                                    ),

                                    const SizedBox(width: 14),

                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            exam['title']?.toString() ??
                                                'Admission Exam',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.adminText,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            exam['description']?.toString() ??
                                                '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.adminTextMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 15,
                                            color: AppColors.adminTextMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              '${_formatDate(exam['start_date'])} - '
                                              '${_formatDate(exam['end_date'])}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.adminTextMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    SizedBox(
                                      width: 92,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Passing Score',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.adminTextMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${exam['qualifying_score']}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.adminText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.adminSuccess.withOpacity(
                                          0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'Active',
                                        style: TextStyle(
                                          color: AppColors.adminSuccess,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    IconButton(
                                      tooltip: 'Edit Exam',
                                      onPressed: () =>
                                          _showEditExamDialog(exam),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.adminTextMuted,
                                      ),
                                    ),

                                    IconButton(
                                      tooltip: 'Delete Exam',
                                      onPressed: () => _confirmDeleteExam(exam),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.adminDanger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            if (isExpanded)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  4,
                                  18,
                                  20,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: AppColors.adminBorder),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),

                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.adminPrimary.withOpacity(0.05),
                                        border: Border.all(
                                          color: AppColors.adminPrimary.withOpacity(0.14),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.verified_outlined,
                                            size: 18,
                                            color: AppColors.adminPrimary,
                                          ),
                                          SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              'Standardized admission exam layout is configured automatically. '
                                              'No manual section or question encoding is required.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.4,
                                                color: AppColors.adminTextMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    const Divider(
                                      height: 1,
                                      color: AppColors.adminBorder,
                                    ),

                                    const SizedBox(height: 22),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_month_outlined,
                                          size: 18,
                                          color: AppColors.adminPrimary,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Schedules / Batches',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.adminText,
                                          ),
                                        ),
                                        const Spacer(),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    _buildScheduleSection(exam),

                                    const SizedBox(height: 24),

                                    const Divider(
                                      height: 1,
                                      color: AppColors.adminBorder,
                                    ),

                                    const SizedBox(height: 22),

                                    _buildAnswerKeyPanel(
                                      exam,
                                      isMobile: isMobile,
                                    ),
                                  ],
                                ),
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

    if (widget.embedded) {
      return Container(
        color: AppColors.adminBackground,
        child: content,
      );
    }

    return Scaffold(backgroundColor: AppColors.adminBackground, body: content);
  }
}
