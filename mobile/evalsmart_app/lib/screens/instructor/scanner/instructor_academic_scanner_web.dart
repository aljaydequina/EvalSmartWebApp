// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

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
  late final String _cameraViewType;
  late final html.VideoElement _videoElement;

  html.MediaStream? _cameraStream;

  bool _checkingCamera = true;
  bool _cameraReady = false;
  bool _cameraStarting = false;
  bool _scanning = false;
  bool _saving = false;

  String? _cameraError;
  String? _cameraLabel;

  List<html.MediaDeviceInfo> _availableCameras = [];
  String? _selectedCameraDeviceId;

  String? _activePaperToken;
  int _expectedPages = 0;
  final Map<int, Map<String, dynamic>> _scannedPages = {};
  Map<String, dynamic>? _lastScan;

  @override
  void initState() {
    super.initState();

    _cameraViewType =
        'evalsmart-academic-camera-${DateTime.now().microsecondsSinceEpoch}';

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeCamera();
    });
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  Future<void> _initializeCamera({String? preferredDeviceId}) async {
    if (_cameraStarting) return;
    _cameraStarting = true;

    final requestedDeviceId =
        preferredDeviceId ?? _selectedCameraDeviceId;

    _stopCamera();

    // Give Windows/browser a short moment to release the previous webcam.
    // This helps USB, Insta360, and DroidCam sources reconnect more reliably.
    await Future.delayed(const Duration(milliseconds: 250));

    if (mounted) {
      setState(() {
        _checkingCamera = true;
        _cameraReady = false;
        _cameraError = null;
        _cameraLabel = null;
      });
    }

    try {
      final mediaDevices = html.window.navigator.mediaDevices;
      if (mediaDevices == null) {
        throw StateError('Camera access is not supported by this browser.');
      }

      var devices = await mediaDevices.enumerateDevices();
      List<html.MediaDeviceInfo> cameras = devices
          .where((device) => device.kind == 'videoinput')
          .cast<html.MediaDeviceInfo>()
          .toList(growable: false);

      // Browser camera names can be hidden before permission is granted.
      // Ask for permission only when the device labels are still unavailable.
      if (cameras.isEmpty ||
          cameras.every((camera) => (camera.label ?? '').trim().isEmpty)) {
        final permissionStream = await mediaDevices.getUserMedia({
          'video': {
            'width': {'ideal': 640},
            'height': {'ideal': 480},
            'frameRate': {'ideal': 10, 'max': 15},
          },
          'audio': false,
        });

        for (final track in permissionStream.getTracks()) {
          track.stop();
        }

        await Future.delayed(const Duration(milliseconds: 350));

        devices = await mediaDevices.enumerateDevices();
        cameras = devices
            .where((device) => device.kind == 'videoinput')
            .cast<html.MediaDeviceInfo>()
            .toList(growable: false);
      }

      if (cameras.isEmpty) {
        throw StateError(
          'No camera was detected. Connect a webcam or start DroidCam and try again.',
        );
      }

      html.MediaDeviceInfo? selected;

      // Keep the camera chosen from the dropdown when it is still available.
      if (requestedDeviceId != null) {
        for (final camera in cameras) {
          if (camera.deviceId == requestedDeviceId) {
            selected = camera;
            break;
          }
        }
      }

      // Prefer DroidCam when it is running because it is the phone camera source.
      if (selected == null) {
        for (final camera in cameras) {
          final label = (camera.label ?? '').toLowerCase();
          if (label.contains('droidcam')) {
            selected = camera;
            break;
          }
        }
      }

      // Next preference: physical Insta360 device, not its virtual source.
      if (selected == null) {
        for (final camera in cameras) {
          final label = (camera.label ?? '').toLowerCase();
          if (label.contains('insta360') && !label.contains('virtual')) {
            selected = camera;
            break;
          }
        }
      }

      // Then use another external USB/webcam if available.
      if (selected == null) {
        for (final camera in cameras) {
          if (_looksLikeExternalCamera(camera.label)) {
            selected = camera;
            break;
          }
        }
      }

      final activeCamera = selected ?? cameras.first;
      final activeLabel = (activeCamera.label ?? '').toLowerCase();
      final isDroidCam = activeLabel.contains('droidcam');

      if (mounted) {
        setState(() {
          _availableCameras = cameras;
          _selectedCameraDeviceId = activeCamera.deviceId;
        });
      }

      // DroidCam already provides a processed virtual-camera stream, so avoid
      // forcing a resolution that may not match its current output. Physical
      // cameras use a lighter 720p preview because OMR needs detail, not 60 FPS.
      final Map<String, dynamic> videoConstraints = {
        'deviceId': {'exact': activeCamera.deviceId},
        'frameRate': {'ideal': 15, 'max': 20},
      };

      if (!isDroidCam) {
        videoConstraints.addAll({
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        });
      }

      final stream = await mediaDevices.getUserMedia({
        'video': videoConstraints,
        'audio': false,
      });

      _cameraStream = stream;
      _videoElement.srcObject = stream;
      await _videoElement.play();

      for (final track in stream.getVideoTracks()) {
        track.onEnded.listen((_) {
          if (!mounted) return;
          setState(() {
            _cameraReady = false;
            _cameraError =
                'The selected camera was disconnected. Choose another camera or reconnect it.';
          });
        });
      }

      final selectedLabel = (activeCamera.label ?? '').trim();
      final selectedIndex = cameras.indexWhere(
        (camera) => camera.deviceId == activeCamera.deviceId,
      );

      if (!mounted) return;
      setState(() {
        _checkingCamera = false;
        _cameraReady = true;
        _cameraError = null;
        _cameraLabel = selectedLabel.isEmpty
            ? 'Camera ${selectedIndex < 0 ? 1 : selectedIndex + 1}'
            : selectedLabel;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checkingCamera = false;
        _cameraReady = false;
        _cameraError = _cameraErrorText(e);
      });
    } finally {
      _cameraStarting = false;
    }
  }

  Future<void> _selectCamera(String? deviceId) async {
    if (deviceId == null || deviceId == _selectedCameraDeviceId) return;

    setState(() {
      _selectedCameraDeviceId = deviceId;
    });

    await _initializeCamera(preferredDeviceId: deviceId);
  }

  String _cameraOptionLabel(html.MediaDeviceInfo camera, int index) {
    final label = (camera.label ?? '').trim();
    if (label.isEmpty) return 'Camera ${index + 1}';

    final lower = label.toLowerCase();
    if (lower.contains('droidcam')) return '$label (Phone Camera)';
    if (lower.contains('insta360') && !lower.contains('virtual')) {
      return '$label (Physical Camera)';
    }
    if (lower.contains('virtual')) return '$label (Virtual)';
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
    if (_looksLikeIntegratedCamera(value)) return false;

    return value.contains('usb') ||
        value.contains('external') ||
        value.contains('webcam') ||
        value.contains('logitech') ||
        value.contains('document camera') ||
        value.contains('insta360') ||
        value.contains('droidcam');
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
      throw StateError('Camera is not ready.');
    }

    final width = _videoElement.videoWidth;
    final height = _videoElement.videoHeight;

    if (width <= 0 || height <= 0) {
      throw StateError('Camera preview is not ready yet.');
    }

    final canvas = html.CanvasElement(width: width, height: height);
    canvas.context2D.drawImageScaled(
      _videoElement,
      0,
      0,
      width,
      height,
    );

    final dataUrl = canvas.toDataUrl('image/jpeg', 0.96);
    final commaIndex = dataUrl.indexOf(',');
    if (commaIndex < 0) {
      throw StateError('Failed to capture the answer sheet.');
    }

    return base64Decode(dataUrl.substring(commaIndex + 1));
  }

  Future<void> _captureAndScan() async {
    if (!_cameraReady) {
      _showMessage(
        _cameraError ?? 'Camera is not connected.',
        isError: true,
      );
      return;
    }

    if (_scanning || _saving) return;

    setState(() => _scanning = true);

    try {
      final bytes = await _captureCurrentFrame();
      final scan = await InstructorService.scanAcademicOmr(
        token: widget.token,
        imageBytes: bytes,
      );

      if (!mounted) return;

      final token = scan['paper_token']?.toString();
      final pageNumber = _toInt(scan['page_number']);
      final totalPages = _toInt(scan['total_pages']);

      if (token == null || token.isEmpty || pageNumber == null || totalPages == null) {
        throw StateError('The scanner returned incomplete paper information.');
      }

      if (_activePaperToken != null &&
          _activePaperToken != token &&
          _scannedPages.isNotEmpty) {
        setState(() => _scanning = false);
        _showMessage(
          'A different student paper was detected. Save or reset the current scan session first.',
          isError: true,
        );
        return;
      }

      setState(() {
        _activePaperToken = token;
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

  bool get _allPagesScanned {
    if (_activePaperToken == null || _expectedPages <= 0) return false;
    for (var page = 1; page <= _expectedPages; page++) {
      if (!_scannedPages.containsKey(page)) return false;
    }
    return true;
  }

  Future<void> _saveResult({bool replaceExisting = false}) async {
    final token = _activePaperToken;
    if (token == null || !_allPagesScanned || _saving) return;

    setState(() => _saving = true);

    try {
      final pages = <Map<String, dynamic>>[];
      for (var page = 1; page <= _expectedPages; page++) {
        final scan = _scannedPages[page];
        if (scan == null) continue;
        pages.add({
          'page_number': page,
          'answers': List<dynamic>.from((scan['answers'] as List?) ?? const []),
        });
      }

      final response = await InstructorService.saveAcademicOmrResult(
        token: widget.token,
        paperToken: token,
        pages: pages,
        replaceExisting: replaceExisting,
      );

      if (!mounted) return;

      if (response['_conflict'] == true) {
        setState(() => _saving = false);
        await _confirmReplaceExisting(response);
        return;
      }

      final result = response['result'] is Map
          ? Map<String, dynamic>.from(response['result'] as Map)
          : <String, dynamic>{};

      final score = result['score']?.toString() ?? '-';
      final total = result['total_items']?.toString() ?? '-';

      setState(() => _saving = false);
      _showMessage('Result saved: $score / $total');

      await _showSavedDialog(result);
      if (!mounted) return;
      _resetSession();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _confirmReplaceExisting(Map<String, dynamic> conflict) async {
    final existingRaw = conflict['existing_result'];
    final existing = existingRaw is Map
        ? Map<String, dynamic>.from(existingRaw)
        : <String, dynamic>{};

    final replace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Existing Result Found',
            style: TextStyle(
              color: AppColors.adminText,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'A score of ${existing['score'] ?? '-'} / ${existing['total_items'] ?? '-'} is already recorded. '
            'The new scan is ${conflict['scanned_score'] ?? '-'} / ${conflict['scanned_total_items'] ?? '-'}. '
            'Replace the existing result?',
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Replace Result'),
            ),
          ],
        );
      },
    );

    if (replace == true) {
      await _saveResult(replaceExisting: true);
    }
  }

  Future<void> _showSavedDialog(Map<String, dynamic> result) async {
    final scan = _lastScan ?? const <String, dynamic>{};
    final student = scan['student'] is Map
        ? Map<String, dynamic>.from(scan['student'] as Map)
        : <String, dynamic>{};
    final test = scan['test'] is Map
        ? Map<String, dynamic>.from(scan['test'] as Map)
        : <String, dynamic>{};

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.adminSuccess),
              SizedBox(width: 10),
              Text(
                'Result Recorded',
                style: TextStyle(
                  color: AppColors.adminText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student['name']?.toString() ?? 'Student',
                style: const TextStyle(
                  color: AppColors.adminText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                test['title']?.toString() ?? 'Academic Exam',
                style: const TextStyle(color: AppColors.adminTextMuted),
              ),
              const SizedBox(height: 16),
              Text(
                '${result['score'] ?? '-'} / ${result['total_items'] ?? '-'}',
                style: const TextStyle(
                  color: AppColors.adminPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'The same Academic Result record is now available in the Instructor records and the student Results page.',
                style: TextStyle(
                  color: AppColors.adminTextMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Scan Next Student'),
            ),
          ],
        );
      },
    );
  }

  void _resetSession() {
    setState(() {
      _activePaperToken = null;
      _expectedPages = 0;
      _scannedPages.clear();
      _lastScan = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1100;

    return Container(
      color: AppColors.adminBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 22, 28, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: _buildCameraCard()),
                  const SizedBox(width: 18),
                  SizedBox(width: 365, child: _buildSessionCard()),
                ],
              )
            else ...[
              _buildCameraCard(),
              const SizedBox(height: 18),
              _buildSessionCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        color: AppColors.adminPrimary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.document_scanner_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Academic OMR Scanner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Direct camera scan • QR identifies the student and exam automatically',
                  style: TextStyle(
                    color: Color(0xFFECCFD5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _statusPill(),
        ],
      ),
    );
  }

  Widget _statusPill() {
    final ready = _cameraReady;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ready ? Icons.videocam_rounded : Icons.videocam_off_rounded,
            color: Colors.white,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            ready ? 'Camera Ready' : 'Camera Offline',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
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
                      'Live Camera',
                      style: TextStyle(
                        color: AppColors.adminText,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Place the full portrait answer sheet inside the guide.',
                      style: TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Reconnect camera',
                onPressed: _checkingCamera ? null : () => _initializeCamera(),
                icon: const Icon(Icons.refresh_rounded),
                color: AppColors.adminPrimary,
              ),
            ],
          ),
          if (_availableCameras.isNotEmpty) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _availableCameras.any(
                (camera) => camera.deviceId == _selectedCameraDeviceId,
              )
                  ? _selectedCameraDeviceId
                  : null,
              isExpanded: true,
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
              items: _availableCameras.asMap().entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.value.deviceId,
                  child: Text(
                    _cameraOptionLabel(entry.value, entry.key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (_checkingCamera || _scanning || _saving)
                  ? null
                  : _selectCamera,
            ),
            const SizedBox(height: 8),
            const Text(
              'DroidCam, Insta360, USB webcams, and the built-in camera can be selected here. Start DroidCam before selecting DroidCam Video.',
              style: TextStyle(
                color: AppColors.adminTextMuted,
                fontSize: 10.5,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: const Color(0xFF111111)),
                  if (_cameraReady)
                    HtmlElementView(viewType: _cameraViewType)
                  else
                    _cameraPlaceholder(),
                  if (_cameraReady)
                    IgnorePointer(
                      child: Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.36,
                          heightFactor: 0.84,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_cameraReady)
                    const Positioned(
                      left: 16,
                      bottom: 14,
                      child: Text(
                        'Keep all 4 corner marks + upper-right QR visible',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  _checkingCamera
                      ? 'Checking camera...'
                      : (_cameraLabel ?? _cameraError ?? 'Camera unavailable'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _cameraReady
                        ? AppColors.adminTextMuted
                        : AppColors.adminDanger,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: (_cameraReady && !_scanning && !_saving)
                    ? _captureAndScan
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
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
                    : const Icon(Icons.camera_alt_rounded, size: 18),
                label: Text(_scanning ? 'Processing...' : 'Capture & Scan'),
              ),
            ],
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
            Icon(
              _checkingCamera ? Icons.videocam_outlined : Icons.videocam_off_outlined,
              color: Colors.white70,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              _checkingCamera
                  ? 'Connecting to camera...'
                  : (_cameraError ?? 'Camera unavailable'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            if (!_checkingCamera) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _initializeCamera(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Retry Camera'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard() {
    final scan = _lastScan;
    final student = scan?['student'] is Map
        ? Map<String, dynamic>.from(scan!['student'] as Map)
        : <String, dynamic>{};
    final test = scan?['test'] is Map
        ? Map<String, dynamic>.from(scan!['test'] as Map)
        : <String, dynamic>{};
    final subject = scan?['subject'] is Map
        ? Map<String, dynamic>.from(scan!['subject'] as Map)
        : <String, dynamic>{};

    final sectionRows = (test['sections'] as List?) ?? const [];
    final sectionNames = sectionRows
        .whereType<Map>()
        .map((row) => row['title']?.toString().trim() ?? '')
        .where((title) => title.isNotEmpty)
        .toList();

    final totalPageScore = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_score']) ?? 0),
    );
    final totalPageItems = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_question_count']) ?? 0),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Scan Session',
                  style: TextStyle(
                    color: AppColors.adminText,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_scannedPages.isNotEmpty)
                TextButton.icon(
                  onPressed: (_scanning || _saving) ? null : _resetSession,
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Reset'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'QR automatically identifies the personalized student paper.',
            style: TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),
          if (scan == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.adminSurfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.adminBorder),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.adminTextMuted,
                    size: 34,
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No paper scanned yet',
                    style: TextStyle(
                      color: AppColors.adminText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Capture the paper. No exam or student selection is needed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            _infoRow('Student', student['name']?.toString() ?? '-'),
            _infoRow(
              'Student No.',
              student['student_number']?.toString() ??
                  student['username']?.toString() ??
                  '-',
            ),
            _infoRow(
              'Subject',
              '${subject['code'] ?? ''} ${subject['name'] ?? ''}'.trim(),
            ),
            _infoRow('Exam', test['title']?.toString() ?? '-'),
            if (sectionNames.isNotEmpty)
              _infoRow('Sections', sectionNames.join(' • ')),
            _infoRow(
              'Mode',
              test['exam_mode_display']?.toString() ??
                  test['exam_mode']?.toString() ??
                  '-',
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _miniStat(
                    'Pages',
                    '${_scannedPages.length}/${_expectedPages <= 0 ? '-' : _expectedPages}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _miniStat('Detected Score', '$totalPageScore/$totalPageItems'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: List.generate(
                _expectedPages,
                (index) {
                  final page = index + 1;
                  final done = _scannedPages.containsKey(page);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: done
                          ? AppColors.adminSuccessSoft
                          : AppColors.adminSurfaceMuted,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: done
                            ? const Color(0xFFBBE2C8)
                            : AppColors.adminBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          done ? Icons.check_circle_rounded : Icons.circle_outlined,
                          size: 14,
                          color: done
                              ? AppColors.adminSuccess
                              : AppColors.adminTextMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Page $page',
                          style: TextStyle(
                            color: done
                                ? AppColors.adminSuccess
                                : AppColors.adminTextMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (scan['existing_result'] != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.adminWarningSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'A result already exists for this student. Saving will ask before replacing it.',
                  style: TextStyle(
                    color: AppColors.adminWarning,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_allPagesScanned && !_saving && !_scanning)
                    ? () => _saveResult()
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : (_allPagesScanned
                          ? 'Confirm & Save Result'
                          : 'Scan All Pages First'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              color: AppColors.adminText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.adminPrimarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.adminPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _cameraErrorText(Object error) {
    final value = error.toString();
    final lower = value.toLowerCase();

    if (lower.contains('notallowed') || lower.contains('permission')) {
      return 'Camera permission was denied. Allow camera access in the browser and retry.';
    }
    if (lower.contains('notfound')) {
      return 'No camera was found. Connect a webcam and retry.';
    }
    return _cleanError(error);
  }

  String _cleanError(Object error) {
    var value = error.toString();
    if (value.startsWith('Exception: ')) {
      value = value.substring('Exception: '.length);
    }
    if (value.startsWith('Bad state: ')) {
      value = value.substring('Bad state: '.length);
    }
    return value;
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.adminDanger
            : AppColors.adminSuccess,
      ),
    );
  }
}
