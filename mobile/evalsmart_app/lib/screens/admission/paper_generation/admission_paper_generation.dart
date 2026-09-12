part of '../admission_exams.dart';

extension _AdmissionPaperGenerationActions on _AdmissionExamsScreenState {
  Future<void> _showGeneratePaperDialog(dynamic exam) async {
    setState(() {
      _isLoadingApplicants = true;
    });

    try {
      final applicants = await AuthService.getApplicants(widget.token);

      if (!mounted) return;

      setState(() {
        _applicants = applicants;
        _isLoadingApplicants = false;
      });

      if (_applicants.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No applicants available.')),
        );
        return;
      }

      // ==========================================
      // FORM CONTROLLERS
      // ==========================================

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

      int? selectedApplicantId;

      bool isGenerating = false;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: const Text('Generate Exam Paper'),

                content: SizedBox(
                  width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 520,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ==========================================
                        // EXAM
                        // ==========================================
                        const Text(
                          'Exam',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          exam['title']?.toString() ?? 'Admission Exam',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ==========================================
                        // HEADER
                        // ==========================================
                        TextField(
                          controller: headerController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'School / Header',
                            hintText: 'University or school name',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ==========================================
                        // PAPER TITLE
                        // ==========================================
                        TextField(
                          controller: paperTitleController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'Paper Title',
                            hintText: 'Admission Examination',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ==========================================
                        // SUBTITLE
                        // ==========================================
                        TextField(
                          controller: subtitleController,
                          enabled: !isGenerating,
                          decoration: const InputDecoration(
                            labelText: 'Subtitle / Office',
                            hintText: 'Office of Student Affairs and Services',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ==========================================
                        // INSTRUCTIONS
                        // ==========================================
                        TextField(
                          controller: instructionsController,
                          enabled: !isGenerating,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Instructions',
                            hintText: 'Instructions for the examinee',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ==========================================
                        // APPLICANT
                        // ==========================================
                        DropdownButtonFormField<int>(
                          value: selectedApplicantId,
                          decoration: const InputDecoration(
                            labelText: 'Applicant',
                            border: OutlineInputBorder(),
                          ),
                          hint: const Text('Select applicant'),

                          items: _applicants.map<DropdownMenuItem<int>>((
                            applicant,
                          ) {
                            final firstName =
                                applicant['first_name']?.toString().trim() ??
                                '';

                            final lastName =
                                applicant['last_name']?.toString().trim() ?? '';

                            final username =
                                applicant['username']?.toString().trim() ?? '';

                            final email =
                                applicant['email']?.toString().trim() ?? '';

                            final fullName = '$firstName $lastName'.trim();

                            String displayName;

                            if (fullName.isNotEmpty) {
                              displayName = fullName;
                            } else if (username.isNotEmpty) {
                              displayName = username;
                            } else {
                              displayName = email;
                            }

                            return DropdownMenuItem<int>(
                              value: applicant['id'],
                              child: Text(displayName),
                            );
                          }).toList(),

                          onChanged: isGenerating
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    selectedApplicantId = value;
                                  });
                                },
                        ),

                        const SizedBox(height: 14),

                        // ==========================================
                        // INFO
                        // ==========================================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryStart.withValues(
                              alpha: 0.06,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 18,
                                color: AppColors.primaryStart,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'The generated answer sheet will contain applicant identification fields, question numbers, and OMR bubbles.',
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
                  // ==========================================
                  // CANCEL
                  // ==========================================
                  TextButton(
                    onPressed: isGenerating
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('Cancel'),
                  ),

                  // ==========================================
                  // GENERATE
                  // ==========================================
                  ElevatedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () async {
                            final header = headerController.text.trim();

                            final paperTitle = paperTitleController.text.trim();

                            final subtitle = subtitleController.text.trim();

                            final instructions = instructionsController.text
                                .trim();

                            // ==========================================
                            // VALIDATION
                            // ==========================================

                            if (header.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please enter a school/header name.',
                                  ),
                                ),
                              );

                              return;
                            }

                            if (paperTitle.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter a paper title.'),
                                ),
                              );

                              return;
                            }

                            if (selectedApplicantId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please select an applicant.'),
                                ),
                              );

                              return;
                            }

                            setDialogState(() {
                              isGenerating = true;
                            });

                            try {
                              final pdfBytes =
                                  await AuthService.generateAdmissionPaper(
                                    widget.token,
                                    examId: exam['id'],
                                    applicantId: selectedApplicantId!,
                                    header: header,
                                    paperTitle: paperTitle,
                                    subtitle: subtitle,
                                    instructions: instructions,
                                  );

                              if (!mounted) {
                                return;
                              }
                              downloadPdf(
                                pdfBytes,
                                'admission_exam_${exam['id']}_applicant_$selectedApplicantId.pdf',
                              );

                              debugPrint(
                                'PDF generated: ${pdfBytes.length} bytes',
                              );

                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Exam paper generated successfully.',
                                  ),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() {
                                isGenerating = false;
                              });

                              if (!mounted) {
                                return;
                              }

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to generate paper: $e'),
                                ),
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

                    label: Text(isGenerating ? 'Generating...' : 'Generate'),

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

      // ==========================================
      // CLEANUP
      // ==========================================

      headerController.dispose();
      paperTitleController.dispose();
      subtitleController.dispose();
      instructionsController.dispose();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingApplicants = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load applicants: $e')));
    }
  }


  Future<void> _showQuestionnairePrintDialog(dynamic exam) async {
    final copiesController = TextEditingController(text: '1');

    final headerController = TextEditingController(
      text: 'MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    );

    final paperTitleController = TextEditingController(
      text: 'ADMISSION EXAMINATION QUESTIONNAIRE',
    );

    final subtitleController = TextEditingController(
      text: 'Office of Student Affairs and Services',
    );

    final instructionsController = TextEditingController(
      text:
          'Read each question carefully. '
          'Record all answers on the separate OMR answer sheet.',
    );

    bool isGenerating = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<List<int>?> generatePdf() async {
              final copies = int.tryParse(copiesController.text.trim());
              final header = headerController.text.trim();
              final paperTitle = paperTitleController.text.trim();
              final subtitle = subtitleController.text.trim();
              final instructions = instructionsController.text.trim();

              if (copies == null || copies < 1 || copies > 500) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter a number of copies from 1 to 500.',
                    ),
                  ),
                );
                return null;
              }

              if (header.isEmpty || paperTitle.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Header and paper title are required.',
                    ),
                  ),
                );
                return null;
              }

              setDialogState(() {
                isGenerating = true;
              });

              try {
                return await AuthService.generateAdmissionQuestionnaire(
                  widget.token,
                  examId: exam['id'],
                  copies: copies,
                  header: header,
                  paperTitle: paperTitle,
                  subtitle: subtitle,
                  instructions: instructions,
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Failed to generate questionnaire: $e',
                      ),
                    ),
                  );
                }
                return null;
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    isGenerating = false;
                  });
                }
              }
            }

            return AlertDialog(
              title: const Text('Print Questionnaires'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 540,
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
                      const SizedBox(height: 6),
                      const Text(
                        'Questionnaire only. The OMR answer sheet is printed separately.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 18),

                      TextField(
                        controller: copiesController,
                        enabled: !isGenerating,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Number of Questionnaire Copies',
                          hintText: 'Example: 50',
                          helperText:
                              'Print any quantity you need. This is not based on the number of booked applicants.',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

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
                          labelText: 'Questionnaire Instructions',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryStart.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18,
                              color: AppColors.primaryStart,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Questions and A/B/C/D choices only. No name field, no answer key, no QR, no Applicant ID bubbles, and no OMR answer bubbles.',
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
                TextButton(
                  onPressed: isGenerating
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: isGenerating
                      ? null
                      : () async {
                          final pdfBytes = await generatePdf();

                          if (pdfBytes == null || !mounted) {
                            return;
                          }

                          downloadPdf(
                            pdfBytes,
                            'admission_exam_${exam['id']}_questionnaire.pdf',
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Questionnaire PDF generated successfully.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(
                    Icons.download_outlined,
                    size: 18,
                  ),
                  label: const Text('Download PDF'),
                ),
                ElevatedButton.icon(
                  onPressed: isGenerating
                      ? null
                      : () async {
                          final pdfBytes = await generatePdf();

                          if (pdfBytes == null || !mounted) {
                            return;
                          }

                          await Printing.layoutPdf(
                            name: '${exam['title']} - Questionnaire',
                            onLayout: (format) async {
                              return Uint8List.fromList(pdfBytes);
                            },
                          );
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
                      : const Icon(
                          Icons.print_outlined,
                          size: 18,
                        ),
                  label: Text(
                    isGenerating
                        ? 'Preparing...'
                        : 'Print Directly',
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

    copiesController.dispose();
    headerController.dispose();
    paperTitleController.dispose();
    subtitleController.dispose();
    instructionsController.dispose();
  }

}
