// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'backup_export_result.dart';

Future<BackupExportResult> saveBackupToDevice({
  required String jsonContent,
  required String fileName,
}) {
  return exportBackupToFile(jsonContent: jsonContent, fileName: fileName);
}

Future<BackupExportResult> exportBackupToFile({
  required String jsonContent,
  required String fileName,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(jsonContent));
  try {
    final blob = html.Blob([bytes], 'application/json;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..style.display = 'none';

    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);

    return BackupExportResult(
      success: true,
      fileName: fileName,
      byteLength: bytes.length,
    );
  } catch (e) {
    return BackupExportResult(
      success: false,
      fileName: fileName,
      byteLength: bytes.length,
      errorMessage: 'Failed to download backup file: $e',
    );
  }
}
