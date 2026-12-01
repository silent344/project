import 'backup_export_result.dart';
import 'backup_file_helper_io.dart'
    if (dart.library.html) 'backup_file_helper_web.dart' as platform_helper;

export 'backup_export_result.dart';

Future<BackupExportResult> saveBackupToDevice({
  required String jsonContent,
  required String fileName,
}) {
  return platform_helper.saveBackupToDevice(
    jsonContent: jsonContent,
    fileName: fileName,
  );
}

Future<BackupExportResult> exportBackupToFile({
  required String jsonContent,
  required String fileName,
}) {
  return platform_helper.exportBackupToFile(
    jsonContent: jsonContent,
    fileName: fileName,
  );
}
