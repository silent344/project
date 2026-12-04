import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/family_member.dart';
import '../models/note_item.dart';
import '../models/voice_settings.dart';
import '../utils/image_helper.dart';
import 'backup_export_result.dart';

abstract class IStorageService {
  Future<List<FamilyMember>> loadMembers();
  Future<bool> saveMembers(List<FamilyMember> members);
  Future<List<AppNote>> loadNotes();
  Future<bool> saveNotes(List<AppNote> notes);
  Future<String> loadUserName();
  Future<bool> saveUserName(String name);
  Future<DateTime?> loadNotificationClearDate();
  Future<bool> saveNotificationClearDate(DateTime date);
  Future<VoiceReminderSettings> loadVoiceSettings();
  Future<bool> saveVoiceSettings(VoiceReminderSettings settings);
  Future<bool> clearAll();
  Future<String> exportBackupJson();
  BackupValidationResult validateBackupJson(String jsonString);
  Future<BackupRestoreResult> applyValidatedBackup(
    BackupValidationResult validated,
  );
  Future<bool> importBackupJson(String jsonString);
}

class StorageService implements IStorageService {
  static const String _storageKey = 'family_members_v1';
  static const String _notesStorageKey = 'app_notes_v1';
  static const String _userNameKey = 'user_name_v1';
  static const String _notifClearKey = 'notif_clear_v1';
  static const String _voiceSettingsKey = 'voice_settings_v1';
  final SharedPreferences? _prefsInstance;

  StorageService([this._prefsInstance]);

  Future<SharedPreferences> _getPrefs() async {
    return _prefsInstance ?? await SharedPreferences.getInstance();
  }

  @override
  Future<List<FamilyMember>> loadMembers() async {
    try {
      final prefs = await _getPrefs();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }

      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is List) {
        final List<FamilyMember> members = [];
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            members.add(FamilyMember.fromJson(item));
          } else if (item is Map) {
            members.add(FamilyMember.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        return members;
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<bool> saveMembers(List<FamilyMember> members) async {
    try {
      final prefs = await _getPrefs();
      final jsonList = members.map((m) => m.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      return await prefs.setString(_storageKey, jsonString);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<AppNote>> loadNotes() async {
    try {
      final prefs = await _getPrefs();
      final jsonString = prefs.getString(_notesStorageKey);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }

      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is List) {
        final List<AppNote> notes = [];
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            notes.add(AppNote.fromJson(item));
          } else if (item is Map) {
            notes.add(AppNote.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        return notes;
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<bool> saveNotes(List<AppNote> notes) async {
    try {
      final prefs = await _getPrefs();
      final jsonList = notes.map((n) => n.toJson()).toList();
      return await prefs.setString(_notesStorageKey, jsonEncode(jsonList));
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> loadUserName() async {
    try {
      final prefs = await _getPrefs();
      final val = prefs.getString(_userNameKey);
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
      return 'Kriti';
    } catch (_) {
      return 'Kriti';
    }
  }

  @override
  Future<bool> saveUserName(String name) async {
    try {
      final prefs = await _getPrefs();
      return await prefs.setString(_userNameKey, name.trim());
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DateTime?> loadNotificationClearDate() async {
    try {
      final prefs = await _getPrefs();
      final val = prefs.getString(_notifClearKey);
      if (val != null && val.isNotEmpty) {
        return DateTime.tryParse(val);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> saveNotificationClearDate(DateTime date) async {
    try {
      final prefs = await _getPrefs();
      return await prefs.setString(_notifClearKey, date.toIso8601String());
    } catch (_) {
      return false;
    }
  }

  @override
  Future<VoiceReminderSettings> loadVoiceSettings() async {
    try {
      final prefs = await _getPrefs();
      final jsonString = prefs.getString(_voiceSettingsKey);
      if (jsonString == null || jsonString.isEmpty) {
        return const VoiceReminderSettings();
      }
      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is Map<String, dynamic>) {
        return VoiceReminderSettings.fromJson(decoded);
      } else if (decoded is Map) {
        return VoiceReminderSettings.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
      return const VoiceReminderSettings();
    } catch (_) {
      return const VoiceReminderSettings();
    }
  }

  @override
  Future<bool> saveVoiceSettings(VoiceReminderSettings settings) async {
    try {
      final prefs = await _getPrefs();
      return await prefs.setString(
        _voiceSettingsKey,
        jsonEncode(settings.toJson()),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> clearAll() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_userNameKey);
      await prefs.remove(_notifClearKey);
      await prefs.remove(_notesStorageKey);
      return await prefs.remove(_storageKey);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> exportBackupJson() async {
    final members = await loadMembers();
    final notes = await loadNotes();
    final userName = await loadUserName();

    final compressedMembers = <Map<String, dynamic>>[];
    for (final member in members) {
      final compressedPhoto = await compressBase64DataUriIfNeeded(
        member.profileImagePath,
        maxSide: 512,
        quality: 70,
      );
      compressedMembers.add(
        member.copyWith(profileImagePath: compressedPhoto).toJson(),
      );
    }

    final backupData = {
      'version': '1.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'userName': userName,
      'members': compressedMembers,
      'notes': notes.map((n) => n.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(backupData);
  }

  @override
  BackupValidationResult validateBackupJson(String jsonString) {
    final trimmed = jsonString.trim();
    if (trimmed.isEmpty) {
      return const BackupValidationResult.invalid(
        'Backup content is empty. Please select a valid .json backup file.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      final truncatedHint = !trimmed.endsWith('}')
          ? ' It looks truncated (missing closing "}").'
          : '';
      return BackupValidationResult.invalid(
        'Invalid JSON format.$truncatedHint (${e.message})',
      );
    } catch (e) {
      return BackupValidationResult.invalid('Could not parse backup file: $e');
    }

    if (decoded is! Map) {
      return const BackupValidationResult.invalid(
        'Invalid backup structure: expected a JSON object at the root.',
      );
    }

    if (!decoded.containsKey('version') ||
        decoded['version'] == null ||
        decoded['version'].toString().trim().isEmpty) {
      return const BackupValidationResult.invalid(
        'Invalid backup file: missing required "version" field.',
      );
    }

    if (!decoded.containsKey('members') || decoded['members'] is! List) {
      return const BackupValidationResult.invalid(
        'Invalid backup file: missing or invalid "members" list.',
      );
    }

    final version = decoded['version'].toString().trim();
    final rawMembers = decoded['members'] as List;
    final List<FamilyMember> parsedMembers = [];
    int totalEvents = 0;

    for (var i = 0; i < rawMembers.length; i++) {
      final item = rawMembers[i];
      if (item is! Map) {
        return BackupValidationResult.invalid(
          'Invalid member record at index ${i + 1}: expected an object.',
        );
      }
      final memberMap = item is Map<String, dynamic>
          ? item
          : Map<String, dynamic>.from(item);
      final member = FamilyMember.fromJson(memberMap);
      parsedMembers.add(member);
      totalEvents += member.specialDates.length;
    }

    final rawUserName = decoded['userName']?.toString().trim();
    final rawExportedAt = decoded['exportedAt']?.toString();
    final parsedExportedAt =
        rawExportedAt != null ? DateTime.tryParse(rawExportedAt) : null;

    List<AppNote>? parsedNotes;
    if (decoded['notes'] is List) {
      parsedNotes = [];
      for (final item in (decoded['notes'] as List)) {
        if (item is Map<String, dynamic>) {
          parsedNotes.add(AppNote.fromJson(item));
        } else if (item is Map) {
          parsedNotes.add(AppNote.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return BackupValidationResult(
      isValid: true,
      version: version,
      userName: (rawUserName != null && rawUserName.isNotEmpty)
          ? rawUserName
          : null,
      exportedAt: parsedExportedAt,
      members: parsedMembers,
      notes: parsedNotes,
      memberCount: parsedMembers.length,
      eventCount: totalEvents,
      noteCount: parsedNotes?.length ?? 0,
    );
  }

  @override
  Future<BackupRestoreResult> applyValidatedBackup(
    BackupValidationResult validated,
  ) async {
    if (!validated.isValid) {
      return BackupRestoreResult(
        success: false,
        errorMessage:
            validated.errorMessage ?? 'Cannot restore an invalid backup.',
      );
    }

    try {
      final savedMembers = await saveMembers(validated.members);
      if (!savedMembers) {
        return const BackupRestoreResult(
          success: false,
          errorMessage: 'Failed to write restored members to local storage.',
        );
      }

      if (validated.notes != null) {
        await saveNotes(validated.notes!);
      }

      if (validated.userName != null && validated.userName!.isNotEmpty) {
        await saveUserName(validated.userName!);
      }

      return BackupRestoreResult(
        success: true,
        memberCount: validated.memberCount,
        eventCount: validated.eventCount,
        noteCount: validated.noteCount,
      );
    } catch (e) {
      return BackupRestoreResult(
        success: false,
        errorMessage: 'Restore failed while saving data: $e',
      );
    }
  }

  @override
  Future<bool> importBackupJson(String jsonString) async {
    final validated = validateBackupJson(jsonString);
    if (!validated.isValid) return false;
    final res = await applyValidatedBackup(validated);
    return res.success;
  }
}
