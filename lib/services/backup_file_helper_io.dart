import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'backup_export_result.dart';

Future<BackupExportResult> saveBackupToDevice({
  required String jsonContent,
  required String fileName,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(jsonContent));
  try {
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Backup (.json)',
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
    );

    if (savedUri == null) {
      return BackupExportResult(
        success: false,
        cancelled: true,
        fileName: fileName,
        byteLength: bytes.length,
      );
    }

    return BackupExportResult(
      success: true,
      fileName: fileName,
      byteLength: bytes.length,
      filePath: savedUri.toString(),
    );
  } catch (e) {
    return BackupExportResult(
      success: false,
      fileName: fileName,
      byteLength: bytes.length,
      errorMessage: 'Failed to save backup file: $e',
    );
  }
}

Future<BackupExportResult> exportBackupToFile({
  required String jsonContent,
  required String fileName,
}) async {
  final bytes = utf8.encode(jsonContent);
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/json',
            name: fileName,
          ),
        ],
        subject: 'Special Remainder Backup ($fileName)',
        text: 'Special Remainder backup file ($fileName)',
      ),
    );

    return BackupExportResult(
      success: true,
      fileName: fileName,
      byteLength: bytes.length,
      filePath: file.path,
    );
  } catch (e) {
    return BackupExportResult(
      success: false,
      fileName: fileName,
      byteLength: bytes.length,
      errorMessage: 'Failed to export backup file: $e',
    );
  }
}
