import 'package:flutter/foundation.dart';
import '../models/date_category.dart';
import '../models/family_member.dart';
import '../models/special_date.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'dart:io';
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
  final IStorageService _storageService; // For local username only
  final SupabaseService _supabaseService;
  final INotificationService _notificationService;

  List<FamilyMember> _members = [];
  String _userName = 'Kriti';
  bool _isLoading = false;
  DateTime? _notificationClearDate;
  String _searchQuery = '';
  SortOption _sortOption = SortOption.nameAsc;
  String? _selectedRelationFilter;

  StreamSubscription<AuthState>? _authStateSubscription;

  FamilyController([
    IStorageService? storageService,
    SupabaseService? supabaseService,
    INotificationService? notificationService,
  ])  : _storageService = storageService ?? StorageService(),
        _supabaseService = supabaseService ?? SupabaseService(),
        _notificationService = notificationService ?? NotificationService() {
    _initAuthListener();
  }

  void _initAuthListener() {
    _authStateSubscription = _supabaseService.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session != null) {
        // User logged in, load their data
        loadMembers();
      } else {
        // User logged out, clear data
        _members = [];
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }

  bool get isLoading => _isLoading;
  String get userName => _userName;
  String get searchQuery => _searchQuery;
  SortOption get sortOption => _sortOption;
  String? get selectedRelationFilter => _selectedRelationFilter;
  DateTime? get notificationClearDate => _notificationClearDate;

  List<FamilyMember> get allMembers => List.unmodifiable(_members);

  int get totalCount => _members.length;

  INotificationService get notificationService => _notificationService;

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
      list.add(DateRecord.fromBirthday(member));
      // 2. Special Dates (Anniversary, Marriage, Special)
      for (final specialDate in member.specialDates) {
        list.add(DateRecord.fromSpecialDate(member, specialDate));
      }
    }

    list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return list;
  }

  /// Returns recent notifications (Today and Yesterday)
  List<DateRecord> getRecentNotifications() {
    final list = <DateRecord>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    // We only care about events happening exactly today or yesterday
    // AgeCalculator usually gives daysRemaining >= 0.
    // So we just re-check if the actual birthday/special date fell on today or yesterday this year.
    for (final member in _members) {
      // Check Birthday
      final dob = member.primaryBirthday;
      if (dob == null) return false;
      final thisYearDob = DateTime(today.year, dob.month, dob.day);
      if (thisYearDob == today || thisYearDob == yesterday) {
        list.add(DateRecord.fromBirthday(member));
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
      // If we cleared it today, hide them
      final clearDate = DateTime(_notificationClearDate!.year, _notificationClearDate!.month, _notificationClearDate!.day);
      if (clearDate == today) {
         return []; // everything cleared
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
        list.add(DateRecord.fromBirthday(member));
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

  /// Initial load from persistent storage
  Future<void> loadMembers() async {
    _isLoading = true;
    notifyListeners();
    try {
      _userName = await _storageService.loadUserName();
      _notificationClearDate = await _storageService.loadNotificationClearDate();
      _members = await _supabaseService.getFamilyMembers();
      
      await _notificationService.syncAllNotifications(_members);
    } catch (e) {
      debugPrint('Error loading members: $e');
      _members = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates user name and persists to storage
  Future<bool> updateUserName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    _userName = trimmed;
    final success = await _storageService.saveUserName(trimmed);
    notifyListeners();
    return success;
  }

  /// Adds a new member and persists to storage
  Future<bool> addMember(FamilyMember member) async {
    try {
      await _supabaseService.addFamilyMember(member);
      _members.add(member);
      for (final special in member.specialDates) {
        await _notificationService.scheduleSpecialDateNotification(member, special);
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding member: $e');
      return false;
    }
  }

  /// Updates an existing member by ID and persists to storage
  Future<bool> updateMember(FamilyMember updatedMember) async {
    try {
      final index = _members.indexWhere((m) => m.id == updatedMember.id);
      if (index != -1) {
        await _supabaseService.updateFamilyMember(updatedMember);
        _members[index] = updatedMember;
        for (final special in updatedMember.specialDates) {
          await _notificationService.scheduleSpecialDateNotification(updatedMember, special);
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error updating member: $e');
      return false;
    }
  }

  /// Deletes a member by ID and persists to storage
  Future<bool> deleteMember(String id) async {
    try {
      final initialLength = _members.length;
      _members.removeWhere((m) => m.id == id);
      if (_members.length != initialLength) {
        await _supabaseService.deleteFamilyMember(id);
        await _notificationService.cancelMemberNotifications(id);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting member: $e');
      return false;
    }
  }

  /// Uploads a profile picture and returns the URL
  Future<String?> uploadProfilePicture(String memberId, File imageFile) async {
    return await _supabaseService.uploadProfilePicture(memberId, imageFile);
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

  /// Members with upcoming birthdays sorted by nearest remaining days
  List<FamilyMember> get upcomingBirthdays {
    final list = List<FamilyMember>.from(_members);
    list.sort((a, b) {
      final aDob = a.primaryBirthday;
      final bDob = b.primaryBirthday;
      
      if (aDob == null && bDob == null) return 0;
      if (aDob == null) return 1;
      if (bDob == null) return -1;
      
      final aInfo = AgeCalculator.calculateUpcomingBirthday(aDob);
      final bInfo = AgeCalculator.calculateUpcomingBirthday(bDob);
      return aInfo.daysRemaining.compareTo(bInfo.daysRemaining);
    });
    return list;
  }

  /// Filtered and sorted member list for the main view
  List<FamilyMember> get filteredMembers {
    var result = List<FamilyMember>.from(_members);

    // Filter by search query across name, relation, phone number, notes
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

    // Filter by selected relation
    if (_selectedRelationFilter != null && _selectedRelationFilter!.isNotEmpty) {
      result = result.where((m) => m.relation == _selectedRelationFilter).toList();
    }

    // Apply sorting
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

  /// Schedule account deletion
  Future<void> scheduleAccountDeletion() async {
    await _supabaseService.scheduleAccountDeletion();
  }

  /// Check if account is scheduled for deletion
  Future<bool> checkPendingDeletion() async {
    return await _supabaseService.checkPendingDeletion();
  }

  /// Cancel account deletion
  Future<void> cancelAccountDeletion() async {
    await _supabaseService.cancelAccountDeletion();
  }
}
