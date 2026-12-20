import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'store.dart';

Future<void> importCsvFlow(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['csv', 'tsv', 'txt'],
    );
    if (f == null) return;
    final Uint8List? bytes = await f.readAsBytes();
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
    final path = await FilePicker.saveFile(
      dialogTitle: 'Save your cards',
      fileName: 'recall-garden-cards.csv',
      bytes: bytes,
    );
    if (path == null) return;
    messenger.showSnackBar(const SnackBar(content: Text('Cards exported.')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
  }
}
