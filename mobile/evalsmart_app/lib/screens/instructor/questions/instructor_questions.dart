part of '../instructor_dashboard.dart';

extension _InstructorQuestionsActions on _InstructorDashboardState {
  Widget _buildExpandedSections(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final sections = _sectionsByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Sections',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: () {
                _showAddSectionDialog(testId);
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Section'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (sections.isEmpty)
          _emptyState(
            icon: Icons.view_list_outlined,
            title: 'No sections yet',
            subtitle: 'Add sections to organize the test questions.',
          )
        else
          ...sections.map((section) {
            final sectionId = _toInt(section['id']);

            final title = section['title']?.toString() ?? 'Untitled Section';

            final instructions = section['instructions']?.toString() ?? '';

            final questionCount = _toInt(section['question_count']) ?? 0;

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          '$questionCount question(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        if (instructions.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            instructions,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (sectionId != null)
                    PopupMenuButton<String>(
                      tooltip: 'Section Actions',
                      onSelected: (value) {
                        if (value == 'assign') {
                          _showAssignSectionDialog(testId, section);
                        } else if (value == 'edit') {
                          _showEditSectionDialog(testId, section);
                        } else if (value == 'delete') {
                          _deleteSection(testId, sectionId, title);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'assign',
                          child: Text('Assign Questions'),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit Section'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete Section'),
                        ),
                      ],
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showAddSectionDialog(int testId) async {
    final titleController = TextEditingController();

    final instructionsController = TextEditingController();

    final orderController = TextEditingController(text: '1');

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Section'),

              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Section Title',
                        hintText: 'Example: Mathematics',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: instructionsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Instructions',
                        hintText: 'Example: Solve each item carefully.',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: orderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Section Order',
                        hintText: '1',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a section title.',
                              isError: true,
                            );
                            return;
                          }

                          if (order == null || order <= 0) {
                            _showMessage(
                              'Please enter a valid section order.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.createAcademicTestSection(
                              token: widget.token,
                              testId: testId,
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Section added successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Saving...' : 'Add Section'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _showAssignSectionDialog(int testId, dynamic section) async {
    final sectionId = _toInt(section['id']);

    if (sectionId == null) {
      _showMessage('Invalid section.', isError: true);
      return;
    }

    final startController = TextEditingController();

    final endController = TextEditingController();

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Assign Questions - '
                '${section['title'] ?? 'Section'}',
              ),

              content: SizedBox(
                width: 450,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: startController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Start Item',
                        hintText: '1',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: endController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'End Item',
                        hintText: '25',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final startItem = int.tryParse(
                            startController.text.trim(),
                          );

                          final endItem = int.tryParse(
                            endController.text.trim(),
                          );

                          if (startItem == null ||
                              endItem == null ||
                              startItem <= 0 ||
                              endItem <= 0 ||
                              endItem < startItem) {
                            _showMessage(
                              'Please enter a valid item range.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.assignQuestionsToAcademicSection(
                              token: widget.token,
                              sectionId: sectionId,
                              startItem: startItem,
                              endItem: endItem,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Questions assigned successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Assigning...' : 'Assign'),
                ),
              ],
            );
          },
        );
      },
    );

    startController.dispose();
    endController.dispose();
  }

  Future<void> _showEditSectionDialog(int testId, dynamic section) async {
    final sectionId = _toInt(section['id']);

    if (sectionId == null) {
      _showMessage('Invalid section.', isError: true);
      return;
    }

    final titleController = TextEditingController(
      text: section['title']?.toString() ?? '',
    );

    final instructionsController = TextEditingController(
      text: section['instructions']?.toString() ?? '',
    );

    final orderController = TextEditingController(
      text: section['order']?.toString() ?? '1',
    );

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Section'),

              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Section Title',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: instructionsController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Instructions',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: orderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Section Order',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a section title.',
                              isError: true,
                            );
                            return;
                          }

                          if (order == null || order <= 0) {
                            _showMessage(
                              'Please enter a valid section order.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.updateAcademicTestSection(
                              token: widget.token,
                              sectionId: sectionId,
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadTestDetails(testId, force: true);

                            _showMessage('Section updated successfully.');
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(saving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _deleteSection(int testId, int sectionId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Section'),
          content: Text('Are you sure you want to delete "$title"?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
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

    if (confirmed != true) {
      return;
    }

    try {
      await InstructorService.deleteAcademicTestSection(
        token: widget.token,
        sectionId: sectionId,
      );

      if (!mounted) {
        return;
      }

      await _loadTestDetails(testId, force: true);

      _showMessage('Section deleted successfully.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Widget _buildExpandedQuestions(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) return const SizedBox();

    final questions = _questionsByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Questions',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _replaceQuestionnaire(testId),
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Replace .txt'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _showAddQuestionDialog(testId),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Question'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (questions.isEmpty)
          _emptyState(
            icon: Icons.quiz_outlined,
            title: 'No questions',
            subtitle: 'Upload a .txt questionnaire or add a question manually.',
          )
        else
          ...questions.map(
            (question) => _academicQuestionCard(testId, question),
          ),
      ],
    );
  }

  Widget _academicQuestionCard(int testId, Map<String, dynamic> question) {
    final questionId = _toInt(question['id']);
    final order = question['order']?.toString() ?? '';
    final text = question['question_text']?.toString() ?? '';
    final answer = question['correct_answer']?.toString() ?? '';
    final bloomLevel =
        question['bloom_level']?.toString().trim().toUpperCase() ?? 'REMEMBER';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '$order. $text',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (questionId != null) ...[
                IconButton(
                  tooltip: 'Edit Question',
                  onPressed: () => _showEditQuestionDialog(testId, question),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Delete Question',
                  onPressed: () => _deleteQuestion(testId, questionId),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                    size: 19,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text('A. ${question['choice_a'] ?? ''}'),
          const SizedBox(height: 4),
          Text('B. ${question['choice_b'] ?? ''}'),
          const SizedBox(height: 4),
          Text('C. ${question['choice_c'] ?? ''}'),
          const SizedBox(height: 4),
          Text('D. ${question['choice_d'] ?? ''}'),
          const SizedBox(height: 8),
          Text(
            'Correct Answer: $answer',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primaryStart,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bloom Level: ${_formatBloomLevel(bloomLevel)}'
            '${_toInt(question['bloom_confidence']) != null ? ' • ${_toInt(question['bloom_confidence'])}% confidence' : ''}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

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

  Future<void> _showAddQuestionDialog(int testId) async {
    await _showQuestionEditorDialog(testId: testId, title: 'Add Question');
  }

  Future<void> _loadTestSections(int testId) async {
    try {
      final sections = await InstructorService.getAcademicTestSections(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;

      setState(() {
        _sectionsByTest[testId] = sections;
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _deleteQuestion(int testId, int questionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: const Text('Are you sure you want to delete this question?'),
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
      await InstructorService.deleteQuestion(
        token: widget.token,
        questionId: questionId,
      );

      if (!mounted) return;

      _showMessage('Question deleted.');
      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Widget _sectionCard({required String title, required Widget child}

}
