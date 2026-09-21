part of '../instructor_dashboard.dart';

extension _InstructorExamsActions on _InstructorDashboardState {
  Future<void> _loadTests(int subjectId) async {
    if (_isLoadingTests) {
      return;
    }

    setState(() {
      _isLoadingTests = true;
    });

    try {
      final tests = await InstructorService.getTests(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _tests = tests;
        _isLoadingTests = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingTests = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  Widget _buildTests(Map<String, dynamic> subject) {
    final subjectId = _toInt(subject['id']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tests',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Create tests, manage questions, batches, and generate OMR papers.',
                    style: TextStyle(color: AppColors.textGray),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Refresh Tests',
              onPressed: subjectId == null
                  ? null
                  : () async {
                      _questionsByTest.clear();
                      _sectionsByTest.clear();
                      _schedulesByTest.clear();
                      await _loadTests(subjectId);
                    },
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _showAddTestDialog(subject),
              icon: const Icon(Icons.add),
              label: const Text('Add Test'),
            ),
          ],
        ),
        const SizedBox(height: 25),
        if (_isLoadingTests)
          const Center(child: CircularProgressIndicator())
        else if (_tests.isEmpty)
          _emptyState(
            icon: Icons.assignment_outlined,
            title: 'No tests yet',
            subtitle: 'Click Add Test to create your first test.',
          )
        else
          ..._tests.map(_testCard),
      ],
    );
  }

  // =========================================================
  // LOAD TEST QUESTIONS + SCHEDULES
  // =========================================================

  Future<void> _loadTestDetails(int testId, {bool force = false}) async {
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

  Widget _testCard(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);
    final title = test['title']?.toString() ?? 'Untitled Test';
    final description = test['description']?.toString() ?? '';
    final score = test['qualifying_score']?.toString() ?? '0';
    final questionCount = test['question_count']?.toString() ?? '0';
    final scheduleCount = test['schedule_count']?.toString() ?? '0';
    final examMode = test['exam_mode']?.toString() ?? 'REGULAR';
    final startDate = test['start_date']?.toString();
    final endDate = test['end_date']?.toString();

    if (testId == null) {
      return const SizedBox();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: ExpansionTile(
        onExpansionChanged: (expanded) {
          if (expanded) {
            _loadTestDetails(testId);
          }
        },
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryStart.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.assignment_outlined,
            color: AppColors.primaryStart,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (description.isNotEmpty) ...[
                Text(
                  description,
                  style: const TextStyle(color: AppColors.textGray),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 14,
                runSpacing: 7,
                children: [
                  _miniInfo(
                    examMode == 'BOARD_PRACTICE'
                        ? Icons.workspace_premium_outlined
                        : Icons.school_outlined,
                    examMode == 'BOARD_PRACTICE'
                        ? 'Board Exam Practice'
                        : 'Regular Exam',
                  ),
                  _miniInfo(
                    Icons.check_circle_outline,
                    'Qualifying Score: $score',
                  ),
                  _miniInfo(Icons.quiz_outlined, '$questionCount Questions'),
                  _miniInfo(Icons.schedule_outlined, '$scheduleCount Batches'),
                  if (startDate != null)
                    _miniInfo(
                      Icons.calendar_today_outlined,
                      'Start: ${_formatDateOnly(startDate)}',
                    ),
                  if (endDate != null)
                    _miniInfo(
                      Icons.event_outlined,
                      'End: ${_formatDateOnly(endDate)}',
                    ),
                ],
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Test Actions',
          onSelected: (value) {
            if (value == 'edit') {
              _showEditTestDialog(test);
            } else if (value == 'replace') {
              _replaceQuestionnaire(testId);
            } else if (value == 'delete') {
              _deleteTest(testId, title);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Edit Test'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'replace',
              child: Row(
                children: [
                  Icon(Icons.upload_file_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Replace Questionnaire'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 18),
                  SizedBox(width: 10),
                  Text('Delete Test'),
                ],
              ),
            ),
          ],
        ),
        children: [
          const Divider(),

          if (_loadingTestDetails.contains(testId))
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      _generateTestPaper(testId);
                    },
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Generate Paper'),
                  ),

                  OutlinedButton.icon(
                    onPressed: () {
                      _printTestPaper(testId);
                    },
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print Directly'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            _buildExpandedSections(test),

            const SizedBox(height: 22),

            if (examMode == 'BOARD_PRACTICE') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryStart.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primaryStart.withValues(alpha: 0.18),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.primaryStart,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Board Exam Practice uses the Bloom's Taxonomy blueprint to balance the practice set. Complete the targets before final paper generation.",
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            _buildBloomTracker(test),

            const SizedBox(height: 22),

            _buildExpandedQuestions(test),

            const SizedBox(height: 22),

            _buildExpandedSchedules(test),
          ],
        ],
      ),
    );
  }

  Widget _miniInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textGray),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
      ],
    );
  }

  Future<void> _showAddTestDialog(Map<String, dynamic> subject) async {
    final subjectId = _toInt(subject['id']);

    if (subjectId == null) {
      _showMessage('Invalid subject.', isError: true);
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final scoreController = TextEditingController(text: '50');

    DateTime? startDate;
    DateTime? endDate;
    String examMode = 'REGULAR';
    PlatformFile? questionsFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: examMode,
                        decoration: const InputDecoration(
                          labelText: 'Exam Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'REGULAR',
                            child: Text('Regular Exam'),
                          ),
                          DropdownMenuItem(
                            value: 'BOARD_PRACTICE',
                            child: Text('Board Exam Practice'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    examMode = value;
                                  });
                                }
                              },
                      ),
                      if (examMode == 'BOARD_PRACTICE') ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryStart.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Board Exam Practice enables Question Bank reuse and Bloom's Taxonomy blueprint tracking.",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      questionsFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            questionsFile == null
                                ? 'Attach Questions File (.txt)'
                                : questionsFile!.name,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a test title.',
                              isError: true,
                            );
                            return;
                          }

                          if (score == null || score < 0) {
                            _showMessage(
                              'Please enter a valid qualifying score.',
                              isError: true,
                            );
                            return;
                          }

                          if (startDate != null &&
                              endDate != null &&
                              endDate!.isBefore(startDate!)) {
                            _showMessage(
                              'End date cannot be earlier than start date.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final test = await InstructorService.createTest(
                              token: widget.token,
                              subjectId: subjectId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              examMode: examMode,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            final testId = _toInt(test['id']);

                            if (testId != null && questionsFile != null) {
                              final bytes = questionsFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: questionsFile!.name,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              questionsFile == null
                                  ? 'Test created successfully.'
                                  : 'Test and questionnaire created successfully.',
                            );

                            await _loadTests(subjectId);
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
                      : const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // EDIT TEST + OPTIONAL REPLACE QUESTIONNAIRE
  // =========================================================

  Future<void> _showEditTestDialog(Map<String, dynamic> test) async {
    final testId = _toInt(test['id']);

    if (testId == null) return;

    final titleController = TextEditingController(
      text: test['title']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: test['description']?.toString() ?? '',
    );
    final scoreController = TextEditingController(
      text: test['qualifying_score']?.toString() ?? '50',
    );

    DateTime? startDate = _tryParseDate(test['start_date']);
    DateTime? endDate = _tryParseDate(test['end_date']);
    String examMode = test['exam_mode']?.toString() ?? 'REGULAR';
    PlatformFile? replacementFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: examMode,
                        decoration: const InputDecoration(
                          labelText: 'Exam Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'REGULAR',
                            child: Text('Regular Exam'),
                          ),
                          DropdownMenuItem(
                            value: 'BOARD_PRACTICE',
                            child: Text('Board Exam Practice'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    examMode = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      replacementFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            replacementFile == null
                                ? 'Replace Questions File (.txt)'
                                : replacementFile!.name,
                          ),
                        ),
                      ),
                      if (replacementFile != null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'The new file will replace all existing questions in this test.',
                          style: TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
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
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty || score == null || score < 0) {
                            _showMessage(
                              'Please complete the test details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.updateTest(
                              token: widget.token,
                              testId: testId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              examMode: examMode,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            if (replacementFile != null) {
                              final bytes = replacementFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: replacementFile!.name,
                              );
                            }

                            final subjectId = _toInt(_selectedSubject?['id']);

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage('Test updated successfully.');

                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            await _loadTestDetails(testId, force: true);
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
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // REPLACE QUESTIONNAIRE ONLY
  // =========================================================

  Future<void> _replaceQuestionnaire(int testId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;

    if (file.bytes == null) {
      _showMessage('Unable to read selected file.', isError: true);
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Replace Questionnaire?'),
          content: const Text(
            'Uploading this file will replace all existing questions for this test.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Replace'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.uploadTestQuestions(
        token: widget.token,
        testId: testId,
        bytes: file.bytes!,
        filename: file.name,
      );

      if (!mounted) return;

      _showMessage('Questionnaire replaced successfully.');

      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // ADD QUESTION
  // =========================================================

  Future<void> _generateTestPaper(int testId) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;

      downloadPdf(pdfBytes, 'academic_test_${testId}_paper.pdf');

      _showMessage('Test paper generated successfully.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _printTestPaper(int testId) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) {
        return;
      }

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'academic_test_${testId}_paper.pdf',
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // DELETE TEST
  // =========================================================

  Future<void> _deleteTest(int testId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Test'),
          content: Text(
            'Delete "$title"? All questions, batches, and assignments under this test will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteTest(token: widget.token, testId: testId);

      if (!mounted) return;

      _questionsByTest.remove(testId);
      _schedulesByTest.remove(testId);

      _showMessage('Test deleted.');

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST HELPERS
  // =========================================================

}
