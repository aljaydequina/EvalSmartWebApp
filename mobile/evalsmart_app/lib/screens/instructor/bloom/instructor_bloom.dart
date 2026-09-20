part of '../instructor_dashboard.dart';

extension _InstructorBloomActions on _InstructorDashboardState {
  Widget _buildExpandedSections(
    Map<String, dynamic> test,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);
    const softMaroon =
        Color(0xFFF8E8EC);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);

    final testId =
        _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final sections =
        _sectionsByTest[testId] ??
        [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          12,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .view_list_rounded,
                  color:
                      primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sections',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Organize the test questions into clear sections.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  _showAddSectionDialog(
                    testId,
                  );
                },
                icon: const Icon(
                  Icons.add_rounded,
                  size: 17,
                ),
                label:
                    const Text(
                  'Add Section',
                ),
                style:
                    ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor:
                      primaryMaroon,
                  foregroundColor:
                      Colors.white,
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                      9,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          if (sections.isEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 16,
                vertical: 28,
              ),
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFFAFAFB,
                ),
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons
                        .view_list_outlined,
                    color:
                        Color(
                      0xFF98A2B3,
                    ),
                    size: 28,
                  ),
                  SizedBox(
                    height: 8,
                  ),
                  Text(
                    'No sections yet',
                    style: TextStyle(
                      color:
                          darkText,
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  SizedBox(
                    height: 3,
                  ),
                  Text(
                    'Add a section to organize the test questions.',
                    textAlign:
                        TextAlign.center,
                    style: TextStyle(
                      color:
                          mutedText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            )
          else
            ...sections.map(
              (section) {
                final sectionId =
                    _toInt(
                  section['id'],
                );

                final title =
                    section['title']
                            ?.toString() ??
                        'Untitled Section';

                final instructions =
                    section[
                                'instructions']
                            ?.toString() ??
                        '';

                final questionCount =
                    _toInt(
                      section[
                          'question_count'],
                    ) ??
                    0;

                return Container(
                  width:
                      double.infinity,
                  margin:
                      const EdgeInsets
                          .only(
                    bottom: 9,
                  ),
                  padding:
                      const EdgeInsets
                          .all(
                    14,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        const Color(
                      0xFFFAFAFB,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                    border:
                        Border.all(
                      color:
                          const Color(
                        0xFFEAECF0,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration:
                            BoxDecoration(
                          color:
                              softMaroon,
                          borderRadius:
                              BorderRadius.circular(
                            8,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .segment_rounded,
                          color:
                              primaryMaroon,
                          size: 17,
                        ),
                      ),
                      const SizedBox(
                        width: 11,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              title,
                              style:
                                  const TextStyle(
                                color:
                                    darkText,
                                fontSize:
                                    12,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Wrap(
                              spacing: 7,
                              runSpacing: 5,
                              children: [
                                Container(
                                  padding:
                                      const EdgeInsets
                                          .symmetric(
                                    horizontal:
                                        7,
                                    vertical:
                                        4,
                                  ),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(
                                      20,
                                    ),
                                    border:
                                        Border.all(
                                      color:
                                          border,
                                    ),
                                  ),
                                  child: Text(
                                    '$questionCount question${questionCount == 1 ? '' : 's'}',
                                    style:
                                        const TextStyle(
                                      color:
                                          mutedText,
                                      fontSize:
                                          9,
                                      fontWeight:
                                          FontWeight
                                              .w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (instructions
                                .isNotEmpty) ...[
                              const SizedBox(
                                height: 7,
                              ),
                              Text(
                                instructions,
                                style:
                                    const TextStyle(
                                  color:
                                      mutedText,
                                  fontSize:
                                      10,
                                  height:
                                      1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (sectionId !=
                          null)
                        PopupMenuButton<
                            String>(
                          tooltip:
                              'Section Actions',
                          color:
                              Colors.white,
                          onSelected:
                              (value) {
                            if (value ==
                                'assign') {
                              _showAssignSectionDialog(
                                testId,
                                section,
                              );
                            } else if (
                              value ==
                                  'edit'
                            ) {
                              _showEditSectionDialog(
                                testId,
                                section,
                              );
                            } else if (
                              value ==
                                  'delete'
                            ) {
                              _deleteSection(
                                testId,
                                sectionId,
                                title,
                              );
                            }
                          },
                          itemBuilder:
                              (context) =>
                                  const [
                            PopupMenuItem(
                              value:
                                  'assign',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons
                                        .playlist_add_check_rounded,
                                    size:
                                        18,
                                  ),
                                  SizedBox(
                                    width:
                                        10,
                                  ),
                                  Text(
                                    'Assign Questions',
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value:
                                  'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons
                                        .edit_outlined,
                                    size:
                                        18,
                                  ),
                                  SizedBox(
                                    width:
                                        10,
                                  ),
                                  Text(
                                    'Edit Section',
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value:
                                  'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons
                                        .delete_outline,
                                    size:
                                        18,
                                    color:
                                        Color(
                                      0xFFDC2626,
                                    ),
                                  ),
                                  SizedBox(
                                    width:
                                        10,
                                  ),
                                  Text(
                                    'Delete Section',
                                    style:
                                        TextStyle(
                                      color:
                                          Color(
                                        0xFFDC2626,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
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

  Widget _buildBloomTracker(
    Map<String, dynamic> test,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);
    const softMaroon =
        Color(0xFFF8E8EC);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);
    const success =
        Color(0xFF15803D);
    const successSoft =
        Color(0xFFECFDF3);

    final testId =
        _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final tracker =
        _bloomBlueprintByTest[
            testId];

    if (tracker == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(
          18,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            12,
          ),
          border: Border.all(
            color: border,
          ),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child:
                  CircularProgressIndicator(
                strokeWidth: 2,
                color:
                    primaryMaroon,
              ),
            ),
            SizedBox(
              width: 10,
            ),
            Text(
              'Loading Bloom taxonomy progress...',
              style: TextStyle(
                color: mutedText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    final levelsRaw =
        tracker['levels'];

    final levels =
        levelsRaw is List
            ? levelsRaw
                .whereType<Map>()
                .map(
                  (item) =>
                      Map<String, dynamic>.from(
                    item,
                  ),
                )
                .toList()
            : <Map<String, dynamic>>[];

    final totalTarget =
        _toInt(
          tracker[
              'total_target'],
        ) ??
        0;

    final totalActual =
        _toInt(
          tracker[
              'total_actual'],
        ) ??
        0;

    final remainingTotal =
        _toInt(
          tracker[
              'remaining_total'],
        ) ??
        0;

    final isComplete =
        tracker[
                'is_complete'] ==
            true;

    final overallProgress =
        totalTarget <= 0
            ? 0.0
            : (totalActual /
                    totalTarget)
                .clamp(
              0.0,
              1.0,
            );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          12,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .account_tree_outlined,
                  color:
                      primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Bloom's Taxonomy Progress",
                      style: TextStyle(
                        color: darkText,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Track the planned and actual number of questions for each cognitive level.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  _showBloomTargetsDialog(
                    testId,
                  );
                },
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 17,
                ),
                label:
                    const Text(
                  'Edit Targets',
                ),
                style:
                    OutlinedButton.styleFrom(
                  foregroundColor:
                      primaryMaroon,
                  side:
                      const BorderSide(
                    color:
                        primaryMaroon,
                  ),
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                      9,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 17,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final width =
                  constraints.maxWidth;

              final columns =
                  width >= 1050
                      ? 3
                      : width >= 650
                          ? 2
                          : 1;

              const gap =
                  10.0;

              final cardWidth =
                  (width -
                          (gap *
                              (columns -
                                  1))) /
                      columns;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: levels.map(
                  (level) {
                    final label =
                        level['bloom_label']
                                ?.toString() ??
                            _formatBloomLevel(
                              level[
                                          'bloom_level']
                                      ?.toString() ??
                                  '',
                            );

                    final target =
                        _toInt(
                          level[
                              'target_count'],
                        ) ??
                        0;

                    final actual =
                        _toInt(
                          level[
                              'actual_count'],
                        ) ??
                        0;

                    final remaining =
                        _toInt(
                          level[
                              'remaining_count'],
                        ) ??
                        0;

                    final complete =
                        level[
                                'is_complete'] ==
                            true;

                    final progress =
                        target <= 0
                            ? 0.0
                            : (actual /
                                    target)
                                .clamp(
                              0.0,
                              1.0,
                            );

                    return SizedBox(
                      width:
                          cardWidth,
                      child:
                          Container(
                        padding:
                            const EdgeInsets
                                .all(
                          13,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              const Color(
                            0xFFFAFAFB,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            10,
                          ),
                          border:
                              Border.all(
                            color:
                                complete
                                    ? const Color(
                                        0xFFBBE4C9,
                                      )
                                    : const Color(
                                        0xFFEAECF0,
                                      ),
                          ),
                        ),
                        child:
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child:
                                      Text(
                                    label,
                                    style:
                                        const TextStyle(
                                      color:
                                          darkText,
                                      fontSize:
                                          11,
                                      fontWeight:
                                          FontWeight
                                              .w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 24,
                                  height:
                                      24,
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        complete
                                            ? successSoft
                                            : softMaroon,
                                    shape:
                                        BoxShape.circle,
                                  ),
                                  child:
                                      Icon(
                                    complete
                                        ? Icons
                                            .check_rounded
                                        : Icons
                                            .schedule_rounded,
                                    color:
                                        complete
                                            ? success
                                            : primaryMaroon,
                                    size:
                                        14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Text(
                              '$actual / $target questions',
                              style:
                                  const TextStyle(
                                color:
                                    primaryMaroon,
                                fontSize:
                                    14,
                                fontWeight:
                                    FontWeight
                                        .w800,
                              ),
                            ),
                            const SizedBox(
                              height: 8,
                            ),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                20,
                              ),
                              child:
                                  LinearProgressIndicator(
                                value:
                                    progress,
                                minHeight:
                                    6,
                                backgroundColor:
                                    const Color(
                                  0xFFEDEFF2,
                                ),
                                valueColor:
                                    AlwaysStoppedAnimation<
                                        Color>(
                                  complete
                                      ? success
                                      : primaryMaroon,
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 7,
                            ),
                            Text(
                              target == 0
                                  ? 'No target set'
                                  : remaining ==
                                          0
                                      ? 'Target reached'
                                      : '$remaining remaining',
                              style:
                                  const TextStyle(
                                color:
                                    mutedText,
                                fontSize:
                                    9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ).toList(),
              );
            },
          ),

          const SizedBox(
            height: 16,
          ),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.all(
              14,
            ),
            decoration:
                BoxDecoration(
              color:
                  const Color(
                0xFFFAFAFB,
              ),
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
              border: Border.all(
                color:
                    const Color(
                  0xFFEAECF0,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Overall Progress  •  $totalActual / $totalTarget questions',
                        style:
                            const TextStyle(
                          color:
                              darkText,
                          fontSize:
                              11,
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),
                    ),
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal:
                            9,
                        vertical:
                            5,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            isComplete
                                ? successSoft
                                : softMaroon,
                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),
                      child: Text(
                        totalTarget ==
                                0
                            ? 'SET TARGETS'
                            : isComplete
                                ? 'COMPLETE'
                                : '$remainingTotal LEFT',
                        style:
                            TextStyle(
                          color:
                              isComplete
                                  ? success
                                  : primaryMaroon,
                          fontSize:
                              8,
                          fontWeight:
                              FontWeight
                                  .w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 10,
                ),
                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                  child:
                      LinearProgressIndicator(
                    value:
                        overallProgress,
                    minHeight: 7,
                    backgroundColor:
                        const Color(
                      0xFFEDEFF2,
                    ),
                    valueColor:
                        AlwaysStoppedAnimation<
                            Color>(
                      isComplete
                          ? success
                          : primaryMaroon,
                    ),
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
