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

}
