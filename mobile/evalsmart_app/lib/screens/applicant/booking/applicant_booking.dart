part of '../applicant_dashboard.dart';

extension _ApplicantBookingActions on _ApplicantDashboardState {
  Future<void> _loadAdmissionExams() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);

      if (!mounted) return;

      setState(() {
        _admissionExams = exams;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission exams.')),
      );
    }
  }

  Future<void> _toggleExamSchedule(int examId) async {
    if (_expandedExamId == examId) {
      setState(() {
        _expandedExamId = null;
      });

      return;
    }

    setState(() {
      _isLoadingSchedules = true;
    });

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _expandedExamId = examId;
        _schedulesByExam[examId] = schedules;
        _isLoadingSchedules = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingSchedules = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam schedules.')),
      );
    }
  }

  Widget _buildMyScheduleCard() {
    if (_myBooking == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primaryStart,
            ),

            const SizedBox(width: 14),

            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Exam Schedule',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),

                  SizedBox(height: 4),

                  Text(
                    'You have not selected an exam schedule yet.',
                    style: TextStyle(fontSize: 12, color: AppColors.textGray),
                  ),
                ],
              ),
            ),

            TextButton(
              onPressed: () {
                setState(() {
                  _selectedMenu = 'Exam Schedule';
                });
              },
              child: const Text('Select Schedule'),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryStart.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryStart),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              color: AppColors.primaryStart,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Exam Schedule',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryStart,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  _myBooking?['exam_title']?.toString() ??
                      'Admission Examination',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),

                const SizedBox(height: 7),

                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: AppColors.textGray,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      _myBooking?['schedule_date']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),

                    const SizedBox(width: 18),

                    const Icon(
                      Icons.schedule_outlined,
                      size: 15,
                      color: AppColors.textGray,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      '${_myBooking?['start_time'] ?? '-'} - '
                      '${_myBooking?['end_time'] ?? '-'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Icon(Icons.check_circle, color: AppColors.primaryStart),
        ],
      ),
    );
  }

  Widget _buildAvailableSchedules(dynamic exam) {
    final int examId = exam['id'];

    final schedules = _schedulesByExam[examId] ?? [];

    final activeSchedules = schedules.where((schedule) {
      return schedule['is_active'] == true;
    }).toList();

    if (activeSchedules.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: const Text(
          'No available schedules for this exam.',
          style: TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
      );
    }

    return Column(
      children: activeSchedules.map((schedule) {
        final int availableSlots = schedule['available_slots'] ?? 0;

        final int capacity = schedule['capacity'] ?? 0;

        final int bookedCount = schedule['booked_count'] ?? 0;

        final bool isFull = availableSlots <= 0;

        final bool hasBooking = _myBooking != null;

        final bool isSelected = _myBooking?['schedule_id'] == schedule['id'];

        final bool isOtherSchedule = hasBooking && !isSelected;

        final bool isBookingOpen = schedule['is_booking_open'] == true;

        final bool canBook = schedule['can_book'] == true;

        final String verificationStatus =
            schedule['verification_status']?.toString() ?? '';

        final bool notVerified = verificationStatus != 'VERIFIED';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryStart.withValues(alpha: 0.06)
                : const Color(0xFFF8F9FC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryStart
                  : const Color(0xFFE3E7EF),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSelected) ...[
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 17,
                            color: AppColors.primaryStart,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'YOUR SELECTED SCHEDULE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryStart,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),
                    ],

                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: AppColors.primaryStart,
                        ),

                        const SizedBox(width: 8),

                        Text(
                          schedule['schedule_date']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 7),

                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: AppColors.textGray,
                        ),

                        const SizedBox(width: 8),

                        Text(
                          '${schedule['start_time']} - '
                          '${schedule['end_time']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 7),

                    Text(
                      '$bookedCount / $capacity applicants',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      isFull && !isSelected
                          ? 'No slots available'
                          : '$availableSlots slot(s) available',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isFull && !isSelected
                            ? AppColors.error
                            : AppColors.primaryStart,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              if (isSelected)
                const OutlinedButton(onPressed: null, child: Text('Selected'))
              else
                ElevatedButton(
                  onPressed: isFull || !isBookingOpen || !canBook
                      ? null
                      : () {
                          _confirmScheduleBooking(exam, schedule);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    !isBookingOpen
                        ? 'Closed'
                        : notVerified
                        ? 'Verification Required'
                        : isOtherSchedule
                        ? 'Change Schedule'
                        : isFull
                        ? 'Full'
                        : 'Select Schedule',
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _confirmScheduleBooking(dynamic exam, dynamic schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Exam Schedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exam['title']?.toString() ?? 'Admission Exam',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 14),

              Text('Date: ${schedule['schedule_date']}'),

              const SizedBox(height: 6),

              Text(
                'Time: ${schedule['start_time']} - '
                '${schedule['end_time']}',
              ),

              const SizedBox(height: 14),

              Text(
                _myBooking != null &&
                        _myBooking?['schedule_id'] != schedule['id']
                    ? 'You already have a selected schedule. '
                          'Do you want to change it to this schedule?'
                    : 'Are you sure you want to select this schedule?',
              ),
            ],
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
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.bookExamSchedule(widget.token, schedule['id']);

      await _loadMyBooking();

      if (!mounted) return;

      final schedules = await AuthService.getExamSchedules(
        widget.token,
        exam['id'],
      );

      if (!mounted) return;

      setState(() {
        _schedulesByExam[exam['id']] = schedules;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam schedule selected successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to select schedule: $e')));
    }
  }

  Future<void> _loadMyBooking() async {
    try {
      final booking = await AuthService.getMyAdmissionBooking(widget.token);

      if (!mounted) return;

      setState(() {
        _myBooking = booking;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load selected schedule.')),
      );
    }
  }

  Widget _buildExamSchedulePage() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Exam Schedule',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Select an available schedule for your admission examination.',
            style: TextStyle(fontSize: 14, color: AppColors.textGray),
          ),

          const SizedBox(height: 24),

          Expanded(
            child: _admissionExams.isEmpty
                ? const Center(
                    child: Text(
                      'No admission exams available.',
                      style: TextStyle(color: AppColors.textGray),
                    ),
                  )
                : ListView.builder(
                    itemCount: _admissionExams.length,
                    itemBuilder: (context, index) {
                      final exam = _admissionExams[index];

                      final int examId = exam['id'];

                      final bool isExpanded = _expandedExamId == examId;

                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE3E7EF)),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                title: Text(
                                  exam['title']?.toString() ?? 'Admission Exam',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                subtitle: Text(
                                  exam['description']?.toString() ?? '',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textGray,
                                  ),
                                ),
                                trailing: Icon(
                                  isExpanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  color: AppColors.textGray,
                                ),
                                onTap: () {
                                  _toggleExamSchedule(examId);
                                },
                              ),

                              if (isExpanded)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    18,
                                    0,
                                    18,
                                    18,
                                  ),
                                  child: _buildAvailableSchedules(exam),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
