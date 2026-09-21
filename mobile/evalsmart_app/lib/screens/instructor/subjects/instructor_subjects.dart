part of '../instructor_dashboard.dart';

extension _InstructorSubjectsActions on _InstructorDashboardState {
  Future<void> _loadSubjects({bool showMainLoader = false}) async {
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

      await _loadDashboardTests(
        subjects,
      );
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

  Future<void> _loadDashboardTests(
    List<Map<String, dynamic>> subjects,
  ) async {
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoadingDashboardTests = true;
      _dashboardTestsError = null;
    });

    try {
      final futures = subjects.map(
        (subject) async {
          final subjectId =
              _toInt(
            subject['id'],
          );

          if (subjectId == null) {
            return <
                Map<String, dynamic>>[];
          }

          try {
            final tests =
                await InstructorService
                    .getTests(
              token: widget.token,
              subjectId: subjectId,
            );

            return tests.map(
              (test) {
                return <
                    String,
                    dynamic>{
                  ...test,
                  '_dashboard_subject':
                      subject,
                };
              },
            ).toList();
          } catch (_) {
            return <
                Map<String, dynamic>>[];
          }
        },
      ).toList();

      final results =
          await Future.wait(
        futures,
      );

      if (!mounted) {
        return;
      }

      final combined = <
          Map<String, dynamic>>[];

      for (final tests in results) {
        combined.addAll(
          tests,
        );
      }

      setState(() {
        _dashboardTests =
            combined;

        _isLoadingDashboardTests =
            false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _dashboardTests = [];

        _isLoadingDashboardTests =
            false;

        _dashboardTestsError =
            _cleanError(e);
      });
    }
  }

  void _refreshSelectedSubject() {
    final selected = _selectedSubject;

    if (selected == null) {
      return;
    }

    final selectedId = _toInt(selected['id']);

    if (selectedId == null) {
      return;
    }

    for (final subject in _subjects) {
      if (_toInt(subject['id']) == selectedId) {
        setState(() {
          _selectedSubject = subject;
        });

        return;
      }
    }
  }

  // =========================================================
  // OPEN SUBJECT
  // =========================================================

  void _openSubject(Map<String, dynamic> subject) {
    setState(() {
      _selectedSubject = subject;

      _selectedSubjectTab = 'Overview';

      _enrolledStudents = [];
      _availableStudents = [];
      _tests = [];
      _questionBank = [];
    });
  }

  // =========================================================
  // SELECT SUBJECT TAB
  // =========================================================

  void _selectSubjectTab(String tab) {
    setState(() {
      _selectedSubjectTab = tab;
    });

    final subjectId = _toInt(_selectedSubject?['id']);

    if (subjectId == null) {
      return;
    }

    if (tab == 'Students') {
      _loadEnrolledStudents(subjectId);
    }

    if (tab == 'Tests') {
      _loadTests(subjectId);
    }

    if (tab == 'Question Bank') {
      _loadQuestionBank(subjectId);
    }
  }

  // =========================================================
  // ENROLLED STUDENTS
  // =========================================================

  Future<void> _loadEnrolledStudents(int subjectId) async {
    if (_isLoadingEnrolledStudents) {
      return;
    }

    setState(() {
      _isLoadingEnrolledStudents = true;
    });

    try {
      final students = await InstructorService.getEnrolledStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _enrolledStudents = students;

        _isLoadingEnrolledStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingEnrolledStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // AVAILABLE STUDENTS
  // =========================================================

  Future<void> _loadAvailableStudents(int subjectId) async {
    setState(() {
      _isLoadingAvailableStudents = true;
    });

    try {
      final students = await InstructorService.getAvailableStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _availableStudents = students;

        _isLoadingAvailableStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingAvailableStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TESTS
  // =========================================================


  // =========================================================
  // CREATE SUBJECT
  // =========================================================

  Future<void> _showCreateSubjectDialog() async {
    final codeController = TextEditingController();
    final nameController = TextEditingController();

    const scheduleDayOptions = [
      ('MON', 'Mon'),
      ('TUE', 'Tue'),
      ('WED', 'Wed'),
      ('THU', 'Thu'),
      ('FRI', 'Fri'),
      ('SAT', 'Sat'),
    ];

    final selectedDays = <String>{};

    TimeOfDay? startTime;
    TimeOfDay? endTime;

    bool isCreating = false;
    String? dialogError;

    String apiTime(
      TimeOfDay value,
    ) {
      final hour =
          value.hour.toString().padLeft(
        2,
        '0',
      );

      final minute =
          value.minute.toString().padLeft(
        2,
        '0',
      );

      return '$hour:$minute:00';
    }

    String friendlyTime(
      TimeOfDay? value,
    ) {
      if (value == null) {
        return 'Select time';
      }

      final hour =
          value.hourOfPeriod == 0
              ? 12
              : value.hourOfPeriod;

      final minute =
          value.minute.toString().padLeft(
        2,
        '0',
      );

      final period =
          value.period == DayPeriod.am
              ? 'AM'
              : 'PM';

      return '$hour:$minute $period';
    }

    int minutesOfDay(
      TimeOfDay value,
    ) {
      return (
        value.hour * 60
        + value.minute
      );
    }

    String schedulePreview() {
      if (
        selectedDays.isEmpty ||
        startTime == null ||
        endTime == null
      ) {
        return (
          'Choose the class days, '
          'start time, and end time.'
        );
      }

      final labels = scheduleDayOptions
          .where(
            (item) =>
                selectedDays.contains(
              item.$1,
            ),
          )
          .map(
            (item) => item.$2,
          )
          .join(', ');

      return (
        '$labels • '
        '${friendlyTime(startTime)} - '
        '${friendlyTime(endTime)}'
      );
    }

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            Future<void> pickStartTime() async {
              final selected =
                  await showTimePicker(
                context: dialogContext,
                initialTime:
                    startTime ??
                    const TimeOfDay(
                      hour: 8,
                      minute: 0,
                    ),
              );

              if (
                selected != null &&
                dialogContext.mounted
              ) {
                setDialogState(() {
                  startTime = selected;

                  if (
                    endTime != null &&
                    minutesOfDay(endTime!) <=
                        minutesOfDay(
                          selected,
                        )
                  ) {
                    endTime = null;
                  }

                  dialogError = null;
                });
              }
            }

            Future<void> pickEndTime() async {
              final selected =
                  await showTimePicker(
                context: dialogContext,
                initialTime:
                    endTime ??
                    const TimeOfDay(
                      hour: 10,
                      minute: 0,
                    ),
              );

              if (
                selected != null &&
                dialogContext.mounted
              ) {
                setDialogState(() {
                  endTime = selected;
                  dialogError = null;
                });
              }
            }

            Future<void> submit() async {
              final code =
                  codeController.text.trim();

              final name =
                  nameController.text.trim();

              if (
                code.isEmpty ||
                name.isEmpty
              ) {
                setDialogState(() {
                  dialogError =
                      'Subject code and subject name are required.';
                });

                return;
              }

              if (selectedDays.isEmpty) {
                setDialogState(() {
                  dialogError =
                      'Select at least one class day.';
                });

                return;
              }

              if (
                startTime == null ||
                endTime == null
              ) {
                setDialogState(() {
                  dialogError =
                      'Select the class start and end time.';
                });

                return;
              }

              if (
                minutesOfDay(endTime!) <=
                minutesOfDay(startTime!)
              ) {
                setDialogState(() {
                  dialogError =
                      'End time must be later than start time.';
                });

                return;
              }

              final orderedDays =
                  scheduleDayOptions
                      .where(
                        (item) =>
                            selectedDays
                                .contains(
                          item.$1,
                        ),
                      )
                      .map(
                        (item) =>
                            item.$1,
                      )
                      .toList();

              setDialogState(() {
                isCreating = true;
                dialogError = null;
              });

              try {
                await InstructorService.createSubject(
                  token: widget.token,
                  code: code,
                  name: name,
                  scheduleDays:
                      orderedDays,
                  scheduleStartTime:
                      apiTime(
                    startTime!,
                  ),
                  scheduleEndTime:
                      apiTime(
                    endTime!,
                  ),
                );

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.of(
                  dialogContext,
                ).pop(true);
              } catch (e) {
                if (!dialogContext.mounted) {
                  return;
                }

                setDialogState(() {
                  isCreating = false;
                  dialogError =
                      _cleanError(e);
                });
              }
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              titlePadding:
                  const EdgeInsets.fromLTRB(
                24,
                24,
                24,
                0,
              ),
              contentPadding:
                  const EdgeInsets.fromLTRB(
                24,
                18,
                24,
                8,
              ),
              actionsPadding:
                  const EdgeInsets.fromLTRB(
                24,
                8,
                24,
                20,
              ),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  18,
                ),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons
                        .add_box_outlined,
                    color: Color(
                      0xFF7A0019,
                    ),
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Create Subject',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 560,
                child:
                    SingleChildScrollView(
                  child: Column(
                    mainAxisSize:
                        MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Text(
                        'The subject will automatically be assigned to you and your department. The schedule below will also appear on your weekly dashboard.',
                        style: TextStyle(
                          color:
                              AppColors
                                  .textGray,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      TextField(
                        controller:
                            codeController,
                        enabled:
                            !isCreating,
                        textCapitalization:
                            TextCapitalization
                                .characters,
                        decoration:
                            const InputDecoration(
                          labelText:
                              'Subject Code *',
                          hintText:
                              'Example: ITWM103',
                          prefixIcon: Icon(
                            Icons.tag_rounded,
                          ),
                          border:
                              OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(
                        height: 14,
                      ),

                      TextField(
                        controller:
                            nameController,
                        enabled:
                            !isCreating,
                        decoration:
                            const InputDecoration(
                          labelText:
                              'Subject Name *',
                          hintText:
                              'Example: Web Development',
                          prefixIcon: Icon(
                            Icons
                                .menu_book_outlined,
                          ),
                          border:
                              OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      const Text(
                        'Class Days *',
                        style: TextStyle(
                          color:
                              AppColors
                                  .textDark,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),

                      const SizedBox(
                        height: 9,
                      ),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            scheduleDayOptions
                                .map(
                          (item) {
                            final selected =
                                selectedDays
                                    .contains(
                              item.$1,
                            );

                            return FilterChip(
                              selected:
                                  selected,
                              label: Text(
                                item.$2,
                              ),
                              showCheckmark:
                                  false,
                              selectedColor:
                                  const Color(
                                0xFFF8E8EC,
                              ),
                              side:
                                  BorderSide(
                                color: selected
                                    ? const Color(
                                        0xFF7A0019,
                                      )
                                    : const Color(
                                        0xFFE5E7EB,
                                      ),
                              ),
                              labelStyle:
                                  TextStyle(
                                color: selected
                                    ? const Color(
                                        0xFF7A0019,
                                      )
                                    : AppColors
                                        .textGray,
                                fontWeight:
                                    selected
                                        ? FontWeight
                                            .w700
                                        : FontWeight
                                            .w500,
                              ),
                              onSelected:
                                  isCreating
                                      ? null
                                      : (
                                          value,
                                        ) {
                                          setDialogState(
                                            () {
                                              if (value) {
                                                selectedDays
                                                    .add(
                                                  item.$1,
                                                );
                                              } else {
                                                selectedDays
                                                    .remove(
                                                  item.$1,
                                                );
                                              }

                                              dialogError =
                                                  null;
                                            },
                                          );
                                        },
                            );
                          },
                        ).toList(),
                      ),

                      const SizedBox(
                        height: 18,
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap:
                                  isCreating
                                      ? null
                                      : pickStartTime,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                10,
                              ),
                              child:
                                  InputDecorator(
                                decoration:
                                    const InputDecoration(
                                  labelText:
                                      'Start Time *',
                                  prefixIcon:
                                      Icon(
                                    Icons
                                        .schedule_outlined,
                                  ),
                                  border:
                                      OutlineInputBorder(),
                                ),
                                child: Text(
                                  friendlyTime(
                                    startTime,
                                  ),
                                  style:
                                      TextStyle(
                                    color: startTime ==
                                            null
                                        ? AppColors
                                            .textGray
                                        : AppColors
                                            .textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 12,
                          ),
                          Expanded(
                            child: InkWell(
                              onTap:
                                  isCreating
                                      ? null
                                      : pickEndTime,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                10,
                              ),
                              child:
                                  InputDecorator(
                                decoration:
                                    const InputDecoration(
                                  labelText:
                                      'End Time *',
                                  prefixIcon:
                                      Icon(
                                    Icons
                                        .schedule_rounded,
                                  ),
                                  border:
                                      OutlineInputBorder(),
                                ),
                                child: Text(
                                  friendlyTime(
                                    endTime,
                                  ),
                                  style:
                                      TextStyle(
                                    color: endTime ==
                                            null
                                        ? AppColors
                                            .textGray
                                        : AppColors
                                            .textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 14,
                      ),

                      Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.all(
                          13,
                        ),
                        decoration:
                            BoxDecoration(
                          color: const Color(
                            0xFFFAF5F6,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            10,
                          ),
                          border: Border.all(
                            color: const Color(
                              0xFFF0DADF,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons
                                  .calendar_month_outlined,
                              color:
                                  Color(
                                0xFF7A0019,
                              ),
                              size: 20,
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child: Text(
                                schedulePreview(),
                                style:
                                    const TextStyle(
                                  color:
                                      AppColors
                                          .textDark,
                                  fontSize: 12,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (
                        dialogError != null
                      ) ...[
                        const SizedBox(
                          height: 14,
                        ),
                        Container(
                          width:
                              double.infinity,
                          padding:
                              const EdgeInsets
                                  .all(
                            11,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                const Color(
                              0xFFFEF2F2,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              8,
                            ),
                          ),
                          child: Text(
                            dialogError!,
                            style:
                                const TextStyle(
                              color:
                                  AppColors
                                      .error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isCreating
                          ? null
                          : () {
                              Navigator.of(
                                dialogContext,
                              ).pop(false);
                            },
                  child:
                      const Text(
                    'Cancel',
                  ),
                ),
                ElevatedButton.icon(
                  onPressed:
                      isCreating
                          ? null
                          : submit,
                  style:
                      ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        const Color(
                      0xFF7A0019,
                    ),
                    foregroundColor:
                        Colors.white,
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                  icon: isCreating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color:
                                Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.add_rounded,
                        ),
                  label: Text(
                    isCreating
                        ? 'Creating...'
                        : 'Create Subject',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();

    if (
      created == true &&
      mounted
    ) {
      await _loadSubjects();

      if (!mounted) {
        return;
      }

      _showMessage(
        'Subject created successfully.',
      );
    }
  }

  Widget _buildMySubjects() {
    final isNarrow =
        MediaQuery.sizeOf(context).width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.all(
        isNarrow ? 18 : 32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          if (isNarrow)
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Subjects',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        AppColors.textDark,
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                const Text(
                  'Create and manage your own subjects.',
                  style: TextStyle(
                    color:
                        AppColors.textGray,
                  ),
                ),
                const SizedBox(
                  height: 16,
                ),
                Row(
                  children: [
                    Expanded(
                      child:
                          ElevatedButton.icon(
                        onPressed:
                            _showCreateSubjectDialog,
                        icon:
                            const Icon(
                          Icons.add,
                        ),
                        label:
                            const Text(
                          'Create Subject',
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    IconButton(
                      tooltip:
                          'Refresh subjects',
                      onPressed:
                          _isRefreshingSubjects
                              ? null
                              : () {
                                  _loadSubjects();
                                },
                      icon:
                          const Icon(
                        Icons.refresh,
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'My Subjects',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              AppColors.textDark,
                        ),
                      ),
                      SizedBox(
                        height: 6,
                      ),
                      Text(
                        'Create and manage your own subjects.',
                        style: TextStyle(
                          color:
                              AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip:
                      'Refresh subjects',
                  onPressed:
                      _isRefreshingSubjects
                          ? null
                          : () {
                              _loadSubjects();
                            },
                  icon:
                      const Icon(
                    Icons.refresh,
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                ElevatedButton.icon(
                  onPressed:
                      _showCreateSubjectDialog,
                  icon:
                      const Icon(
                    Icons.add,
                  ),
                  label:
                      const Text(
                    'Create Subject',
                  ),
                ),
              ],
            ),

          const SizedBox(
            height: 28,
          ),

          _buildSubjects(
            dashboardMode: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSubjects({required bool dashboardMode}) {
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

        title: 'No subjects yet',

        subtitle: 'Create your first subject to get started.',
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

  Widget _subjectCard(Map<String, dynamic> subject) {
    final code = subject['code']?.toString() ?? '';

    final name = subject['name']?.toString() ?? '';

    final schedule = subject['schedule']?.toString() ?? '';

    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return InkWell(
      onTap: () {
        _openSubject(subject);
      },

      borderRadius: BorderRadius.circular(12),

      child: Container(
        padding: const EdgeInsets.all(20),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,

                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.10),

                    borderRadius: BorderRadius.circular(10),
                  ),

                  child: const Icon(
                    Icons.menu_book_outlined,

                    color: AppColors.primaryStart,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        code,

                        style: const TextStyle(
                          color: AppColors.primaryStart,

                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        name,

                        style: const TextStyle(
                          fontSize: 17,

                          fontWeight: FontWeight.bold,

                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(Icons.chevron_right, color: AppColors.textGray),
              ],
            ),

            if (schedule.isNotEmpty) ...[
              const SizedBox(height: 15),

              _infoRow(Icons.schedule_outlined, schedule),
            ],

            const SizedBox(height: 10),

            _infoRow(Icons.people_outline, '$enrolled enrolled student(s)'),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SUBJECT DETAILS
  // =========================================================

  Widget _buildSubjectDetails() {
    final subject = _selectedSubject!;

    final code = subject['code']?.toString() ?? '';

    final name = subject['name']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          TextButton.icon(
            onPressed: () {
              setState(() {
                _selectedSubject = null;

                _selectedSubjectTab = 'Overview';
              });
            },

            icon: const Icon(Icons.arrow_back),

            label: const Text('Back to My Subjects'),
          ),

          const SizedBox(height: 15),

          Text(
            code,

            style: const TextStyle(
              color: AppColors.primaryStart,

              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            name,

            style: const TextStyle(
              fontSize: 27,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              _subjectTab('Overview', Icons.dashboard_outlined),

              _subjectTab('Students', Icons.people_outline),

              _subjectTab('Tests', Icons.assignment_outlined),

              _subjectTab('Question Bank', Icons.inventory_2_outlined),
            ],
          ),

          const Divider(height: 1),

          const SizedBox(height: 28),

          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),

          if (_selectedSubjectTab == 'Students') _buildStudents(subject),

          if (_selectedSubjectTab == 'Tests') _buildTests(subject),

          if (_selectedSubjectTab == 'Question Bank')
            _buildQuestionBank(subject),
        ],
      ),
    );
  }

  Widget _subjectTab(String label, IconData icon) {
    final selected = _selectedSubjectTab == label;

    return InkWell(
      onTap: () {
        _selectSubjectTab(label);
      },

      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),

        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 3,

              color: selected ? AppColors.primaryStart : Colors.transparent,
            ),
          ),
        ),

        child: Row(
          children: [
            Icon(
              icon,

              size: 18,

              color: selected ? AppColors.primaryStart : AppColors.textGray,
            ),

            const SizedBox(width: 8),

            Text(
              label,

              style: TextStyle(
                color: selected ? AppColors.primaryStart : AppColors.textGray,

                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // OVERVIEW
  // =========================================================

  Widget _buildOverview(Map<String, dynamic> subject) {
    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                title: 'Enrolled Students',

                value: '$enrolled',

                icon: Icons.people_outline,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: _statCard(
                title: 'Tests',

                value: '${_tests.length}',

                icon: Icons.assignment_outlined,
              ),
            ),
          ],
        ),

        const SizedBox(height: 25),

        _sectionCard(
          title: 'Subject Information',

          child: Column(
            children: [
              _detailRow('Subject Code', subject['code']?.toString() ?? '-'),

              const Divider(),

              _detailRow('Subject Name', subject['name']?.toString() ?? '-'),

              const Divider(),

              _detailRow(
                'Department',
                subject['department_name']?.toString() ?? '-',
              ),

              const Divider(),

              _detailRow(
                'Schedule',
                subject['schedule']?.toString().isNotEmpty == true
                    ? subject['schedule'].toString()
                    : '-',
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // STUDENTS
  // =========================================================

  Widget _buildStudents(Map<String, dynamic> subject) {
    final subjectId = _toInt(subject['id']);

    final code = subject['invitation_code']?.toString();

    final expiration = subject['invitation_code_expires_at']?.toString();

    final valid = subject['invitation_code_valid'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Students',

                style: TextStyle(
                  fontSize: 21,

                  fontWeight: FontWeight.bold,

                  color: AppColors.textDark,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: subjectId == null
                  ? null
                  : () {
                      _showInviteStudentsDialog(subjectId);
                    },

              icon: const Icon(Icons.person_add_outlined),

              label: const Text('Invite Students'),
            ),
          ],
        ),

        const SizedBox(height: 22),

        Container(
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
              const Text(
                'Subject Invitation Code',

                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 15),

              if (code != null && code.isNotEmpty) ...[
                Text(
                  code,

                  style: const TextStyle(
                    fontSize: 25,

                    letterSpacing: 4,

                    fontWeight: FontWeight.bold,

                    color: AppColors.primaryStart,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  valid ? 'ACTIVE' : 'EXPIRED',

                  style: TextStyle(
                    color: valid ? Colors.green : AppColors.error,

                    fontWeight: FontWeight.bold,

                    fontSize: 11,
                  ),
                ),

                if (expiration != null && expiration.isNotEmpty) ...[
                  const SizedBox(height: 7),

                  Text(
                    'Expires: '
                    '${_formatDateTime(expiration)}',

                    style: const TextStyle(color: AppColors.textGray),
                  ),
                ],
              ] else
                const Text('No invitation code generated yet.'),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: subjectId == null || _isGeneratingCode
                    ? null
                    : () {
                        _generateCode(subjectId);
                      },

                icon: const Icon(Icons.key_outlined),

                label: Text(
                  _isGeneratingCode ? 'Generating...' : 'Generate New Code',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Enrolled Students',

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),

            IconButton(
              onPressed: subjectId == null
                  ? null
                  : () {
                      _loadEnrolledStudents(subjectId);
                    },

              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (_isLoadingEnrolledStudents)
          const Center(child: CircularProgressIndicator())
        else if (_enrolledStudents.isEmpty)
          _emptyState(
            icon: Icons.people_outline,

            title: 'No enrolled students',

            subtitle: 'Students will appear here after enrollment.',
          )
        else
          ..._enrolledStudents.map((student) => _studentCard(student)),
      ],
    );
  }

  Widget _studentCard(Map<String, dynamic> student) {
    final first =
        student['first_name']?.toString() ??
        student['student_first_name']?.toString() ??
        '';

    final last =
        student['last_name']?.toString() ??
        student['student_last_name']?.toString() ??
        '';

    final username =
        student['username']?.toString() ??
        student['student_username']?.toString() ??
        '';

    final email =
        student['email']?.toString() ??
        student['student_email']?.toString() ??
        '';

    final name = '$first $last'.trim().isNotEmpty
        ? '$first $last'.trim()
        : username;

    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(8),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Row(
        children: [
          CircleAvatar(child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),

                if (email.isNotEmpty)
                  Text(
                    email,

                    style: const TextStyle(
                      fontSize: 12,

                      color: AppColors.textGray,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // GENERATE CODE
  // =========================================================

  Future<void> _generateCode(int subjectId) async {
    setState(() {
      _isGeneratingCode = true;
    });

    try {
      final result = await InstructorService.generateCode(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      final newCode = result['invitation_code']?.toString();

      final expires =
          result['invitation_code_expires_at']?.toString() ??
          result['expires_at']?.toString();

      setState(() {
        for (int i = 0; i < _subjects.length; i++) {
          if (_toInt(_subjects[i]['id']) == subjectId) {
            _subjects[i] = {
              ..._subjects[i],

              'invitation_code': newCode,

              'invitation_code_expires_at': expires,

              'invitation_code_valid': true,

              'invitation_code_expired': false,
            };

            _selectedSubject = _subjects[i];

            break;
          }
        }

        _isGeneratingCode = false;
      });

      _showMessage('Invitation code generated.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isGeneratingCode = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // INVITE STUDENTS
  // =========================================================

  Future<void> _showInviteStudentsDialog(int subjectId) async {
    await _loadAvailableStudents(subjectId);

    if (!mounted) {
      return;
    }

    final selectedIds = <int>{};

    await showDialog(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Invite Students'),

              content: SizedBox(
                width: 550,
                height: 430,

                child: _isLoadingAvailableStudents
                    ? const Center(child: CircularProgressIndicator())
                    : _availableStudents.isEmpty
                    ? const Center(child: Text('No available students.'))
                    : ListView.builder(
                        itemCount: _availableStudents.length,

                        itemBuilder: (context, index) {
                          final student = _availableStudents[index];

                          final id = _toInt(student['id']);

                          if (id == null) {
                            return const SizedBox();
                          }

                          final first = student['first_name']?.toString() ?? '';

                          final last = student['last_name']?.toString() ?? '';

                          final username =
                              student['username']?.toString() ?? '';

                          final name = '$first $last'.trim().isNotEmpty
                              ? '$first $last'.trim()
                              : username;

                          return CheckboxListTile(
                            value: selectedIds.contains(id),

                            title: Text(name),

                            subtitle: Text(student['email']?.toString() ?? ''),

                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  selectedIds.add(id);
                                } else {
                                  selectedIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },

                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: selectedIds.isEmpty || _isSendingInvitations
                      ? null
                      : () async {
                          setDialogState(() {
                            _isSendingInvitations = true;
                          });

                          try {
                            await InstructorService.inviteStudents(
                              token: widget.token,

                              subjectId: subjectId,

                              studentIds: selectedIds.toList(),
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            setState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage('Invitation sent successfully.');
                          } catch (e) {
                            setDialogState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(
                    _isSendingInvitations ? 'Sending...' : 'Send Invitation',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // TESTS TAB
  // =========================================================

}
