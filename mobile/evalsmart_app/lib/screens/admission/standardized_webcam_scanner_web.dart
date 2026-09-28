// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/screens/admission/standardized_score_review.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class StandardizedWebcamScannerScreen extends StatefulWidget {
  final String token;

  const StandardizedWebcamScannerScreen({
    super.key,
    required this.token,
  });

  @override
  State<StandardizedWebcamScannerScreen> createState() =>
      _StandardizedWebcamScannerScreenState();
}

class _StandardizedWebcamScannerScreenState
    extends State<StandardizedWebcamScannerScreen> {
  late final String _cameraViewType;
  late final html.VideoElement _videoElement;

  html.MediaStream? _cameraStream;

  bool _checkingCamera = true;
  bool _cameraReady = false;
  bool _cameraDialogOpen = false;
  bool _loadingExams = true;
  bool _loadingSchedules = false;
  bool _loadingContext = false;
  bool _scanning = false;

  String? _cameraError;
  String? _cameraLabel;

  List<html.MediaDeviceInfo> _availableCameras = [];
  String? _selectedCameraDeviceId;
  int _cameraRequestId = 0;

  List<dynamic> _exams = [];
  List<dynamic> _schedules = [];

  int? _selectedExamId;
  int? _selectedScheduleId;
  int? _selectedApplicantId;
  int _selectedPage = 1;

  Map<String, dynamic>? _scannerContext;
  final Map<int, Map<String, dynamic>> _scannedPages = {};

  @override
  void initState() {
    super.initState();

    _cameraViewType =
        'evalsmart-external-camera-${DateTime.now().microsecondsSinceEpoch}';

    _videoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#111111';

    ui_web.platformViewRegistry.registerViewFactory(
      _cameraViewType,
      (int viewId) => _videoElement,
    );

    _loadExams();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeExternalCamera();
    });
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  Future<void> _loadExams() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);
      if (!mounted) return;

      setState(() {
        _exams = exams;
        _loadingExams = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingExams = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _selectExam(int? examId) async {
    setState(() {
      _selectedExamId = examId;
      _selectedScheduleId = null;
      _selectedApplicantId = null;
      _selectedPage = 1;
      _schedules = [];
      _scannerContext = null;
      _scannedPages.clear();
    });

    if (examId == null) return;

    setState(() => _loadingSchedules = true);

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _loadingSchedules = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSchedules = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _selectSchedule(int? scheduleId) async {
    setState(() {
      _selectedScheduleId = scheduleId;
      _selectedApplicantId = null;
      _selectedPage = 1;
      _scannerContext = null;
      _scannedPages.clear();
    });

    final examId = _selectedExamId;
    if (examId == null || scheduleId == null) return;

    setState(() => _loadingContext = true);

    try {
      final scannerContext = await AuthService.getAdmissionScannerContext(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
      );

      if (!mounted) return;
      setState(() {
        _scannerContext = scannerContext;
        _loadingContext = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingContext = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  String get _templateCode {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['code']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT_L2_FORM_C';
  }

  String get _templateName {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['name']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT Level 2 - Form C';
  }

  int get _expectedPages {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

    if (templates.isNotEmpty && templates.first is Map) {
      return _toInt((templates.first as Map)['page_count']) ?? 2;
    }

    return 2;
  }

  List<dynamic> get _applicants =>
      (_scannerContext?['applicants'] as List?) ?? const [];

  Map<String, dynamic>? get _selectedApplicant {
    final selectedId = _selectedApplicantId;
    if (selectedId == null) return null;

    for (final raw in _applicants) {
      if (raw is! Map) continue;
      final applicant = Map<String, dynamic>.from(raw);
      if (_toInt(applicant['id']) == selectedId) return applicant;
    }

    return null;
  }

  Map<String, dynamic>? get _selectedProgram {
    final raw = _selectedApplicant?['program'];
    if (raw is! Map) return null;
    return Map<String, dynamic>.from(raw);
  }

  List<String> get _selectedRequiredSections {
    final raw = (_selectedProgram?['required_sections'] as List?) ?? const [];
    return raw
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  bool get _selectedProgramHasSections =>
      _selectedProgram != null && _selectedRequiredSections.isNotEmpty;

  bool get _allPagesScanned {
    if (_expectedPages <= 0) return false;
    for (var page = 1; page <= _expectedPages; page++) {
      if (!_scannedPages.containsKey(page)) return false;
    }
    return true;
  }

  Future<void> _openScoreReview() async {
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _selectedApplicantId;

    if (examId == null || scheduleId == null || applicantId == null) {
      _showMessage(
        'Select the exam, schedule, and applicant first.',
        isError: true,
      );
      return;
    }

    if (!_allPagesScanned) {
      _showMessage('Capture both standardized pages first.', isError: true);
      return;
    }

    final pages = <Map<String, dynamic>>[];
    for (var page = 1; page <= _expectedPages; page++) {
      final data = _scannedPages[page];
      if (data != null) pages.add(Map<String, dynamic>.from(data));
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StandardizedScoreReviewScreen(
          token: widget.token,
          examId: examId,
          scheduleId: scheduleId,
          applicantId: applicantId,
          pages: pages,
        ),
      ),
    );
  }

  Future<void> _initializeExternalCamera({String? preferredDeviceId}) async {
    final requestId = ++_cameraRequestId;
    final requestedDeviceId = preferredDeviceId ?? _selectedCameraDeviceId;

    // Fully release the previous USB camera before reopening it.
    // Insta360 devices can freeze when Chrome closes and immediately reopens
    // the same camera stream.
    _stopCamera();
    await Future<void>.delayed(const Duration(milliseconds: 350));

    if (!mounted || requestId != _cameraRequestId) return;

    setState(() {
      _checkingCamera = true;
      _cameraReady = false;
      _cameraError = null;
      _cameraLabel = null;
    });

    try {
      final mediaDevices = html.window.navigator.mediaDevices;

      if (mediaDevices == null) {
        throw StateError(
          'Camera access is not supported by this browser.',
        );
      }

      // Enumerate first. Do not open a temporary permission stream and then
      // immediately stop/reopen it because some Insta360 cameras freeze when
      // initialized twice in quick succession.
      final devices = await mediaDevices.enumerateDevices();
      final List<html.MediaDeviceInfo> videoInputs = devices
          .where((device) => device.kind == 'videoinput')
          .cast<html.MediaDeviceInfo>()
          .toList(growable: false);

      if (videoInputs.isEmpty) {
        throw StateError(
          'No camera was detected. Connect the Insta360 camera and press Retry.',
        );
      }

      html.MediaDeviceInfo? selectedCamera;

      // Keep the manually selected camera if it is still connected.
      if (requestedDeviceId != null) {
        for (final device in videoInputs) {
          if (device.deviceId == requestedDeviceId) {
            selectedCamera = device;
            break;
          }
        }
      }

      // Prefer the physical Insta360 camera, never its Virtual Camera source.
      if (selectedCamera == null) {
        for (final device in videoInputs) {
          final label = (device.label ?? '').toLowerCase();
          if (label.contains('insta360') && !label.contains('virtual')) {
            selectedCamera = device;
            break;
          }
        }
      }

      // Otherwise prefer another physical external/document camera.
      if (selectedCamera == null) {
        for (final device in videoInputs) {
          if (_looksLikeExternalCamera(device.label)) {
            selectedCamera = device;
            break;
          }
        }
      }

      // Fall back to the browser's first available camera.
      final activeCamera = selectedCamera ?? videoInputs.first;

      if (!mounted || requestId != _cameraRequestId) return;

      setState(() {
        _availableCameras = videoInputs;
        _selectedCameraDeviceId = activeCamera.deviceId;
      });

      // Lower preview load for Insta360. OMR needs a clear still frame, not
      // high-frame-rate video, so 720p at 10-15 FPS is much more stable.
      final stream = await mediaDevices.getUserMedia({
        'video': {
          'deviceId': {'exact': activeCamera.deviceId},
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
          'frameRate': {
            'ideal': 10,
            'max': 15,
          },
        },
        'audio': false,
      });

      if (!mounted || requestId != _cameraRequestId) {
        for (final track in stream.getTracks()) {
          track.stop();
        }
        return;
      }

      _cameraStream = stream;
      _videoElement.srcObject = stream;
      await _videoElement.play();

      // Give the browser time to receive a real frame before marking the
      // preview as ready. This avoids showing a black/frozen frame as ready.
      for (var attempt = 0; attempt < 20; attempt++) {
        if (_videoElement.videoWidth > 0 && _videoElement.videoHeight > 0) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      if (_videoElement.videoWidth <= 0 || _videoElement.videoHeight <= 0) {
        throw StateError(
          'The camera opened but no video frame was received. Close Insta360 Link Controller or other apps using the camera, then press Retry.',
        );
      }

      // Refresh camera names after permission has been granted. The stream is
      // kept open; this does not restart the Insta360 camera.
      final refreshedDevices = await mediaDevices.enumerateDevices();
      final List<html.MediaDeviceInfo> refreshedVideoInputs = refreshedDevices
          .where((device) => device.kind == 'videoinput')
          .cast<html.MediaDeviceInfo>()
          .toList(growable: false);

      html.MediaDeviceInfo activeCameraInfo = activeCamera;
      for (final device in refreshedVideoInputs) {
        if (device.deviceId == activeCamera.deviceId) {
          activeCameraInfo = device;
          break;
        }
      }

      for (final track in stream.getVideoTracks()) {
        track.onEnded.listen((_) {
          if (!mounted || requestId != _cameraRequestId) return;
          setState(() {
            _cameraReady = false;
            _cameraError =
                'The selected camera stopped or was disconnected. Choose another camera or press Retry.';
          });
          _showCameraNotConnectedDialog();
        });
      }

      final detectedCameraLabel = (activeCameraInfo.label ?? '').trim();
      final currentList = refreshedVideoInputs.isEmpty
          ? videoInputs
          : refreshedVideoInputs;
      final selectedIndex = currentList.indexWhere(
        (device) => device.deviceId == activeCamera.deviceId,
      );

      if (!mounted || requestId != _cameraRequestId) return;

      setState(() {
        _availableCameras = currentList;
        _checkingCamera = false;
        _cameraReady = true;
        _cameraError = null;
        _cameraLabel = detectedCameraLabel.isEmpty
            ? 'Camera ${selectedIndex < 0 ? 1 : selectedIndex + 1}'
            : detectedCameraLabel;
      });
    } catch (e) {
      if (!mounted || requestId != _cameraRequestId) return;

      _stopCamera();
      final error = _cameraErrorText(e);
      setState(() {
        _checkingCamera = false;
        _cameraReady = false;
        _cameraError = error;
      });

      _showCameraNotConnectedDialog();
    }
  }

  Future<void> _selectCamera(String? deviceId) async {
    if (deviceId == null || deviceId == _selectedCameraDeviceId) return;

    setState(() => _selectedCameraDeviceId = deviceId);
    await _initializeExternalCamera(preferredDeviceId: deviceId);
  }

  String _cameraOptionLabel(html.MediaDeviceInfo device, int index) {
    final label = (device.label ?? '').trim();
    if (label.isEmpty) return 'Camera ${index + 1}';

    final lower = label.toLowerCase();
    if (lower.contains('insta360') && !lower.contains('virtual')) {
      return '$label • Recommended';
    }
    if (lower.contains('virtual')) {
      return '$label • Virtual';
    }
    return label;
  }

  bool _looksLikeIntegratedCamera(String? label) {
    final value = (label ?? '').toLowerCase();

    return value.contains('integrated') ||
        value.contains('built-in') ||
        value.contains('builtin') ||
        value.contains('facetime') ||
        value.contains('front camera') ||
        value.contains('laptop camera');
  }

  bool _looksLikeExternalCamera(String? label) {
    final value = (label ?? '').toLowerCase();

    if (_looksLikeIntegratedCamera(value) || value.contains('virtual')) {
      return false;
    }

    return value.contains('insta360') ||
        value.contains('usb') ||
        value.contains('external') ||
        value.contains('webcam') ||
        value.contains('logitech') ||
        value.contains('a4tech') ||
        value.contains('rapoo') ||
        value.contains('document camera') ||
        value.contains('c270') ||
        value.contains('c920') ||
        value.contains('hd pro');
  }

  void _stopCamera() {
    final stream = _cameraStream;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        track.stop();
      }
    }

    _cameraStream = null;
    _videoElement.srcObject = null;
  }

  Future<Uint8List> _captureCurrentFrame() async {
    if (!_cameraReady) {
      throw StateError(
        'No camera is connected.',
      );
    }

    final width = _videoElement.videoWidth;
    final height = _videoElement.videoHeight;

    if (width <= 0 || height <= 0) {
      throw StateError(
        'The camera is connected but the video is not ready yet. Please try again.',
      );
    }

    final canvas = html.CanvasElement(
      width: width,
      height: height,
    );

    canvas.context2D.drawImageScaled(
      _videoElement,
      0,
      0,
      width,
      height,
    );

    final dataUrl = canvas.toDataUrl(
      'image/jpeg',
      0.95,
    );

    final commaIndex = dataUrl.indexOf(',');
    if (commaIndex < 0) {
      throw StateError('Failed to capture the answer sheet image.');
    }

    return base64Decode(dataUrl.substring(commaIndex + 1));
  }

  Future<void> _scanSelectedPage() async {
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _selectedApplicantId;

    if (!_cameraReady) {
      _showCameraNotConnectedDialog();
      return;
    }

    if (examId == null || scheduleId == null) {
      _showMessage(
        'Select an admission exam and schedule first.',
        isError: true,
      );
      return;
    }

    if (applicantId == null) {
      _showMessage(
        'Select the applicant before scanning the standardized sheet.',
        isError: true,
      );
      return;
    }

    if (!_selectedProgramHasSections) {
      _showMessage(
        'This applicant program has no required standardized sections configured yet. Ask the Department Head to configure the program first.',
        isError: true,
      );
      return;
    }

    setState(() => _scanning = true);

    try {
      final bytes = await _captureCurrentFrame();

      final response = await AuthService.scanAdmissionStandardizedOmrPage(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
        applicantId: applicantId,
        pageNumber: _selectedPage,
        imageBytes: bytes,
        filename: 'standardized_page_$_selectedPage.jpg',
        templateCode: _templateCode,
      );

      if (!mounted) return;

      setState(() {
        _scannedPages[_selectedPage] = response;
        _scanning = false;
      });

      final issues = (response['issues'] as List?) ?? const [];
      final match = _toDouble(response['template_match']);

      if (issues.isEmpty) {
        _showMessage(
          'Page $_selectedPage scanned successfully'
          '${match == null ? '.' : ' (template match ${(match * 100).toStringAsFixed(0)}%).'}',
        );
      } else {
        _showMessage(
          'Page $_selectedPage scanned with ${issues.length} item(s) to review.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _showCameraNotConnectedDialog() async {
    if (!mounted || _cameraDialogOpen) return;

    _cameraDialogOpen = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.videocam_off_outlined,
                color: AppColors.adminPrimary,
              ),
              SizedBox(width: 10),
              Text(
                'Camera Not Connected',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
            ],
          ),
          content: Text(
            _cameraError ??
                'Connect or select a camera to continue.',
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              height: 1.45,
            ),
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                Future.microtask(_initializeExternalCamera);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        );
      },
    );

    _cameraDialogOpen = false;
  }

  Future<void> _reviewScannedPage(int pageNumber) async {
    final scan = _scannedPages[pageNumber];
    if (scan == null) return;

    final sections = (scan['sections'] as List?) ?? const [];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 880,
              maxHeight: 720,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Review Page $pageNumber',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _templateName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(18),
                    itemCount: sections.length,
                    itemBuilder: (context, sectionIndex) {
                      final rawSection = sections[sectionIndex];
                      if (rawSection is! Map) return const SizedBox.shrink();

                      final section = Map<String, dynamic>.from(rawSection);
                      final answers =
                          (section['answers'] as List?) ?? const [];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              section['name']?.toString() ??
                                  section['section']?.toString() ??
                                  'Section',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: answers.map<Widget>((rawAnswer) {
                                if (rawAnswer is! Map) {
                                  return const SizedBox.shrink();
                                }

                                final answer =
                                    Map<String, dynamic>.from(rawAnswer);
                                final order =
                                    answer['order'] ?? answer['number'] ?? '?';
                                final detected =
                                    answer['answer']?.toString() ??
                                        answer['detected']?.toString() ??
                                        answer['status']?.toString() ??
                                        'BLANK';

                                final normalized = detected.toUpperCase();
                                final issue = normalized == 'BLANK' ||
                                    normalized == 'UNCLEAR' ||
                                    normalized == 'MULTIPLE';

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: issue
                                        ? const Color(0xFFFFF4E5)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: issue
                                          ? const Color(0xFFF4C26B)
                                          : const Color(0xFFDDE2E8),
                                    ),
                                  ),
                                  child: Text(
                                    '$order: $detected',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: issue
                                          ? const Color(0xFF8A5700)
                                          : AppColors.adminText,
                                    ),
                                  ),
                                );
                              }).toList(),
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

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.adminBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              decoration: BoxDecoration(
                color: AppColors.adminPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.document_scanner_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'OMR Scanner',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Scan the official standardized admission answer sheet using your selected camera.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 900;

                final camera = _buildCameraCard();
                final controls = _buildControlCard();

                if (stacked) {
                  return Column(
                    children: [
                      camera,
                      const SizedBox(height: 12),
                      controls,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: camera),
                    const SizedBox(width: 12),
                    Expanded(flex: 5, child: controls),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            _buildScannedPagesCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Camera',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
              ),
              _cameraStatusChip(),
            ],
          ),
          if (_availableCameras.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _availableCameras.any(
                      (camera) => camera.deviceId == _selectedCameraDeviceId,
                    )
                        ? _selectedCameraDeviceId
                        : null,
                    decoration: InputDecoration(
                      labelText: 'Camera Source',
                      prefixIcon: const Icon(Icons.videocam_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                    ),
                    isExpanded: true,
                    items: _availableCameras.asMap().entries.map((entry) {
                      final camera = entry.value;
                      return DropdownMenuItem<String>(
                        value: camera.deviceId,
                        child: Text(
                          _cameraOptionLabel(camera, entry.key),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: _checkingCamera || _scanning
                        ? null
                        : _selectCamera,
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Refresh camera list',
                  child: IconButton.outlined(
                    onPressed: _checkingCamera || _scanning
                        ? null
                        : () => _initializeExternalCamera(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'External USB or document cameras are preferred for OMR, but you can choose any detected camera.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF111111)),
                  if (_cameraReady)
                    HtmlElementView(viewType: _cameraViewType)
                  else
                    _cameraPlaceholder(),
                  if (_cameraReady)
                    const IgnorePointer(
                      child: _PortraitPaperGuide(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _cameraReady
                    ? Icons.videocam_outlined
                    : Icons.videocam_off_outlined,
                size: 17,
                color: _cameraReady
                    ? const Color(0xFF15803D)
                    : AppColors.adminTextMuted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _cameraReady
                      ? (_cameraLabel ?? 'Selected Camera')
                      : (_cameraError ??
                          'No camera is currently connected.'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ),
              if (!_cameraReady && !_checkingCamera)
                TextButton.icon(
                  onPressed: () => _initializeExternalCamera(),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Retry'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cameraStatusChip() {
    final connected = _cameraReady;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _checkingCamera
            ? const Color(0xFFF3F4F6)
            : connected
                ? const Color(0xFFE7F7EC)
                : const Color(0xFFFFECEC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_checkingCamera)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              connected ? Icons.circle : Icons.circle_outlined,
              size: 10,
              color: connected
                  ? const Color(0xFF15803D)
                  : const Color(0xFFB42318),
            ),
          const SizedBox(width: 6),
          Text(
            _checkingCamera
                ? 'Checking'
                : connected
                    ? 'Connected'
                    : 'Not Connected',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: connected
                  ? const Color(0xFF166534)
                  : AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cameraPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_checkingCamera)
              const CircularProgressIndicator(color: Colors.white)
            else
              const Icon(
                Icons.videocam_off_outlined,
                size: 48,
                color: Colors.white70,
              ),
            const SizedBox(height: 14),
            Text(
              _checkingCamera
                  ? 'Checking camera...'
                  : 'Connect or select a camera to continue.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scan Setup',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            value: _selectedExamId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Admission Exam',
              border: OutlineInputBorder(),
            ),
            items: _exams.map<DropdownMenuItem<int>>((exam) {
              final id = _toInt(exam['id']);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  exam['title']?.toString() ?? 'Admission Exam',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _loadingExams ? null : _selectExam,
          ),
          const SizedBox(height: 13),
          DropdownButtonFormField<int>(
            value: _selectedScheduleId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _loadingSchedules ? 'Loading schedules...' : 'Schedule / Batch',
              border: const OutlineInputBorder(),
            ),
            items: _schedules.map<DropdownMenuItem<int>>((schedule) {
              final id = _toInt(schedule['id']);
              final date = schedule['schedule_date']?.toString() ?? 'Schedule';
              final start = schedule['start_time']?.toString() ?? '';
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  start.isEmpty ? date : '$date • $start',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _loadingSchedules ? null : _selectSchedule,
          ),
          const SizedBox(height: 13),
          DropdownButtonFormField<int>(
            value: _selectedApplicantId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _loadingContext ? 'Loading applicants...' : 'Applicant',
              border: const OutlineInputBorder(),
            ),
            items: _applicants.map<DropdownMenuItem<int>>((applicant) {
              final id = _toInt(applicant['id']);
              final name = _applicantName(applicant);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(name, overflow: TextOverflow.ellipsis),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _loadingContext
                ? null
                : (value) {
                    setState(() {
                      _selectedApplicantId = value;
                      _scannedPages.clear();
                    });
                  },
          ),
          if (_selectedApplicantId != null) ...[
            const SizedBox(height: 14),
            _buildApplicantProgramSummary(),
          ],
          const SizedBox(height: 16),
          Text(
            'Answer Sheet Page',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.adminText.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(_expectedPages, (index) {
              final page = index + 1;
              final selected = _selectedPage == page;
              final completed = _scannedPages.containsKey(page);

              return ChoiceChip(
                label: Text(
                  completed ? 'Page $page ✓' : 'Page $page',
                ),
                selected: selected,
                onSelected: (_) => setState(() => _selectedPage = page),
                selectedColor: AppColors.adminPrimary.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  color: selected
                      ? AppColors.adminPrimary
                      : AppColors.adminTextMuted,
                  fontWeight: FontWeight.w700,
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F4F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.adminPrimary.withValues(alpha: 0.12),
              ),
            ),
            child: Text(
              'Template: $_templateName\nPlace the answer sheet in portrait orientation. Keep all four corners inside the guide before capturing.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _scanning || !_cameraReady || !_selectedProgramHasSections
                  ? null
                  : _scanSelectedPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _scanning
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.document_scanner_outlined),
              label: Text(
                _scanning ? 'Processing...' : 'Capture & Process Page $_selectedPage',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantProgramSummary() {
    final program = _selectedProgram;
    final sections = _selectedRequiredSections;

    if (program == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFDBA74)),
        ),
        child: const Text(
          'No admission program is linked to this applicant for the selected exam intake. Scanning is disabled.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF9A3412)),
        ),
      );
    }

    final code = program['code']?.toString() ?? '';
    final name = program['name']?.toString() ?? 'Admission Program';
    final requiredStanine = program['required_stanine'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: sections.isEmpty
            ? const Color(0xFFFFF7ED)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: sections.isEmpty
              ? const Color(0xFFFDBA74)
              : const Color(0xFFDCE3EC),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            code.isEmpty ? name : '$code - $name',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            requiredStanine == null
                ? 'Required overall stanine: Not set'
                : 'Required overall stanine: $requiredStanine',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 9),
          if (sections.isEmpty)
            const Text(
              'No required standardized sections configured. Ask the Department Head to configure this program first.',
              style: TextStyle(fontSize: 11, color: Color(0xFF9A3412)),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: sections
                  .map(
                    (section) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '✓ $section',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (requiredStanine == null && sections.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Scanning is allowed, but final qualification remains pending until the required stanine is set.',
              style: TextStyle(fontSize: 10.5, color: Color(0xFF92400E)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScannedPagesCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scanned Pages',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 12),
          if (_scannedPages.isEmpty)
            const Text(
              'No page has been processed yet.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.adminTextMuted,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _scannedPages.entries.map((entry) {
                final issues =
                    (entry.value['issues'] as List?)?.length ?? 0;

                return OutlinedButton.icon(
                  onPressed: () => _reviewScannedPage(entry.key),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.adminPrimary,
                    side: const BorderSide(color: AppColors.adminPrimary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    issues == 0
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,
                    size: 18,
                  ),
                  label: Text(
                    issues == 0
                        ? 'Page ${entry.key} • Review'
                        : 'Page ${entry.key} • $issues issue(s)',
                  ),
                );
              }).toList(),
            ),
          if (_allPagesScanned) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFB7E4C7)),
              ),
              child: const Text(
                'Both pages are ready. Continue to automatic raw scoring, percentile/stanine entry, and final qualification.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF166534),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openScoreReview,
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Calculate Score & Finalize Result'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6E9EF)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  String _applicantName(dynamic applicant) {
    final first = applicant['first_name']?.toString().trim() ?? '';
    final last = applicant['last_name']?.toString().trim() ?? '';
    final full = '$first $last'.trim();

    if (full.isNotEmpty) return full;

    final username = applicant['username']?.toString().trim() ?? '';
    if (username.isNotEmpty) return username;

    return applicant['email']?.toString() ?? 'Applicant';
  }

  String _cameraErrorText(Object error) {
    final value = error.toString();
    final lower = value.toLowerCase();

    if (lower.contains('notallowed') ||
        lower.contains('permission') ||
        lower.contains('denied')) {
      return 'Camera permission was denied. Allow camera access in the browser, then press Retry.';
    }

    if (lower.contains('notfound') || lower.contains('devicesnotfound')) {
      return 'No camera was detected. Connect a camera and press Retry.';
    }

    return value
        .replaceFirst('Bad state: ', '')
        .replaceFirst('StateError: ', '')
        .replaceFirst('Exception: ', '');
  }

  String _cleanError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('StateError: ', '');
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  double? _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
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

class _PortraitPaperGuide extends StatelessWidget {
  const _PortraitPaperGuide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const paperAspectRatio = 1200 / 1650;
        final guideHeight = constraints.maxHeight * 0.86;
        final guideWidth = guideHeight * paperAspectRatio;
        final left = (constraints.maxWidth - guideWidth) / 2;
        final top = (constraints.maxHeight - guideHeight) / 2;

        return Stack(
          children: [
            // Dim only the area outside the portrait paper guide.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: top,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: top + guideHeight,
              bottom: 0,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ),
            Positioned(
              left: 0,
              top: top,
              width: left,
              height: guideHeight,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ),
            Positioned(
              left: left + guideWidth,
              right: 0,
              top: top,
              height: guideHeight,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: guideWidth,
              height: guideHeight,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.92),
                    width: 2.2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Positioned(
              left: left,
              top: top + 10,
              width: guideWidth,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'PORTRAIT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: left + 12,
              right: constraints.maxWidth - (left + guideWidth) + 12,
              bottom: constraints.maxHeight - (top + guideHeight) + 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Keep all 4 corners visible',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

