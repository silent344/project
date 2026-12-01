import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/controllers/family_controller.dart';
import 'package:dob_app/models/family_member.dart';
import 'package:dob_app/models/special_date.dart';
import 'package:dob_app/screens/more_screen.dart';
import 'package:dob_app/services/backup_export_result.dart';
import 'package:dob_app/services/notification_service.dart';
import 'package:dob_app/services/storage_service.dart';
import 'package:dob_app/utils/image_helper.dart';
import 'package:dob_app/widgets/family_scope.dart';

class _TestFakeNotificationService implements INotificationService {
  @override
  bool get isInitialized => true;
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermissions() async => true;
  @override
  Future<bool> areNotificationsEnabled() async => true;
  @override
  Future<bool> requestExactAlarmsPermission() async => true;
  @override
  Future<void> scheduleSpecialDateNotification(
    FamilyMember member,
    SpecialDate specialDate,
  ) async {}
  @override
  Future<void> syncAllNotifications(List<FamilyMember> members) async {}
  @override
  Future<void> cancelMemberNotifications(
    String memberId, {
    List<String> specialDateIds = const [],
  }) async {}
  @override
  Future<void> cancelAllNotifications() async {}
  @override
  Future<void> snoozeReminder(dynamic payload, Duration delay, {bool scheduleNativeVoice = true}) async {}
  @override
  Future<String?> showTestNotification({String? title, String? body, dynamic customPayload}) async => null;
  @override
  Future<String?> scheduleTestNotificationInSeconds(int seconds, {String? title, String? body, dynamic customPayload}) async => null;
}

void main() {
  group('Step 1: Profile Photo Compression', () {
    test('resizes oversized image to max 512px and encodes compact JPEG', () async {
      // Create a large 1200x800 photo-like synthetic image (smooth blocks + shading)
      final large = img.Image(width: 1200, height: 800);
      for (var y = 0; y < large.height; y++) {
        for (var x = 0; x < large.width; x++) {
          final bx = x ~/ 16;
          final by = y ~/ 16;
          final r = ((bx * 23 + by * 11) % 200) + 30;
          final g = ((bx * 7 + by * 19) % 180) + 40;
          final b = ((bx * 13 + by * 29) % 190) + 30;
          large.setPixelRgb(x, y, r, g, b);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(large));

      final compressed = await compressProfileImageBytes(
        pngBytes,
        maxSide: 512,
        quality: 70,
      );
      final decoded = img.decodeJpg(compressed);

      expect(decoded, isNotNull);
      expect(decoded!.width, 512);
      expect(decoded.height, lessThanOrEqualTo(512));
      expect(compressed.length, lessThan(150 * 1024));
    });

    test('exportBackupJson compresses stored large base64 photo automatically',
        () async {
      final large = img.Image(width: 1000, height: 1000);
      for (var y = 0; y < 1000; y += 4) {
        for (var x = 0; x < 1000; x += 4) {
          large.setPixelRgb(x, y, 255, 107, 107);
        }
      }
      final bigPng = Uint8List.fromList(img.encodePng(large));
      final bigUri = 'data:image/png;base64,${base64Encode(bigPng)}';

      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveMembers([
        FamilyMember(
          id: 'm1',
          name: 'Rahul',
          relation: 'Friend',
          profileImagePath: bigUri,
          specialDates: [
            SpecialDate(
              id: 's1',
              title: 'Birthday',
              date: DateTime(2000, 12, 1),
              type: SpecialDateType.birthday,
            ),
          ],
        ),
      ]);

      final exported = await storage.exportBackupJson();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['version'], '1.0');
      final members = decoded['members'] as List;
      expect(members.length, 1);

      final exportedPhoto = members.first['profileImagePath'] as String;
      expect(exportedPhoto, startsWith('data:image/jpeg;base64,'));
      final exportedBytes = base64Decode(exportedPhoto.split(',').last);
      final exportedImg = img.decodeJpg(exportedBytes);
      expect(exportedImg, isNotNull);
      expect(exportedImg!.width, 512);
      expect(exportedImg.height, 512);
    });
  });

  group('Step 2: Backup File Naming & Export Result', () {
    test('generateBackupFileName formats kinfolk_backup_YYYY-MM-DD.json', () {
      final name = generateBackupFileName(DateTime(2026, 3, 9));
      expect(name, 'kinfolk_backup_2026-03-09.json');
    });

    test('BackupExportResult formats human-readable byte sizes', () {
      const small = BackupExportResult(
        success: true,
        fileName: 'a.json',
        byteLength: 512,
      );
      const medium = BackupExportResult(
        success: true,
        fileName: 'b.json',
        byteLength: 102400,
      );
      expect(small.formattedSize, '512 B');
      expect(medium.formattedSize, '100.0 KB');
    });
  });

  group('Step 3: Backup Validation, Legacy Support & Safe Restore', () {
    test('rejects empty, truncated, missing version, and missing members without wiping existing data',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveMembers([
        FamilyMember(id: 'existing_1', name: 'Existing Member', relation: 'Friend'),
      ]);

      final emptyRes = storage.validateBackupJson('   ');
      expect(emptyRes.isValid, false);
      expect(emptyRes.errorMessage, contains('empty'));

      final truncatedRes = storage.validateBackupJson(
        '{"version":"1.0","members":[{"id":"1","name":"Test","profileImagePath":"data:image/jpeg;base64,/9j/4AAQ',
      );
      expect(truncatedRes.isValid, false);
      expect(truncatedRes.errorMessage, contains('truncated'));

      final missingVersion = storage.validateBackupJson('{"members": []}');
      expect(missingVersion.isValid, false);
      expect(missingVersion.errorMessage, contains('version'));

      final missingMembers = storage.validateBackupJson('{"version": "1.0"}');
      expect(missingMembers.isValid, false);
      expect(missingMembers.errorMessage, contains('members'));

      // Verify existing data is untouched
      final stillThere = await storage.loadMembers();
      expect(stillThere.length, 1);
      expect(stillThere.first.id, 'existing_1');
    });

    test('restores legacy v1.0 backup with base64 photo & reports accurate counts',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final controller =
          FamilyController(storage, _TestFakeNotificationService());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final v1Backup = jsonEncode({
        'version': '1.0',
        'exportedAt': '2026-11-29T10:00:00.000',
        'userName': 'Kriti',
        'members': [
          {
            'id': 'm1',
            'name': 'Rahul',
            'relation': 'Friend',
            'profileImagePath': 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
            'specialDates': [
              {
                'id': 'sd1',
                'title': 'Birthday',
                'date': '2000-12-01T00:00:00.000',
                'type': 'birthday',
              },
              {
                'id': 'sd2',
                'title': 'Anniversary',
                'date': '2022-05-10T00:00:00.000',
                'type': 'anniversary',
              },
            ],
          },
          {
            'id': 'm2',
            'name': 'Priya',
            'relation': 'Sister',
            'profileImagePath': null,
            'specialDates': [
              {
                'id': 'sd3',
                'title': 'Birthday',
                'date': '2003-04-12T00:00:00.000',
                'type': 'birthday',
              },
            ],
          },
        ],
      });

      final validated = controller.validateBackup(v1Backup);
      expect(validated.isValid, true);
      expect(validated.version, '1.0');
      expect(validated.memberCount, 2);
      expect(validated.eventCount, 3);

      final result = await controller.applyValidatedBackup(validated);
      expect(result.success, true);
      expect(result.memberCount, 2);
      expect(result.eventCount, 3);
      expect(controller.allMembers.length, 2);
      expect(controller.totalSpecialDatesCount, 3);
      expect(
        controller.allMembers.first.profileImagePath,
        'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
      );
    });

    testWidgets(
        'MoreScreen Restore UI validates pasted JSON, shows confirmation, and displays counts',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final controller =
          FamilyController(storage, _TestFakeNotificationService());

      await tester.pumpWidget(
        FamilyScope(
          controller: controller,
          child: const MaterialApp(home: MoreScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Backup & Restore (Offline)'),
        200,
      );
      await tester.tap(find.text('Backup & Restore (Offline)'));
      await tester.pumpAndSettle();

      expect(find.text('Save Backup (.json File)'), findsOneWidget);
      await tester.tap(find.text('Restore from Backup'));
      await tester.pumpAndSettle();

      expect(find.text('Choose .json Backup File'), findsOneWidget);
      await tester.tap(find.text('Paste JSON instead (for small backups)'));
      await tester.pumpAndSettle();

      final validJson = jsonEncode({
        'version': '1.0',
        'userName': 'Kriti',
        'members': [
          {
            'id': 'm1',
            'name': 'Aarav',
            'relation': 'Brother',
            'specialDates': [
              {
                'id': 's1',
                'title': 'Birthday',
                'date': '2002-01-15T00:00:00.000',
                'type': 'birthday',
              },
            ],
          },
        ],
      });

      await tester.enterText(find.byType(TextField), validJson);
      await tester.tap(find.text('Validate & Restore Pasted JSON'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Restore'), findsOneWidget);
      expect(find.textContaining('1 family member'), findsOneWidget);
      expect(find.textContaining('1 special event'), findsOneWidget);

      await tester.tap(find.text('Restore Now'));
      await tester.pumpAndSettle();

      expect(find.text('1 members, 1 events restored 🎉'), findsOneWidget);
      expect(controller.allMembers.length, 1);
    });
  });
}
