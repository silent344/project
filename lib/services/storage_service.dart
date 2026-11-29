import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/family_member.dart';

abstract class IStorageService {
  Future<List<FamilyMember>> loadMembers();
  Future<bool> saveMembers(List<FamilyMember> members);
  Future<String> loadUserName();
  Future<bool> saveUserName(String name);
  Future<DateTime?> loadNotificationClearDate();
  Future<bool> saveNotificationClearDate(DateTime date);
  Future<bool> clearAll();
  Future<String> exportBackupJson();
  Future<bool> importBackupJson(String jsonString);
}

class StorageService implements IStorageService {
  static const String _storageKey = 'family_members_v1';
  static const String _userNameKey = 'user_name_v1';
  static const String _notifClearKey = 'notif_clear_v1';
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
  Future<bool> clearAll() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_userNameKey);
      await prefs.remove(_notifClearKey);
      return await prefs.remove(_storageKey);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> exportBackupJson() async {
    final members = await loadMembers();
    final userName = await loadUserName();
    final backupData = {
      'version': '1.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'userName': userName,
      'members': members.map((m) => m.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(backupData);
  }

  @override
  Future<bool> importBackupJson(String jsonString) async {
    try {
      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is! Map) return false;

      final dynamic membersRaw = decoded['members'];
      if (membersRaw is! List) return false;

      final List<FamilyMember> members = [];
      for (final item in membersRaw) {
        if (item is Map<String, dynamic>) {
          members.add(FamilyMember.fromJson(item));
        } else if (item is Map) {
          members.add(FamilyMember.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      await saveMembers(members);

      final userNameRaw = decoded['userName'];
      if (userNameRaw is String && userNameRaw.trim().isNotEmpty) {
        await saveUserName(userNameRaw.trim());
      }

      return true;
    } catch (_) {
      return false;
    }
  }
}
