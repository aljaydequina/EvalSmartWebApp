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
        SnackBar(
          content: Text(
            'Failed to load admission applications: $e',
          ),
        ),
      );
    }
  }

  Future<void> _selectAdmissionIntake(int intakeId) async {
    setState(() {
      _selectedIntakeId = intakeId;
      _admissionRequirements = [];
      _applicantApplication = null;
      _pendingRequirementFiles.clear();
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
      await AuthService.applyToAdmissionIntake(
        widget.token,
        intakeId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Admission application created successfully.',
          ),
        ),
      );

      await _loadApplicantAdmissionIntakes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to apply for admission: $e',
          ),
        ),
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
      final requirements =
          await AuthService.getAdmissionRequirements(
        widget.token,
        intakeId,
      );

      final application =
          await AuthService.getMyApplicantApplication(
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
        SnackBar(
          content: Text(
            'Failed to load admission requirements: $e',
          ),
        ),
      );
    }
  }

  bool _requirementsLocked(String status) {
    return status == 'FOR_VERIFICATION' ||
        status == 'VERIFIED';
  }

  String _prettyStatus(String value) {
    return value.replaceAll('_', ' ');
  }

  Future<void> _addPickedRequirementFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'jpg',
        'jpeg',
        'png',
      ],
      withData: true,
    );

    if (result == null) return;

    final incoming = <Map<String, dynamic>>[];

    for (final file in result.files) {
      if (file.bytes == null) {
        continue;
      }

      if (file.size > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${file.name} exceeds the 5 MB limit.',
              ),
            ),
          );
        }

        continue;
      }

      incoming.add({
        'name': file.name,
        'bytes': file.bytes!,
        'size': file.size,
        'requirementId': null,
      });
    }

    if (incoming.isNotEmpty && mounted) {
      setState(() {
        _pendingRequirementFiles.addAll(incoming);
      });
    }
  }

  Future<void> _addDroppedRequirementFiles(
    List<dynamic> files,
  ) async {
    final incoming = <Map<String, dynamic>>[];

    const allowed = {
      'pdf',
      'jpg',
      'jpeg',
      'png',
    };

    for (final file in files) {
      final name = file.name.toString();

      final ext = name.contains('.')
          ? name.split('.').last.toLowerCase()
          : '';

      if (!allowed.contains(ext)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$name is not a supported file type.',
              ),
            ),
          );
        }

        continue;
      }

      final bytes = await file.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$name exceeds the 5 MB limit.',
              ),
            ),
          );
        }

        continue;
      }

      incoming.add({
        'name': name,
        'bytes': bytes,
        'size': bytes.length,
        'requirementId': null,
      });
    }

    if (incoming.isNotEmpty && mounted) {
      setState(() {
        _pendingRequirementFiles.addAll(incoming);
      });
    }
  }

  Future<void> _uploadPendingRequirementFiles() async {
    if (_pendingRequirementFiles.isEmpty ||
        _selectedIntakeId == null) {
      return;
    }

    final missing = _pendingRequirementFiles.any(
      (file) => file['requirementId'] == null,
    );

    if (missing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Assign a requirement to every selected file first.',
          ),
        ),
      );

      return;
    }

    setState(() {
      _isUploadingRequirementFiles = true;
    });

    try {
      for (final item
          in List<Map<String, dynamic>>.from(
        _pendingRequirementFiles,
      )) {
        await AuthService.uploadAdmissionRequirement(
          widget.token,
          intakeId: _selectedIntakeId!,
          requirementId: item['requirementId'] as int,
          fileBytes: List<int>.from(
            item['bytes'] as List,
          ),
          fileName: item['name'].toString(),
        );
      }

      if (!mounted) return;

      setState(() {
        _pendingRequirementFiles.clear();
      });

      await _loadAdmissionRequirements();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selected requirements uploaded successfully.',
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
          _isUploadingRequirementFiles = false;
        });
      }
    }
  }

  Widget _buildAdmissionRequirementsPage() {
    if (_isLoadingRequirements) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryStart,
        ),
      );
    }

    if (_admissionIntakes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Admission Requirements',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'No active admission application is available yet.',
              style: TextStyle(
                color: AppColors.textGray,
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

    final hasApplied =
        selectedIntake['has_applied'] == true;

    final isOpen =
        selectedIntake['is_open'] == true;

    final applicationStatus =
        _applicantApplication?['verification_status']
                ?.toString() ??
            selectedIntake['verification_status']
                ?.toString() ??
            'NOT_SUBMITTED';

    final applicationRemarks =
        _applicantApplication?['remarks']
                ?.toString() ??
            '';

    final submissions =
        (_applicantApplication?['requirements']
                as List<dynamic>?) ??
            [];

    final locked =
        _requirementsLocked(applicationStatus);

    Map<String, dynamic>? submissionFor(
      int requirementId,
    ) {
      for (final raw in submissions) {
        if (raw['requirement'] == requirementId) {
          return Map<String, dynamic>.from(raw);
        }
      }

      return null;
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Admission Requirements',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Upload and submit your admission documents for OSAS verification.',
            style: TextStyle(
              color: AppColors.textGray,
            ),
          ),

          const SizedBox(height: 20),

          // ADMISSION INTAKE SELECTOR
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(12),
              border: Border.all(
                color:
                    const Color(0xFFE3E7EF),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child:
                      DropdownButtonFormField<int>(
                    initialValue:
                        _selectedIntakeId,
                    decoration:
                        const InputDecoration(
                      labelText:
                          'Admission Application',
                      border:
                          OutlineInputBorder(),
                    ),
                    items: _admissionIntakes
                        .map<
                            DropdownMenuItem<
                                int>>(
                      (intake) {
                        final schoolYear =
                            (intake['school_year'] ??
                                    '')
                                .toString();

                        return DropdownMenuItem<
                            int>(
                          value:
                              intake['id'] as int,
                          child: Text(
                            '${intake['title'] ?? 'Admission'}'
                            '${schoolYear.isEmpty ? '' : ' • $schoolYear'}',
                          ),
                        );
                      },
                    ).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        _selectAdmissionIntake(
                          value,
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(width: 16),

                if (!hasApplied)
                  ElevatedButton(
                    onPressed: !isOpen ||
                            _isApplyingToIntake
                        ? null
                        : _applyToSelectedAdmissionIntake,
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          AppColors.primaryStart,
                      foregroundColor:
                          Colors.white,
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 22,
                        vertical: 18,
                      ),
                    ),
                    child: Text(
                      _isApplyingToIntake
                          ? 'Applying...'
                          : isOpen
                              ? 'Apply'
                              : 'Closed',
                    ),
                  )
                else
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration:
                        BoxDecoration(
                      color: AppColors
                          .primaryStart
                          .withValues(
                        alpha: .08,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(20),
                    ),
                    child: Text(
                      _prettyStatus(
                        applicationStatus,
                      ),
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.w600,
                        color: AppColors
                            .primaryStart,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          if (!hasApplied) ...[
            const SizedBox(height: 18),
            const Text(
              'Apply to this admission application first before uploading requirements.',
              style: TextStyle(
                color: AppColors.textGray,
              ),
            ),
          ] else ...[
            // OSAS APPLICATION REMARKS
            if (applicationRemarks.isNotEmpty) ...[
              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber
                      .withValues(alpha: .08),
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Text(
                  'OSAS remarks: $applicationRemarks',
                ),
              ),
            ],

            const SizedBox(height: 18),

            // SINGLE COMPACT DROPBOX
            if (!locked)
              DropTarget(
                onDragDone: (details) {
                  _addDroppedRequirementFiles(
                    details.files,
                  );
                },
                child: InkWell(
                  onTap:
                      _isUploadingRequirementFiles
                          ? null
                          : _addPickedRequirementFiles,
                  borderRadius:
                      BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 20,
                      vertical: 22,
                    ),
                    decoration:
                        BoxDecoration(
                      color: AppColors
                          .primaryStart
                          .withValues(
                        alpha: .035,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(12),
                      border: Border.all(
                        color: AppColors
                            .primaryStart
                            .withValues(
                          alpha: .35,
                        ),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .center,
                      children: [
                        Icon(
                          Icons
                              .cloud_upload_outlined,
                          color: AppColors
                              .primaryStart,
                        ),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Drop files here or click to select multiple files\nPDF, JPG, JPEG, PNG • Max 5 MB each',
                            textAlign:
                                TextAlign.center,
                            style: TextStyle(
                              color: AppColors
                                  .textGray,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Text(
                  applicationStatus ==
                          'VERIFIED'
                      ? 'Requirements are verified. Uploading is locked.'
                      : 'Requirements are under verification. Uploading is temporarily locked.',
                  style: const TextStyle(
                    color: AppColors.textGray,
                  ),
                ),
              ),

            // SELECTED FILES BEFORE UPLOAD
            if (_pendingRequirementFiles
                .isNotEmpty) ...[
              const SizedBox(height: 14),

              Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        const Color(0xFFE3E7EF),
                  ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Selected files',
                            style: TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                              color: AppColors
                                  .textDark,
                            ),
                          ),
                        ),
                        Text(
                          '${_pendingRequirementFiles.length} file(s)',
                          style:
                              const TextStyle(
                            fontSize: 12,
                            color: AppColors
                                .textGray,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    ...List.generate(
                      _pendingRequirementFiles
                          .length,
                      (index) {
                        final item =
                            _pendingRequirementFiles[
                                index];

                        final fileSize =
                            (item['size'] as int?) ??
                                0;

                        final sizeMb =
                            fileSize /
                                (1024 * 1024);

                        return Container(
                          margin:
                              const EdgeInsets
                                  .only(
                            bottom: 10,
                          ),
                          padding:
                              const EdgeInsets
                                  .all(12),
                          decoration:
                              BoxDecoration(
                            color: AppColors
                                .background,
                            borderRadius:
                                BorderRadius
                                    .circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons
                                    .insert_drive_file_outlined,
                                size: 22,
                                color: AppColors
                                    .primaryStart,
                              ),

                              const SizedBox(
                                width: 10,
                              ),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      item['name']
                                          .toString(),
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow
                                              .ellipsis,
                                      style:
                                          const TextStyle(
                                        fontWeight:
                                            FontWeight
                                                .w500,
                                        color:
                                            AppColors
                                                .textDark,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 2,
                                    ),
                                    Text(
                                      '${sizeMb.toStringAsFixed(2)} MB',
                                      style:
                                          const TextStyle(
                                        fontSize: 11,
                                        color:
                                            AppColors
                                                .textGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(
                                width: 12,
                              ),

                              SizedBox(
                                width: 250,
                                child:
                                    DropdownButtonFormField<
                                        int>(
                                  initialValue:
                                      item['requirementId']
                                          as int?,
                                  isExpanded: true,
                                  decoration:
                                      const InputDecoration(
                                    labelText:
                                        'Assign to requirement',
                                    isDense: true,
                                    border:
                                        OutlineInputBorder(),
                                  ),
                                  items:
                                      _admissionRequirements
                                          .map<
                                              DropdownMenuItem<
                                                  int>>(
                                    (requirement) {
                                      return DropdownMenuItem<
                                          int>(
                                        value:
                                            requirement[
                                                    'id']
                                                as int,
                                        child: Text(
                                          requirement['name']
                                                  ?.toString() ??
                                              'Requirement',
                                          overflow:
                                              TextOverflow
                                                  .ellipsis,
                                        ),
                                      );
                                    },
                                  ).toList(),
                                  onChanged:
                                      (value) {
                                    setState(() {
                                      _pendingRequirementFiles[
                                              index]
                                          [
                                          'requirementId'] = value;
                                    });
                                  },
                                ),
                              ),

                              const SizedBox(
                                width: 6,
                              ),

                              IconButton(
                                tooltip:
                                    'Remove file',
                                onPressed: () {
                                  setState(() {
                                    _pendingRequirementFiles
                                        .removeAt(
                                      index,
                                    );
                                  });
                                },
                                icon: const Icon(
                                  Icons.close,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 4),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed:
                              _isUploadingRequirementFiles
                                  ? null
                                  : () {
                                      setState(() {
                                        _pendingRequirementFiles
                                            .clear();
                                      });
                                    },
                          child:
                              const Text(
                            'Clear all',
                          ),
                        ),

                        const SizedBox(width: 8),

                        ElevatedButton.icon(
                          onPressed:
                              _isUploadingRequirementFiles
                                  ? null
                                  : _uploadPendingRequirementFiles,
                          style:
                              ElevatedButton
                                  .styleFrom(
                            backgroundColor:
                                AppColors
                                    .primaryStart,
                            foregroundColor:
                                Colors.white,
                          ),
                          icon:
                              _isUploadingRequirementFiles
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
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
                                          .upload_outlined,
                                    ),
                          label: Text(
                            _isUploadingRequirementFiles
                                ? 'Uploading...'
                                : 'Upload selected files',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),

            // EXISTING REQUIREMENTS
            Expanded(
              child: _admissionRequirements
                      .isEmpty
                  ? const Center(
                      child: Text(
                        'No admission requirements have been assigned yet.',
                        style: TextStyle(
                          color: AppColors
                              .textGray,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount:
                          _admissionRequirements
                              .length,
                      separatorBuilder:
                          (_, __) =>
                              const SizedBox(
                        height: 10,
                      ),
                      itemBuilder:
                          (context, index) {
                        final requirement =
                            _admissionRequirements[
                                index];

                        final id =
                            requirement['id']
                                as int;

                        final submission =
                            submissionFor(id);

                        final status =
                            submission?[
                                        'review_status']
                                    ?.toString() ??
                                'NOT UPLOADED';

                        final remarks =
                            submission?['remarks']
                                    ?.toString() ??
                                '';

                        final fileName =
                            submission?['file_name']
                                    ?.toString() ??
                                submission?['filename']
                                    ?.toString() ??
                                '';

                        return Container(
                          padding:
                              const EdgeInsets
                                  .all(16),
                          decoration:
                              BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius
                                    .circular(10),
                            border: Border.all(
                              color: const Color(
                                0xFFE3E7EF,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              const Icon(
                                Icons
                                    .description_outlined,
                                color: AppColors
                                    .primaryStart,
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
                                      requirement[
                                                  'name']
                                              ?.toString() ??
                                          'Requirement',
                                      style:
                                          const TextStyle(
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                        color:
                                            AppColors
                                                .textDark,
                                      ),
                                    ),

                                    if ((requirement[
                                                    'description']
                                                ?.toString() ??
                                            '')
                                        .isNotEmpty) ...[
                                      const SizedBox(
                                        height: 3,
                                      ),
                                      Text(
                                        requirement[
                                                'description']
                                            .toString(),
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              12,
                                          color:
                                              AppColors
                                                  .textGray,
                                        ),
                                      ),
                                    ],

                                    if (fileName
                                        .isNotEmpty) ...[
                                      const SizedBox(
                                        height: 6,
                                      ),
                                      Text(
                                        'Uploaded: $fileName',
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              12,
                                          color:
                                              AppColors
                                                  .textGray,
                                        ),
                                      ),
                                    ],

                                    if (remarks
                                        .isNotEmpty) ...[
                                      const SizedBox(
                                        height: 6,
                                      ),
                                      Text(
                                        'OSAS remarks: $remarks',
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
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
                                      .background,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    20,
                                  ),
                                ),
                                child: Text(
                                  _prettyStatus(
                                    status,
                                  ),
                                  style:
                                      const TextStyle(
                                    fontSize: 11,
                                    fontWeight:
                                        FontWeight
                                            .w600,
                                    color:
                                        AppColors
                                            .textGray,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 14),

            // SUBMIT TO OSAS
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _isSubmittingRequirements ||
                            _admissionRequirements
                                .isEmpty ||
                            locked
                        ? null
                        : () async {
                            setState(() {
                              _isSubmittingRequirements =
                                  true;
                            });

                            try {
                              await AuthService
                                  .submitAdmissionRequirements(
                                widget.token,
                                _selectedIntakeId!,
                              );

                              await _loadAdmissionRequirements();

                              if (!mounted) {
                                return;
                              }

                              ScaffoldMessenger
                                      .of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Requirements submitted for verification.',
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) {
                                return;
                              }

                              ScaffoldMessenger
                                      .of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Submission failed: $e',
                                  ),
                                ),
                              );
                            } finally {
                              if (mounted) {
                                setState(() {
                                  _isSubmittingRequirements =
                                      false;
                                });
                              }
                            }
                          },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      AppColors.primaryStart,
                  foregroundColor:
                      Colors.white,
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                ),
                child:
                    _isSubmittingRequirements
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Requirements',
                          ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}