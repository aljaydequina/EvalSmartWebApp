part of '../admission_exams.dart';

extension _AdmissionSchedulesActions on _AdmissionExamsScreenState {
  Future<void> _loadSchedulesForExam(int examId) async {
    setState(() {
      _loadingSchedules[examId] = true;
    });

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _schedulesByExam[examId] = schedules;
        _loadingSchedules[examId] = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingSchedules[examId] = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam schedules.')),
      );
    }
  }

  Widget _buildScheduleSection(dynamic exam) {
    final int examId = exam['id'];
    final schedules = _schedulesByExam[examId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () {
              _showAddScheduleDialog(exam);
            },
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Add Schedule'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryStart,
              side: BorderSide(color: AppColors.primaryStart.withOpacity(0.40)),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (schedules.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'No schedules / batches created yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final scheduleTable = Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: const Color(0xFFFAFAFC),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'DATE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'TIME',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'APPLICANTS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          'STATUS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 320,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...List.generate(schedules.length, (index) {
                  final schedule = schedules[index];

                  final bookedCount = schedule['booked_count'] ?? 0;

                  final capacity = schedule['capacity'] ?? 0;

                  final isActive = schedule['is_active'] == true;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      border: index == schedules.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFEEF0F4)),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            schedule['schedule_date']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 2,
                          child: Text(
                            '${schedule['start_time']} - '
                            '${schedule['end_time']}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 2,
                          child: Text(
                            '$bookedCount / $capacity',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 90,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.success.withOpacity(0.10)
                                    : const Color(0xFFF1F2F5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.textGray,
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 320,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () {
                                  _showScheduleApplicants(schedule);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryStart,
                                  side: const BorderSide(
                                    color: Color(0xFFDADDE5),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Applicants',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),

                              const SizedBox(width: 6),

                              OutlinedButton(
                                onPressed: bookedCount == 0
                                    ? null
                                    : () {
                                        _showBatchGenerateDialog(
                                          exam,
                                          schedule,
                                        );
                                      },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryStart,
                                  side: BorderSide(
                                    color: AppColors.primaryStart.withOpacity(
                                      0.35,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Print',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),

                              const SizedBox(width: 4),

                              IconButton(
                                tooltip: 'Edit Schedule',
                                onPressed: () {
                                  _showEditScheduleDialog(exam, schedule);
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.textGray,
                                ),
                              ),

                              IconButton(
                                tooltip: 'Delete Schedule',
                                onPressed: () {
                                  _confirmDeleteSchedule(examId, schedule);
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );

              if (constraints.maxWidth < 700) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: 880, child: scheduleTable),
                );
              }

              return scheduleTable;
            },
          ),
      ],
    );
  }

  Future<void> _showAddScheduleDialog(dynamic exam) async {
    DateTime? selectedDate;
    TimeOfDay? selectedStartTime;
    TimeOfDay? selectedEndTime;

    DateTime? selectedDeadlineDate;
    TimeOfDay? selectedDeadlineTime;

    final capacityController = TextEditingController(text: '30');

    bool isCreating = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Exam Schedule'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam['title']?.toString() ?? 'Admission Exam',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // DATE
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Schedule Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            selectedDate == null
                                ? 'Select date'
                                : '${selectedDate!.year}-'
                                      '${selectedDate!.month.toString().padLeft(2, '0')}-'
                                      '${selectedDate!.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // START TIME
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedStartTime ??
                                      const TimeOfDay(hour: 8, minute: 0),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedStartTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Start Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.schedule_outlined),
                          ),
                          child: Text(
                            selectedStartTime == null
                                ? 'Select start time'
                                : selectedStartTime!.format(dialogContext),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // END TIME
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedEndTime ??
                                      const TimeOfDay(hour: 10, minute: 0),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedEndTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'End Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.schedule_outlined),
                          ),
                          child: Text(
                            selectedEndTime == null
                                ? 'Select end time'
                                : selectedEndTime!.format(dialogContext),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // CAPACITY
                      TextField(
                        controller: capacityController,
                        enabled: !isCreating,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Capacity',
                          hintText: 'e.g. 30',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate:
                                      selectedDeadlineDate ??
                                      selectedDate ??
                                      DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDeadlineDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Booking Deadline Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.event_busy_outlined),
                          ),
                          child: Text(
                            selectedDeadlineDate == null
                                ? 'Select deadline date'
                                : '${selectedDeadlineDate!.year}-'
                                      '${selectedDeadlineDate!.month.toString().padLeft(2, '0')}-'
                                      '${selectedDeadlineDate!.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedDeadlineTime ??
                                      const TimeOfDay(hour: 23, minute: 59),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedDeadlineTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Booking Deadline Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.access_time_outlined),
                          ),
                          child: Text(
                            selectedDeadlineTime == null
                                ? 'Select deadline time'
                                : selectedDeadlineTime!.format(dialogContext),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isCreating
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isCreating
                      ? null
                      : () async {
                          if (selectedDate == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a schedule date.'),
                              ),
                            );

                            return;
                          }

                          if (selectedStartTime == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a start time.'),
                              ),
                            );

                            return;
                          }

                          if (selectedEndTime == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select an end time.'),
                              ),
                            );

                            return;
                          }

                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (capacity == null || capacity <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid capacity.'),
                              ),
                            );

                            return;
                          }

                          final startMinutes =
                              selectedStartTime!.hour * 60 +
                              selectedStartTime!.minute;

                          final endMinutes =
                              selectedEndTime!.hour * 60 +
                              selectedEndTime!.minute;

                          if (endMinutes <= startMinutes) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'End time must be later than start time.',
                                ),
                              ),
                            );

                            return;
                          }

                          final scheduleStart = DateTime(
                            selectedDate!.year,
                            selectedDate!.month,
                            selectedDate!.day,
                            selectedStartTime!.hour,
                            selectedStartTime!.minute,
                          );

                          final bookingDeadline = DateTime(
                            selectedDeadlineDate!.year,
                            selectedDeadlineDate!.month,
                            selectedDeadlineDate!.day,
                            selectedDeadlineTime!.hour,
                            selectedDeadlineTime!.minute,
                          );

                          if (!bookingDeadline.isBefore(scheduleStart)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Booking deadline must be before the exam schedule starts.',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            isCreating = true;
                          });

                          final scheduleDate =
                              '${selectedDate!.year}-'
                              '${selectedDate!.month.toString().padLeft(2, '0')}-'
                              '${selectedDate!.day.toString().padLeft(2, '0')}';

                          final startTime =
                              '${selectedStartTime!.hour.toString().padLeft(2, '0')}:'
                              '${selectedStartTime!.minute.toString().padLeft(2, '0')}:00';

                          final endTime =
                              '${selectedEndTime!.hour.toString().padLeft(2, '0')}:'
                              '${selectedEndTime!.minute.toString().padLeft(2, '0')}:00';

                          final bookingDeadlineValue =
                              '${bookingDeadline.year.toString().padLeft(4, '0')}-'
                              '${bookingDeadline.month.toString().padLeft(2, '0')}-'
                              '${bookingDeadline.day.toString().padLeft(2, '0')}T'
                              '${bookingDeadline.hour.toString().padLeft(2, '0')}:'
                              '${bookingDeadline.minute.toString().padLeft(2, '0')}:00';

                          try {
                            await AuthService.createExamSchedule(
                              widget.token,
                              examId: exam['id'],
                              scheduleDate: scheduleDate,
                              startTime: startTime,
                              endTime: endTime,
                              capacity: capacity,
                              bookingDeadline: bookingDeadlineValue,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadSchedulesForExam(exam['id']);

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam schedule created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isCreating = false;
                            });

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to create schedule: $e'),
                              ),
                            );
                          }
                        },
                  icon: isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 18),
                  label: Text(isCreating ? 'Creating...' : 'Create Schedule'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  Future<void> _showEditScheduleDialog(dynamic exam, dynamic schedule) async {
    DateTime selectedDate = DateTime.parse(schedule['schedule_date']);

    final startParts = schedule['start_time'].toString().split(':');

    final endParts = schedule['end_time'].toString().split(':');

    TimeOfDay selectedStartTime = TimeOfDay(
      hour: int.parse(startParts[0]),
      minute: int.parse(startParts[1]),
    );

    TimeOfDay selectedEndTime = TimeOfDay(
      hour: int.parse(endParts[0]),
      minute: int.parse(endParts[1]),
    );
    DateTime? selectedDeadlineDate;
    TimeOfDay? selectedDeadlineTime;

    final rawDeadline = schedule['booking_deadline'];

    if (rawDeadline != null && rawDeadline.toString().isNotEmpty) {
      final parsedDeadline = DateTime.tryParse(rawDeadline.toString());

      if (parsedDeadline != null) {
        final localDeadline = parsedDeadline.toLocal();

        selectedDeadlineDate = DateTime(
          localDeadline.year,
          localDeadline.month,
          localDeadline.day,
        );

        selectedDeadlineTime = TimeOfDay(
          hour: localDeadline.hour,
          minute: localDeadline.minute,
        );
      }
    }

    final capacityController = TextEditingController(
      text: schedule['capacity'].toString(),
    );

    bool isActive = schedule['is_active'] == true;
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Exam Schedule'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Schedule Date',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(
                            '${selectedDate.year}-'
                            '${selectedDate.month.toString().padLeft(2, '0')}-'
                            '${selectedDate.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime: selectedStartTime,
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedStartTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Start Time',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(selectedStartTime.format(dialogContext)),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime: selectedEndTime,
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedEndTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'End Time',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(selectedEndTime.format(dialogContext)),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: capacityController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Capacity',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate:
                                      selectedDeadlineDate ?? selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDeadlineDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Booking Deadline Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.event_busy_outlined),
                          ),
                          child: Text(
                            selectedDeadlineDate == null
                                ? 'Select deadline date'
                                : '${selectedDeadlineDate!.year}-'
                                      '${selectedDeadlineDate!.month.toString().padLeft(2, '0')}-'
                                      '${selectedDeadlineDate!.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedDeadlineTime ??
                                      const TimeOfDay(hour: 23, minute: 59),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedDeadlineTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Booking Deadline Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.access_time_outlined),
                          ),
                          child: Text(
                            selectedDeadlineTime == null
                                ? 'Select deadline time'
                                : selectedDeadlineTime!.format(dialogContext),
                          ),
                        ),
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active Schedule'),
                        value: isActive,
                        onChanged: isSaving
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
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (capacity == null || capacity <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid capacity.'),
                              ),
                            );

                            return;
                          }

                          final startMinutes =
                              selectedStartTime.hour * 60 +
                              selectedStartTime.minute;

                          final endMinutes =
                              selectedEndTime.hour * 60 +
                              selectedEndTime.minute;

                          if (endMinutes <= startMinutes) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'End time must be later than start time.',
                                ),
                              ),
                            );

                            return;
                          }

                          if (selectedDeadlineDate == null ||
                              selectedDeadlineTime == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please select the booking deadline.',
                                ),
                              ),
                            );
                            return;
                          }

                          final scheduleStart = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                            selectedStartTime.hour,
                            selectedStartTime.minute,
                          );

                          final bookingDeadline = DateTime(
                            selectedDeadlineDate!.year,
                            selectedDeadlineDate!.month,
                            selectedDeadlineDate!.day,
                            selectedDeadlineTime!.hour,
                            selectedDeadlineTime!.minute,
                          );

                          if (!bookingDeadline.isBefore(scheduleStart)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Booking deadline must be before the exam schedule starts.',
                                ),
                              ),
                            );
                            return;
                          }

                          final bookingDeadlineValue =
                              '${bookingDeadline.year.toString().padLeft(4, '0')}-'
                              '${bookingDeadline.month.toString().padLeft(2, '0')}-'
                              '${bookingDeadline.day.toString().padLeft(2, '0')}T'
                              '${bookingDeadline.hour.toString().padLeft(2, '0')}:'
                              '${bookingDeadline.minute.toString().padLeft(2, '0')}:00';

                          setDialogState(() {
                            isSaving = true;
                          });

                          final scheduleDate =
                              '${selectedDate.year}-'
                              '${selectedDate.month.toString().padLeft(2, '0')}-'
                              '${selectedDate.day.toString().padLeft(2, '0')}';

                          final startTime =
                              '${selectedStartTime.hour.toString().padLeft(2, '0')}:'
                              '${selectedStartTime.minute.toString().padLeft(2, '0')}:00';

                          final endTime =
                              '${selectedEndTime.hour.toString().padLeft(2, '0')}:'
                              '${selectedEndTime.minute.toString().padLeft(2, '0')}:00';

                          try {
                            await AuthService.updateExamSchedule(
                              widget.token,
                              scheduleId: schedule['id'],
                              scheduleDate: scheduleDate,
                              startTime: startTime,
                              endTime: endTime,
                              capacity: capacity,
                              isActive: isActive,
                              bookingDeadline: bookingDeadlineValue,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadSchedulesForExam(exam['id']);

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Schedule updated successfully.'),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to update schedule: $e'),
                              ),
                            );
                          }
                        },
                  child: Text(isSaving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  Future<void> _showScheduleApplicants(dynamic schedule) async {
    try {
      final bookings = await AuthService.getScheduleBookings(
        widget.token,
        schedule['id'],
      );

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Batch Applicants'),
            content: SizedBox(
              width: MediaQuery.of(dialogContext).size.width < 700
                  ? double.maxFinite
                  : 500,
              child: bookings.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No applicants have selected this schedule yet.',
                        style: TextStyle(color: AppColors.textGray),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: bookings.length,
                      separatorBuilder: (context, index) {
                        return const Divider(height: 1);
                      },
                      itemBuilder: (context, index) {
                        final booking = bookings[index];

                        final firstName =
                            booking['applicant_first_name']?.toString() ?? '';

                        final lastName =
                            booking['applicant_last_name']?.toString() ?? '';

                        final username =
                            booking['applicant_username']?.toString() ?? '';

                        final fullName = '$firstName $lastName'.trim();

                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              (fullName.isNotEmpty ? fullName : username)
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(
                            fullName.isNotEmpty ? fullName : username,
                          ),
                          subtitle: Text(
                            'Applicant ID: ${booking['applicant']}',
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load applicants: $e')));
    }
  }

  Future<void> _confirmDeleteSchedule(int examId, dynamic schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Schedule'),
          content: Text(
            'Are you sure you want to delete the schedule on '
            '${schedule['schedule_date']} '
            '${schedule['start_time']} - ${schedule['end_time']}?',
          ),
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
      await AuthService.deleteExamSchedule(widget.token, schedule['id']);

      await _loadSchedulesForExam(examId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete schedule: $e')));
    }
  }

  Future<void> _showBatchGenerateDialog(dynamic exam, dynamic schedule) async {
    try {
      final bookings = await AuthService.getScheduleBookings(
        widget.token,
        schedule['id'],
      );

      if (!mounted) return;

      if (bookings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No applicants are booked in this batch.'),
          ),
        );
        return;
      }

      final headerController = TextEditingController(
        text: 'MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
      );

      final paperTitleController = TextEditingController(
        text: 'ADMISSION EXAMINATION',
      );

      final subtitleController = TextEditingController(
        text: 'Office of Student Affairs and Services',
      );

      final instructionsController = TextEditingController(
        text:
            'Shade only one answer for each item. '
            'Make sure the mark is dark and completely fills the circle.',
      );

      bool isGenerating = false;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: const Text('Generate Batch PDF / Print'),
                content: SizedBox(
                  width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 520,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exam['title']?.toString() ?? 'Admission Exam',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '${schedule['schedule_date']} • '
                          '${schedule['start_time']} - '
                          '${schedule['end_time']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          '${bookings.length} applicant(s) will be included.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryStart,
                          ),
                        ),

                        const SizedBox(height: 20),

                        TextField(
                          controller: headerController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'School / Header',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        TextField(
                          controller: paperTitleController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'Paper Title',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        TextField(
                          controller: subtitleController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'Subtitle / Office',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        TextField(
                          controller: instructionsController,
                          enabled: !isGenerating,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Instructions',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isGenerating
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('Cancel'),
                  ),

                  // =========================================================
                  // DOWNLOAD PDF
                  // =========================================================
                  OutlinedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () async {
                            final header = headerController.text.trim();

                            final paperTitle = paperTitleController.text.trim();

                            final subtitle = subtitleController.text.trim();

                            final instructions = instructionsController.text
                                .trim();

                            if (header.isEmpty || paperTitle.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Header and paper title are required.',
                                  ),
                                ),
                              );

                              return;
                            }

                            setDialogState(() {
                              isGenerating = true;
                            });

                            try {
                              final pdfBytes =
                                  await AuthService.generateAdmissionBatchPaper(
                                    widget.token,
                                    examId: exam['id'],
                                    scheduleId: schedule['id'],
                                    header: header,
                                    paperTitle: paperTitle,
                                    subtitle: subtitle,
                                    instructions: instructions,
                                  );

                              if (!mounted) return;

                              downloadPdf(
                                pdfBytes,
                                'admission_exam_${exam['id']}_batch_${schedule['id']}.pdf',
                              );

                              setDialogState(() {
                                isGenerating = false;
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Batch PDF downloaded successfully.',
                                  ),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() {
                                isGenerating = false;
                              });

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to generate PDF: $e'),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Download PDF'),
                  ),

                  const SizedBox(width: 8),

                  // =========================================================
                  // DIRECT PRINT
                  // =========================================================
                  ElevatedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () async {
                            final header = headerController.text.trim();

                            final paperTitle = paperTitleController.text.trim();

                            final subtitle = subtitleController.text.trim();

                            final instructions = instructionsController.text
                                .trim();

                            if (header.isEmpty || paperTitle.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Header and paper title are required.',
                                  ),
                                ),
                              );

                              return;
                            }

                            setDialogState(() {
                              isGenerating = true;
                            });

                            try {
                              final pdfBytes =
                                  await AuthService.generateAdmissionBatchPaper(
                                    widget.token,
                                    examId: exam['id'],
                                    scheduleId: schedule['id'],
                                    header: header,
                                    paperTitle: paperTitle,
                                    subtitle: subtitle,
                                    instructions: instructions,
                                  );

                              if (!mounted) return;

                              await Printing.layoutPdf(
                                name: 'Admission Exam - ${exam['title']}',
                                onLayout: (format) async {
                                  return Uint8List.fromList(pdfBytes);
                                },
                              );

                              if (!mounted) return;

                              setDialogState(() {
                                isGenerating = false;
                              });
                            } catch (e) {
                              setDialogState(() {
                                isGenerating = false;
                              });

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to print: $e')),
                              );
                            }
                          },
                    icon: isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.print_outlined, size: 18),
                    label: Text(
                      isGenerating ? 'Preparing...' : 'Print Directly',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryStart,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              );
            },
          );
        },
      );

      headerController.dispose();
      paperTitleController.dispose();
      subtitleController.dispose();
      instructionsController.dispose();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load batch applicants: $e')),
      );
    }
  }
}
