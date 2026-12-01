import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/controllers/family_controller.dart';
import 'package:dob_app/models/family_member.dart';
import 'package:dob_app/models/reminder_payload.dart';
import 'package:dob_app/models/special_date.dart';
import 'package:dob_app/models/voice_settings.dart';
import 'package:dob_app/screens/voice_settings_screen.dart';
import 'package:dob_app/services/notification_service.dart';
import 'package:dob_app/services/storage_service.dart';
import 'package:dob_app/services/voice_script_generator.dart';
import 'package:dob_app/widgets/family_scope.dart';
import 'package:dob_app/widgets/smart_reminder_assistant_sheet.dart';

class FakeNotificationService implements INotificationService {
  bool synced = false;
  bool cancelledAll = false;
  final List<Duration> snoozedDelays = [];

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
  Future<void> syncAllNotifications(List<FamilyMember> members) async {
    synced = true;
  }

  @override
  Future<void> cancelMemberNotifications(
    String memberId, {
    List<String> specialDateIds = const [],
  }) async {}

  @override
  Future<void> cancelAllNotifications() async {
    cancelledAll = true;
  }

  @override
  Future<void> snoozeReminder(
    ReminderNotificationPayload payload,
    Duration delay, {
    bool scheduleNativeVoice = true,
  }) async {
    snoozedDelays.add(delay);
  }

  @override
  Future<String?> showTestNotification({
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  }) async =>
      null;

  @override
  Future<String?> scheduleTestNotificationInSeconds(
    int seconds, {
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  }) async =>
      null;
}

void main() {
  group('VoiceReminderSettings model & occasion filtering', () {
    test('defaults and JSON roundtrip preserve all settings', () {
      const settings = VoiceReminderSettings(
        enabled: true,
        languageCode: 'hi-IN',
        speechRate: 0.55,
        volume: 0.8,
        allowBirthdays: true,
        allowAnniversaries: false,
        allowSpecialDates: true,
        allowUpcomingReminders: false,
        playWhenBackground: true,
        playWhenLocked: false,
      );

      final restored = VoiceReminderSettings.fromJson(settings.toJson());
      expect(restored.enabled, true);
      expect(restored.languageCode, 'hi-IN');
      expect(restored.speechRate, 0.55);
      expect(restored.volume, 0.8);
      expect(restored.allowBirthdays, true);
      expect(restored.allowAnniversaries, false);
      expect(restored.allowSpecialDates, true);
      expect(restored.allowUpcomingReminders, false);
      expect(restored.playWhenBackground, true);
      expect(restored.playWhenLocked, false);
    });

    test('shouldSpeakFor enforces disabled state and occasion filters', () {
      const disabled = VoiceReminderSettings(enabled: false);
      expect(disabled.shouldSpeakFor(SpecialDateType.birthday), false);

      const birthdayOnly = VoiceReminderSettings(
        enabled: true,
        allowBirthdays: true,
        allowAnniversaries: false,
        allowSpecialDates: false,
        allowUpcomingReminders: false,
      );
      expect(birthdayOnly.shouldSpeakFor(SpecialDateType.birthday), true);
      expect(birthdayOnly.shouldSpeakFor(SpecialDateType.birthday, daysBefore: 1), false);
      expect(birthdayOnly.shouldSpeakFor(SpecialDateType.anniversary), false);
      expect(birthdayOnly.shouldSpeakFor(SpecialDateType.marriage), false);
      expect(birthdayOnly.shouldSpeakFor(SpecialDateType.other), false);
    });
  });

  group('VoiceScriptGenerator context-aware announcements & wishes', () {
    test('generates birthday announcement with saved name & greeting', () {
      final member = FamilyMember(
        id: 'm1',
        name: 'Rahul',
        relation: 'Friend',
      );
      final special = SpecialDate(
        id: 'sd1',
        title: 'Birthday',
        date: DateTime(2000, 12, 1),
        type: SpecialDateType.birthday,
      );

      final text = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: special,
        daysBefore: 0,
        referenceTime: DateTime(2026, 12, 1, 8, 0),
      );

      expect(text, startsWith('Good morning!'));
      expect(text, contains("Rahul's birthday"));
      expect(text, contains('birthday message'));
    });

    test('generates marriage anniversary announcement with relation', () {
      final member = FamilyMember(
        id: 'm2',
        name: 'Parents',
        relation: 'Parents',
      );
      final special = SpecialDate(
        id: 'sd2',
        title: 'Marriage Date',
        date: DateTime(1998, 12, 5),
        type: SpecialDateType.marriage,
      );

      final text = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: special,
        daysBefore: 0,
        referenceTime: DateTime(2026, 12, 5, 13, 0),
      );

      expect(text, startsWith('Good afternoon!'));
      expect(text, contains("your Parents' marriage anniversary"));
      expect(text, contains('anniversary message'));
    });

    test('generates custom special date announcement', () {
      final member = FamilyMember(
        id: 'm3',
        name: 'Priya',
        relation: 'Sister',
      );
      final special = SpecialDate(
        id: 'sd3',
        title: 'Graduation Day',
        date: DateTime(2024, 6, 10),
        type: SpecialDateType.other,
      );

      final text = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: special,
        daysBefore: 0,
      );

      expect(text, contains('Graduation Day'));
      expect(text, contains('Priya'));
      expect(text, contains('details'));
    });

    test('generates upcoming 1-day-before reminder announcement', () {
      final member = FamilyMember(
        id: 'm4',
        name: 'Ananya',
        relation: 'Sister',
      );
      final special = SpecialDate(
        id: 'sd4',
        title: 'Birthday',
        date: DateTime(2002, 4, 20),
        type: SpecialDateType.birthday,
      );

      final text = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: special,
        daysBefore: 1,
      );

      expect(text, contains('Just a reminder! Tomorrow is'));
      expect(text, contains('sister'));
      expect(text, contains("Ananya's birthday"));
    });

    test('generates Hindi announcement and personalized wishes', () {
      final member = FamilyMember(
        id: 'm5',
        name: 'Rahul',
        relation: 'Friend',
      );
      final special = SpecialDate(
        id: 'sd5',
        title: 'Birthday',
        date: DateTime(2000, 12, 1),
        type: SpecialDateType.birthday,
      );

      final hindiText = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: special,
        daysBefore: 0,
        languageCode: 'hi-IN',
        referenceTime: DateTime(2026, 12, 1, 9, 0),
      );
      expect(hindiText, contains('Rahul'));
      expect(hindiText, contains('जन्मदिन'));

      final wishes = VoiceScriptGenerator.generatePersonalizedWishes(
        member: member,
        specialDate: special,
        languageCode: 'en-IN',
        ageOrYears: 26,
      );
      expect(wishes.length, greaterThanOrEqualTo(3));
      expect(wishes.first.message, contains('Rahul'));
    });
  });

  group('ReminderNotificationPayload serialization', () {
    test('parses JSON payload and legacy delimiter format cleanly', () {
      const payload = ReminderNotificationPayload(
        memberId: 'mem_1',
        memberName: 'Rahul',
        relation: 'Friend',
        specialDateId: 'sd_1',
        occasionTitle: 'Birthday',
        occasionType: SpecialDateType.birthday,
        daysBefore: 0,
        ageOrYears: 26,
        notifTitle: "🎉 Rahul's Birthday Today!",
        notifBody: 'Tap to send a wish!',
        voiceScript: "Good morning! Today is Rahul's birthday.",
        triggerKey: 'key_1',
        notificationId: 42,
      );

      final decoded =
          ReminderNotificationPayload.fromPayload(payload.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.memberId, 'mem_1');
      expect(decoded.memberName, 'Rahul');
      expect(decoded.occasionType, SpecialDateType.birthday);
      expect(decoded.ageOrYears, 26);

      final legacy = ReminderNotificationPayload.fromPayload(
        'Test Title|||Test Body|||mem_2',
      );
      expect(legacy, isNotNull);
      expect(legacy!.notifTitle, 'Test Title');
      expect(legacy.notifBody, 'Test Body');
      expect(legacy.memberId, 'mem_2');
    });
  });

  group('StorageService & FamilyController voice persistence', () {
    test('persists voice settings without affecting saved members', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final fakeNotif = FakeNotificationService();
      final controller = FamilyController(storage, fakeNotif);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      final member = FamilyMember(
        id: 'u1',
        name: 'Aarav',
        relation: 'Brother',
        specialDates: [
          SpecialDate(
            id: 's1',
            title: 'Birthday',
            date: DateTime(2002, 1, 15),
            type: SpecialDateType.birthday,
          ),
        ],
      );
      await controller.addMember(member);

      const newVoice = VoiceReminderSettings(
        enabled: true,
        languageCode: 'hi-IN',
        speechRate: 0.6,
        volume: 0.9,
        allowAnniversaries: false,
      );
      final saved = await controller.updateVoiceSettings(newVoice);
      expect(saved, true);
      expect(controller.voiceSettings.languageCode, 'hi-IN');
      expect(controller.allMembers.length, 1);

      final loadedSettings = await storage.loadVoiceSettings();
      expect(loadedSettings.languageCode, 'hi-IN');
      expect(loadedSettings.allowAnniversaries, false);
    });
  });

  group('UI Widget Smoke Tests', () {
    testWidgets('VoiceReminderSettingsScreen renders controls & toggles',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller =
          FamilyController(StorageService(), FakeNotificationService());
      await tester.pumpWidget(
        FamilyScope(
          controller: controller,
          child: const MaterialApp(
            home: VoiceReminderSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Voice Reminder Assistant'), findsOneWidget);
      expect(find.text('Voice Announcements'), findsOneWidget);
      expect(find.text('Preview Sample Announcement'), findsOneWidget);
    });

    testWidgets(
        'SmartReminderAssistantSheet shows actions & Personalized Wish Draft',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller =
          FamilyController(StorageService(), FakeNotificationService());
      const payload = ReminderNotificationPayload(
        memberId: 'm1',
        memberName: 'Rahul',
        relation: 'Friend',
        specialDateId: 'sd1',
        occasionTitle: 'Birthday',
        occasionType: SpecialDateType.birthday,
        daysBefore: 0,
        ageOrYears: 25,
        notifTitle: "🎉 Rahul's Birthday Today!",
        notifBody: 'Rahul turns 25 today!',
        voiceScript: "Good morning! Today is Rahul's birthday.",
        triggerKey: 'test_key',
      );

      await tester.pumpWidget(
        FamilyScope(
          controller: controller,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => SmartReminderAssistantSheet.show(
                    ctx,
                    payload: payload,
                  ),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Create a Birthday Message'), findsOneWidget);
      expect(find.text('Remind Me Later'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Create a Birthday Message'));
      await tester.pumpAndSettle();

      expect(find.text('Personalized Wish Draft'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('SMS'), findsOneWidget);
    });
  });
}
