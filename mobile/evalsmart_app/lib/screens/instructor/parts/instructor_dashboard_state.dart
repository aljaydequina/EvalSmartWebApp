part of '../instructor_dashboard.dart';

class _InstructorDashboardState extends State<InstructorDashboard> {
  String _selectedMenu = 'Dashboard';
  String _selectedSubjectTab = 'Overview';

  bool _isLoadingSubjects = true;
  bool _isRefreshingSubjects = false;

  bool _isLoadingEnrolledStudents = false;
  bool _isLoadingAvailableStudents = false;

  bool _isGeneratingCode = false;
  bool _isSendingInvitations = false;

  bool _isLoadingTests = false;
  bool _isCreatingTest = false;

  String? _subjectError;

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _enrolledStudents = [];
  List<Map<String, dynamic>> _availableStudents = [];
  List<Map<String, dynamic>> _tests = [];

  final Map<int, List<Map<String, dynamic>>> _questionsByTest = {};
  final Map<int, List<Map<String, dynamic>>> _schedulesByTest = {};
  final Map<int, List<dynamic>> _sectionsByTest = {};
  final Map<int, Map<String, dynamic>> _bloomBlueprintByTest = {};
  final Set<int> _loadingTestDetails = {};

  Map<String, dynamic>? _selectedSubject;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadSubjects(showMainLoader: true);
  }

  // =========================================================
  // LOAD SUBJECTS
  // =========================================================


) async {
    if (showMainLoader) {
      setState(() {
        _isLoadingSubjects = true;
        _subjectError = null;
      });
    } else {
      setState(() {
        _isRefreshingSubjects = true;
        _subjectError = null;
      });
    }

    try {
      final subjects = await InstructorService.getMySubjects(
        token: widget.token,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _subjects = subjects;

        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;
      });

      _refreshSelectedSubject();
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;

        _subjectError = _cleanError(e);
      });
    }
  }




  // =========================================================
  // OPEN SUBJECT
  // =========================================================




  // =========================================================
  // SELECT SUBJECT TAB
  // =========================================================




  // =========================================================
  // ENROLLED STUDENTS
  // =========================================================




  // =========================================================
  // AVAILABLE STUDENTS
  // =========================================================




  // =========================================================
  // TESTS
  // =========================================================




  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    // Mobile gets its own layout. The existing web layout below is kept
    // unchanged so desktop/web users continue to see the original portal.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AppColors.background,

      body: Row(
        children: [
          _buildSidebar(),

          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================






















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
            color: AppColors.primaryStart.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryStart, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textGray,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryStart, size: 19),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }







  Widget _mobileEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryStart, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }




  // =========================================================
  // SIDEBAR
  // =========================================================







  // =========================================================
  // DASHBOARD
  // =========================================================







  // =========================================================
  // MY SUBJECTS
  // =========================================================





) {
    if (_isLoadingSubjects) {
      return const Padding(
        padding: EdgeInsets.all(30),

        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_subjectError != null && _subjects.isEmpty) {
      return _emptyState(
        icon: Icons.error_outline,

        title: 'Unable to load subjects',

        subtitle: _subjectError!,
      );
    }

    if (_subjects.isEmpty) {
      return _emptyState(
        icon: Icons.menu_book_outlined,

        title: 'No assigned subjects',

        subtitle: 'Your assigned subjects will appear here.',
      );
    }

    final list = dashboardMode ? _subjects.take(4).toList() : _subjects;

    return Wrap(
      spacing: 16,
      runSpacing: 16,

      children: list.map((subject) {
        return SizedBox(width: 420, child: _subjectCard(subject));
      }).toList(),
    );
  }




  // =========================================================
  // SUBJECT DETAILS
  // =========================================================







  // =========================================================
  // OVERVIEW
  // =========================================================




  // =========================================================
  // STUDENTS
  // =========================================================







  // =========================================================
  // GENERATE CODE
  // =========================================================




  // =========================================================
  // INVITE STUDENTS
  // =========================================================




  // =========================================================
  // TESTS TAB
  // =========================================================




  // =========================================================
  // LOAD TEST QUESTIONS + SCHEDULES
  // =========================================================


) async {
    if (_loadingTestDetails.contains(testId)) return;

    if (!force &&
        _questionsByTest.containsKey(testId) &&
        _sectionsByTest.containsKey(testId) &&
        _schedulesByTest.containsKey(testId) &&
        _bloomBlueprintByTest.containsKey(testId)) {
      return;
    }

    setState(() {
      _loadingTestDetails.add(testId);
    });

    try {
      final results = await Future.wait<Object?>([
        InstructorService.getTestQuestions(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getAcademicTestSections(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getTestSchedules(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getBloomBlueprint(
          token: widget.token,
          testId: testId,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _questionsByTest[testId] = List<Map<String, dynamic>>.from(
          results[0] as List,
        );

        _sectionsByTest[testId] = List<dynamic>.from(
          results[1] as List,
        );

        _schedulesByTest[testId] = List<Map<String, dynamic>>.from(
          results[2] as List,
        );

        _bloomBlueprintByTest[testId] = Map<String, dynamic>.from(
          results[3] as Map,
        );

        _loadingTestDetails.remove(testId);
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingTestDetails.remove(testId);
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST CARD / DROPDOWN
  // =========================================================





















  // =========================================================
  // BLOOM'S TAXONOMY TRACKER
  // =========================================================







  // =========================================================
  // EXPANDED QUESTIONS
  // =========================================================







  // =========================================================
  // EXPANDED SCHEDULES / BATCHES
  // =========================================================




  Widget _scheduleCard(
    Map<String, dynamic> test,
    Map<String, dynamic> schedule,
  ) {
    final testId = _toInt(test['id']);
    final scheduleId = _toInt(schedule['id']);
    final participantCount = _toInt(schedule['participant_count']) ?? 0;
    final capacity = _toInt(schedule['capacity']) ?? 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.groups_outlined,
              color: AppColors.primaryStart,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${schedule['schedule_date'] ?? ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_friendlyTime(schedule['start_time'])} - ${_friendlyTime(schedule['end_time'])}',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$participantCount / $capacity students',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (testId != null && scheduleId != null) ...[
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditScheduleDialog(testId, schedule);
                } else if (value == 'delete') {
                  _deleteSchedule(testId, scheduleId);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit Batch')),
                PopupMenuItem(value: 'delete', child: Text('Delete Batch')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // ADD TEST
  // =========================================================




  // =========================================================
  // EDIT TEST + OPTIONAL REPLACE QUESTIONNAIRE
  // =========================================================




  // =========================================================
  // REPLACE QUESTIONNAIRE ONLY
  // =========================================================




  // =========================================================
  // ADD QUESTION
  // =========================================================




  // =========================================================
  // EDIT QUESTION
  // =========================================================

  Future<void> _showEditQuestionDialog(
    int testId,
    Map<String, dynamic> question,
  ) async {
    await _showQuestionEditorDialog(
      testId: testId,
      title: 'Edit Question',
      question: question,
    );
  }

  Future<void> _showQuestionEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? question,
  }) async {
    final questionController = TextEditingController(
      text: question?['question_text']?.toString() ?? '',
    );
    final aController = TextEditingController(
      text: question?['choice_a']?.toString() ?? '',
    );
    final bController = TextEditingController(
      text: question?['choice_b']?.toString() ?? '',
    );
    final cController = TextEditingController(
      text: question?['choice_c']?.toString() ?? '',
    );
    final dController = TextEditingController(
      text: question?['choice_d']?.toString() ?? '',
    );

    String answer = question?['correct_answer']?.toString() ?? 'A';
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isMobile = MediaQuery.sizeOf(context).width < 700;

            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 40,
                vertical: isMobile ? 20 : 24,
              ),
              title: Text(title),
              content: SizedBox(
                width: isMobile
                    ? MediaQuery.sizeOf(context).width - 64
                    : 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: questionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: aController,
                        decoration: const InputDecoration(
                          labelText: 'Choice A',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: bController,
                        decoration: const InputDecoration(
                          labelText: 'Choice B',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: cController,
                        decoration: const InputDecoration(
                          labelText: 'Choice C',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: dController,
                        decoration: const InputDecoration(
                          labelText: 'Choice D',
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: answer,
                        decoration: const InputDecoration(
                          labelText: 'Correct Answer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('A')),
                          DropdownMenuItem(value: 'B', child: Text('B')),
                          DropdownMenuItem(value: 'C', child: Text('C')),
                          DropdownMenuItem(value: 'D', child: Text('D')),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    answer = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFE3E7EF),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_awesome_outlined,
                              size: 20,
                              color: AppColors.primaryStart,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Automatic Bloom's Taxonomy",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    question == null
                                        ? 'EvalSmart will automatically classify this question after saving.'
                                        : 'EvalSmart will automatically reclassify this question when the question text is changed and saved.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGray,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final questionText = questionController.text.trim();
                          final choiceA = aController.text.trim();
                          final choiceB = bController.text.trim();
                          final choiceC = cController.text.trim();
                          final choiceD = dController.text.trim();

                          if (questionText.isEmpty ||
                              choiceA.isEmpty ||
                              choiceB.isEmpty ||
                              choiceC.isEmpty ||
                              choiceD.isEmpty) {
                            _showMessage(
                              'Complete all question fields.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final questionId = _toInt(question?['id']);
                            late final Map<String, dynamic> savedQuestion;

                            if (questionId == null) {
                              savedQuestion = await InstructorService.createQuestion(
                                token: widget.token,
                                testId: testId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                              );
                            } else {
                              savedQuestion = await InstructorService.updateQuestion(
                                token: widget.token,
                                questionId: questionId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                order: _toInt(question?['order']),
                              );
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            // Refresh while the dialog is still mounted. This avoids
                            // calling the dialog's StateSetter after Navigator.pop().
                            await _loadTestDetails(testId, force: true);

                            if (!mounted || !dialogContext.mounted) return;

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            final detectedLevel =
                                savedQuestion['bloom_level']?.toString().trim();
                            final detectedConfidence =
                                _toInt(savedQuestion['bloom_confidence']);

                            Navigator.of(dialogContext).pop();

                            if (!mounted) return;

                            final detectedMessage =
                                detectedLevel != null && detectedLevel.isNotEmpty
                                    ? ' Detected: ${_formatBloomLevel(detectedLevel)}${detectedConfidence != null ? ' ($detectedConfidence%)' : ''}.'
                                    : '';

                            _showMessage(
                              questionId == null
                                  ? 'Question added successfully.$detectedMessage'
                                  : 'Question updated successfully.$detectedMessage',
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                saving = false;
                              });
                            }

                            if (mounted) {
                              _showMessage(_cleanError(e), isError: true);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          question == null ? 'Add Question' : 'Save Changes',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    questionController.dispose();
    aController.dispose();
    bController.dispose();
    cController.dispose();
    dController.dispose();
  }




  // =========================================================
  // DELETE QUESTION
  // =========================================================




  // =========================================================
  // CREATE BATCH
  // =========================================================




  // =========================================================
  // EDIT BATCH
  // =========================================================

  Future<void> _showEditScheduleDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    await _showScheduleEditorDialog(
      testId: testId,
      title: 'Edit Batch',
      schedule: schedule,
    );
  }

  Future<void> _showScheduleEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? schedule,
  }) async {
    DateTime? scheduleDate = _tryParseDate(schedule?['schedule_date']);
    TimeOfDay? startTime = _tryParseTime(schedule?['start_time']);
    TimeOfDay? endTime = _tryParseTime(schedule?['end_time']);
    final capacityController = TextEditingController(
      text: schedule?['capacity']?.toString() ?? '30',
    );
    bool isActive = schedule?['is_active'] != false;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: scheduleDate ?? DateTime.now(),
                                  firstDate: DateTime(2025),
                                  lastDate: DateTime(2035),
                                );

                                if (picked != null) {
                                  setDialogState(() {
                                    scheduleDate = picked;
                                  });
                                }
                              },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          scheduleDate == null
                              ? 'Schedule Date'
                              : _formatPickerDate(scheduleDate!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          startTime ??
                                          const TimeOfDay(hour: 8, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        startTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              startTime == null
                                  ? 'Start Time'
                                  : startTime!.format(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          endTime ??
                                          const TimeOfDay(hour: 10, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        endTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              endTime == null
                                  ? 'End Time'
                                  : endTime!.format(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: capacityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Capacity'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: isActive,
                      onChanged: saving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isActive = value;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (scheduleDate == null ||
                              startTime == null ||
                              endTime == null ||
                              capacity == null ||
                              capacity <= 0) {
                            _showMessage(
                              'Complete the batch details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          if (_minutesOfDay(endTime!) <=
                              _minutesOfDay(startTime!)) {
                            _showMessage(
                              'End time must be later than start time.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final scheduleId = _toInt(schedule?['id']);

                            if (scheduleId == null) {
                              await InstructorService.createTestSchedule(
                                token: widget.token,
                                testId: testId,
                                scheduleDate: scheduleDate!,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            } else {
                              await InstructorService.updateTestSchedule(
                                token: widget.token,
                                scheduleId: scheduleId,
                                scheduleDate: scheduleDate,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              scheduleId == null
                                  ? 'Batch created successfully.'
                                  : 'Batch updated successfully.',
                            );

                            await _loadTestDetails(testId, force: true);

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  // =========================================================
  // DELETE BATCH
  // =========================================================




  // =========================================================
  // BATCH STUDENTS
  // =========================================================

  Future<void> _showBatchStudentsDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    final scheduleId = _toInt(schedule['id']);

    if (scheduleId == null) return;

    List<Map<String, dynamic>> available = [];
    List<Map<String, dynamic>> participants = [];
    final selectedIds = <int>{};
    bool loading = true;
    bool saving = false;

    Future<void> loadData(void Function(void Function()) setDialogState) async {
      try {
        final results = await Future.wait([
          InstructorService.getBatchAvailableStudents(
            token: widget.token,
            scheduleId: scheduleId,
          ),
          InstructorService.getBatchParticipants(
            token: widget.token,
            scheduleId: scheduleId,
          ),
        ]);

        setDialogState(() {
          available = List<Map<String, dynamic>>.from(results[0]);
          participants = List<Map<String, dynamic>>.from(results[1]);
          selectedIds.clear();
          loading = false;
        });
      } catch (e) {
        setDialogState(() {
          loading = false;
        });
        _showMessage(_cleanError(e), isError: true);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (loading && available.isEmpty && participants.isEmpty) {
              Future.microtask(() => loadData(setDialogState));
            }

            final selectable = available.where((student) {
              final alreadyAssigned = student['already_assigned'] == true;
              final assignedHere = student['assigned_to_this_batch'] == true;
              return !alreadyAssigned || assignedHere;
            }).toList();

            return AlertDialog(
              title: const Text('Batch Students'),
              content: SizedBox(
                width: 760,
                height: 560,
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Available Enrolled Students',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: selectable.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No available enrolled students.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: selectable.length,
                                          itemBuilder: (context, index) {
                                            final student = selectable[index];
                                            final id = _toInt(student['id']);
                                            if (id == null) {
                                              return const SizedBox();
                                            }

                                            final assignedHere =
                                                student['assigned_to_this_batch'] ==
                                                true;

                                            return CheckboxListTile(
                                              dense: true,
                                              value: assignedHere
                                                  ? true
                                                  : selectedIds.contains(id),
                                              onChanged: assignedHere
                                                  ? null
                                                  : (checked) {
                                                      setDialogState(() {
                                                        if (checked == true) {
                                                          selectedIds.add(id);
                                                        } else {
                                                          selectedIds.remove(
                                                            id,
                                                          );
                                                        }
                                                      });
                                                    },
                                              title: Text(
                                                student['full_name']
                                                        ?.toString() ??
                                                    student['username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                assignedHere
                                                    ? 'Already in this batch'
                                                    : student['email']
                                                              ?.toString() ??
                                                          '',
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const VerticalDivider(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Students in Batch (${participants.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: participants.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No students assigned yet.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: participants.length,
                                          itemBuilder: (context, index) {
                                            final participant =
                                                participants[index];
                                            final studentId = _toInt(
                                              participant['student'],
                                            );

                                            return ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(
                                                participant['student_name']
                                                        ?.toString() ??
                                                    participant['student_username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                participant['student_email']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              trailing: studentId == null
                                                  ? null
                                                  : Wrap(
                                                      spacing: 2,
                                                      children: [
                                                        IconButton(
                                                          tooltip:
                                                              'Remove from Batch',
                                                          onPressed: () async {
                                                            try {
                                                              await InstructorService.removeStudentFromBatch(
                                                                token: widget
                                                                    .token,
                                                                scheduleId:
                                                                    scheduleId,
                                                                studentId:
                                                                    studentId,
                                                              );
                                                              await loadData(
                                                                setDialogState,
                                                              );
                                                              await _loadTestDetails(
                                                                testId,
                                                                force: true,
                                                              );
                                                            } catch (e) {
                                                              _showMessage(
                                                                _cleanError(e),
                                                                isError: true,
                                                              );
                                                            }
                                                          },
                                                          icon: const Icon(
                                                            Icons.close,
                                                            color:
                                                                AppColors.error,
                                                            size: 19,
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
                          ),
                        ],
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty || saving
                      ? null
                      : () async {
                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.addStudentsToBatch(
                              token: widget.token,
                              scheduleId: scheduleId,
                              studentIds: selectedIds.toList(),
                            );

                            await loadData(setDialogState);
                            await _loadTestDetails(testId, force: true);

                            if (!mounted) return;
                            _showMessage(
                              'Students added to batch successfully.',
                            );
                          } catch (e) {
                            _showMessage(_cleanError(e), isError: true);
                          } finally {
                            setDialogState(() {
                              saving = false;
                            });
                          }
                        },
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Add Selected'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // GENERATE SINGLE / BATCH PAPER
  // =========================================================







  // =========================================================
  // DELETE TEST
  // =========================================================




  // =========================================================
  // TEST HELPERS
  // =========================================================

  DateTime? _tryParseDate(dynamic value) {
    if (value == null) return null;

    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _tryParseTime(dynamic value) {
    if (value == null) return null;

    final text = value.toString();
    final parts = text.split(':');

    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return TimeOfDay(hour: hour, minute: minute);
  }










  // =========================================================
  // SETTINGS
  // =========================================================




  // =========================================================
  // FORMATTERS
  // =========================================================










  // =========================================================
  // HELPERS
  // =========================================================

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '');
  }








) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),

        backgroundColor: isError ? AppColors.error : AppColors.primaryStart,
      ),
    );
  }







  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      height: 110,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Text(title, style: const TextStyle(color: AppColors.textGray)),

                const SizedBox(height: 7),

                Text(
                  value,

                  style: const TextStyle(
                    fontSize: 24,

                    fontWeight: FontWeight.bold,

                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),

          Icon(icon, size: 32, color: AppColors.primaryStart),
        ],
      ),
    );
  }


) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 18,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 16),

          child,
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(8),
      ),

      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.textGray),

          const SizedBox(height: 12),

          Text(
            title,

            style: const TextStyle(
              fontWeight: FontWeight.w600,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            subtitle,

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LOGOUT
  // =========================================================



}
