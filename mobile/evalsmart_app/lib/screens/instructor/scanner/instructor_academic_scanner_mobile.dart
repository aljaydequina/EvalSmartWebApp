import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:evalsmart_app/services/instructor_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class InstructorAcademicScannerScreen extends StatefulWidget {
  final String token;

  const InstructorAcademicScannerScreen({
    super.key,
    required this.token,
  });

  @override
  State<InstructorAcademicScannerScreen> createState() =>
      _InstructorAcademicScannerScreenState();
}

class _InstructorAcademicScannerScreenState
    extends State<InstructorAcademicScannerScreen> {
  final ImagePicker _picker = ImagePicker();

  CameraDevice _preferredCameraDevice = CameraDevice.rear;

  bool _scanning = false;
  bool _saving = false;
  bool _loadingExams = true;

  final List<Map<String, dynamic>> _examOptions = [];
  int _selectedExamId = 0; // 0 = auto-detect from QR

  String? _activePaperToken;
  int _expectedPages = 0;

  final Map<int, Map<String, dynamic>> _scannedPages = {};
  Map<String, dynamic>? _lastScan;

  bool get _busy => _scanning || _saving;

  bool get _allPagesScanned {
    if (_activePaperToken == null || _expectedPages <= 0) {
      return false;
    }

    for (var page = 1; page <= _expectedPages; page++) {
      if (!_scannedPages.containsKey(page)) {
        return false;
      }
    }

    return true;
  }

  @override
  void initState() {
    super.initState();
    _loadExamOptions();
  }

  Future<void> _loadExamOptions() async {
    try {
      final subjects = await InstructorService.getMySubjects(token: widget.token);
      final tests = <Map<String, dynamic>>[];

      for (final subject in subjects) {
        final subjectId = _toInt(subject['id']);
        if (subjectId == null) continue;

        try {
          final rows = await InstructorService.getTests(
            token: widget.token,
            subjectId: subjectId,
          );
          tests.addAll(rows.where((row) => row['is_active'] != false));
        } catch (_) {
          // One inaccessible subject must not block the scanner.
        }
      }

      tests.sort((a, b) {
        final aLabel = '${a['subject_code'] ?? ''} ${a['title'] ?? ''}'.toLowerCase();
        final bLabel = '${b['subject_code'] ?? ''} ${b['title'] ?? ''}'.toLowerCase();
        return aLabel.compareTo(bLabel);
      });

      if (!mounted) return;
      setState(() {
        _examOptions
          ..clear()
          ..addAll(tests);
        _loadingExams = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingExams = false);
    }
  }

  Future<void> _captureAndScan() async {
    if (_busy) return;

    XFile? image;

    try {
      image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
        maxWidth: 3000,
        maxHeight: 4200,
        preferredCameraDevice: _preferredCameraDevice,
      );
    } catch (e) {
      _showMessage(
        'Unable to open the camera. ${_cleanError(e)}',
        isError: true,
      );
      return;
    }

    if (image == null || !mounted) {
      return;
    }

    setState(() => _scanning = true);

    try {
      final Uint8List imageBytes = await image.readAsBytes();

      final scan = await InstructorService.scanAcademicOmr(
        token: widget.token,
        imageBytes: imageBytes,
        filename: image.name.isEmpty ? 'academic_omr_scan.jpg' : image.name,
        expectedTestId: _selectedExamId == 0 ? null : _selectedExamId,
      );

      if (!mounted) return;

      final paperToken = scan['paper_token']?.toString().trim();
      final pageNumber = _toInt(scan['page_number']);
      final totalPages = _toInt(scan['total_pages']);

      if (paperToken == null ||
          paperToken.isEmpty ||
          pageNumber == null ||
          totalPages == null ||
          totalPages <= 0) {
        throw StateError(
          'The scanner returned incomplete paper information. Retake the page.',
        );
      }

      if (_activePaperToken != null &&
          _activePaperToken != paperToken &&
          _scannedPages.isNotEmpty) {
        setState(() => _scanning = false);
        await _showDifferentPaperDialog(scan);
        return;
      }

      setState(() {
        _activePaperToken = paperToken;
        _expectedPages = totalPages;
        _scannedPages[pageNumber] = Map<String, dynamic>.from(scan);
        _lastScan = Map<String, dynamic>.from(scan);
        _scanning = false;
      });

      final issues = (scan['issues'] as List?) ?? const [];

      if (issues.isEmpty) {
        _showMessage('Page $pageNumber scanned successfully.');
      } else {
        _showMessage(
          'Page $pageNumber scanned. ${issues.length} item(s) need review.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _showDifferentPaperDialog(Map<String, dynamic> nextScan) async {
    final studentRaw = nextScan['student'];
    final student = studentRaw is Map
        ? Map<String, dynamic>.from(studentRaw)
        : <String, dynamic>{};

    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Different Paper Detected'),
          content: Text(
            'The camera detected a different student paper${student['name'] == null ? '' : ' for ${student['name']}'}. '
            'Reset the current scan session and use this paper instead?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep Current'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
              ),
              child: const Text('Reset Session'),
            ),
          ],
        );
      },
    );

    if (shouldReset == true) {
      _resetSession();
      _showMessage('Session reset. Capture the new paper again.');
    }
  }

  Future<void> _saveResult({bool replaceExisting = false}) async {
    final paperToken = _activePaperToken;

    if (paperToken == null || !_allPagesScanned || _saving) {
      return;
    }

    setState(() => _saving = true);

    try {
      final pages = <Map<String, dynamic>>[];

      for (var pageNumber = 1;
          pageNumber <= _expectedPages;
          pageNumber++) {
        final scan = _scannedPages[pageNumber];
        if (scan == null) continue;

        pages.add({
          'page_number': pageNumber,
          'answers': List<dynamic>.from(
            (scan['answers'] as List?) ?? const [],
          ),
        });
      }

      final response = await InstructorService.saveAcademicOmrResult(
        token: widget.token,
        paperToken: paperToken,
        pages: pages,
        replaceExisting: replaceExisting,
      );

      if (!mounted) return;

      if (response['_conflict'] == true) {
        setState(() => _saving = false);
        await _confirmReplaceExisting(response);
        return;
      }

      final rawResult = response['result'];
      final result = rawResult is Map
          ? Map<String, dynamic>.from(rawResult)
          : <String, dynamic>{};

      setState(() => _saving = false);

      await _showSavedDialog(result);

      if (mounted) {
        _resetSession();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _confirmReplaceExisting(Map<String, dynamic> conflict) async {
    final rawExisting = conflict['existing_result'];
    final existing = rawExisting is Map
        ? Map<String, dynamic>.from(rawExisting)
        : <String, dynamic>{};

    final shouldReplace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Existing Result Found'),
          content: Text(
            'A result of ${existing['score'] ?? '-'} / ${existing['total_items'] ?? '-'} is already saved. '
            'The new scan is ${conflict['scanned_score'] ?? '-'} / ${conflict['scanned_total_items'] ?? '-'}.\n\n'
            'Replace the existing result with this scan?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
              ),
              child: const Text('Replace Result'),
            ),
          ],
        );
      },
    );

    if (shouldReplace == true) {
      await _saveResult(replaceExisting: true);
    }
  }

  Future<void> _showSavedDialog(Map<String, dynamic> result) async {
    final scan = _lastScan ?? const <String, dynamic>{};
    final studentRaw = scan['student'];
    final testRaw = scan['test'];

    final student = studentRaw is Map
        ? Map<String, dynamic>.from(studentRaw)
        : <String, dynamic>{};
    final test = testRaw is Map
        ? Map<String, dynamic>.from(testRaw)
        : <String, dynamic>{};

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF15803D)),
              SizedBox(width: 10),
              Expanded(child: Text('Result Recorded')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student['name']?.toString() ?? 'Student',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                test['title']?.toString() ?? 'Academic Exam',
                style: const TextStyle(color: AppColors.textGray),
              ),
              const SizedBox(height: 16),
              Text(
                '${result['score'] ?? '-'} / ${result['total_items'] ?? '-'}',
                style: const TextStyle(
                  color: AppColors.primaryStart,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (result['status'] != null) ...[
                const SizedBox(height: 5),
                Text(
                  result['status'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
              ),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showPageReview(int pageNumber) async {
    final scan = _scannedPages[pageNumber];
    if (scan == null) return;

    final answers = (scan['answers'] as List?) ?? const [];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: FractionallySizedBox(
            heightFactor: 0.82,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Review Page $pageNumber',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: answers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final raw = answers[index];
                      if (raw is! Map) return const SizedBox.shrink();
                      final answer = Map<String, dynamic>.from(raw);

                      final order = answer['order']?.toString() ?? '${index + 1}';
                      final sectionTitle =
                          answer['section_title']?.toString().trim() ?? '';
                      final selected = answer['selected_answer']?.toString() ?? '';
                      final status = answer['status']?.toString().toUpperCase() ?? 'BLANK';
                      final okay = status == 'OK';

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: okay
                              ? const Color(0xFFF8FAFC)
                              : const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: okay
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFFFDBA74),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 120,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Q$order',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (sectionTitle.isNotEmpty)
                                    Text(
                                      sectionTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textGray,
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Text(
                                selected.isEmpty ? status : selected,
                                style: TextStyle(
                                  color: okay
                                      ? AppColors.textDark
                                      : const Color(0xFF9A3412),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              status,
                              style: TextStyle(
                                fontSize: 11,
                                color: okay
                                    ? AppColors.textGray
                                    : const Color(0xFF9A3412),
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
          ),
        );
      },
    );
  }

  void _resetSession() {
    if (!mounted) return;

    setState(() {
      _activePaperToken = null;
      _expectedPages = 0;
      _scannedPages.clear();
      _lastScan = null;
      _scanning = false;
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 14),
            _buildCameraCard(),
            const SizedBox(height: 12),
            _buildSessionCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.sidebarBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primaryStart,
            child: Icon(
              Icons.document_scanner_outlined,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Academic OMR Scanner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Capture the personalized QR-coded answer sheet directly with the phone camera.',
                  style: TextStyle(
                    color: AppColors.sidebarText,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Camera Capture',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'No gallery upload. Keep the paper flat, fill most of the camera frame, avoid shadows, and keep the QR plus all four corner markers visible.',
            style: TextStyle(
              color: AppColors.textGray,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            value: _selectedExamId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Exam Detection',
              helperText: _selectedExamId == 0
                  ? 'Recommended: the QR automatically identifies the exam.'
                  : 'Only papers for the selected exam will be accepted.',
              prefixIcon: const Icon(Icons.assignment_turned_in_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              const DropdownMenuItem<int>(
                value: 0,
                child: Text('Auto-detect from QR (Recommended)'),
              ),
              ..._examOptions.map((test) {
                final id = _toInt(test['id']);
                if (id == null) return null;
                final code = test['subject_code']?.toString().trim() ?? '';
                final title = test['title']?.toString().trim() ?? 'Academic Exam';
                return DropdownMenuItem<int>(
                  value: id,
                  child: Text(
                    code.isEmpty ? title : '$code — $title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).whereType<DropdownMenuItem<int>>(),
            ],
            onChanged: (_busy || _activePaperToken != null || _loadingExams)
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _selectedExamId = value);
                    }
                  },
          ),
          if (_loadingExams) ...[
            const SizedBox(height: 7),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<CameraDevice>(
            value: _preferredCameraDevice,
            decoration: InputDecoration(
              labelText: 'Camera Option',
              prefixIcon: const Icon(Icons.cameraswitch_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: CameraDevice.rear,
                child: Text('Rear Camera (Recommended)'),
              ),
              DropdownMenuItem(
                value: CameraDevice.front,
                child: Text('Front Camera'),
              ),
            ],
            onChanged: _busy
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _preferredCameraDevice = value);
                    }
                  },
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _captureAndScan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryStart,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _scanning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.camera_alt_rounded),
              label: Text(
                _scanning
                    ? 'Processing Scan...'
                    : _activePaperToken == null
                        ? 'Open Camera & Scan'
                        : 'Capture Next / Retake Page',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard() {
    final scan = _lastScan;

    if (scan == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
        decoration: _cardDecoration(),
        child: const Column(
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 42,
              color: AppColors.primaryStart,
            ),
            SizedBox(height: 12),
            Text(
              'No active scan session',
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'The QR on the printed paper will automatically identify the student, subject, exam, version, and page.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textGray,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    final studentRaw = scan['student'];
    final testRaw = scan['test'];
    final subjectRaw = scan['subject'];

    final student = studentRaw is Map
        ? Map<String, dynamic>.from(studentRaw)
        : <String, dynamic>{};
    final test = testRaw is Map
        ? Map<String, dynamic>.from(testRaw)
        : <String, dynamic>{};
    final subject = subjectRaw is Map
        ? Map<String, dynamic>.from(subjectRaw)
        : <String, dynamic>{};

    final sectionRows = (test['sections'] as List?) ?? const [];
    final sectionNames = sectionRows
        .whereType<Map>()
        .map((row) => row['title']?.toString().trim() ?? '')
        .where((title) => title.isNotEmpty)
        .toList();

    final score = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_score']) ?? 0),
    );
    final scannedItems = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_question_count']) ?? 0),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Detected Paper',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _resetSession,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoRow(
            'Student',
            student['name']?.toString() ?? 'Student',
          ),
          _infoRow(
            'Student No.',
            student['student_number']?.toString() ??
                student['username']?.toString() ??
                '-',
          ),
          _infoRow(
            'Subject',
            _subjectLabel(subject),
          ),
          _infoRow(
            'Exam',
            test['title']?.toString() ?? 'Academic Exam',
          ),
          if (sectionNames.isNotEmpty)
            _infoRow(
              'Sections',
              sectionNames.join(' • '),
            ),
          _infoRow(
            'Version',
            scan['paper_version']?.toString() ?? 'A',
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _summaryValue(
                    'Pages',
                    '${_scannedPages.length} / $_expectedPages',
                  ),
                ),
                Expanded(
                  child: _summaryValue(
                    'Detected Score',
                    '$score / $scannedItems',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(_expectedPages, (index) {
            final pageNumber = index + 1;
            final page = _scannedPages[pageNumber];
            final issues = page == null
                ? 0
                : ((page['issues'] as List?) ?? const []).length;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: page == null
                    ? const Color(0xFFF8FAFC)
                    : issues == 0
                        ? const Color(0xFFF0FDF4)
                        : const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: page == null
                      ? const Color(0xFFE2E8F0)
                      : issues == 0
                          ? const Color(0xFFBBF7D0)
                          : const Color(0xFFFDBA74),
                ),
              ),
              child: ListTile(
                dense: true,
                leading: Icon(
                  page == null
                      ? Icons.radio_button_unchecked
                      : issues == 0
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                  color: page == null
                      ? AppColors.textGray
                      : issues == 0
                          ? const Color(0xFF15803D)
                          : const Color(0xFFC2410C),
                ),
                title: Text(
                  'Page $pageNumber',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  page == null
                      ? 'Not scanned yet'
                      : issues == 0
                          ? 'Ready to save'
                          : '$issues item(s) need review',
                ),
                trailing: page == null
                    ? null
                    : const Icon(Icons.chevron_right_rounded),
                onTap: page == null ? null : () => _showPageReview(pageNumber),
              ),
            );
          }),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _allPagesScanned && !_busy
                  ? () => _saveResult()
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving
                    ? 'Saving Result...'
                    : _allPagesScanned
                        ? 'Confirm & Save Result'
                        : 'Scan All Pages First',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textGray,
                fontSize: 11.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textGray,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  String _subjectLabel(Map<String, dynamic> subject) {
    final code = subject['code']?.toString().trim() ?? '';
    final name = subject['name']?.toString().trim() ?? '';

    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    if (code.isNotEmpty) return code;
    if (name.isNotEmpty) return name;
    return 'Subject';
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE3E7EF)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  String _cleanError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('StateError: ', '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFB42318)
            : const Color(0xFF15803D),
      ),
    );
  }
}
