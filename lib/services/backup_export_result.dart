import '../models/family_member.dart';
import '../models/note_item.dart';

class BackupExportResult {
  final bool success;
  final bool cancelled;
  final String fileName;
  final int byteLength;
  final String? filePath;
  final String? errorMessage;

  const BackupExportResult({
    required this.success,
    this.cancelled = false,
    required this.fileName,
    required this.byteLength,
    this.filePath,
    this.errorMessage,
  });

  String get formattedSize {
    if (byteLength < 1024) return '$byteLength B';
    if (byteLength < 1024 * 1024) {
      return '${(byteLength / 1024).toStringAsFixed(1)} KB';
    }
    return '${(byteLength / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class BackupValidationResult {
  final bool isValid;
  final String? errorMessage;
  final String? version;
  final String? userName;
  final DateTime? exportedAt;
  final List<FamilyMember> members;
  final List<AppNote>? notes;
  final int memberCount;
  final int eventCount;
  final int noteCount;

  const BackupValidationResult({
    required this.isValid,
    this.errorMessage,
    this.version,
    this.userName,
    this.exportedAt,
    this.members = const [],
    this.notes,
    this.memberCount = 0,
    this.eventCount = 0,
    this.noteCount = 0,
  });

  const BackupValidationResult.invalid(String message)
      : isValid = false,
        errorMessage = message,
        version = null,
        userName = null,
        exportedAt = null,
        members = const [],
        notes = null,
        memberCount = 0,
        eventCount = 0,
        noteCount = 0;
}

class BackupRestoreResult {
  final bool success;
  final int memberCount;
  final int eventCount;
  final int noteCount;
  final String? errorMessage;

  const BackupRestoreResult({
    required this.success,
    this.memberCount = 0,
    this.eventCount = 0,
    this.noteCount = 0,
    this.errorMessage,
  });
}

String generateBackupFileName([DateTime? date]) {
  final d = date ?? DateTime.now();
  final yyyy = d.year.toString().padLeft(4, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return 'kinfolk_backup_$yyyy-$mm-$dd.json';
}
