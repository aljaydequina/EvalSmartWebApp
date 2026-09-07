part of '../student_dashboard.dart';

class _StudentDashboardState
    extends State<StudentDashboard> {
  String _selectedMenu = 'Dashboard';

  final TextEditingController
      _invitationCodeController =
      TextEditingController();

  bool _isEnrolling = false;
  bool _isLoadingSubjects = true;

  String? _subjectsError;

  List<Map<String, dynamic>>
      _mySubjects = [];

  bool _isLoadingCalendar = true;
  String? _calendarError;
  List<Map<String, dynamic>> _academicTests = [];

  bool _isLoadingNotifications = false;
  String? _notificationsError;
  List<Map<String, dynamic>> _notifications = [];
  final Set<int> _respondingInvitationIds = <int>{};


  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadMySubjects();
    _loadAcademicCalendar();
    _loadNotifications();
  }


  @override
  void dispose() {
    _invitationCodeController.dispose();
    super.dispose();
  }


  // =========================================================
  // LOAD SUBJECTS
  // =========================================================





  // =========================================================
  // STUDENT NOTIFICATIONS / SUBJECT INVITATIONS
  // =========================================================




  Future<void> _respondToInvitation(
    Map<String, dynamic> invitation, {
    required bool accept,
  }) async {
    final invitationId = _toInt(invitation['id']);

    if (invitationId == null ||
        _respondingInvitationIds.contains(invitationId)) {
      return;
    }

    setState(() {
      _respondingInvitationIds.add(invitationId);
    });

    try {
      final result = accept
          ? await StudentService.acceptInvitation(
              token: widget.token,
              invitationId: invitationId,
            )
          : await StudentService.rejectInvitation(
              token: widget.token,
              invitationId: invitationId,
            );

      if (!mounted) return;

      final message = result['message']?.toString() ??
          (accept ? 'Invitation accepted.' : 'Invitation declined.');

      await _loadNotifications();

      if (accept) {
        await _loadMySubjects();
      }

      if (!mounted) return;

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _respondingInvitationIds.remove(invitationId);
        });
      }
    }
  }

  // =========================================================
  // ENROLL SUBJECT
  // =========================================================





  // =========================================================
  // UNENROLL
  // =========================================================

  Future<void> _confirmUnenroll(
    Map<String, dynamic> enrollment,
  ) async {
    final subject =
        _getSubject(enrollment);

    final subjectName =
        subject['name']
                ?.toString() ??
            'this subject';

    final subjectId =
        _toInt(
      subject['id'],
    );

    if (subjectId == null) {
      _showMessage(
        'Unable to determine '
        'the subject ID.',
        isError: true,
      );

      return;
    }

    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title: const Text(
            'Unenroll Subject',
          ),
          content: Text(
            'Are you sure you want '
            'to unenroll from '
            '$subjectName?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppColors.error,
                foregroundColor:
                    Colors.white,
              ),
              child: const Text(
                'Unenroll',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await StudentService
          .unenrollSubject(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) return;

      _showMessage(
        'Successfully unenrolled '
        'from $subjectName.',
      );

      await _loadMySubjects();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    }
  }


  // =========================================================
  // HELPERS
  // =========================================================

  Map<String, dynamic> _getSubject(
    Map<String, dynamic> enrollment,
  ) {
    final value =
        enrollment['subject'];

    if (value is Map) {
      return Map<String, dynamic>.from(
        value,
      );
    }

    return {};
  }


  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
      value?.toString() ?? '',
    );
  }


  String _cleanErrorMessage(
    Object error,
  ) {
    var message =
        error.toString();

    if (message.startsWith(
      'Exception: ',
    )) {
      message = message.substring(
        'Exception: '.length,
      );
    }

    return message;
  }


  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          message,
        ),
        backgroundColor:
            isError
                ? AppColors.error
                : AppColors
                    .primaryStart,
      ),
    );
  }


  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final isMobile =
        MediaQuery.sizeOf(context).width < 700;

    // Keep the existing web/desktop layout unchanged.
    // Only phones use the dedicated mobile interface below.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),

          Expanded(
            child:
                _buildContent(),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // MOBILE LAYOUT
  // =========================================================
































  Widget _mobileInvitationCard(
    Map<String, dynamic> invitation,
  ) {
    final invitationId = _toInt(invitation['id']);
    final subjectRaw = invitation['subject'];
    final invitedByRaw = invitation['invited_by'];

    final subject = subjectRaw is Map
        ? Map<String, dynamic>.from(subjectRaw)
        : <String, dynamic>{};

    final invitedBy = invitedByRaw is Map
        ? Map<String, dynamic>.from(invitedByRaw)
        : <String, dynamic>{};

    final subjectCode = subject['code']?.toString() ?? 'SUBJECT';
    final subjectName = subject['name']?.toString() ?? 'Unnamed Subject';
    final instructorName = subject['instructor_name']?.toString().trim() ?? '';
    final inviterName = invitedBy['name']?.toString().trim() ?? '';
    final inviterUsername = invitedBy['username']?.toString().trim() ?? '';

    final sender = inviterName.isNotEmpty
        ? inviterName
        : instructorName.isNotEmpty
            ? instructorName
            : inviterUsername.isNotEmpty
                ? inviterUsername
                : 'Your instructor';

    final responding = invitationId != null &&
        _respondingInvitationIds.contains(invitationId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE3E7EF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryStart.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_outlined,
                  color: AppColors.primaryStart,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$sender invited you to join',
                      style: const TextStyle(
                        color: AppColors.textGray,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$subjectCode • $subjectName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: responding
                      ? null
                      : () {
                          _respondToInvitation(
                            invitation,
                            accept: false,
                          );
                        },
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: responding
                      ? null
                      : () {
                          _respondToInvitation(
                            invitation,
                            accept: true,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                  child: responding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }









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
          decoration:
              BoxDecoration(
            color: AppColors
                .primaryStart
                .withValues(
              alpha: 0.10,
            ),
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child: Icon(
            icon,
            color:
                AppColors.primaryStart,
            size: 22,
          ),
        ),
        const SizedBox(
          width: 12,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(
                  color: AppColors
                      .textDark,
                  fontSize: 22,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
              const SizedBox(
                height: 3,
              ),
              Text(
                subtitle,
                style:
                    const TextStyle(
                  color: AppColors
                      .textGray,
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
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius
                      .circular(
                10,
              ),
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 19,
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          Text(
            value,
            style:
                const TextStyle(
              color:
                  AppColors.textDark,
              fontSize: 24,
              fontWeight:
                  FontWeight.w800,
            ),
          ),
          const SizedBox(
            height: 2,
          ),
          Text(
            title,
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }


  Widget _mobileQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        16,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: Container(
          width:
              double.infinity,
          padding:
              const EdgeInsets.all(
            16,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              16,
            ),
            border: Border.all(
              color: const Color(
                0xFFE3E7EF,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration:
                    BoxDecoration(
                  color: AppColors
                      .primaryStart
                      .withValues(
                    alpha: 0.10,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child: Icon(
                  icon,
                  color: AppColors
                      .primaryStart,
                  size: 21,
                ),
              ),
              const SizedBox(
                width: 12,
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
                        color: AppColors
                            .textDark,
                        fontSize: 14,
                        fontWeight:
                            FontWeight
                                .w700,
                      ),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color: AppColors
                            .textGray,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons
                    .chevron_right_rounded,
                color:
                    AppColors.textGray,
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _mobileMiniAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        14,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        child: Container(
          padding:
              const EdgeInsets
                  .symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: const Color(
                0xFFE3E7EF,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: AppColors
                    .primaryStart,
                size: 21,
              ),
              const SizedBox(
                width: 9,
              ),
              Expanded(
                child: Text(
                  label,
                  style:
                      const TextStyle(
                    color: AppColors
                        .textDark,
                    fontSize: 13,
                    fontWeight:
                        FontWeight
                            .w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _mobileStudentSubjectCard(
    Map<String, dynamic> enrollment, {
    bool showUnenroll = true,
  }) {
    final subject =
        _getSubject(enrollment);

    final code =
        subject['code']
                ?.toString() ??
            'SUBJECT';

    final name =
        subject['name']
                ?.toString() ??
            'Unnamed Subject';

    final instructor =
        subject['instructor_name']
                ?.toString() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius
                      .circular(
                12,
              ),
            ),
            child:
                const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 5,
                  crossAxisAlignment:
                      WrapCrossAlignment
                          .center,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color: AppColors
                            .primaryStart
                            .withValues(
                          alpha: 0.10,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          6,
                        ),
                      ),
                      child: Text(
                        code,
                        style:
                            const TextStyle(
                          fontSize: 10,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color: AppColors
                              .primaryStart,
                        ),
                      ),
                    ),
                    if (departmentCode
                        .isNotEmpty)
                      Text(
                        departmentCode,
                        style:
                            const TextStyle(
                          fontSize: 10,
                          color: AppColors
                              .textGray,
                        ),
                      ),
                  ],
                ),
                const SizedBox(
                  height: 7,
                ),
                Text(
                  name,
                  maxLines: 2,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .textDark,
                  ),
                ),
                if (instructor
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 8,
                  ),
                  _mobileMeta(
                    Icons
                        .person_outline_rounded,
                    instructor,
                  ),
                ],
                if (schedule
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileMeta(
                    Icons
                        .schedule_outlined,
                    schedule,
                  ),
                ],
              ],
            ),
          ),
          if (showUnenroll) ...[
            const SizedBox(
              width: 4,
            ),
            IconButton(
              tooltip:
                  'Unenroll',
              onPressed: () {
                _confirmUnenroll(
                  enrollment,
                );
              },
              icon:
                  const Icon(
                Icons
                    .logout_outlined,
                color:
                    AppColors.error,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }


  Widget _mobileExamCard(
    Map<String, dynamic> test,
  ) {
    final title =
        test['title']
                ?.toString() ??
            'Academic Test';

    final subjectCode =
        test['subject_code']
                ?.toString() ??
            '';

    final subjectName =
        test['subject_name']
                ?.toString() ??
            '';

    final status =
        (test['status'] ??
                'UPCOMING')
            .toString()
            .toUpperCase();

    final hasBatch =
        test['has_batch'] == true;

    final scoreStatus =
        (test['score_status'] ??
                'NOT_AVAILABLE')
            .toString()
            .toUpperCase();

    String scheduleText;

    if (hasBatch) {
      scheduleText =
          '${_formatDate(test['schedule_date'])} • '
          '${_formatTime(test['start_time'])} - '
          '${_formatTime(test['end_time'])}';
    } else {
      scheduleText =
          'Schedule to be announced';
    }

    String scoreText =
        'Score not available yet';

    if (scoreStatus ==
        'PENDING') {
      scoreText =
          'Score pending';
    } else if (scoreStatus ==
        'AVAILABLE') {
      scoreText =
          '${test['score'] ?? '-'} / '
          '${test['total_items'] ?? '-'}';
    }

    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        16,
      ),
      child: InkWell(
        onTap: () {
          _showTestInformation(
            test,
          );
        },
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: Container(
          width:
              double.infinity,
          padding:
              const EdgeInsets.all(
            16,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              16,
            ),
            border: Border.all(
              color: const Color(
                0xFFE3E7EF,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration:
                    BoxDecoration(
                  color: AppColors
                      .primaryStart
                      .withValues(
                    alpha: 0.10,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child:
                    const Icon(
                  Icons
                      .assignment_outlined,
                  color: AppColors
                      .primaryStart,
                  size: 21,
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight
                                      .w700,
                              color: AppColors
                                  .textDark,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 6,
                        ),
                        _mobileStatusChip(
                          status,
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 6,
                    ),
                    if (subjectCode
                            .isNotEmpty ||
                        subjectName
                            .isNotEmpty)
                      Text(
                        [
                          subjectCode,
                          subjectName,
                        ]
                            .where(
                              (value) =>
                                  value
                                      .isNotEmpty,
                            )
                            .join(
                              ' • ',
                            ),
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 11,
                          color: AppColors
                              .textGray,
                          fontWeight:
                              FontWeight
                                  .w500,
                        ),
                      ),
                    const SizedBox(
                      height: 9,
                    ),
                    _mobileMeta(
                      Icons
                          .schedule_outlined,
                      scheduleText,
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    _mobileMeta(
                      Icons
                          .bar_chart_outlined,
                      scoreText,
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              const Padding(
                padding:
                    EdgeInsets.only(
                  top: 10,
                ),
                child: Icon(
                  Icons
                      .chevron_right_rounded,
                  color: AppColors
                      .textGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _mobileStatusChip(
    String status,
  ) {
    return Container(
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration:
          BoxDecoration(
        color: AppColors
            .primaryStart
            .withValues(
          alpha: 0.09,
        ),
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Text(
        _prettyStatus(
          status,
        ),
        style:
            const TextStyle(
          fontSize: 9,
          color: AppColors
              .primaryStart,
          fontWeight:
              FontWeight.w700,
        ),
      ),
    );
  }


  Widget _mobileMeta(
    IconData icon,
    String text,
  ) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color:
              AppColors.textGray,
        ),
        const SizedBox(
          width: 5,
        ),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }


  Widget _mobileEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 18,
        vertical: 28,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.08,
              ),
              shape:
                  BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 22,
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          Text(
            title,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  AppColors.textDark,
              fontSize: 14,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // CONTENT ROUTING
  // =========================================================





  // =========================================================
  // SIDEBAR
  // =========================================================





  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final selected =
        _selectedMenu == label;

    return Padding(
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 16,
        vertical: 3,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu =
                label;
          });

          if (label ==
                  'Dashboard' ||
              label ==
                  'My Subjects' ||
              label ==
                  'Enroll Subject') {
            _loadMySubjects();
          }

          if (label == 'Dashboard' ||
              label == 'Calendar' ||
              label == 'Results') {
            _loadAcademicCalendar();
          }
        },
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets
                  .symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          decoration:
              BoxDecoration(
            color: selected
                ? AppColors
                    .primaryStart
                    .withValues(
                    alpha: 0.25,
                  )
                : Colors
                    .transparent,
            borderRadius:
                BorderRadius
                    .circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? Colors.white
                    : AppColors
                        .sidebarText,
              ),

              const SizedBox(
                width: 13,
              ),

              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : AppColors
                          .sidebarText,
                  fontSize: 14,
                  fontWeight:
                      selected
                          ? FontWeight
                              .w600
                          : FontWeight
                              .normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  // =========================================================
  // DASHBOARD
  // =========================================================





  // =========================================================
  // LOAD ACADEMIC CALENDAR
  // =========================================================




  List<Map<String, dynamic>> get _upcomingTests =>
      _academicTests.where((test) {
        final value = (test['status'] ?? '').toString().toUpperCase();
        return value == 'UPCOMING' || value == 'ONGOING';
      }).toList();

  List<Map<String, dynamic>> get _completedTests =>
      _academicTests.where((test) {
        return (test['status'] ?? '').toString().toUpperCase() ==
            'COMPLETED';
      }).toList();

  List<Map<String, dynamic>> get _availableResults =>
      _academicTests.where((test) {
        return (test['score_status'] ?? '').toString().toUpperCase() ==
            'AVAILABLE';
      }).toList();

  Future<void> _showTestInformation(
    Map<String, dynamic> calendarItem,
  ) async {
    final testId = _toInt(calendarItem['test_id']);
    if (testId == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final detail = await StudentService.getAcademicTestDetail(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _openTestInformationDialog(detail);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _showMessage(_cleanErrorMessage(e), isError: true);
    }
  }

  void _openTestInformationDialog(
    Map<String, dynamic> test,
  ) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final description = test['description']?.toString() ?? '';
    final instructor = test['instructor_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus = (test['score_status'] ?? 'NOT_AVAILABLE')
        .toString()
        .toUpperCase();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          titlePadding: EdgeInsets.zero,
          contentPadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
          actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryStart,
                  AppColors.primaryEnd,
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_note_outlined,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subjectCode.isNotEmpty || subjectName.isNotEmpty)
                        Text(
                          [subjectCode, subjectName]
                              .where((value) => value.isNotEmpty)
                              .join(' • '),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailRow('Status', _prettyStatus(status)),
                  if (instructor.isNotEmpty)
                    _detailRow('Instructor', instructor),
                  _detailRow(
                    'Date',
                    hasBatch
                        ? _formatDate(test['schedule_date'])
                        : _formatDate(test['test_start_date']),
                  ),
                  _detailRow(
                    'Time',
                    hasBatch
                        ? '${_formatTime(test['start_time'])} - ${_formatTime(test['end_time'])}'
                        : 'Schedule to be announced',
                  ),
                  _detailRow(
                    'Batch',
                    hasBatch ? 'Assigned' : 'Not assigned yet',
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description.trim().isEmpty
                        ? 'No description provided.'
                        : description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      height: 1.45,
                    ),
                  ),
                  const Divider(height: 28),
                  _buildScoreInformation(test, scoreStatus),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: AppColors.textGray,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'The questionnaire and answer key are not available in the student portal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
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
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
              ),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }




  Widget _buildScoreInformation(
    Map<String, dynamic> test,
    String scoreStatus,
  ) {
    String text;
    IconData icon;

    if (scoreStatus == 'AVAILABLE') {
      final score = test['score']?.toString() ?? '0';
      final total = test['total_items']?.toString() ?? '-';
      final resultStatus = test['result_status']?.toString() ?? '';
      text = '$score / $total';
      if (resultStatus.isNotEmpty) {
        text += ' • ${_prettyStatus(resultStatus)}';
      }
      icon = Icons.check_circle_outline;
    } else if (scoreStatus == 'PENDING') {
      text = 'Pending result processing';
      icon = Icons.hourglass_empty;
    } else {
      text = 'Not available yet';
      icon = Icons.lock_clock_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryStart.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: AppColors.primaryStart.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryStart, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Score',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textGray,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }










  // =========================================================
  // ENROLL SUBJECT
  // =========================================================





  // =========================================================
  // MY SUBJECTS
  // =========================================================





  Widget _buildSubjectsContent({
    bool compact = false,
  }) {
    if (_isLoadingSubjects) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.all(
          32,
        ),
        alignment:
            Alignment.center,
        child:
            const CircularProgressIndicator(),
      );
    }

    if (_subjectsError != null) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.all(
          24,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            10,
          ),
          border: Border.all(
            color: const Color(
              0xFFE3E7EF,
            ),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color:
                  AppColors.error,
              size: 34,
            ),

            const SizedBox(
              height: 10,
            ),

            Text(
              _subjectsError!,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color:
                    AppColors.error,
              ),
            ),

            const SizedBox(
              height: 14,
            ),

            OutlinedButton.icon(
              onPressed:
                  _loadMySubjects,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text(
                'Try Again',
              ),
            ),
          ],
        ),
      );
    }

    if (_mySubjects.isEmpty) {
      return _placeholderBox(
        icon:
            Icons.menu_book_outlined,
        title:
            'No enrolled subjects yet',
        subtitle:
            'Enter the invitation code '
            'provided by your '
            'Department Head to enroll.',
      );
    }

    final items = compact
        ? _mySubjects.take(3).toList()
        : _mySubjects;

    return Column(
      children: [
        for (final enrollment
            in items) ...[
          _subjectCard(
            enrollment,
            showUnenroll:
                !compact,
          ),

          const SizedBox(
            height: 12,
          ),
        ],

        if (compact &&
            _mySubjects.length > 3)
          Align(
            alignment:
                Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                setState(() {
                  _selectedMenu =
                      'My Subjects';
                });
              },
              child: const Text(
                'View all subjects',
              ),
            ),
          ),
      ],
    );
  }


  Widget _subjectCard(
    Map<String, dynamic> enrollment, {
    bool showUnenroll = true,
  }) {
    final subject =
        _getSubject(enrollment);

    final code =
        subject['code']
                ?.toString() ??
            'SUBJECT';

    final name =
        subject['name']
                ?.toString() ??
            'Unnamed Subject';

    final instructor =
        subject['instructor_name']
                ?.toString() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString() ??
            '';

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        20,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius
                      .circular(10),
            ),
            child: const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
            ),
          ),

          const SizedBox(
            width: 16,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color: AppColors
                            .primaryStart
                            .withValues(
                          alpha: 0.10,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          6,
                        ),
                      ),
                      child: Text(
                        code,
                        style:
                            const TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight
                                  .bold,
                          color: AppColors
                              .primaryStart,
                        ),
                      ),
                    ),

                    if (departmentCode
                        .isNotEmpty) ...[
                      const SizedBox(
                        width: 8,
                      ),
                      Text(
                        departmentCode,
                        style:
                            const TextStyle(
                          fontSize: 11,
                          color: AppColors
                              .textGray,
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(
                  height: 8,
                ),

                Text(
                  name,
                  style:
                      const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),

                if (instructor
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 6,
                  ),
                  Text(
                    'Instructor: '
                    '$instructor',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],

                if (schedule
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    'Schedule: '
                    '$schedule',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (showUnenroll)
            TextButton.icon(
              onPressed: () {
                _confirmUnenroll(
                  enrollment,
                );
              },
              icon: const Icon(
                Icons
                    .logout_outlined,
                size: 18,
              ),
              label: const Text(
                'Unenroll',
              ),
              style:
                  TextButton.styleFrom(
                foregroundColor:
                    AppColors.error,
              ),
            ),
        ],
      ),
    );
  }


  // =========================================================
  // CALENDAR / EXAMS
  // =========================================================




















  // =========================================================
  // RESULTS
  // =========================================================





  // =========================================================
  // SETTINGS
  // =========================================================





  // =========================================================
  // REUSABLE UI
  // =========================================================

  Widget _simplePage({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style:
                const TextStyle(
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

          Text(
            subtitle,
            style:
                const TextStyle(
              fontSize: 14,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          child,
        ],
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
      padding:
          const EdgeInsets.all(
        20,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              mainAxisAlignment:
                  MainAxisAlignment
                      .center,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    fontSize: 13,
                    color: AppColors
                        .textGray,
                  ),
                ),

                const SizedBox(
                  height: 7,
                ),

                Text(
                  value,
                  style:
                      const TextStyle(
                    fontSize: 24,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius
                      .circular(10),
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
            ),
          ),
        ],
      ),
    );
  }


  Widget _sectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        22,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(
            0xFFE3E7EF,
          ),
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style:
                const TextStyle(
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          child,
        ],
      ),
    );
  }


  Widget _placeholderBox({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        28,
      ),
      decoration:
          BoxDecoration(
        color:
            AppColors.background,
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 36,
            color:
                AppColors.textGray,
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            title,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              fontSize: 15,
              fontWeight:
                  FontWeight.w600,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              fontSize: 12,
              color:
                  AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void>
      _confirmLogout() async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title: const Text(
            'Logout',
          ),
          content: const Text(
            'Are you sure you '
            'want to logout?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppColors.error,
                foregroundColor:
                    Colors.white,
              ),
              child: const Text(
                'Logout',
              ),
            ),
          ],
        );
      },
    );

    if (result != true ||
        !mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const LoginScreen(),
      ),
      (route) => false,
    );
  }
}