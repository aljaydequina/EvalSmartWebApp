part of '../instructor_dashboard.dart';

extension _InstructorSubjectsActions on _InstructorDashboardState {
  Future<void> _loadSubjects({bool showMainLoader = false}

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

  void _openSubject(Map<String, dynamic> subject) {
    setState(() {
      _selectedSubject = subject;

      _selectedSubjectTab = 'Overview';

      _enrolledStudents = [];
      _availableStudents = [];
      _tests = [];
    });
  }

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
  }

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

  Widget _buildMobileMySubjects() {
    return RefreshIndicator(
      onRefresh: () => _loadSubjects(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title: 'My Subjects',
              subtitle: 'Subjects assigned to you',
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 22),
            if (_isLoadingSubjects)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_subjectError != null && _subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load subjects',
                subtitle: _subjectError!,
              )
            else if (_subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.menu_book_outlined,
                title: 'No assigned subjects',
                subtitle: 'Your assigned subjects will appear here.',
              )
            else
              ..._subjects.map(
                (subject) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _mobileSubjectCard(subject),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileSubjectDetails() {
    final subject = _selectedSubject!;
    final code = subject['code']?.toString() ?? '';
    final name = subject['name']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedSubject = null;
                    _selectedSubjectTab = 'Overview';
                  });
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE3E7EF)),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      code,
                      style: const TextStyle(
                        color: AppColors.primaryStart,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF1F6),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _mobileSubjectTab(
                    'Overview',
                    Icons.dashboard_outlined,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Students',
                    Icons.people_outline,
                  ),
                ),
                Expanded(
                  child: _mobileSubjectTab(
                    'Tests',
                    Icons.assignment_outlined,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),
          if (_selectedSubjectTab == 'Students') _buildStudents(subject),
          if (_selectedSubjectTab == 'Tests') _buildTests(subject),
        ],
      ),
    );
  }

  Widget _mobileSubjectTab(String label, IconData icon) {
    final selected = _selectedSubjectTab == label;

    return InkWell(
      onTap: () => _selectSubjectTab(label),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primaryStart : AppColors.textGray,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? AppColors.primaryStart : AppColors.textGray,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileSubjectCard(Map<String, dynamic> subject) {
    final code = subject['code']?.toString() ?? '';
    final name = subject['name']?.toString() ?? '';
    final schedule = subject['schedule']?.toString() ?? '';
    final enrolled = _toInt(subject['enrolled_students']) ?? 0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openSubject(subject),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE3E7EF)),
          ),
          child: Row(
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
                  Icons.menu_book_outlined,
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
                      code,
                      style: const TextStyle(
                        color: AppColors.primaryStart,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 7,
                      children: [
                        _mobileMeta(
                          Icons.people_outline_rounded,
                          '$enrolled student${enrolled == 1 ? '' : 's'}',
                        ),
                        if (schedule.isNotEmpty)
                          _mobileMeta(Icons.schedule_outlined, schedule),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _totalStudents() {
    int total = 0;

    for (final subject in _subjects) {
      total += _toInt(subject['enrolled_students']) ?? 0;
    }

    return total;
  }

  Widget _buildMySubjects() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'My Subjects',

                      style: TextStyle(
                        fontSize: 25,

                        fontWeight: FontWeight.bold,

                        color: AppColors.textDark,
                      ),
                    ),

                    SizedBox(height: 6),

                    Text(
                      'Subjects assigned to you by your Department Head.',

                      style: TextStyle(color: AppColors.textGray),
                    ),
                  ],
                ),
              ),

              IconButton(
                onPressed: _isRefreshingSubjects
                    ? null
                    : () {
                        _loadSubjects();
                      },

                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          const SizedBox(height: 28),

          _buildSubjects(dashboardMode: false),
        ],
      ),
    );
  }

  Widget _buildSubjects({required bool dashboardMode}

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
            ],
          ),

          const Divider(height: 1),

          const SizedBox(height: 28),

          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),

          if (_selectedSubjectTab == 'Students') _buildStudents(subject),

          if (_selectedSubjectTab == 'Tests') _buildTests(subject),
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

}
