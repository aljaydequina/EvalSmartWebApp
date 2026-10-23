import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:evalsmart_app/screens/scanner/guided_capture.dart';
import 'package:evalsmart_app/screens/scanner/scan_camera.dart';

/// Android-like camera: a new preview frame only on every [framesEvery] call.
class _FakeCamera extends ScanCameraController {
  _FakeCamera({this.framesEvery = 1});
  final int framesEvery;
  int previewCalls = 0;
  int captures = 0;

  @override
  Future<void> open({String? deviceId, bool front = false}) async {
    ready = true;
    notifyListeners();
  }

  @override
  Future<void> close() async {}

  @override
  Future<ScanPreviewFrame?> previewFrame() async {
    final sequence = previewCalls++ ~/ framesEvery;
    return ScanPreviewFrame(Uint8List.fromList([sequence]), sequence);
  }

  @override
  Future<Uint8List> capture() async {
    captures++;
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  Widget preview() => const SizedBox();
}

const _ready = <String, dynamic>{
  'ready': true,
  'message': 'Paper detected. Hold steady.',
  'capture_key': 'paper:1',
  'corners': [
    [0.1, 0.1],
    [0.9, 0.1],
    [0.9, 0.9],
    [0.1, 0.9],
  ],
};

Color _guideColor(WidgetTester tester) {
  final guide = tester.widget<AnimatedContainer>(
    find.byKey(const ValueKey('camera-guide')),
  );
  final border = (guide.decoration! as BoxDecoration).border! as Border;
  return border.top.color;
}

void main() {
  testWidgets('auto-captures when Android repeats a preview frame', (
    tester,
  ) async {
    var clock = DateTime(2026, 10, 23, 9);
    final camera = _FakeCamera(framesEvery: 2);
    Uint8List? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<Uint8List>(
                MaterialPageRoute(
                  builder: (_) => GuidedCaptureScreen(
                    token: 'test',
                    mode: 'academic',
                    camera: camera,
                    checkFrame: (_) async => _ready,
                    now: () => clock,
                  ),
                ),
              );
            },
            child: const Text('Open scanner'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open scanner'));
    for (var i = 0; i < 12 && result == null; i++) {
      clock = clock.add(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
    }
    await tester.pump(const Duration(seconds: 1));

    expect(camera.captures, 1);
    expect(result, isNotNull);
  });

  testWidgets('guide glows yellow only while the paper is detected', (
    tester,
  ) async {
    var response = Map<String, dynamic>.from(_ready);
    final camera = _FakeCamera();
    // A fixed clock never satisfies the 900 ms stability rule, so the screen
    // stays open and only the glow is tested.
    final clock = DateTime(2026, 10, 23, 9);
    await tester.pumpWidget(
      MaterialApp(
        home: GuidedCaptureScreen(
          token: 'test',
          mode: 'academic',
          camera: camera,
          checkFrame: (_) async => response,
          now: () => clock,
        ),
      ),
    );
    await tester.pump();
    expect(_guideColor(tester), Colors.white);

    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 250));
    expect(_guideColor(tester), const Color(0xFFFFD600));

    response = {'ready': false, 'message': 'Show the complete page.'};
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 250));
    expect(_guideColor(tester), Colors.white);
    expect(camera.captures, 0);

    await tester.pumpWidget(const SizedBox());
  });
}
