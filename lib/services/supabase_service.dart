import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/family_member.dart';
import '../models/special_date.dart';

class SupabaseService {
  final _supabase = Supabase.instance.client;

  /// Stream of authentication state changes
  Stream<AuthState> get onAuthStateChange => _supabase.auth.onAuthStateChange;

  /// Fetch all family members for the currently logged-in user
  Future<List<FamilyMember>> getFamilyMembers() async {
    final response = await _supabase
        .from('family_members')
        .select()
        .order('created_at', ascending: true);

    return (response as List<dynamic>).map((json) {
      // Map the snake_case JSON from Supabase to the camelCase JSON expected by our Dart model
      return FamilyMember.fromJson({
        'id': json['id'],
        'name': json['name'],
        'relation': json['relation'],
        'profileImagePath': json['profile_image_path'],
        'specialDates': json['special_dates'],
        'createdAt': json['created_at'],
      });
    }).toList();
  }

  /// Add a new family member
  Future<void> addFamilyMember(FamilyMember member) async {
    final data = {
      'id': member.id,
      'name': member.name,
      'relation': member.relation,
      'profile_image_path': member.profileImagePath,
      'special_dates': member.specialDates.map((d) => d.toJson()).toList(),
    };

    await _supabase.from('family_members').insert(data);
  }

  /// Update an existing family member
  Future<void> updateFamilyMember(FamilyMember member) async {
    final data = {
      'name': member.name,
      'relation': member.relation,
      'profile_image_path': member.profileImagePath,
      'special_dates': member.specialDates.map((d) => d.toJson()).toList(),
    };

    await _supabase
        .from('family_members')
        .update(data)
        .eq('id', member.id);
  }

  /// Delete a family member
  Future<void> deleteFamilyMember(String id) async {
    await _supabase.from('family_members').delete().eq('id', id);
  }

  /// Upload a profile picture to Supabase Storage and return the public URL
  Future<String?> uploadProfilePicture(String memberId, File imageFile) async {
    try {
      final fileExtension = imageFile.path.split('.').last;
      final fileName = '$memberId-${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
      final path = 'profiles/$fileName';

      await _supabase.storage.from('avatars').upload(path, imageFile);

      final publicUrl = _supabase.storage.from('avatars').getPublicUrl(path);
      return publicUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  /// Schedule account deletion for 30 days in the future
  Future<void> scheduleAccountDeletion() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    
    final deletionDate = DateTime.now().add(const Duration(days: 30)).toIso8601String();
    
    await _supabase.from('account_deletions').upsert({
      'user_id': userId,
      'scheduled_deletion_date': deletionDate,
    });
  }

  /// Check if account is scheduled for deletion
  Future<bool> checkPendingDeletion() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;
    
    try {
      final response = await _supabase
          .from('account_deletions')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
          
      return response != null;
    } catch (e) {
      print('Error checking pending deletion: $e');
      return false;
    }
  }

  /// Cancel account deletion
  Future<void> cancelAccountDeletion() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    
    await _supabase.from('account_deletions').delete().eq('user_id', userId);
  }
}
