import 'package:flutter/foundation.dart';
import '../models/date_category.dart';
import '../models/family_member.dart';
import '../models/note_item.dart';
import '../models/special_date.dart';
import '../models/voice_settings.dart';
import '../services/backup_export_result.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/voice_assistant_service.dart';
import '../utils/age_calculator.dart';

enum SortOption {
  nameAsc('Name (A to Z)'),
  nameDesc('Name (Z to A)'),
  ageYoungestFirst('Age (Youngest First)'),
  ageOldestFirst('Age (Oldest First)'),
  upcomingBirthday('Upcoming Birthday');

  final String label;
  const SortOption(this.label);
}

class MemberSpecialDate {
  final FamilyMember member;
  final SpecialDate specialDate;

  const MemberSpecialDate({
    required this.member,
    required this.specialDate,
  });
}

class FamilyController extends ChangeNotifier {
  final IStorageService _storageService;
  final INotificationService _notificationService;
  final VoiceAssistantService _voiceService;

  List<FamilyMember> _members = [];
  List<AppNote> _notes = [];
  String _userName = 'Kriti';
  VoiceReminderSettings _voiceSettings = const VoiceReminderSettings();
  bool _isLoading = false;
  DateTime? _notificationClearDate;
  String _searchQuery = '';
  SortOption _sortOption = SortOption.nameAsc;
  String? _selectedRelationFilter;

  FamilyController([
    IStorageService? storageService,
    INotificationService? notificationService,
    VoiceAssistantService? voiceService,
  ])  : _storageService = storageService ?? StorageService(),
        _notificationService = notificationService ?? NotificationService(),
        _voiceService = voiceService ?? VoiceAssistantService() {
    loadMembers();
  }

  bool get isLoading => _isLoading;
  String get userName => _userName;
  VoiceReminderSettings get voiceSettings => _voiceSettings;
  String get searchQuery => _searchQuery;
  SortOption get sortOption => _sortOption;
  String? get selectedRelationFilter => _selectedRelationFilter;
  DateTime? get notificationClearDate => _notificationClearDate;

  List<FamilyMember> get allMembers => List.unmodifiable(_members);

  List<AppNote> get allNotes {
    final sorted = List<AppNote>.from(_notes)
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return List.unmodifiable(sorted);
  }

  int get totalCount => _members.length;
  int get totalNotesCount => _notes.length;

  INotificationService get notificationService => _notificationService;
  VoiceAssistantService get voiceService => _voiceService;

  /// Returns total count of all special dates saved across all members
  int get totalSpecialDatesCount {
    int count = 0;
    for (final member in _members) {
      count += member.specialDates.length;
    }
    return count;
  }

  /// Returns all special dates with member reference, sorted by nearest upcoming date
  List<MemberSpecialDate> get allSpecialDates {
    final list = <MemberSpecialDate>[];
    for (final member in _members) {
      for (final specialDate in member.specialDates) {
        list.add(MemberSpecialDate(member: member, specialDate: specialDate));
      }
    }

    list.sort((a, b) {
      final aInfo = AgeCalculator.calculateUpcomingSpecialDate(a.specialDate.date);
      final bInfo = AgeCalculator.calculateUpcomingSpecialDate(b.specialDate.date);
      return aInfo.daysRemaining.compareTo(bInfo.daysRemaining);
    });

    return list;
  }

  /// Returns all unified date records across all members
  List<DateRecord> getAllDateRecords() {
    final list = <DateRecord>[];
    for (final member in _members) {
      // 1. Birthday
      final bRecord = DateRecord.fromBirthday(member);
      if (bRecord != null) {
        list.add(bRecord);
      }
      // 2. Special Dates (Anniversary, Marriage, Special)
      for (final specialDate in member.specialDates) {
        list.add(DateRecord.fromSpecialDate(member, specialDate));
      }
    }

    list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return list;
  }

  /// Returns recent notifications (Today and Yesterday)
  List<DateRecord> getRecentNotifications() {
    final list = <DateRecord>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final member in _members) {
      // Check Birthday
      final dob = member.primaryBirthday;
      if (dob != null) {
        final thisYearDob = DateTime(today.year, dob.month, dob.day);
        if (thisYearDob == today || thisYearDob == yesterday) {
          final bRecord = DateRecord.fromBirthday(member);
          if (bRecord != null) {
            list.add(bRecord);
          }
        }
      }

      // Check Special Dates
      for (final specialDate in member.specialDates) {
        final d = specialDate.date;
        final thisYearD = DateTime(today.year, d.month, d.day);
        if (thisYearD == today || thisYearD == yesterday) {
          list.add(DateRecord.fromSpecialDate(member, specialDate));
        }
      }
    }

    // Filter out if cleared
    if (_notificationClearDate != null) {
      final clearDate = DateTime(
        _notificationClearDate!.year,
        _notificationClearDate!.month,
        _notificationClearDate!.day,
      );
      if (clearDate == today) {
        return [];
      }
    }

    return list;
  }

  Future<void> clearNotifications() async {
    _notificationClearDate = DateTime.now();
    await _storageService.saveNotificationClearDate(_notificationClearDate!);
    notifyListeners();
  }

  /// Returns date records for a specific category only, sorted by nearest upcoming date
  List<DateRecord> getDateRecordsByCategory(DateCategory category) {
    final list = <DateRecord>[];

    for (final member in _members) {
      if (category == DateCategory.birthday) {
        final bRecord = DateRecord.fromBirthday(member);
        if (bRecord != null) {
          list.add(bRecord);
        }
      } else {
        for (final specialDate in member.specialDates) {
          if (specialDate.type.category == category) {
            list.add(DateRecord.fromSpecialDate(member, specialDate));
          }
        }
      }
    }

    list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return list;
  }

  /// Centralized category count - single source of truth
  int getCategoryCount(DateCategory category) {
    return getDateRecordsByCategory(category).length;
  }

  /// Returns distinct relations existing across all members
  List<String> get existingRelations {
    final set = <String>{};
    for (final member in _members) {
      if (member.relation.trim().isNotEmpty) {
        set.add(member.relation.trim());
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  /// Initial load from local persistent storage
  Future<void> loadMembers() async {
    _isLoading = true;
    notifyListeners();
    try {
      _userName = await _storageService.loadUserName();
      _notificationClearDate = await _storageService.loadNotificationClearDate();
      _voiceSettings = await _storageService.loadVoiceSettings();
      _voiceService.updateCachedSettings(_voiceSettings);
      _members = await _storageService.loadMembers();
      _notes = await _storageService.loadNotes();

      await _notificationService.syncAllNotifications(_members);
    } catch (e) {
      debugPrint('Error loading local members: $e');
      _members = [];
      _notes = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates voice reminder settings and resyncs scheduled voice alarms
  Future<bool> updateVoiceSettings(VoiceReminderSettings newSettings) async {
    _voiceSettings = newSettings;
    _voiceService.updateCachedSettings(newSettings);
    final success = await _storageService.saveVoiceSettings(newSettings);
    if (success) {
      await _notificationService.syncAllNotifications(_members);
    }
    notifyListeners();
    return success;
  }

  /// Updates user name and persists to local storage
  Future<bool> updateUserName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    _userName = trimmed;
    final success = await _storageService.saveUserName(trimmed);
    notifyListeners();
    return success;
  }

  /// Adds a new member and persists to local storage
  Future<bool> addMember(FamilyMember member) async {
    try {
      _members.add(member);
      final success = await _storageService.saveMembers(_members);
      if (success) {
        await _notificationService.syncAllNotifications(_members);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error adding member: $e');
      return false;
    }
  }

  /// Updates an existing member by ID and persists to local storage
  Future<bool> updateMember(FamilyMember updatedMember) async {
    try {
      final index = _members.indexWhere((m) => m.id == updatedMember.id);
      if (index != -1) {
        _members[index] = updatedMember;
        final success = await _storageService.saveMembers(_members);
        if (success) {
          await _notificationService.syncAllNotifications(_members);
          notifyListeners();
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Error updating member: $e');
      return false;
    }
  }

  /// Deletes a member by ID and persists to local storage
  Future<bool> deleteMember(String id) async {
    try {
      final targetIndex = _members.indexWhere((m) => m.id == id);
      if (targetIndex == -1) return false;
      final specialIds =
          _members[targetIndex].specialDates.map((d) => d.id).toList();
      _members.removeAt(targetIndex);
      await _storageService.saveMembers(_members);
      await _notificationService.cancelMemberNotifications(
        id,
        specialDateIds: specialIds,
      );
      await _notificationService.syncAllNotifications(_members);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting member: $e');
      return false;
    }
  }

  /// Clears all local data
  Future<bool> clearAllData() async {
    final success = await _storageService.clearAll();
    if (success) {
      _members.clear();
      _notes.clear();
      _userName = 'Kriti';
      _notificationClearDate = null;
      await _notificationService.cancelAllNotifications();
      notifyListeners();
      return true;
    }
    return false;
  }

  AppNote? getNoteById(String id) {
    try {
      return _notes.firstWhere((n) => n.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<bool> addNote(AppNote note) async {
    try {
      _notes.add(note);
      final saved = await _storageService.saveNotes(_notes);
      if (saved) {
        notifyListeners();
        return true;
      }
      _notes.removeWhere((n) => n.id == note.id);
      return false;
    } catch (e) {
      debugPrint('Error adding note: $e');
      return false;
    }
  }

  Future<bool> updateNote(AppNote updatedNote) async {
    try {
      final index = _notes.indexWhere((n) => n.id == updatedNote.id);
      if (index == -1) return false;
      final previous = _notes[index];
      _notes[index] = updatedNote.copyWith(updatedAt: DateTime.now());
      final saved = await _storageService.saveNotes(_notes);
      if (saved) {
        notifyListeners();
        return true;
      }
      _notes[index] = previous;
      return false;
    } catch (e) {
      debugPrint('Error updating note: $e');
      return false;
    }
  }

  Future<bool> deleteNote(String id) async {
    try {
      final index = _notes.indexWhere((n) => n.id == id);
      if (index == -1) return false;
      final removed = _notes.removeAt(index);
      final saved = await _storageService.saveNotes(_notes);
      if (saved) {
        notifyListeners();
        return true;
      }
      _notes.insert(index, removed);
      return false;
    } catch (e) {
      debugPrint('Error deleting note: $e');
      return false;
    }
  }

  Future<bool> toggleNotePin(String id) async {
    final note = getNoteById(id);
    if (note == null) return false;
    return updateNote(note.copyWith(isPinned: !note.isPinned));
  }

  Future<bool> toggleChecklistEntry(String noteId, String entryId) async {
    final note = getNoteById(noteId);
    if (note == null) return false;
    final updatedItems = note.checklist.map((entry) {
      if (entry.id == entryId) {
        return entry.copyWith(isDone: !entry.isDone);
      }
      return entry;
    }).toList();
    return updateNote(note.copyWith(checklist: updatedItems));
  }

  /// Export backup JSON
  Future<String> exportBackup() async {
    return await _storageService.exportBackupJson();
  }

  /// Validates a backup JSON payload without altering existing data
  BackupValidationResult validateBackup(String jsonString) {
    return _storageService.validateBackupJson(jsonString);
  }

  /// Applies an already-validated backup payload and refreshes notifications
  Future<BackupRestoreResult> applyValidatedBackup(
    BackupValidationResult validated,
  ) async {
    final result = await _storageService.applyValidatedBackup(validated);
    if (result.success) {
      await loadMembers();
    }
    return result;
  }

  /// Import backup JSON
  Future<bool> importBackup(String jsonString) async {
    final success = await _storageService.importBackupJson(jsonString);
    if (success) {
      await loadMembers();
      return true;
    }
    return false;
  }

  /// Finds a member by ID
  FamilyMember? getMemberById(String id) {
    try {
      return _members.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Updates search query for dynamic filtering
  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  /// Updates sorting option
  void setSortOption(SortOption option) {
    if (_sortOption != option) {
      _sortOption = option;
      notifyListeners();
    }
  }

  /// Sets relation filter
  void setRelationFilter(String? relation) {
    if (_selectedRelationFilter != relation) {
      _selectedRelationFilter = relation;
      notifyListeners();
    }
  }

  /// Clears search and relation filters
  void clearFilters() {
    _searchQuery = '';
    _selectedRelationFilter = null;
    _sortOption = SortOption.nameAsc;
    notifyListeners();
  }

  /// Members with birthdays today
  List<FamilyMember> get todaysBirthdays {
    final now = DateTime.now();
    return _members.where((member) {
      final dob = member.primaryBirthday;
      if (dob == null) return false;
      return dob.month == now.month && dob.day == now.day;
    }).toList();
  }

  /// Members with upcoming birthdays sorted by nearest remaining days (only members with birthday)
  List<FamilyMember> get upcomingBirthdays {
    final list = _members.where((m) => m.primaryBirthday != null).toList();
    list.sort((a, b) {
      final aInfo = AgeCalculator.calculateUpcomingBirthday(a.primaryBirthday!);
      final bInfo = AgeCalculator.calculateUpcomingBirthday(b.primaryBirthday!);
      return aInfo.daysRemaining.compareTo(bInfo.daysRemaining);
    });
    return list;
  }

  /// Filtered and sorted member list for the main view
  List<FamilyMember> get filteredMembers {
    var result = List<FamilyMember>.from(_members);

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((member) {
        final matchesName = member.name.toLowerCase().contains(q);
        final matchesRelation = member.relation.toLowerCase().contains(q);
        final matchesSpecialDate = member.specialDates.any(
          (d) => d.title.toLowerCase().contains(q) || (d.notes?.toLowerCase().contains(q) ?? false),
        );
        return matchesName || matchesRelation || matchesSpecialDate;
      }).toList();
    }

    if (_selectedRelationFilter != null && _selectedRelationFilter!.isNotEmpty) {
      result = result.where((m) => m.relation == _selectedRelationFilter).toList();
    }

    switch (_sortOption) {
      case SortOption.nameAsc:
        result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case SortOption.nameDesc:
        result.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
      case SortOption.ageYoungestFirst:
        result.sort((a, b) {
          final aDob = a.primaryBirthday;
          final bDob = b.primaryBirthday;
          if (aDob == null && bDob == null) return 0;
          if (aDob == null) return 1;
          if (bDob == null) return -1;
          return bDob.compareTo(aDob);
        });
        break;
      case SortOption.ageOldestFirst:
        result.sort((a, b) {
          final aDob = a.primaryBirthday;
          final bDob = b.primaryBirthday;
          if (aDob == null && bDob == null) return 0;
          if (aDob == null) return 1;
          if (bDob == null) return -1;
          return aDob.compareTo(bDob);
        });
        break;
      case SortOption.upcomingBirthday:
        result.sort((a, b) {
          final aDob = a.primaryBirthday;
          final bDob = b.primaryBirthday;
          if (aDob == null && bDob == null) return 0;
          if (aDob == null) return 1;
          if (bDob == null) return -1;

          final aInfo = AgeCalculator.calculateUpcomingBirthday(aDob);
          final bInfo = AgeCalculator.calculateUpcomingBirthday(bDob);
          return aInfo.daysRemaining.compareTo(bInfo.daysRemaining);
        });
        break;
    }

    return result;
  }
}
