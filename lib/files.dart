import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'store.dart';

Future<void> importCsvFlow(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'tsv', 'txt'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    Uint8List? bytes = f.bytes;
    if (bytes == null && f.path != null) bytes = await File(f.path!).readAsBytes();
    if (bytes == null) throw Exception('Could not read that file.');
    final r = store.importCsv(utf8.decode(bytes, allowMalformed: true));
    messenger.showSnackBar(SnackBar(
        content: Text('Added ${r.added}, updated ${r.updated}, skipped ${r.skipped}.')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Import failed: $e')));
  }
}

Future<void> exportCsvFlow(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final bytes = Uint8List.fromList(utf8.encode(store.exportCsv()));
    var path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save your cards',
      fileName: 'recall-garden-cards.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: bytes,
    );
    if (path == null) return;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      if (!path.toLowerCase().endsWith('.csv')) path = '$path.csv';
      await File(path).writeAsBytes(bytes);
    }
    messenger.showSnackBar(const SnackBar(content: Text('Cards exported.')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
  }
}
