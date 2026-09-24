part of '../student_dashboard.dart';

extension _StudentSubjectsActions on _StudentDashboardState {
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

  Widget _buildEnrollSubject() {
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        28,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 124,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: primaryMaroon,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.20,
                    child: Image.asset(
                      'assets/images/enverga_login_background.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryMaroon,
                          primaryMaroon.withValues(alpha: 0.88),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.48, 1],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 17,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'STUDENT PORTAL',
                        style: TextStyle(
                          color: Color(0xFFEDC8D0),
                          fontSize: 10.5,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enroll Subject',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Join a subject using the invitation code provided by your instructor.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              maxWidth: 760,
            ),
            padding: const EdgeInsets.all(
              22,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                14,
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
                      width: 44,
                      height: 44,
                      decoration:
                          BoxDecoration(
                        color:
                            softMaroon,
                        borderRadius:
                            BorderRadius.circular(
                          11,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .vpn_key_rounded,
                        color:
                            primaryMaroon,
                        size: 22,
                      ),
                    ),
                    const SizedBox(
                      width: 12,
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enter Invitation Code',
                            style:
                                TextStyle(
                              color:
                                  darkText,
                              fontSize:
                                  17,
                              fontWeight:
                                  FontWeight.w800,
                            ),
                          ),
                          SizedBox(
                            height: 3,
                          ),
                          Text(
                            'Enter the 6-character code generated by your instructor.',
                            style:
                                TextStyle(
                              color:
                                  mutedText,
                              fontSize:
                                  11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 20,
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
                  style:
                      const TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                  decoration:
                      InputDecoration(
                    hintText:
                        'ENTER INVITATION CODE',
                    hintStyle:
                        const TextStyle(
                      color:
                          Color(
                        0xFF98A2B3,
                      ),
                      fontWeight:
                          FontWeight.w500,
                    ),
                    prefixIcon:
                        const Icon(
                      Icons.key_rounded,
                      color:
                          primaryMaroon,
                    ),
                    filled: true,
                    fillColor:
                        const Color(
                      0xFFFAFAFB,
                    ),
                    contentPadding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 16,
                      vertical: 17,
                    ),
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                      borderSide:
                          const BorderSide(
                        color: border,
                      ),
                    ),
                    enabledBorder:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                      borderSide:
                          const BorderSide(
                        color: border,
                      ),
                    ),
                    focusedBorder:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                      borderSide:
                          const BorderSide(
                        color:
                            primaryMaroon,
                        width: 1.5,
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
                                width: 17,
                                height: 17,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color:
                                      Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons
                                    .add_circle_outline_rounded,
                                size: 19,
                              ),
                    label: Text(
                      _isEnrolling
                          ? 'Enrolling...'
                          : 'Enroll Now',
                    ),
                    style:
                        ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor:
                          primaryMaroon,
                      foregroundColor:
                          Colors.white,
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                const Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons
                          .info_outline_rounded,
                      size: 15,
                      color:
                          mutedText,
                    ),
                    SizedBox(
                      width: 7,
                    ),
                    Expanded(
                      child: Text(
                        'Once the code is valid, you will be added to the subject automatically.',
                        style:
                            TextStyle(
                          color:
                              mutedText,
                          fontSize: 10,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 22,
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(
              20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                14,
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
                      width: 40,
                      height: 40,
                      decoration:
                          BoxDecoration(
                        color:
                            softMaroon,
                        borderRadius:
                            BorderRadius
                                .circular(
                          10,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .menu_book_rounded,
                        color:
                            primaryMaroon,
                        size: 20,
                      ),
                    ),
                    const SizedBox(
                      width: 12,
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            'My Enrolled Subjects',
                            style:
                                TextStyle(
                              color:
                                  darkText,
                              fontSize:
                                  17,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          SizedBox(
                            height: 3,
                          ),
                          Text(
                            'Subjects you have already joined.',
                            style:
                                TextStyle(
                              color:
                                  mutedText,
                              fontSize:
                                  11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isLoadingSubjects)
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal:
                              10,
                          vertical:
                              6,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              softMaroon,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            20,
                          ),
                        ),
                        child: Text(
                          '${_mySubjects.length} enrolled',
                          style:
                              const TextStyle(
                            color:
                                primaryMaroon,
                            fontSize:
                                10,
                            fontWeight:
                                FontWeight
                                    .w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(
                  height: 18,
                ),
                _buildSubjectsContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMySubjects() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 124,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _studentPrimary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.20,
                    child: Image.asset(
                      'assets/images/enverga_login_background.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _studentPrimary,
                          _studentPrimary.withValues(alpha: 0.88),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.48, 1],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 17,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'STUDENT PORTAL',
                        style: TextStyle(
                          color: Color(0xFFEDC8D0),
                          fontSize: 10.5,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'My Subjects',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'View your enrolled subjects',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSubjectsContent(),
        ],
      ),
    );
  }

}
