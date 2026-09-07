import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:file_picker/file_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';

class ApplicantDashboard extends StatefulWidget {
  final String username;
  final String token;

  const ApplicantDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<ApplicantDashboard> createState() => _ApplicantDashboardState();
}

class _ApplicantDashboardState extends State<ApplicantDashboard> {
  String _selectedMenu = 'Dashboard';

  List<dynamic> _admissionExams = [];

  Map<int, List<dynamic>> _schedulesByExam = {};

  int? _expandedExamId;

  bool _isLoadingSchedules = false;

  Map<String, dynamic>? _myBooking;

  List<dynamic> _myResults = [];

  bool _isLoadingResults = true;

  List<dynamic> _admissionIntakes = [];

  int? _selectedIntakeId;

  List<dynamic> _admissionRequirements = [];

  Map<String, dynamic>? _applicantApplication;

  bool _isLoadingRequirements = true;

  bool _isSubmittingRequirements = false;

  bool _isApplyingToIntake = false;

  int? _uploadingRequirementId;

  @override
  void initState() {
    super.initState();

    _loadAdmissionExams();
    _loadMyBooking();
    _loadMyResults();
    _loadApplicantAdmissionIntakes();
  }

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

  @override
  Widget build(BuildContext context) {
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

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Admission Requirements':
        return _buildAdmissionRequirementsPage();

      case 'Exam Schedule':
        return _buildExamSchedulePage();

      case 'My Result':
        return _buildResultPage();

      case 'Qualification':
        return _buildQualificationPage();

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildSidebar() {
    return Container(
      width: 240,
      color: AppColors.sidebarBg,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryStart, AppColors.primaryEnd],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.circle,
                  color: AppColors.amber,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'EvalSmart',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(height: 40),

          _sidebarItem(Icons.dashboard_outlined, 'Dashboard'),

          _sidebarItem(Icons.folder_open_outlined, 'Admission Requirements'),

          _sidebarItem(Icons.calendar_month_outlined, 'Exam Schedule'),

          _sidebarItem(Icons.assignment_outlined, 'My Result'),

          _sidebarItem(Icons.verified_outlined, 'Qualification'),

          const Spacer(),

          _logoutItem(),
        ],
      ),
    );
  }

  Widget _sidebarItem(IconData icon, String label) {
    final isSelected = _selectedMenu == label;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = label;
        });

        if (label == 'My Result' ||
            label == 'Qualification' ||
            label == 'Dashboard') {
          _loadMyResults();
        }

        if (label == 'Admission Requirements') {
          _loadApplicantAdmissionIntakes();
        }
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryStart.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: isSelected ? Colors.white : AppColors.sidebarText,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : AppColors.sidebarText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHome() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Applicant Portal',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            'Welcome, ${widget.username}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'View your admission exam result and qualification status.',
            style: TextStyle(fontSize: 14, color: AppColors.textGray),
          ),

          const SizedBox(height: 32),

          _buildMyScheduleCard(),

          const SizedBox(height: 24),

          Builder(
            builder: (context) {
              final latestResult = _myResults.isNotEmpty
                  ? _myResults.first
                  : null;

              final hasResult = latestResult != null;

              final status =
                  latestResult?['qualification_status']?.toString() ??
                  'PENDING';

              final isQualified = status == 'QUALIFIED';

              return Row(
                children: [
                  _statBox(
                    'Exam Status',
                    hasResult ? 'Processed' : 'Not Available',
                    Icons.assignment_outlined,
                  ),

                  const SizedBox(width: 16),

                  _statBox(
                    'Score',
                    hasResult
                        ? '${latestResult['score'] ?? 0} / '
                              '${latestResult['total_items'] ?? 0}'
                        : '--',
                    Icons.grade_outlined,
                  ),

                  const SizedBox(width: 16),

                  _statBox(
                    'Qualification',
                    hasResult
                        ? isQualified
                              ? 'Qualified'
                              : 'Not Qualified'
                        : 'Pending',
                    Icons.verified_outlined,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 32),

          const Text(
            'Quick Access',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 12),

          _functionCard(
            Icons.assignment_outlined,
            'View Exam Result',
            'Check your admission examination score.',
            'My Result',
          ),

          _functionCard(
            Icons.verified_outlined,
            'Qualification Status',
            'Check whether you qualified for admission.',
            'Qualification',
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primaryStart),

            const SizedBox(height: 14),

            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }

  Widget _functionCard(
    IconData icon,
    String title,
    String subtitle,
    String destination,
  ) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = destination;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryStart),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right, color: AppColors.textGray),
          ],
        ),
      ),
    );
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
                  onPressed: isFull || isOtherSchedule
                      ? null
                      : () {
                          _confirmScheduleBooking(exam, schedule);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    isOtherSchedule
                        ? 'Unavailable'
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

              const Text('Are you sure you want to select this schedule?'),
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

  Future<void> _loadMyResults() async {
    try {
      final results = await AuthService.getMyAdmissionResults(widget.token);

      if (!mounted) {
        return;
      }

      setState(() {
        _myResults = results;
        _isLoadingResults = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingResults = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission result.')),
      );
    }
  }

  Widget _buildResultPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryStart),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Result',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 20),

          if (_myResults.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: const Text(
                'No examination result available yet.',
                style: TextStyle(color: AppColors.textGray),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _myResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final result = _myResults[index];

                  final score = result['score'] ?? 0;

                  final totalItems = result['total_items'] ?? 0;

                  final status =
                      result['qualification_status']?.toString() ?? '-';

                  final isQualified = status == 'QUALIFIED';

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE3E7EF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result['exam_title']?.toString() ??
                              'Admission Examination',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Row(
                          children: [
                            _resultInfoBox(
                              'Score',
                              '$score / $totalItems',
                              Icons.grade_outlined,
                            ),

                            const SizedBox(width: 12),

                            _resultInfoBox(
                              'Qualifying Score',
                              result['qualifying_score']?.toString() ?? '0',
                              Icons.flag_outlined,
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isQualified
                                      ? Colors.green.withValues(alpha: 0.08)
                                      : Colors.red.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isQualified
                                          ? 'QUALIFIED'
                                          : 'NOT QUALIFIED',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isQualified
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    const Text(
                                      'Qualification',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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
  }

  Widget _resultInfoBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primaryStart, size: 20),

            const SizedBox(height: 10),

            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQualificationPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryStart),
      );
    }

    final latestResult = _myResults.isNotEmpty ? _myResults.first : null;

    final status =
        latestResult?['qualification_status']?.toString() ?? 'PENDING';

    final isQualified = status == 'QUALIFIED';

    final hasResult = latestResult != null;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Qualification Status',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE3E7EF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status',
                  style: TextStyle(fontSize: 14, color: AppColors.textGray),
                ),

                const SizedBox(height: 8),

                Text(
                  hasResult
                      ? isQualified
                            ? 'QUALIFIED'
                            : 'NOT QUALIFIED'
                      : 'PENDING',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: !hasResult
                        ? AppColors.textDark
                        : isQualified
                        ? Colors.green
                        : Colors.red,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  !hasResult
                      ? 'Your qualification status will appear here after your admission examination has been processed.'
                      : isQualified
                      ? 'Congratulations. You have met the qualifying score for this admission examination.'
                      : 'You did not meet the qualifying score for this admission examination.',
                  style: const TextStyle(color: AppColors.textGray),
                ),

                if (hasResult) ...[
                  const SizedBox(height: 20),

                  Text(
                    'Exam: ${latestResult['exam_title'] ?? 'Admission Examination'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Score: ${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}',
                    style: const TextStyle(color: AppColors.textGray),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Qualifying Score: ${latestResult['qualifying_score'] ?? 0}',
                    style: const TextStyle(color: AppColors.textGray),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoutItem() {
    return InkWell(
      onTap: _confirmLogout,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Icon(Icons.logout, size: 19, color: AppColors.sidebarText),
            SizedBox(width: 12),
            Text(
              'Logout',
              style: TextStyle(fontSize: 13, color: AppColors.sidebarText),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _loadApplicantAdmissionIntakes() async {
    setState(() {
      _isLoadingRequirements = true;
    });

    try {
      final intakes = await AuthService.getApplicantAdmissionIntakes(
        widget.token,
      );

      if (!mounted) return;

      int? selectedIntakeId;

      if (intakes.isNotEmpty) {
        final appliedIntakes = intakes.where(
          (intake) => intake['has_applied'] == true,
        );

        if (appliedIntakes.isNotEmpty) {
          selectedIntakeId = appliedIntakes.first['id'];
        } else {
          selectedIntakeId = intakes.first['id'];
        }
      }

      setState(() {
        _admissionIntakes = intakes;
        _selectedIntakeId = selectedIntakeId;
      });

      if (selectedIntakeId == null) {
        setState(() {
          _admissionRequirements = [];
          _applicantApplication = null;
          _isLoadingRequirements = false;
        });
        return;
      }

      final selectedIntake = intakes.firstWhere(
        (intake) => intake['id'] == selectedIntakeId,
      );

      final hasApplied = selectedIntake['has_applied'] == true;

      if (hasApplied) {
        await _loadAdmissionRequirements();
      } else {
        if (!mounted) return;

        setState(() {
          _admissionRequirements = [];
          _applicantApplication = null;
          _isLoadingRequirements = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingRequirements = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );
    }
  }

  Future<void> _selectAdmissionIntake(int intakeId) async {
    setState(() {
      _selectedIntakeId = intakeId;
      _admissionRequirements = [];
      _applicantApplication = null;
      _isLoadingRequirements = true;
    });

    final selectedIntake = _admissionIntakes.firstWhere(
      (intake) => intake['id'] == intakeId,
    );

    final hasApplied = selectedIntake['has_applied'] == true;

    if (hasApplied) {
      await _loadAdmissionRequirements();
    } else {
      if (!mounted) return;

      setState(() {
        _isLoadingRequirements = false;
      });
    }
  }

  Future<void> _applyToSelectedAdmissionIntake() async {
    final intakeId = _selectedIntakeId;

    if (intakeId == null || _isApplyingToIntake) {
      return;
    }

    setState(() {
      _isApplyingToIntake = true;
    });

    try {
      await AuthService.applyToAdmissionIntake(widget.token, intakeId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admission application created successfully.'),
        ),
      );

      await _loadApplicantAdmissionIntakes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to apply for admission: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isApplyingToIntake = false;
        });
      }
    }
  }

  Future<void> _loadAdmissionRequirements() async {
    final intakeId = _selectedIntakeId;

    if (intakeId == null) {
      if (!mounted) return;

      setState(() {
        _admissionRequirements = [];
        _applicantApplication = null;
        _isLoadingRequirements = false;
      });

      return;
    }

    setState(() {
      _isLoadingRequirements = true;
    });

    try {
      final requirements = await AuthService.getAdmissionRequirements(
        widget.token,
        intakeId,
      );

      final application = await AuthService.getMyApplicantApplication(
        widget.token,
        intakeId,
      );

      if (!mounted) return;

      setState(() {
        _admissionRequirements = requirements;
        _applicantApplication = application;
        _isLoadingRequirements = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingRequirements = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission requirements: $e')),
      );
    }
  }

  Widget _buildAdmissionRequirementsPage() {
    if (_isLoadingRequirements) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryStart),
      );
    }

    if (_admissionIntakes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Admission Requirements',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Apply to an active admission application before submitting requirements.',
              style: TextStyle(fontSize: 14, color: AppColors.textGray),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.primaryStart),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No active admission application is available yet.',
                      style: TextStyle(color: AppColors.textGray),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final selectedIntake = _admissionIntakes.firstWhere(
      (intake) => intake['id'] == _selectedIntakeId,
      orElse: () => _admissionIntakes.first,
    );

    final hasApplied = selectedIntake['has_applied'] == true;
    final isOpen = selectedIntake['is_open'] == true;

    final applicationStatus =
        _applicantApplication?['verification_status']?.toString() ??
        selectedIntake['verification_status']?.toString() ??
        'NOT_SUBMITTED';

    final applicationRemarks =
        _applicantApplication?['remarks']?.toString() ?? '';

    final submissions =
        (_applicantApplication?['requirements'] as List<dynamic>?) ?? [];

    final intakeTitle =
        selectedIntake['title']?.toString() ?? 'Admission Application';

    final schoolYear = selectedIntake['school_year']?.toString() ?? '';

    final description = selectedIntake['description']?.toString() ?? '';

    final applicationStart =
        selectedIntake['application_start']?.toString() ?? '';

    final applicationEnd = selectedIntake['application_end']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Admission Requirements',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Apply for an admission intake, then upload the required documents for verification.',
            style: TextStyle(fontSize: 14, color: AppColors.textGray),
          ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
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
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryStart.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.school_outlined,
                        color: AppColors.primaryStart,
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Admission Application',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            intakeTitle,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (schoolYear.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'School Year $schoolYear',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (_admissionIntakes.length > 1)
                      SizedBox(
                        width: 280,
                        child: DropdownButtonFormField<int>(
                          value: _selectedIntakeId,
                          decoration: const InputDecoration(
                            labelText: 'Admission Intake',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: _admissionIntakes.map<DropdownMenuItem<int>>((
                            intake,
                          ) {
                            return DropdownMenuItem<int>(
                              value: intake['id'],
                              child: Text(
                                intake['title']?.toString() ??
                                    'Admission Intake',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              _selectAdmissionIntake(value);
                            }
                          },
                        ),
                      ),
                  ],
                ),

                if (description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textGray,
                    ),
                  ),
                ],

                if (applicationStart.isNotEmpty ||
                    applicationEnd.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.date_range_outlined,
                        size: 17,
                        color: AppColors.textGray,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Application Period: '
                          '${applicationStart.isEmpty ? '-' : applicationStart} '
                          'to '
                          '${applicationEnd.isEmpty ? '-' : applicationEnd}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 18),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isOpen
                            ? Colors.green.withValues(alpha: 0.08)
                            : Colors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isOpen ? 'APPLICATION OPEN' : 'APPLICATION CLOSED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isOpen ? Colors.green : Colors.red,
                        ),
                      ),
                    ),

                    const Spacer(),

                    if (!hasApplied)
                      ElevatedButton.icon(
                        onPressed: !isOpen || _isApplyingToIntake
                            ? null
                            : _applyToSelectedAdmissionIntake,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryStart,
                          foregroundColor: Colors.white,
                        ),
                        icon: _isApplyingToIntake
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_outlined),
                        label: Text(
                          _isApplyingToIntake
                              ? 'Applying...'
                              : 'Apply for Admission',
                        ),
                      )
                    else
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 18,
                            color: Colors.green,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'Applied',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (!hasApplied)
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE3E7EF)),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 48,
                      color: AppColors.textGray,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Apply for this admission application first.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'The admission requirements selected by OSAS will appear here after you apply.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textGray),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Container(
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
                    Icons.verified_user_outlined,
                    color: AppColors.primaryStart,
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Application Status',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          applicationStatus.replaceAll('_', ' '),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),

                        if (applicationRemarks.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            applicationRemarks,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: _admissionRequirements.isEmpty
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE3E7EF)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.primaryStart,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No admission requirements have been assigned to this application yet.',
                              style: TextStyle(color: AppColors.textGray),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _admissionRequirements.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final requirement = _admissionRequirements[index];

                        final requirementId = requirement['id'];

                        Map<String, dynamic>? existingSubmission;

                        for (final submission in submissions) {
                          if (submission['requirement'] == requirementId) {
                            existingSubmission = Map<String, dynamic>.from(
                              submission,
                            );
                            break;
                          }
                        }

                        final reviewStatus =
                            existingSubmission?['review_status']?.toString() ??
                            'NOT_UPLOADED';

                        final remarks =
                            existingSubmission?['remarks']?.toString() ?? '';

                        final isUploading =
                            _uploadingRequirementId == requirementId;

                        final canUpload =
                            applicationStatus != 'FOR_VERIFICATION' &&
                            applicationStatus != 'VERIFIED';

                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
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
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryStart.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.description_outlined,
                                      color: AppColors.primaryStart,
                                    ),
                                  ),

                                  const SizedBox(width: 14),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          requirement['name']?.toString() ??
                                              'Requirement',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textDark,
                                          ),
                                        ),

                                        const SizedBox(height: 3),

                                        Row(
                                          children: [
                                            if (requirement['is_required'] ==
                                                true)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red.withValues(
                                                    alpha: 0.08,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: const Text(
                                                  'Required',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                              )
                                            else
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.textGray
                                                      .withValues(alpha: 0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: const Text(
                                                  'Optional',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.textGray,
                                                  ),
                                                ),
                                              ),

                                            if ((requirement['description']
                                                        ?.toString() ??
                                                    '')
                                                .isNotEmpty) ...[
                                              const SizedBox(width: 10),

                                              Expanded(
                                                child: Text(
                                                  requirement['description']
                                                      .toString(),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textGray,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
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
                                      color: reviewStatus == 'VALID'
                                          ? Colors.green.withValues(alpha: 0.08)
                                          : reviewStatus == 'INVALID'
                                          ? Colors.red.withValues(alpha: 0.08)
                                          : AppColors.background,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      reviewStatus.replaceAll('_', ' '),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: reviewStatus == 'VALID'
                                            ? Colors.green
                                            : reviewStatus == 'INVALID'
                                            ? Colors.red
                                            : AppColors.textGray,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              DropTarget(
                                onDragDone: (details) async {
                                  if (!canUpload || isUploading) {
                                    return;
                                  }

                                  if (details.files.isEmpty) {
                                    return;
                                  }

                                  final file = details.files.first;
                                  final fileName = file.name;

                                  final extension = fileName
                                      .split('.')
                                      .last
                                      .toLowerCase();

                                  const allowedExtensions = [
                                    'pdf',
                                    'jpg',
                                    'jpeg',
                                    'png',
                                  ];

                                  if (!allowedExtensions.contains(extension)) {
                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Only PDF, JPG, JPEG, and PNG files are allowed.',
                                        ),
                                      ),
                                    );

                                    return;
                                  }

                                  final fileBytes = await file.readAsBytes();

                                  if (fileBytes.length > 5 * 1024 * 1024) {
                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'File size must not exceed 5 MB.',
                                        ),
                                      ),
                                    );

                                    return;
                                  }

                                  setState(() {
                                    _uploadingRequirementId = requirementId;
                                  });

                                  try {
                                    await AuthService.uploadAdmissionRequirement(
                                      widget.token,
                                      intakeId: _selectedIntakeId!,
                                      requirementId: requirementId,
                                      fileBytes: fileBytes,
                                      fileName: fileName,
                                    );

                                    await _loadAdmissionRequirements();

                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Requirement uploaded successfully.',
                                        ),
                                      ),
                                    );
                                  } catch (e) {
                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Upload failed: $e',
                                        ),
                                      ),
                                    );
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _uploadingRequirementId = null;
                                      });
                                    }
                                  }
                                },
                                child: InkWell(
                                onTap: !canUpload || isUploading
                                    ? null
                                    : () async {
                                        final result = await FilePicker.platform
                                            .pickFiles(
                                              type: FileType.custom,
                                              allowedExtensions: [
                                                'pdf',
                                                'jpg',
                                                'jpeg',
                                                'png',
                                              ],
                                              withData: true,
                                            );

                                        if (result == null ||
                                            result.files.isEmpty) {
                                          return;
                                        }

                                        final file = result.files.first;

                                        if (file.bytes == null) {
                                          if (!mounted) return;

                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Unable to read selected file.',
                                              ),
                                            ),
                                          );

                                          return;
                                        }

                                        setState(() {
                                          _uploadingRequirementId =
                                              requirementId;
                                        });

                                        try {
                                          await AuthService.uploadAdmissionRequirement(
                                            widget.token,
                                            intakeId: _selectedIntakeId!,
                                            requirementId: requirementId,
                                            fileBytes: file.bytes!,
                                            fileName: file.name,
                                          );

                                          await _loadAdmissionRequirements();

                                          if (!mounted) return;

                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Requirement uploaded successfully.',
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!mounted) return;

                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Upload failed: $e',
                                              ),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(() {
                                              _uploadingRequirementId = null;
                                            });
                                          }
                                        }
                                      },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 28,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFC),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: canUpload
                                          ? AppColors.primaryStart.withValues(
                                              alpha: 0.45,
                                            )
                                          : const Color(0xFFE3E7EF),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      if (isUploading)
                                        const SizedBox(
                                          width: 34,
                                          height: 34,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 3,
                                            color: AppColors.primaryStart,
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryStart
                                                .withValues(alpha: 0.08),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            existingSubmission == null
                                                ? Icons.cloud_upload_outlined
                                                : Icons
                                                      .published_with_changes_outlined,
                                            color: AppColors.primaryStart,
                                            size: 26,
                                          ),
                                        ),

                                      const SizedBox(height: 12),

                                      Text(
                                        isUploading
                                            ? 'Uploading file...'
                                            : existingSubmission == null
                                            ? 'Upload your file here'
                                            : 'Replace uploaded file',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textDark,
                                        ),
                                      ),

                                      const SizedBox(height: 5),

                                      Text(
                                        canUpload
                                            ? 'Click to browse your files'
                                            : 'File upload is currently locked',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textGray,
                                        ),
                                      ),

                                      const SizedBox(height: 8),

                                      const Text(
                                        'PDF, JPG or PNG • Maximum 5 MB',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textGray,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              ),

                              if (existingSubmission != null) ...[
                                const SizedBox(height: 12),

                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      size: 17,
                                      color: AppColors.primaryStart,
                                    ),

                                    const SizedBox(width: 7),

                                    const Text(
                                      'File uploaded',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),

                                    const Spacer(),

                                    if (canUpload)
                                      TextButton.icon(
                                        onPressed: isUploading
                                            ? null
                                            : () async {
                                                final result = await FilePicker
                                                    .platform
                                                    .pickFiles(
                                                      type: FileType.custom,
                                                      allowedExtensions: [
                                                        'pdf',
                                                        'jpg',
                                                        'jpeg',
                                                        'png',
                                                      ],
                                                      withData: true,
                                                    );

                                                if (result == null ||
                                                    result.files.isEmpty) {
                                                  return;
                                                }

                                                final file = result.files.first;

                                                if (file.bytes == null) {
                                                  return;
                                                }

                                                setState(() {
                                                  _uploadingRequirementId =
                                                      requirementId;
                                                });

                                                try {
                                                  await AuthService.uploadAdmissionRequirement(
                                                    widget.token,
                                                    intakeId:
                                                        _selectedIntakeId!,
                                                    requirementId:
                                                        requirementId,
                                                    fileBytes: file.bytes!,
                                                    fileName: file.name,
                                                  );

                                                  await _loadAdmissionRequirements();
                                                } catch (e) {
                                                  if (!mounted) return;

                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Upload failed: $e',
                                                      ),
                                                    ),
                                                  );
                                                } finally {
                                                  if (mounted) {
                                                    setState(() {
                                                      _uploadingRequirementId =
                                                          null;
                                                    });
                                                  }
                                                }
                                              },
                                        icon: const Icon(
                                          Icons.refresh,
                                          size: 16,
                                        ),
                                        label: const Text('Replace'),
                                      ),
                                  ],
                                ),
                              ],

                              if (remarks.isNotEmpty) ...[
                                const SizedBox(height: 10),

                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(
                                      alpha: 0.06,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Remarks: $remarks',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGray,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _isSubmittingRequirements ||
                        _admissionRequirements.isEmpty ||
                        applicationStatus == 'FOR_VERIFICATION' ||
                        applicationStatus == 'VERIFIED'
                    ? null
                    : () async {
                        setState(() {
                          _isSubmittingRequirements = true;
                        });

                        try {
                          await AuthService.submitAdmissionRequirements(
                            widget.token,
                            _selectedIntakeId!,
                          );

                          await _loadAdmissionRequirements();

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Requirements submitted for verification.',
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Submission failed: $e')),
                          );
                        } finally {
                          if (mounted) {
                            setState(() {
                              _isSubmittingRequirements = false;
                            });
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryStart,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isSubmittingRequirements
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Submit Requirements'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
