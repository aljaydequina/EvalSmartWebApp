import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/student_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/screens/auth/login.dart';


class StudentDashboard
    extends StatefulWidget {
  final String username;
  final String token;

  const StudentDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<StudentDashboard> createState() =>
      _StudentDashboardState();
}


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

  Future<void> _loadMySubjects() async {
    if (mounted) {
      setState(() {
        _isLoadingSubjects = true;
        _subjectsError = null;
      });
    }

    try {
      final subjects =
          await StudentService
              .getMySubjects(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _mySubjects = subjects;
        _isLoadingSubjects = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingSubjects = false;

        _subjectsError =
            _cleanErrorMessage(e);
      });
    }
  }


  // =========================================================
  // STUDENT NOTIFICATIONS / SUBJECT INVITATIONS
  // =========================================================

  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() {
        _isLoadingNotifications = true;
        _notificationsError = null;
      });
    }

    try {
      final items = await StudentService.getNotifications(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _notifications = items;
        _isLoadingNotifications = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingNotifications = false;
        _notificationsError = _cleanErrorMessage(e);
      });
    }
  }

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

  Future<void> _handleEnroll() async {
    final invitationCode =
        _invitationCodeController.text
            .trim()
            .toUpperCase();

    if (invitationCode.isEmpty) {
      _showMessage(
        'Please enter an invitation code.',
        isError: true,
      );

      return;
    }

    setState(() {
      _isEnrolling = true;
    });

    try {
      final result =
          await StudentService
              .enrollSubject(
        token: widget.token,
        invitationCode:
            invitationCode,
      );

      if (!mounted) return;

      _invitationCodeController.clear();

      final message =
          result['message']
                  ?.toString() ??
              'Successfully enrolled '
                  'in subject.';

      _showMessage(
        message,
      );

      await _loadMySubjects();

      if (!mounted) return;

      setState(() {
        _selectedMenu =
            'My Subjects';
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isEnrolling = false;
        });
      }
    }
  }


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

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Enroll Subject':
        content = _buildMobileEnrollSubject();
        break;

      case 'My Subjects':
        content = _buildMobileMySubjects();
        break;

      case 'Calendar':
        content = _buildMobileCalendar();
        break;

      case 'Results':
        content = _buildMobileResults();
        break;

      case 'Notifications':
        content = _buildMobileNotifications();
        break;

      case 'Settings':
        content = _buildMobileSettings();
        break;

      default:
        content = _buildMobileDashboard();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: SafeArea(
        child: content,
      ),
      bottomNavigationBar:
          _buildMobileBottomNavigation(),
    );
  }


  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadMySubjects(),
      _loadAcademicCalendar(),
      _loadNotifications(),
    ]);
  }


  Widget _buildMobileDashboard() {
    final visibleSubjects =
        _mySubjects.take(3).toList();
    final visibleUpcoming =
        _upcomingTests.take(2).toList();

    return RefreshIndicator(
      onRefresh:
          _refreshMobileDashboard,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                26,
              ),
              decoration:
                  const BoxDecoration(
                color:
                    AppColors.sidebarBg,
                borderRadius:
                    BorderRadius.only(
                  bottomLeft:
                      Radius.circular(26),
                  bottomRight:
                      Radius.circular(26),
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration:
                            BoxDecoration(
                          color: AppColors
                              .primaryStart,
                          borderRadius:
                              BorderRadius
                                  .circular(11),
                        ),
                        child:
                            const Icon(
                          Icons
                              .school_outlined,
                          color:
                              Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(
                        width: 11,
                      ),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'EvalSmart',
                              style:
                                  TextStyle(
                                color: Colors
                                    .white,
                                fontSize: 18,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                            Text(
                              'Student Portal',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .sidebarText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip:
                                'Notifications',
                            onPressed: () {
                              setState(() {
                                _selectedMenu =
                                    'Notifications';
                              });
                              _loadNotifications();
                            },
                            style: IconButton
                                .styleFrom(
                              backgroundColor:
                                  Colors.white
                                      .withValues(
                                alpha: 0.10,
                              ),
                              foregroundColor:
                                  Colors.white,
                            ),
                            icon:
                                const Icon(
                              Icons
                                  .notifications_none_rounded,
                              size: 21,
                            ),
                          ),
                          if (_notifications.isNotEmpty)
                            Positioned(
                              right: -1,
                              top: -2,
                              child: Container(
                                constraints:
                                    const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                decoration:
                                    const BoxDecoration(
                                  color: AppColors.error,
                                  shape: BoxShape.circle,
                                ),
                                alignment:
                                    Alignment.center,
                                child: Text(
                                  _notifications.length > 9
                                      ? '9+'
                                      : '${_notifications.length}',
                                  style:
                                      const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight:
                                        FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip:
                            'Refresh',
                        onPressed:
                            () {
                          _refreshMobileDashboard();
                        },
                        style: IconButton
                            .styleFrom(
                          backgroundColor:
                              Colors.white
                                  .withValues(
                            alpha: 0.10,
                          ),
                          foregroundColor:
                              Colors.white,
                        ),
                        icon:
                            const Icon(
                          Icons
                              .refresh_rounded,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 26,
                  ),
                  Text(
                    'Welcome back,',
                    style: TextStyle(
                      color: Colors.white
                          .withValues(
                        alpha: 0.72,
                      ),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    widget.username,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.1,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration:
                        BoxDecoration(
                      color: Colors.white
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(20),
                    ),
                    child:
                        const Text(
                      'Student',
                      style:
                          TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight:
                            FontWeight
                                .w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets
                      .fromLTRB(
                18,
                22,
                18,
                28,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child:
                            _mobileStatCard(
                          title:
                              'Subjects',
                          value:
                              '${_mySubjects.length}',
                          icon: Icons
                              .menu_book_outlined,
                        ),
                      ),
                      const SizedBox(
                        width: 12,
                      ),
                      Expanded(
                        child:
                            _mobileStatCard(
                          title:
                              'Upcoming',
                          value:
                              '${_upcomingTests.length}',
                          icon: Icons
                              .event_note_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 26,
                  ),
                  const Text(
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                          FontWeight.w800,
                      color:
                          AppColors.textDark,
                    ),
                  ),
                  const SizedBox(
                    height: 3,
                  ),
                  const Text(
                    'Common student actions',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  _mobileQuickAction(
                    icon: Icons
                        .add_circle_outline_rounded,
                    title:
                        'Enroll Subject',
                    subtitle:
                        'Use an invitation code to join a subject',
                    onTap: () {
                      setState(() {
                        _selectedMenu =
                            'Enroll Subject';
                      });
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child:
                            _mobileMiniAction(
                          icon: Icons
                              .calendar_month_outlined,
                          label:
                              'Calendar',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child:
                            _mobileMiniAction(
                          icon: Icons
                              .bar_chart_outlined,
                          label:
                              'Results',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Results';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 28,
                  ),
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
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Your enrolled classes',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_mySubjects.length >
                          3)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'My Subjects';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingSubjects)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 36,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_subjectsError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .cloud_off_outlined,
                      title:
                          'Unable to load subjects',
                      subtitle:
                          _subjectsError!,
                    )
                  else if (_mySubjects.isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .menu_book_outlined,
                      title:
                          'No enrolled subjects yet',
                      subtitle:
                          'Enroll using the invitation code provided by your department.',
                    )
                  else
                    ...visibleSubjects
                        .map(
                      (enrollment) =>
                          Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileStudentSubjectCard(
                          enrollment,
                          showUnenroll:
                              false,
                        ),
                      ),
                    ),
                  const SizedBox(
                    height: 20,
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Upcoming Exams',
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Tests scheduled for you',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_upcomingTests.length >
                          2)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingCalendar)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 30,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_calendarError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .calendar_month_outlined,
                      title:
                          'Unable to load exams',
                      subtitle:
                          _calendarError!,
                    )
                  else if (visibleUpcoming
                      .isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .event_available_outlined,
                      title:
                          'No upcoming exams',
                      subtitle:
                          'Your upcoming and ongoing tests will appear here.',
                    )
                  else
                    ...visibleUpcoming
                        .map(
                      (test) => Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileExamCard(
                          test,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildMobileEnrollSubject() {
    return RefreshIndicator(
      onRefresh:
          _loadMySubjects,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'Enroll Subject',
              subtitle:
                  'Join a class using an invitation code',
              icon: Icons
                  .add_circle_outline_rounded,
            ),
            const SizedBox(
              height: 22,
            ),
            Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.all(
                18,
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
                  const Row(
                    children: [
                      Icon(
                        Icons
                            .vpn_key_outlined,
                        color: AppColors
                            .primaryStart,
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child: Text(
                          'Invitation Code',
                          style:
                              TextStyle(
                            fontSize: 17,
                            fontWeight:
                                FontWeight
                                    .w700,
                            color: AppColors
                                .textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  const Text(
                    'Enter the 6-character code provided for your subject.',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  TextField(
                    controller:
                        _invitationCodeController,
                    enabled:
                        !_isEnrolling,
                    textCapitalization:
                        TextCapitalization
                            .characters,
                    onSubmitted:
                        (_) {
                      if (!_isEnrolling) {
                        _handleEnroll();
                      }
                    },
                    decoration:
                        InputDecoration(
                      hintText:
                          'ENTER CODE',
                      prefixIcon:
                          const Icon(
                        Icons
                            .key_rounded,
                      ),
                      filled: true,
                      fillColor:
                          AppColors
                              .background,
                      border:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius
                                .circular(
                          12,
                        ),
                      ),
                      enabledBorder:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius
                                .circular(
                          12,
                        ),
                        borderSide:
                            const BorderSide(
                          color: Color(
                            0xFFE3E7EF,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  SizedBox(
                    width:
                        double.infinity,
                    height: 48,
                    child:
                        ElevatedButton.icon(
                      onPressed:
                          _isEnrolling
                              ? null
                              : _handleEnroll,
                      icon:
                          _isEnrolling
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth:
                                        2,
                                    color:
                                        Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons
                                      .add_circle_outline_rounded,
                                ),
                      label: Text(
                        _isEnrolling
                            ? 'Enrolling...'
                            : 'Enroll Now',
                      ),
                      style:
                          ElevatedButton
                              .styleFrom(
                        backgroundColor:
                            AppColors
                                .primaryStart,
                        foregroundColor:
                            Colors.white,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 26,
            ),
            const Text(
              'My Enrolled Subjects',
              style: TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.w800,
                color:
                    AppColors.textDark,
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            if (_isLoadingSubjects)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 36,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_subjectsError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load subjects',
                subtitle:
                    _subjectsError!,
              )
            else if (_mySubjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .menu_book_outlined,
                title:
                    'No enrolled subjects yet',
                subtitle:
                    'Subjects you join will appear here.',
              )
            else
              ..._mySubjects.map(
                (enrollment) =>
                    Padding(
                  padding:
                      const EdgeInsets
                          .only(
                    bottom: 12,
                  ),
                  child:
                      _mobileStudentSubjectCard(
                    enrollment,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }


  Widget _buildMobileMySubjects() {
    return RefreshIndicator(
      onRefresh:
          _loadMySubjects,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'My Subjects',
              subtitle:
                  'Your enrolled classes',
              icon: Icons
                  .menu_book_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingSubjects)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_subjectsError != null)
              _mobileEmptyCard(
                icon:
                    Icons.cloud_off_outlined,
                title:
                    'Unable to load subjects',
                subtitle:
                    _subjectsError!,
              )
            else if (_mySubjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .menu_book_outlined,
                title:
                    'No enrolled subjects yet',
                subtitle:
                    'Use an invitation code to enroll in a subject.',
              )
            else
              ..._mySubjects.map(
                (enrollment) =>
                    Padding(
                  padding:
                      const EdgeInsets
                          .only(
                    bottom: 12,
                  ),
                  child:
                      _mobileStudentSubjectCard(
                    enrollment,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }


  Widget _buildMobileCalendar() {
    return RefreshIndicator(
      onRefresh:
          _loadAcademicCalendar,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'Academic Calendar',
              subtitle:
                  'Your scheduled academic tests',
              icon: Icons
                  .calendar_month_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingCalendar)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_calendarError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load calendar',
                subtitle:
                    _calendarError!,
              )
            else if (_academicTests.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .calendar_month_outlined,
                title:
                    'No tests posted yet',
                subtitle:
                    'Tests posted by your instructors will appear here.',
              )
            else ...[
              const Text(
                'Upcoming & Ongoing',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_upcomingTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .event_available_outlined,
                  title:
                      'No upcoming tests',
                  subtitle:
                      'You have no upcoming or ongoing academic tests.',
                )
              else
                ..._upcomingTests.map(
                  (test) =>
                      Padding(
                    padding:
                        const EdgeInsets
                            .only(
                      bottom: 12,
                    ),
                    child:
                        _mobileExamCard(
                      test,
                    ),
                  ),
                ),
              const SizedBox(
                height: 20,
              ),
              const Text(
                'Completed',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_completedTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .check_circle_outline,
                  title:
                      'No completed tests',
                  subtitle:
                      'Completed academic tests will appear here.',
                )
              else
                ..._completedTests.map(
                  (test) =>
                      Padding(
                    padding:
                        const EdgeInsets
                            .only(
                      bottom: 12,
                    ),
                    child:
                        _mobileExamCard(
                      test,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }


  Widget _buildMobileResults() {
    return RefreshIndicator(
      onRefresh:
          _loadAcademicCalendar,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'Results',
              subtitle:
                  'Your processed academic test scores',
              icon: Icons
                  .bar_chart_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingCalendar)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_calendarError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load results',
                subtitle:
                    _calendarError!,
              )
            else if (_availableResults.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .bar_chart_outlined,
                title:
                    'No results yet',
                subtitle:
                    'Scores will appear here after your answer sheet is processed.',
              )
            else
              ..._availableResults.map(
                (test) =>
                    Padding(
                  padding:
                      const EdgeInsets
                          .only(
                    bottom: 12,
                  ),
                  child:
                      _mobileExamCard(
                    test,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }


  Widget _buildMobileNotifications() {
    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title: 'Notifications',
              subtitle: 'Subject invitations from your instructors',
              icon: Icons.notifications_none_rounded,
            ),
            const SizedBox(height: 22),
            if (_isLoadingNotifications)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_notificationsError != null)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load notifications',
                subtitle: _notificationsError!,
              )
            else if (_notifications.isEmpty)
              _mobileEmptyCard(
                icon: Icons.notifications_none_rounded,
                title: 'No pending invitations',
                subtitle:
                    'Invitations sent by your instructors will appear here.',
              )
            else
              ..._notifications.map(
                (invitation) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _mobileInvitationCard(invitation),
                ),
              ),
          ],
        ),
      ),
    );
  }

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

  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.fromLTRB(
        18,
        20,
        18,
        30,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title:
                'Profile',
            subtitle:
                'Student account',
            icon: Icons
                .person_outline_rounded,
          ),
          const SizedBox(
            height: 22,
          ),
          Container(
            width:
                double.infinity,
            padding:
                const EdgeInsets.all(
              18,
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
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration:
                      BoxDecoration(
                    color: AppColors
                        .primaryStart
                        .withValues(
                      alpha: 0.10,
                    ),
                    shape:
                        BoxShape.circle,
                  ),
                  child:
                      const Icon(
                    Icons
                        .person_outline_rounded,
                    color: AppColors
                        .primaryStart,
                    size: 28,
                  ),
                ),
                const SizedBox(
                  width: 14,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        widget.username,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 18,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color: AppColors
                              .textDark,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      const Text(
                        'Student',
                        style:
                            TextStyle(
                          color: AppColors
                              .textGray,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          Container(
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
                14,
              ),
              border: Border.all(
                color: const Color(
                  0xFFE3E7EF,
                ),
              ),
            ),
            child:
                const Text(
              'Profile editing will be connected to the existing profile API later.',
              style: TextStyle(
                color:
                    AppColors.textGray,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          InkWell(
            onTap:
                _confirmLogout,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            child: Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius
                        .circular(
                  14,
                ),
                border: Border.all(
                  color: const Color(
                    0xFFE3E7EF,
                  ),
                ),
              ),
              child:
                  const Row(
                children: [
                  Icon(
                    Icons
                        .logout_rounded,
                    color:
                        AppColors.error,
                  ),
                  SizedBox(
                    width: 12,
                  ),
                  Expanded(
                    child: Text(
                      'Logout',
                      style:
                          TextStyle(
                        color: AppColors
                            .textDark,
                        fontWeight:
                            FontWeight
                                .w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons
                        .chevron_right,
                    color: AppColors
                        .textGray,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'My Subjects':
        currentIndex = 1;
        break;

      case 'Settings':
        currentIndex = 2;
        break;

      default:
        currentIndex = 0;
    }

    return Container(
      decoration:
          const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(
              0xFFE8EAF0,
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child:
            BottomNavigationBar(
          currentIndex:
              currentIndex,
          type:
              BottomNavigationBarType
                  .fixed,
          backgroundColor:
              Colors.white,
          elevation: 0,
          selectedItemColor:
              AppColors.primaryStart,
          unselectedItemColor:
              AppColors.textGray,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            final label =
                switch (index) {
              1 =>
                'My Subjects',
              2 =>
                'Settings',
              _ =>
                'Dashboard',
            };

            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                    'Dashboard' ||
                label ==
                    'My Subjects') {
              _loadMySubjects();
            }

            if (label ==
                'Dashboard') {
              _loadAcademicCalendar();
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .home_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .home_rounded,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .menu_book_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .menu_book_rounded,
              ),
              label:
                  'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .settings_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .settings_rounded,
              ),
              label:
                  'Settings',
            ),
          ],
        ),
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

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Enroll Subject':
        return _buildEnrollSubject();

      case 'My Subjects':
        return _buildMySubjects();

      case 'Calendar':
        return _buildExams();

      case 'Results':
        return _buildResults();

      case 'Settings':
        return _buildSettings();

      default:
        return _buildDashboardHome();
    }
  }


  // =========================================================
  // SIDEBAR
  // =========================================================

  Widget _buildSidebar() {
    return Container(
      width: 255,
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .fromLTRB(
              32,
              32,
              20,
              28,
            ),
            decoration:
                BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.white
                      .withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration:
                      BoxDecoration(
                    gradient:
                        const LinearGradient(
                      colors: [
                        AppColors
                            .primaryStart,
                        AppColors
                            .primaryEnd,
                      ],
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(8),
                  ),
                  child: const Icon(
                    Icons
                        .school_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(
                  width: 12,
                ),

                const Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'EvalSmart',
                      style: TextStyle(
                        color:
                            Colors.white,
                        fontSize: 19,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),
                    Text(
                      'Student Portal',
                      style: TextStyle(
                        color: AppColors
                            .sidebarText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          _sidebarItem(
            Icons.dashboard_outlined,
            'Dashboard',
          ),

          _sidebarItem(
            Icons.add_circle_outline,
            'Enroll Subject',
          ),

          _sidebarItem(
            Icons.menu_book_outlined,
            'My Subjects',
          ),

          _sidebarItem(
            Icons.calendar_month_outlined,
            'Calendar',
          ),

          _sidebarItem(
            Icons.bar_chart_outlined,
            'Results',
          ),

          _sidebarItem(
            Icons.settings_outlined,
            'Settings',
          ),

          const Spacer(),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .fromLTRB(
              32,
              22,
              20,
              22,
            ),
            decoration:
                BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white
                      .withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                const Text(
                  'Logged in as:',
                  style: TextStyle(
                    color: AppColors
                        .sidebarText,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(
                  height: 7,
                ),

                Text(
                  widget.username,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight:
                        FontWeight
                            .w600,
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                InkWell(
                  onTap:
                      _confirmLogout,
                  borderRadius:
                      BorderRadius
                          .circular(8),
                  child:
                      const Padding(
                    padding:
                        EdgeInsets
                            .symmetric(
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout,
                          size: 20,
                          color:
                              Colors.white,
                        ),
                        SizedBox(
                          width: 12,
                        ),
                        Text(
                          'Logout',
                          style:
                              TextStyle(
                            color: Colors
                                .white,
                            fontSize: 14,
                            fontWeight:
                                FontWeight
                                    .w500,
                          ),
                        ),
                      ],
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

  Widget _buildDashboardHome() {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'STUDENT',
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  FontWeight.w600,
              letterSpacing: 0.5,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 5,
          ),

          const Text(
            'Student Dashboard',
            style: TextStyle(
              fontSize: 26,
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
            'Welcome back, '
            '${widget.username}!',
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

          Row(
            children: [
              Expanded(
                child: _statCard(
                  title:
                      'Enrolled Subjects',
                  value:
                      '${_mySubjects.length}',
                  icon: Icons
                      .menu_book_outlined,
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: _statCard(
                  title:
                      'Upcoming Exams',
                  value: '0',
                  icon: Icons
                      .description_outlined,
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: _statCard(
                  title:
                      'Completed Exams',
                  value: '0',
                  icon: Icons
                      .check_circle_outline,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 28,
          ),

          _sectionCard(
            title: 'My Subjects',
            child:
                _buildSubjectsContent(
              compact: true,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          _sectionCard(
            title:
                'Latest Results',
            child: _availableResults.isEmpty
                ? _placeholderBox(
                    icon: Icons.bar_chart_outlined,
                    title: 'No exam results yet',
                    subtitle: 'Your completed exam results will appear here after processing.',
                  )
                : Column(
                    children: _availableResults
                        .take(3)
                        .map(_examCard)
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // LOAD ACADEMIC CALENDAR
  // =========================================================

  Future<void> _loadAcademicCalendar() async {
    if (mounted) {
      setState(() {
        _isLoadingCalendar = true;
        _calendarError = null;
      });
    }

    try {
      final tests = await StudentService.getAcademicCalendar(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _academicTests = tests;
        _isLoadingCalendar = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingCalendar = false;
        _calendarError = _cleanErrorMessage(e);
      });
    }
  }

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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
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

  String _prettyStatus(String value) {
    return value
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  String _formatDate(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Schedule to be announced';
    }

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  String _formatTime(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'TBA';
    }

    final parts = value.toString().split(':');
    if (parts.length < 2) return value.toString();
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value.toString();

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  // =========================================================
  // ENROLL SUBJECT
  // =========================================================

  Widget _buildEnrollSubject() {
    return SingleChildScrollView(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Enroll Subject',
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
            'Enter the invitation code '
            'provided by your '
            'Department Head.',
            style: TextStyle(
              fontSize: 14,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          Container(
            width: 680,
            padding:
                const EdgeInsets.all(
              24,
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
                  BorderRadius
                      .circular(12),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.key_outlined,
                      color: AppColors
                          .primaryStart,
                    ),
                    SizedBox(
                      width: 10,
                    ),
                    Text(
                      'Enter Invitation Code',
                      style:
                          TextStyle(
                        fontSize: 18,
                        fontWeight:
                            FontWeight
                                .bold,
                        color: AppColors
                            .textDark,
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 10,
                ),

                const Text(
                  'Enter the 6-character '
                  'code generated for '
                  'your subject.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors
                        .textGray,
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                TextField(
                  controller:
                      _invitationCodeController,
                  enabled:
                      !_isEnrolling,
                  textCapitalization:
                      TextCapitalization
                          .characters,
                  onSubmitted: (_) {
                    if (!_isEnrolling) {
                      _handleEnroll();
                    }
                  },
                  decoration:
                      InputDecoration(
                    hintText:
                        'ENTER INVITATION CODE',
                    prefixIcon:
                        const Icon(
                      Icons
                          .vpn_key_outlined,
                    ),
                    filled: true,
                    fillColor:
                        AppColors
                            .background,
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius
                              .circular(8),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                SizedBox(
                  width:
                      double.infinity,
                  height: 48,
                  child:
                      ElevatedButton.icon(
                    onPressed:
                        _isEnrolling
                            ? null
                            : _handleEnroll,
                    icon: _isEnrolling
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(
                              strokeWidth:
                                  2,
                              color: Colors
                                  .white,
                            ),
                          )
                        : const Icon(
                            Icons
                                .menu_book_outlined,
                          ),
                    label: Text(
                      _isEnrolling
                          ? 'Enrolling...'
                          : 'Enroll Now',
                    ),
                    style:
                        ElevatedButton
                            .styleFrom(
                      backgroundColor:
                          AppColors
                              .primaryStart,
                      foregroundColor:
                          Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          const Text(
            'My Enrolled Subjects',
            style: TextStyle(
              fontSize: 19,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          SizedBox(
            width: 680,
            child:
                _buildSubjectsContent(),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // MY SUBJECTS
  // =========================================================

  Widget _buildMySubjects() {
    return _simplePage(
      title: 'My Subjects',
      subtitle:
          'View your enrolled '
          'subjects',
      child:
          _buildSubjectsContent(),
    );
  }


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

  Widget _buildExams() {
    return _simplePage(
      title: 'Academic Calendar',
      subtitle: 'View scheduled tests from your enrolled subjects',
      child: _buildCalendarContent(),
    );
  }

  Widget _buildCalendarContent() {
    if (_isLoadingCalendar) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_calendarError != null) {
      return _calendarErrorBox();
    }

    if (_academicTests.isEmpty) {
      return _placeholderBox(
        icon: Icons.calendar_month_outlined,
        title: 'No tests posted yet',
        subtitle: 'Tests posted by instructors in your enrolled subjects will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming & Ongoing',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_upcomingTests.isEmpty)
          _placeholderBox(
            icon: Icons.event_available_outlined,
            title: 'No upcoming tests',
            subtitle: 'You have no upcoming or ongoing academic tests.',
          )
        else
          ..._upcomingTests.map(_examCard),
        const SizedBox(height: 28),
        const Text(
          'Completed',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_completedTests.isEmpty)
          _placeholderBox(
            icon: Icons.check_circle_outline,
            title: 'No completed tests',
            subtitle: 'Completed academic tests will appear here.',
          )
        else
          ..._completedTests.map(_examCard),
      ],
    );
  }

  Widget _calendarErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 34),
          const SizedBox(height: 10),
          Text(
            _calendarError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _loadAcademicCalendar,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _examCard(Map<String, dynamic> test) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus = (test['score_status'] ?? 'NOT_AVAILABLE')
        .toString()
        .toUpperCase();

    String scheduleText;
    if (hasBatch) {
      scheduleText = '${_formatDate(test['schedule_date'])} • '
          '${_formatTime(test['start_time'])} - ${_formatTime(test['end_time'])}';
    } else {
      scheduleText = 'Schedule to be announced';
    }

    String scoreText = 'Score not available yet';
    if (scoreStatus == 'PENDING') {
      scoreText = 'Score pending';
    } else if (scoreStatus == 'AVAILABLE') {
      scoreText = '${test['score'] ?? '-'} / ${test['total_items'] ?? '-'}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: () => _showTestInformation(test),
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE3E7EF)),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryStart.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: AppColors.primaryStart,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          _statusChip(status),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        [subjectCode, subjectName]
                            .where((value) => value.isNotEmpty)
                            .join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        children: [
                          _smallInfo(Icons.schedule_outlined, scheduleText),
                          _smallInfo(Icons.bar_chart_outlined, scoreText),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textGray),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: AppColors.textGray),
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryStart.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _prettyStatus(status),
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.primaryStart,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }


  // =========================================================
  // RESULTS
  // =========================================================

  Widget _buildResults() {
    return _simplePage(
      title: 'Results',
      subtitle: 'View processed scores from your completed academic tests',
      child: _isLoadingCalendar
          ? const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          : _calendarError != null
              ? _calendarErrorBox()
              : _availableResults.isEmpty
                  ? _placeholderBox(
                      icon: Icons.bar_chart_outlined,
                      title: 'No results yet',
                      subtitle: 'Scores will appear here after your answer sheet is scanned and processed.',
                    )
                  : Column(
                      children: _availableResults.map(_examCard).toList(),
                    ),
    );
  }


  // =========================================================
  // SETTINGS
  // =========================================================

  Widget _buildSettings() {
    return _simplePage(
      title: 'Profile',
      subtitle:
          'Manage your personal '
          'information',
      child: Container(
        width: 680,
        padding:
            const EdgeInsets.all(
          24,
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
              CrossAxisAlignment
                  .start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor:
                      AppColors
                          .primaryStart,
                  child: Icon(
                    Icons
                        .person_outline,
                    color: Colors.white,
                    size: 38,
                  ),
                ),

                const SizedBox(
                  width: 18,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        widget.username,
                        style:
                            const TextStyle(
                          fontSize: 20,
                          fontWeight:
                              FontWeight
                                  .bold,
                          color: AppColors
                              .textDark,
                        ),
                      ),

                      const SizedBox(
                        height: 5,
                      ),

                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 10,
                          vertical: 5,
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
                            20,
                          ),
                        ),
                        child:
                            const Text(
                          'Student',
                          style:
                              TextStyle(
                            fontSize: 11,
                            color: AppColors
                                .primaryStart,
                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 24,
            ),

            const Divider(),

            const SizedBox(
              height: 18,
            ),

            const Text(
              'Profile editing will '
              'be connected to the '
              'existing profile API '
              'later.',
              style: TextStyle(
                color:
                    AppColors.textGray,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }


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