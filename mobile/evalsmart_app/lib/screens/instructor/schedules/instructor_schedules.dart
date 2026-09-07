part of '../instructor_dashboard.dart';

extension _InstructorSchedulesActions on _InstructorDashboardState {
  Widget _buildExpandedSchedules(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);

    if (testId == null) return const SizedBox();

    final schedules = _schedulesByTest[testId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Schedules / Batches',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showCreateScheduleDialog(testId),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Batch'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (schedules.isEmpty)
          _emptyState(
            icon: Icons.schedule_outlined,
            title: 'No batches yet',
            subtitle: 'Create a schedule/batch for this test.',
          )
        else
          ...schedules.map((schedule) => _scheduleCard(test, schedule)),
      ],
    );
  }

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

  Future<void> _showCreateScheduleDialog(int testId) async {
    await _showScheduleEditorDialog(testId: testId, title: 'Add Batch');
  }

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

  Future<void> _deleteSchedule(int testId, int scheduleId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Batch'),
          content: const Text(
            'Deleting this batch will also remove its student assignments.',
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
      await InstructorService.deleteTestSchedule(
        token: widget.token,
        scheduleId: scheduleId,
      );

      if (!mounted) return;

      _showMessage('Batch deleted.');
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

}
