import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/utils/download_helper.dart';

import 'dart:typed_data';
import 'package:printing/printing.dart';

class AdmissionExamsScreen extends StatefulWidget {
  final String token;
  final bool embedded;

  const AdmissionExamsScreen({
    super.key,
    required this.token,
    this.embedded = false,
  });

  @override
  State<AdmissionExamsScreen> createState() => _AdmissionExamsScreenState();
}

class _AdmissionExamsScreenState extends State<AdmissionExamsScreen> {
  List<dynamic> _exams = [];
  bool _isLoading = true;
  int? _expandedExamId;
  List<dynamic> _questionsForExpanded = [];
  List<dynamic> _applicants = [];
  bool _isLoadingApplicants = false;
  Map<int, List<dynamic>> _schedulesByExam = {};
  Map<int, bool> _loadingSchedules = {};
  final Map<int, List<dynamic>> _sectionsByExam = {};

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  void _loadExams() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);
      setState(() {
        _exams = exams;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _toggleExpand(int examId) async {
    if (_expandedExamId == examId) {
      setState(() {
        _expandedExamId = null;
        _questionsForExpanded = [];
      });

      return;
    }

    try {
      final questions = await AuthService.getQuestions(widget.token, examId);

      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      final sections = await AuthService.getAdmissionExamSections(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _expandedExamId = examId;
        _questionsForExpanded = questions;
        _schedulesByExam[examId] = schedules;
        _sectionsByExam[examId] = sections;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam details.')),
      );
    }
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
  }

  Future<void> _showCreateExamDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final scoreController = TextEditingController(text: '50');

    PlatformFile? pickedFile;
    DateTime? startDate;
    DateTime? endDate;

    int? selectedIntakeId;
    List<dynamic> admissionIntakes = [];

    try {
      admissionIntakes = await AuthService.getAdmissionIntakes(widget.token);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );

      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Create Admission Exam'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedIntakeId,
                  decoration: const InputDecoration(
                    labelText: 'Admission Application',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Select admission application'),
                  items: admissionIntakes.map<DropdownMenuItem<int>>((intake) {
                    final title =
                        intake['title']?.toString() ?? 'Admission Application';

                    final schoolYear = intake['school_year']?.toString() ?? '';

                    return DropdownMenuItem<int>(
                      value: intake['id'],
                      child: Text(
                        schoolYear.isEmpty ? title : '$title ($schoolYear)',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedIntakeId = value;
                    });
                  },
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: scoreController,
                  decoration: const InputDecoration(
                    labelText: 'Qualifying Score',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, startDate);
                          if (picked != null)
                            setDialogState(() => startDate = picked);
                        },
                        child: Text(
                          startDate == null
                              ? 'Start Date'
                              : '${startDate!.month}/${startDate!.day}/${startDate!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, endDate);
                          if (picked != null)
                            setDialogState(() => endDate = picked);
                        },
                        child: Text(
                          endDate == null
                              ? 'End Date'
                              : '${endDate!.month}/${endDate!.day}/${endDate!.year}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['txt'],
                      withData: true,
                    );
                    if (result != null) {
                      setDialogState(() {
                        pickedFile = result.files.first;
                      });
                    }
                  },
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: Text(
                    pickedFile == null
                        ? 'Attach Questions File (.txt)'
                        : pickedFile!.name,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  if (selectedIntakeId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please select an admission application.',
                        ),
                      ),
                    );

                    return;
                  }

                  final exam = await AuthService.createAdmissionExam(
                    widget.token,
                    titleController.text.trim(),
                    descController.text.trim(),
                    int.tryParse(scoreController.text) ?? 50,
                    intakeId: selectedIntakeId!,
                  );

                  if (startDate != null || endDate != null) {
                    await AuthService.updateExam(widget.token, exam['id'], {
                      if (startDate != null)
                        'start_date': startDate!.toIso8601String(),
                      if (endDate != null)
                        'end_date': endDate!.toIso8601String(),
                    });
                  }

                  if (pickedFile != null && pickedFile!.bytes != null) {
                    await AuthService.uploadQuestions(
                      widget.token,
                      exam['id'],
                      pickedFile!.bytes!,
                      pickedFile!.name,
                    );
                  }

                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  _loadExams();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to create exam')),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddQuestionDialog(dynamic exam) {
    final textController = TextEditingController();
    final aController = TextEditingController();
    final bController = TextEditingController();
    final cController = TextEditingController();
    final dController = TextEditingController();

    String correctAnswer = 'A';

    final nextOrder = _questionsForExpanded.length + 1;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Question'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: textController,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: aController,
                        decoration: const InputDecoration(
                          labelText: 'Choice A',
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: bController,
                        decoration: const InputDecoration(
                          labelText: 'Choice B',
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: cController,
                        decoration: const InputDecoration(
                          labelText: 'Choice C',
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: dController,
                        decoration: const InputDecoration(
                          labelText: 'Choice D',
                        ),
                      ),

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        value: correctAnswer,
                        decoration: const InputDecoration(
                          labelText: 'Correct Answer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('A')),
                          DropdownMenuItem(value: 'B', child: Text('B')),
                          DropdownMenuItem(value: 'C', child: Text('C')),
                          DropdownMenuItem(value: 'D', child: Text('D')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            correctAnswer = value;
                          });
                        },
                      ),
                    ],
                  ),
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
                  onPressed: () async {
                    if (textController.text.trim().isEmpty ||
                        aController.text.trim().isEmpty ||
                        bController.text.trim().isEmpty ||
                        cController.text.trim().isEmpty ||
                        dController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please complete all question fields.'),
                        ),
                      );

                      return;
                    }

                    try {
                      await AuthService.createQuestion(
                        widget.token,
                        examId: exam['id'],
                        questionText: textController.text.trim(),
                        choiceA: aController.text.trim(),
                        choiceB: bController.text.trim(),
                        choiceC: cController.text.trim(),
                        choiceD: dController.text.trim(),
                        correctAnswer: correctAnswer,
                        order: nextOrder,
                      );

                      if (!mounted) return;

                      Navigator.pop(dialogContext);

                      final questions = await AuthService.getQuestions(
                        widget.token,
                        exam['id'],
                      );

                      if (!mounted) return;

                      setState(() {
                        _questionsForExpanded = questions;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Question added successfully.'),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to add question.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditExamDialog(dynamic exam) async {
    final titleController = TextEditingController(text: exam['title']);

    final descController = TextEditingController(text: exam['description']);

    final scoreController = TextEditingController(
      text: exam['qualifying_score'].toString(),
    );

    List<dynamic> admissionIntakes = [];

    int? selectedIntakeId = exam['intake'] is int
        ? exam['intake']
        : int.tryParse(exam['intake']?.toString() ?? '');

    try {
      admissionIntakes = await AuthService.getAdmissionIntakes(widget.token);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );

      return;
    }

    if (!mounted) return;
    DateTime? startDate = exam['start_date'] != null
        ? DateTime.parse(exam['start_date'])
        : null;
    DateTime? endDate = exam['end_date'] != null
        ? DateTime.parse(exam['end_date'])
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit Exam'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedIntakeId,
                  decoration: const InputDecoration(
                    labelText: 'Admission Application',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Select admission application'),
                  items: admissionIntakes.map<DropdownMenuItem<int>>((intake) {
                    final title =
                        intake['title']?.toString() ?? 'Admission Application';

                    final schoolYear = intake['school_year']?.toString() ?? '';

                    return DropdownMenuItem<int>(
                      value: intake['id'],
                      child: Text(
                        schoolYear.isEmpty ? title : '$title ($schoolYear)',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedIntakeId = value;
                    });
                  },
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: scoreController,
                  decoration: const InputDecoration(
                    labelText: 'Qualifying Score',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, startDate);
                          if (picked != null)
                            setDialogState(() => startDate = picked);
                        },
                        child: Text(
                          startDate == null
                              ? 'Start Date'
                              : '${startDate!.month}/${startDate!.day}/${startDate!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, endDate);
                          if (picked != null)
                            setDialogState(() => endDate = picked);
                        },
                        child: Text(
                          endDate == null
                              ? 'End Date'
                              : '${endDate!.month}/${endDate!.day}/${endDate!.year}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['txt'],
                      withData: true,
                    );
                    if (result != null && result.files.first.bytes != null) {
                      try {
                        await AuthService.uploadQuestions(
                          widget.token,
                          exam['id'],
                          result.files.first.bytes!,
                          result.files.first.name,
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Questions replaced successfully'),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to replace questions'),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: const Text('Replace Questions File (.txt)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  if (selectedIntakeId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please select an admission application.',
                        ),
                      ),
                    );

                    return;
                  }

                  await AuthService.updateExam(widget.token, exam['id'], {
                    'intake': selectedIntakeId,
                    'title': titleController.text.trim(),
                    'description': descController.text.trim(),
                    'qualifying_score':
                        int.tryParse(scoreController.text) ?? 50,
                    if (startDate != null)
                      'start_date': startDate!.toIso8601String(),
                    if (endDate != null) 'end_date': endDate!.toIso8601String(),
                  });
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  _loadExams();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update exam')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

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
                  width: 520,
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
                                  'The generated answer sheet will contain the applicant information, QR code, question numbers, and OMR bubbles.',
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

  void _confirmDeleteExam(dynamic exam) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Exam'),
        content: Text(
          'Are you sure you want to delete "${exam['title']}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              try {
                await AuthService.deleteExam(widget.token, exam['id']);
                if (!mounted) return;
                Navigator.pop(dialogContext);
                _loadExams();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to delete exam')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSchedulesForExam(int examId) async {
    setState(() {
      _loadingSchedules[examId] = true;
    });

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _schedulesByExam[examId] = schedules;
        _loadingSchedules[examId] = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingSchedules[examId] = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam schedules.')),
      );
    }
  }

  void _showEditQuestionDialog(dynamic question, int examId) {
    final textController = TextEditingController(
      text: question['question_text'],
    );
    final aController = TextEditingController(text: question['choice_a']);
    final bController = TextEditingController(text: question['choice_b']);
    final cController = TextEditingController(text: question['choice_c']);
    final dController = TextEditingController(text: question['choice_d']);
    String correctAnswer = question['correct_answer'];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit Question'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: textController,
                  decoration: const InputDecoration(labelText: 'Question'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: aController,
                  decoration: const InputDecoration(labelText: 'Choice A'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: bController,
                  decoration: const InputDecoration(labelText: 'Choice B'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: cController,
                  decoration: const InputDecoration(labelText: 'Choice C'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dController,
                  decoration: const InputDecoration(labelText: 'Choice D'),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: correctAnswer,
                  items: ['A', 'B', 'C', 'D'].map((letter) {
                    return DropdownMenuItem(
                      value: letter,
                      child: Text('Correct Answer: $letter'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      correctAnswer = value!;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await AuthService.updateQuestion(
                    widget.token,
                    question['id'],
                    {
                      'question_text': textController.text,
                      'choice_a': aController.text,
                      'choice_b': bController.text,
                      'choice_c': cController.text,
                      'choice_d': dController.text,
                      'correct_answer': correctAnswer,
                    },
                  );
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  final questions = await AuthService.getQuestions(
                    widget.token,
                    examId,
                  );
                  setState(() {
                    _questionsForExpanded = questions;
                  });
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update question')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _questionRow(dynamic question, int examId) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEEF0F4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${question['order']}.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question['question_text']?.toString() ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 22,
                  runSpacing: 8,
                  children: [
                    Text(
                      'A  ${question['choice_a']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'B  ${question['choice_b']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'C  ${question['choice_c']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'D  ${question['choice_d']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Text(
                  'Correct Answer: ${question['correct_answer']}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryStart,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          IconButton(
            tooltip: 'Edit Question',
            onPressed: () {
              _showEditQuestionDialog(question, examId);
            },
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.textGray,
            ),
          ),

          IconButton(
            tooltip: 'Delete Question',
            onPressed: () {
              _confirmDeleteQuestion(question, examId);
            },
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteQuestion(dynamic question, int examId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: Text(
            'Are you sure you want to delete Question ${question['order']}?',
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
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteQuestion(widget.token, question['id']);

      final questions = await AuthService.getQuestions(widget.token, examId);

      if (!mounted) return;

      setState(() {
        _questionsForExpanded = questions;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete question.')),
      );
    }
  }

  String _formatDate(String? isoString) {
    if (isoString == null) return '-';
    final date = DateTime.parse(isoString);
    return '${date.month}/${date.day}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!widget.embedded)
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
                ),

              if (!widget.embedded) const SizedBox(width: 6),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admission Exam Management',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Create, manage, and organize admission examinations.',
                      style: TextStyle(fontSize: 12, color: AppColors.textGray),
                    ),
                  ],
                ),
              ),

              ElevatedButton.icon(
                onPressed: _showCreateExamDialog,
                icon: const Icon(Icons.add, size: 17),
                label: const Text('New Exam'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryStart,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _exams.isEmpty
                ? const Center(
                    child: Text(
                      'No admission exams yet.',
                      style: TextStyle(color: AppColors.textGray),
                    ),
                  )
                : ListView.builder(
                    itemCount: _exams.length,
                    itemBuilder: (context, index) {
                      final exam = _exams[index];
                      final isExpanded = _expandedExamId == exam['id'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: const Color(0xFFE6E9EF)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _toggleExpand(exam['id']),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: const Color(0xFFE3E6ED),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                        size: 20,
                                        color: AppColors.primaryStart,
                                      ),
                                    ),

                                    const SizedBox(width: 14),

                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            exam['title']?.toString() ??
                                                'Admission Exam',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            exam['description']?.toString() ??
                                                '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textGray,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 15,
                                            color: AppColors.textGray,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              '${_formatDate(exam['start_date'])} - '
                                              '${_formatDate(exam['end_date'])}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textGray,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 20),

                                    SizedBox(
                                      width: 92,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Passing Score',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.textGray,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${exam['qualifying_score']}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textDark,
                                            ),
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
                                        color: AppColors.success.withOpacity(
                                          0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Active',
                                        style: TextStyle(
                                          color: AppColors.success,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    IconButton(
                                      tooltip: 'Edit Exam',
                                      onPressed: () =>
                                          _showEditExamDialog(exam),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.textGray,
                                      ),
                                    ),

                                    IconButton(
                                      tooltip: 'Delete Exam',
                                      onPressed: () => _confirmDeleteExam(exam),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            if (isExpanded)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  4,
                                  18,
                                  20,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: Color(0xFFEEF0F4)),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.layers_outlined,
                                          size: 18,
                                          color: AppColors.primaryStart,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Exam Sections',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const Spacer(),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    _buildExamSections(exam),

                                    const SizedBox(height: 24),

                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFEEF0F4),
                                    ),

                                    const SizedBox(height: 22),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_month_outlined,
                                          size: 18,
                                          color: AppColors.primaryStart,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Schedules / Batches',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const Spacer(),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    _buildScheduleSection(exam),

                                    const SizedBox(height: 24),

                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFEEF0F4),
                                    ),

                                    const SizedBox(height: 22),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.format_list_bulleted,
                                          size: 18,
                                          color: AppColors.primaryStart,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Questions',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const Spacer(),

                                        OutlinedButton.icon(
                                          onPressed: () {
                                            _showGeneratePaperDialog(exam);
                                          },
                                          icon: const Icon(
                                            Icons.print_outlined,
                                            size: 15,
                                          ),
                                          label: const Text('Generate Paper'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppColors.primaryStart,
                                            side: const BorderSide(
                                              color: Color(0xFFDADDE5),
                                            ),
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 11,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(width: 8),

                                        OutlinedButton.icon(
                                          onPressed: () {
                                            _showAddQuestionDialog(exam);
                                          },
                                          icon: const Icon(Icons.add, size: 15),
                                          label: const Text('Add Question'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppColors.primaryStart,
                                            side: BorderSide(
                                              color: AppColors.primaryStart
                                                  .withOpacity(0.45),
                                            ),
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 11,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    if (_questionsForExpanded.isEmpty)
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 22,
                                        ),
                                        child: const Text(
                                          'No questions yet.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: AppColors.textGray,
                                            fontSize: 12,
                                          ),
                                        ),
                                      )
                                    else
                                      Container(
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          border: Border.all(
                                            color: const Color(0xFFE6E9EF),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Column(
                                          children: _questionsForExpanded
                                              .map<Widget>((q) {
                                                return _questionRow(
                                                  q,
                                                  exam['id'],
                                                );
                                              })
                                              .toList(),
                                        ),
                                      ),
                                  ],
                                ),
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

    if (widget.embedded) {
      return Container(color: AppColors.background, child: content);
    }

    return Scaffold(backgroundColor: AppColors.background, body: content);
  }

  Widget _buildExamSections(dynamic exam) {
    final int examId = exam['id'];
    final sections = _sectionsByExam[examId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () {
              _showAddSectionDialog(exam);
            },
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Add Section'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryStart,
              side: BorderSide(color: AppColors.primaryStart.withOpacity(0.40)),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (sections.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'No exam sections created yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: const Color(0xFFFAFAFC),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'SECTION NAME',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Text(
                          'DESCRIPTION',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(
                          'QUESTIONS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 230,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...List.generate(sections.length, (index) {
                  final section = sections[index];

                  final title =
                      section['title']?.toString() ?? 'Untitled Section';

                  final instructions =
                      section['instructions']?.toString() ?? '';

                  final questionCount = section['question_count'] ?? 0;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      border: index == sections.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFEEF0F4)),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 4,
                          child: Text(
                            instructions.isEmpty ? '-' : instructions,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 110,
                          child: Text(
                            '$questionCount',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 230,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () {
                                  _showAssignQuestionsDialog(exam, section);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryStart,
                                  side: BorderSide(
                                    color: AppColors.primaryStart.withOpacity(
                                      0.35,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Assign',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),

                              const SizedBox(width: 4),

                              IconButton(
                                tooltip: 'Edit Section',
                                onPressed: () {
                                  _showEditSectionDialog(exam, section);
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.textGray,
                                ),
                              ),

                              IconButton(
                                tooltip: 'Delete Section',
                                onPressed: () {
                                  _confirmDeleteSection(examId, section);
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _showAssignQuestionsDialog(dynamic exam, dynamic section) async {
    final startController = TextEditingController();
    final endController = TextEditingController();

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Assign Questions'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section['title']?.toString() ?? 'Exam Section',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Enter the question number range that belongs to this section.',
                      style: TextStyle(fontSize: 12, color: AppColors.textGray),
                    ),

                    const SizedBox(height: 18),

                    TextField(
                      controller: startController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Start Item',
                        hintText: 'e.g. 1',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: endController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'End Item',
                        hintText: 'e.g. 20',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final startItem = int.tryParse(
                            startController.text.trim(),
                          );

                          final endItem = int.tryParse(
                            endController.text.trim(),
                          );

                          if (startItem == null ||
                              endItem == null ||
                              startItem <= 0 ||
                              endItem < startItem) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid question range.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.assignQuestionsToAdmissionSection(
                              widget.token,
                              sectionId: section['id'],
                              startItem: startItem,
                              endItem: endItem,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            final questions = await AuthService.getQuestions(
                              widget.token,
                              exam['id'],
                            );

                            if (!mounted) return;

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;

                              _questionsForExpanded = questions;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Questions $startItem-$endItem assigned successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to assign questions: $e'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(isSaving ? 'Assigning...' : 'Assign'),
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

    startController.dispose();
    endController.dispose();
  }

  Future<void> _showAddSectionDialog(dynamic exam) async {
    final titleController = TextEditingController();

    final instructionsController = TextEditingController();

    final orderController = TextEditingController(
      text: ((_sectionsByExam[exam['id']]?.length ?? 0) + 1).toString(),
    );

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Exam Section'),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam['title']?.toString() ?? 'Admission Exam',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Section Title',
                          hintText: 'e.g. SECTION I - ENGLISH',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: instructionsController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Section Instructions',
                          hintText: 'e.g. Choose the best answer.',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: orderController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Section Order',
                          hintText: 'e.g. 1',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Section title is required.'),
                              ),
                            );

                            return;
                          }

                          if (order == null || order <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid section order.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.createAdmissionExamSection(
                              widget.token,
                              examId: exam['id'],
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            if (!mounted) {
                              return;
                            }

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam section created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to create section: $e'),
                              ),
                            );
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 18),
                  label: Text(isSaving ? 'Creating...' : 'Create Section'),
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

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _showEditSectionDialog(dynamic exam, dynamic section) async {
    final titleController = TextEditingController(
      text: section['title']?.toString() ?? '',
    );

    final instructionsController = TextEditingController(
      text: section['instructions']?.toString() ?? '',
    );

    final orderController = TextEditingController(
      text: section['order']?.toString() ?? '1',
    );

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Exam Section'),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Section Title',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: instructionsController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Section Instructions',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: orderController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Section Order',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Section title is required.'),
                              ),
                            );

                            return;
                          }

                          if (order == null || order <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid section order.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.updateAdmissionExamSection(
                              widget.token,
                              sectionId: section['id'],
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            if (!mounted) return;

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam section updated successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to update section: $e'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(isSaving ? 'Saving...' : 'Save Changes'),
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

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _confirmDeleteSection(int examId, dynamic section) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Exam Section'),
          content: Text(
            'Are you sure you want to delete '
            '"${section['title']}"?',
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
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteAdmissionExamSection(widget.token, section['id']);

      final sections = await AuthService.getAdmissionExamSections(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _sectionsByExam[examId] = sections;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam section deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete section: $e')));
    }
  }

  Widget _buildScheduleSection(dynamic exam) {
    final int examId = exam['id'];
    final schedules = _schedulesByExam[examId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () {
              _showAddScheduleDialog(exam);
            },
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Add Schedule'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryStart,
              side: BorderSide(color: AppColors.primaryStart.withOpacity(0.40)),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (schedules.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'No schedules / batches created yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: const Color(0xFFFAFAFC),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'DATE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'TIME',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'APPLICANTS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          'STATUS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 320,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...List.generate(schedules.length, (index) {
                  final schedule = schedules[index];

                  final bookedCount = schedule['booked_count'] ?? 0;

                  final capacity = schedule['capacity'] ?? 0;

                  final isActive = schedule['is_active'] == true;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      border: index == schedules.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFEEF0F4)),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            schedule['schedule_date']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 2,
                          child: Text(
                            '${schedule['start_time']} - '
                            '${schedule['end_time']}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 2,
                          child: Text(
                            '$bookedCount / $capacity',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 90,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.success.withOpacity(0.10)
                                    : const Color(0xFFF1F2F5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.textGray,
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 320,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () {
                                  _showScheduleApplicants(schedule);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryStart,
                                  side: const BorderSide(
                                    color: Color(0xFFDADDE5),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Applicants',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),

                              const SizedBox(width: 6),

                              OutlinedButton(
                                onPressed: bookedCount == 0
                                    ? null
                                    : () {
                                        _showBatchGenerateDialog(
                                          exam,
                                          schedule,
                                        );
                                      },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryStart,
                                  side: BorderSide(
                                    color: AppColors.primaryStart.withOpacity(
                                      0.35,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Print',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),

                              const SizedBox(width: 4),

                              IconButton(
                                tooltip: 'Edit Schedule',
                                onPressed: () {
                                  _showEditScheduleDialog(exam, schedule);
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.textGray,
                                ),
                              ),

                              IconButton(
                                tooltip: 'Delete Schedule',
                                onPressed: () {
                                  _confirmDeleteSchedule(examId, schedule);
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _showAddScheduleDialog(dynamic exam) async {
    DateTime? selectedDate;
    TimeOfDay? selectedStartTime;
    TimeOfDay? selectedEndTime;

    final capacityController = TextEditingController(text: '30');

    bool isCreating = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Exam Schedule'),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam['title']?.toString() ?? 'Admission Exam',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // DATE
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Schedule Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            selectedDate == null
                                ? 'Select date'
                                : '${selectedDate!.year}-'
                                      '${selectedDate!.month.toString().padLeft(2, '0')}-'
                                      '${selectedDate!.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // START TIME
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedStartTime ??
                                      const TimeOfDay(hour: 8, minute: 0),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedStartTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Start Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.schedule_outlined),
                          ),
                          child: Text(
                            selectedStartTime == null
                                ? 'Select start time'
                                : selectedStartTime!.format(dialogContext),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // END TIME
                      InkWell(
                        onTap: isCreating
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime:
                                      selectedEndTime ??
                                      const TimeOfDay(hour: 10, minute: 0),
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedEndTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'End Time',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.schedule_outlined),
                          ),
                          child: Text(
                            selectedEndTime == null
                                ? 'Select end time'
                                : selectedEndTime!.format(dialogContext),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // CAPACITY
                      TextField(
                        controller: capacityController,
                        enabled: !isCreating,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Capacity',
                          hintText: 'e.g. 30',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isCreating
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isCreating
                      ? null
                      : () async {
                          if (selectedDate == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a schedule date.'),
                              ),
                            );

                            return;
                          }

                          if (selectedStartTime == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a start time.'),
                              ),
                            );

                            return;
                          }

                          if (selectedEndTime == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select an end time.'),
                              ),
                            );

                            return;
                          }

                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (capacity == null || capacity <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid capacity.'),
                              ),
                            );

                            return;
                          }

                          final startMinutes =
                              selectedStartTime!.hour * 60 +
                              selectedStartTime!.minute;

                          final endMinutes =
                              selectedEndTime!.hour * 60 +
                              selectedEndTime!.minute;

                          if (endMinutes <= startMinutes) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'End time must be later than start time.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isCreating = true;
                          });

                          final scheduleDate =
                              '${selectedDate!.year}-'
                              '${selectedDate!.month.toString().padLeft(2, '0')}-'
                              '${selectedDate!.day.toString().padLeft(2, '0')}';

                          final startTime =
                              '${selectedStartTime!.hour.toString().padLeft(2, '0')}:'
                              '${selectedStartTime!.minute.toString().padLeft(2, '0')}:00';

                          final endTime =
                              '${selectedEndTime!.hour.toString().padLeft(2, '0')}:'
                              '${selectedEndTime!.minute.toString().padLeft(2, '0')}:00';

                          try {
                            await AuthService.createExamSchedule(
                              widget.token,
                              examId: exam['id'],
                              scheduleDate: scheduleDate,
                              startTime: startTime,
                              endTime: endTime,
                              capacity: capacity,
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await _loadSchedulesForExam(exam['id']);

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam schedule created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isCreating = false;
                            });

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to create schedule: $e'),
                              ),
                            );
                          }
                        },
                  icon: isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 18),
                  label: Text(isCreating ? 'Creating...' : 'Create Schedule'),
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

    capacityController.dispose();
  }

  Future<void> _showEditScheduleDialog(dynamic exam, dynamic schedule) async {
    DateTime selectedDate = DateTime.parse(schedule['schedule_date']);

    final startParts = schedule['start_time'].toString().split(':');

    final endParts = schedule['end_time'].toString().split(':');

    TimeOfDay selectedStartTime = TimeOfDay(
      hour: int.parse(startParts[0]),
      minute: int.parse(startParts[1]),
    );

    TimeOfDay selectedEndTime = TimeOfDay(
      hour: int.parse(endParts[0]),
      minute: int.parse(endParts[1]),
    );

    final capacityController = TextEditingController(
      text: schedule['capacity'].toString(),
    );

    bool isActive = schedule['is_active'] == true;
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Exam Schedule'),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(DateTime.now().year + 3),
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDate = pickedDate;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Schedule Date',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(
                            '${selectedDate.year}-'
                            '${selectedDate.month.toString().padLeft(2, '0')}-'
                            '${selectedDate.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime: selectedStartTime,
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedStartTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Start Time',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(selectedStartTime.format(dialogContext)),
                        ),
                      ),

                      const SizedBox(height: 14),

                      InkWell(
                        onTap: isSaving
                            ? null
                            : () async {
                                final pickedTime = await showTimePicker(
                                  context: dialogContext,
                                  initialTime: selectedEndTime,
                                );

                                if (pickedTime != null) {
                                  setDialogState(() {
                                    selectedEndTime = pickedTime;
                                  });
                                }
                              },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'End Time',
                            border: OutlineInputBorder(),
                          ),
                          child: Text(selectedEndTime.format(dialogContext)),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: capacityController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Capacity',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active Schedule'),
                        value: isActive,
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (capacity == null || capacity <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid capacity.'),
                              ),
                            );

                            return;
                          }

                          final startMinutes =
                              selectedStartTime.hour * 60 +
                              selectedStartTime.minute;

                          final endMinutes =
                              selectedEndTime.hour * 60 +
                              selectedEndTime.minute;

                          if (endMinutes <= startMinutes) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'End time must be later than start time.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          final scheduleDate =
                              '${selectedDate.year}-'
                              '${selectedDate.month.toString().padLeft(2, '0')}-'
                              '${selectedDate.day.toString().padLeft(2, '0')}';

                          final startTime =
                              '${selectedStartTime.hour.toString().padLeft(2, '0')}:'
                              '${selectedStartTime.minute.toString().padLeft(2, '0')}:00';

                          final endTime =
                              '${selectedEndTime.hour.toString().padLeft(2, '0')}:'
                              '${selectedEndTime.minute.toString().padLeft(2, '0')}:00';

                          try {
                            await AuthService.updateExamSchedule(
                              widget.token,
                              scheduleId: schedule['id'],
                              scheduleDate: scheduleDate,
                              startTime: startTime,
                              endTime: endTime,
                              capacity: capacity,
                              isActive: isActive,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadSchedulesForExam(exam['id']);

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Schedule updated successfully.'),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to update schedule: $e'),
                              ),
                            );
                          }
                        },
                  child: Text(isSaving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  Future<void> _showScheduleApplicants(dynamic schedule) async {
    try {
      final bookings = await AuthService.getScheduleBookings(
        widget.token,
        schedule['id'],
      );

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Batch Applicants'),
            content: SizedBox(
              width: 500,
              child: bookings.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No applicants have selected this schedule yet.',
                        style: TextStyle(color: AppColors.textGray),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: bookings.length,
                      separatorBuilder: (context, index) {
                        return const Divider(height: 1);
                      },
                      itemBuilder: (context, index) {
                        final booking = bookings[index];

                        final firstName =
                            booking['applicant_first_name']?.toString() ?? '';

                        final lastName =
                            booking['applicant_last_name']?.toString() ?? '';

                        final username =
                            booking['applicant_username']?.toString() ?? '';

                        final fullName = '$firstName $lastName'.trim();

                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              (fullName.isNotEmpty ? fullName : username)
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(
                            fullName.isNotEmpty ? fullName : username,
                          ),
                          subtitle: Text(
                            'Applicant ID: ${booking['applicant']}',
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load applicants: $e')));
    }
  }

  Future<void> _confirmDeleteSchedule(int examId, dynamic schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Schedule'),
          content: Text(
            'Are you sure you want to delete the schedule on '
            '${schedule['schedule_date']} '
            '${schedule['start_time']} - ${schedule['end_time']}?',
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
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteExamSchedule(widget.token, schedule['id']);

      await _loadSchedulesForExam(examId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete schedule: $e')));
    }
  }

  Future<void> _showBatchGenerateDialog(dynamic exam, dynamic schedule) async {
    try {
      final bookings = await AuthService.getScheduleBookings(
        widget.token,
        schedule['id'],
      );

      if (!mounted) return;

      if (bookings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No applicants are booked in this batch.'),
          ),
        );
        return;
      }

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

      bool isGenerating = false;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: const Text('Generate Batch PDF / Print'),
                content: SizedBox(
                  width: 520,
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

                        const SizedBox(height: 8),

                        Text(
                          '${schedule['schedule_date']} • '
                          '${schedule['start_time']} - '
                          '${schedule['end_time']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          '${bookings.length} applicant(s) will be included.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryStart,
                          ),
                        ),

                        const SizedBox(height: 20),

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
                            labelText: 'Instructions',
                            border: OutlineInputBorder(),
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
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('Cancel'),
                  ),

                  // =========================================================
                  // DOWNLOAD PDF
                  // =========================================================
                  OutlinedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () async {
                            final header = headerController.text.trim();

                            final paperTitle = paperTitleController.text.trim();

                            final subtitle = subtitleController.text.trim();

                            final instructions = instructionsController.text
                                .trim();

                            if (header.isEmpty || paperTitle.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Header and paper title are required.',
                                  ),
                                ),
                              );

                              return;
                            }

                            setDialogState(() {
                              isGenerating = true;
                            });

                            try {
                              final pdfBytes =
                                  await AuthService.generateAdmissionBatchPaper(
                                    widget.token,
                                    examId: exam['id'],
                                    scheduleId: schedule['id'],
                                    header: header,
                                    paperTitle: paperTitle,
                                    subtitle: subtitle,
                                    instructions: instructions,
                                  );

                              if (!mounted) return;

                              downloadPdf(
                                pdfBytes,
                                'admission_exam_${exam['id']}_batch_${schedule['id']}.pdf',
                              );

                              setDialogState(() {
                                isGenerating = false;
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Batch PDF downloaded successfully.',
                                  ),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() {
                                isGenerating = false;
                              });

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to generate PDF: $e'),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Download PDF'),
                  ),

                  const SizedBox(width: 8),

                  // =========================================================
                  // DIRECT PRINT
                  // =========================================================
                  ElevatedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () async {
                            final header = headerController.text.trim();

                            final paperTitle = paperTitleController.text.trim();

                            final subtitle = subtitleController.text.trim();

                            final instructions = instructionsController.text
                                .trim();

                            if (header.isEmpty || paperTitle.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Header and paper title are required.',
                                  ),
                                ),
                              );

                              return;
                            }

                            setDialogState(() {
                              isGenerating = true;
                            });

                            try {
                              final pdfBytes =
                                  await AuthService.generateAdmissionBatchPaper(
                                    widget.token,
                                    examId: exam['id'],
                                    scheduleId: schedule['id'],
                                    header: header,
                                    paperTitle: paperTitle,
                                    subtitle: subtitle,
                                    instructions: instructions,
                                  );

                              if (!mounted) return;

                              await Printing.layoutPdf(
                                name: 'Admission Exam - ${exam['title']}',
                                onLayout: (format) async {
                                  return Uint8List.fromList(pdfBytes);
                                },
                              );

                              if (!mounted) return;

                              setDialogState(() {
                                isGenerating = false;
                              });
                            } catch (e) {
                              setDialogState(() {
                                isGenerating = false;
                              });

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to print: $e')),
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
                    label: Text(
                      isGenerating ? 'Preparing...' : 'Print Directly',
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

      headerController.dispose();
      paperTitleController.dispose();
      subtitleController.dispose();
      instructionsController.dispose();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load batch applicants: $e')),
      );
    }
  }
}
