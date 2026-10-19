import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:evalsmart_app/config/api.dart';

/// Downloads an authenticated snapshot; no public document links are created.
class ResultsExportButton extends StatefulWidget {
  final String token;
  final int? academicTestId;
  final bool enabled;

  const ResultsExportButton({
    super.key,
    required this.token,
    this.academicTestId,
    this.enabled = true,
  });

  @override
  State<ResultsExportButton> createState() => _ResultsExportButtonState();
}

class _ResultsExportButtonState extends State<ResultsExportButton> {
  bool _busy = false;

  Future<void> _download() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = widget.academicTestId;
      final base = ApiConfig.baseUrl.replaceAll('/accounts', '');
      final path = id == null
          ? 'admission-results/export/'
          : 'academic/tests/$id/export/';
      final response = await http
          .get(
            Uri.parse('$base/exams/$path'),
            headers: {'Authorization': 'Bearer ${widget.token}'},
          )
          .timeout(const Duration(seconds: 90));
      if (response.statusCode != 200) {
        throw Exception(
          response.statusCode == 401 || response.statusCode == 403
              ? 'Please sign in with an authorized account.'
              : 'Unable to prepare the Excel report. Please retry.',
        );
      }
      if (!(response.headers['content-type'] ?? '').startsWith(
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      )) {
        throw Exception('The server did not return an Excel report.');
      }
      if (!mounted) return;
      final bytes = response.bodyBytes;
      final filename = id == null
          ? 'OptiQ_OSAS_Results_Analytics.xlsx'
          : 'OptiQ_Academic_Test_$id.xlsx';
      // A second click keeps browser downloads tied to a user gesture.
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Excel report ready'),
          content: Text(
            id == null
                ? 'Includes all admission results and analytics, regardless of screen filters. Excel edits do not update OptiQ.'
                : 'Includes all saved results and analytics for this test. Excel edits do not update OptiQ.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _save(bytes, filename);
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Save Excel'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(Uint8List bytes, String filename) async {
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save OptiQ Excel report',
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: bytes,
      );
      if (!mounted || (!kIsWeb && path == null)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kIsWeb ? 'Excel download started.' : 'Excel report saved.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save the report. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: widget.enabled && !_busy ? _download : null,
    icon: _busy
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.download_outlined, size: 18),
    label: Text(
      _busy
          ? 'Preparing...'
          : widget.academicTestId == null
          ? 'Download all Excel'
          : 'Download Excel',
    ),
  );
}
