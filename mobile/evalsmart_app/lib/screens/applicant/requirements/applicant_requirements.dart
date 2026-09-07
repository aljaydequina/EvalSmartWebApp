part of '../applicant_dashboard.dart';

extension _ApplicantRequirementsActions on _ApplicantDashboardState {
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
