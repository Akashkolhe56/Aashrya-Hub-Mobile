import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../network/api_client.dart';

/// Downloads raw bytes from an authenticated backend endpoint and prompts
/// the platform save dialog so users can save/view PDFs or CSV exports safely.
Future<void> downloadAndSaveBackendFile(
  BuildContext context, {
  required ApiClient api,
  required String path,
  required String filename,
  Map<String, dynamic>? query,
}) async {
  try {
    final bytes = await api.getBytes(path, query: query);
    if (bytes.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Downloaded file was empty.')),
        );
      }
      return;
    }

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save $filename',
      fileName: filename,
      bytes: Uint8List.fromList(bytes),
    );

    if (context.mounted && savedPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved to $savedPath')),
      );
    }
  } on ApiException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
