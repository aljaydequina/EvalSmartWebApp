part of '../instructor_dashboard.dart';

extension _InstructorBloomActions on _InstructorDashboardState {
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
  // =========================================================
  // BLOOM'S TAXONOMY TRACKER
  // =========================================================

  Widget _buildBloomTracker(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final tracker = _bloomBlueprintByTest[testId];

    if (tracker == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: const Text(
          'Bloom taxonomy tracker is loading.',
          style: TextStyle(color: AppColors.textGray),
        ),
      );
    }

    final levelsRaw = tracker['levels'];
    final levels = levelsRaw is List
        ? levelsRaw
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
        : <Map<String, dynamic>>[];

    final totalTarget = _toInt(tracker['total_target']) ?? 0;
    final totalActual = _toInt(tracker['total_actual']) ?? 0;
    final remainingTotal = _toInt(tracker['remaining_total']) ?? 0;
    final isComplete = tracker['is_complete'] == true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Bloom's Taxonomy Progress",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Set the planned number of questions for each cognitive level.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showBloomTargetsDialog(testId),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Edit Targets'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: levels.map((level) {
              final label =
                  level['bloom_label']?.toString() ??
                  _formatBloomLevel(
                    level['bloom_level']?.toString() ?? '',
                  );
              final target = _toInt(level['target_count']) ?? 0;
              final actual = _toInt(level['actual_count']) ?? 0;
              final remaining = _toInt(level['remaining_count']) ?? 0;
              final complete = level['is_complete'] == true;

              return Container(
                width: 205,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: complete
                        ? const Color(0xFFB9DEC5)
                        : const Color(0xFFE3E7EF),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Icon(
                          complete
                              ? Icons.check_circle_outline
                              : Icons.pending_outlined,
                          size: 18,
                          color: complete
                              ? const Color(0xFF2E7D32)
                              : AppColors.textGray,
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '$actual / $target questions',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryStart,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      target == 0
                          ? 'No target set'
                          : remaining == 0
                              ? 'Target reached'
                              : '$remaining remaining',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total: $totalActual / $totalTarget questions',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Text(
                  totalTarget == 0
                      ? 'Set targets first'
                      : isComplete
                          ? 'Complete'
                          : '$remainingTotal remaining',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isComplete
                        ? const Color(0xFF2E7D32)
                        : AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBloomTargetsDialog(int testId) async {
    final tracker = _bloomBlueprintByTest[testId];

    const bloomLevels = <String>[
      'REMEMBER',
      'UNDERSTAND',
      'APPLY',
      'ANALYZE',
      'EVALUATE',
      'CREATE',
    ];

    final currentTargets = <String, int>{
      for (final level in bloomLevels) level: 0,
    };

    final levelsRaw = tracker?['levels'];
    if (levelsRaw is List) {
      for (final raw in levelsRaw) {
        if (raw is! Map) {
          continue;
        }

        final item = Map<String, dynamic>.from(raw);
        final level = item['bloom_level']?.toString().toUpperCase();

        if (level != null && currentTargets.containsKey(level)) {
          currentTargets[level] = _toInt(item['target_count']) ?? 0;
        }
      }
    }

    final controllers = <String, TextEditingController>{
      for (final level in bloomLevels)
        level: TextEditingController(
          text: currentTargets[level].toString(),
        ),
    };

    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Set Bloom's Taxonomy Targets"),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Enter the planned number of questions for each Bloom level.',
                        style: TextStyle(
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...bloomLevels.map((level) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: controllers[level],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: _formatBloomLevel(level),
                              hintText: '0',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final targets = <String, int>{};

                          for (final level in bloomLevels) {
                            final raw =
                                controllers[level]?.text.trim() ?? '';
                            final value = int.tryParse(raw);

                            if (value == null || value < 0) {
                              _showMessage(
                                'Enter a valid non-negative target for ${_formatBloomLevel(level)}.',
                                isError: true,
                              );
                              return;
                            }

                            targets[level] = value;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final updated =
                                await InstructorService.saveBloomBlueprint(
                              token: widget.token,
                              testId: testId,
                              targets: targets,
                            );

                            if (!mounted) {
                              return;
                            }

                            setState(() {
                              _bloomBlueprintByTest[testId] =
                                  Map<String, dynamic>.from(updated);
                            });

                            Navigator.pop(dialogContext);

                            _showMessage(
                              "Bloom's Taxonomy targets saved successfully.",
                            );
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(
                              _cleanError(e),
                              isError: true,
                            );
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
                      : const Text('Save Targets'),
                ),
              ],
            );
          },
        );
      },
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  // =========================================================
  // EXPANDED QUESTIONS
  // =========================================================

}
