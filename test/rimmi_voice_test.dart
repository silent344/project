import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/controllers/family_controller.dart';
import 'package:dob_app/models/family_member.dart';
import 'package:dob_app/models/note_item.dart';
import 'package:dob_app/models/special_date.dart';
import 'package:dob_app/models/voice_settings.dart';
import 'package:dob_app/screens/notes_screen.dart';
import 'package:dob_app/services/notification_service.dart';
import 'package:dob_app/services/rimmi_command_processor.dart';
import 'package:dob_app/services/rimmi_voice_assistant.dart';
import 'package:dob_app/services/storage_service.dart';
import 'package:dob_app/widgets/family_scope.dart';

class _RimmiFakeNotificationService implements INotificationService {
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
  Future<void> snoozeReminder(
    dynamic payload,
    Duration delay, {
    bool scheduleNativeVoice = true,
  }) async {}
  @override
  Future<String?> showTestNotification({
    String? title,
    String? body,
    dynamic customPayload,
  }) async =>
      null;
  @override
  Future<String?> scheduleTestNotificationInSeconds(
    int seconds, {
    String? title,
    String? body,
    dynamic customPayload,
  }) async =>
      null;
}

void main() {
  const processor = RimmiCommandProcessor();

  List<AppNote> sampleNotes() {
    return [
      AppNote(
        id: 'c1',
        title: 'Grocery',
        kind: NoteKind.checklist,
        isPinned: true,
        checklist: const [
          ChecklistEntry(id: '1', text: 'Apples', isDone: true),
          ChecklistEntry(id: '2', text: 'Bananas', isDone: false),
          ChecklistEntry(id: '3', text: 'Milk', isDone: false),
          ChecklistEntry(id: '4', text: 'Bread', isDone: false),
        ],
      ),
      AppNote(
        id: 'n1',
        title: 'Mom Birthday Gift',
        kind: NoteKind.note,
        content: 'Buy a silk scarf and chocolates.',
      ),
    ];
  }

  group('RimmiCommandProcessor Wake Word & Checklist Commands', () {
    test('detects wake-word variants and separates query', () {
      final w1 = processor.extractWakeWord(
        'Yeh Rimmi, I bought bananas what is next?',
      );
      expect(w1.wakeWordDetected, true);
      expect(w1.query, 'I bought bananas what is next?');

      final w2 = processor.extractWakeWord('Hey Rimmi');
      expect(w2.wakeWordDetected, true);
      expect(w2.query, '');

      final w3 = processor.extractWakeWord('just talking nearby');
      expect(w3.wakeWordDetected, false);
      expect(
        processor.processRawTranscript(
          'just talking nearby',
          sampleNotes(),
          requireWakeWord: true,
        ),
        isNull,
      );
    });

    test(
        'checks off bananas and answers next item for "yeh Rimmi, i bought bananas, now check and say what\'s the next thing after bananas in my check list"',
        () {
      final result = processor.processRawTranscript(
        "yeh Rimmi, i bought bananas, now check and say what's the next thing after bananas in my check list",
        sampleNotes(),
        requireWakeWord: true,
      );

      expect(result, isNotNull);
      expect(result!.intent, RimmiIntentType.checkItem);
      expect(result.didMutate, true);
      expect(result.matchedItem?.text, 'Bananas');
      expect(result.matchedItem?.isDone, true);
      expect(result.nextItem?.text, 'Milk');
      expect(result.updatedNote?.checklist[1].isDone, true);
      expect(result.spokenReply, contains('Checked off Bananas'));
      expect(result.spokenReply, contains('Milk'));
    });

    test('asks what is next after an item without falsely mutating when no buy/check verb', () {
      final result = processor.processQuery(
        "what's the next thing after bananas in my check list",
        sampleNotes(),
      );

      expect(result.intent, RimmiIntentType.nextInChecklist);
      expect(result.didMutate, false);
      expect(result.nextItem?.text, 'Milk');
      expect(result.spokenReply, contains('Milk'));
    });

    test('reports checklist complete when final item is checked off', () {
      final notes = [
        AppNote(
          id: 'c_last',
          title: 'Evening Errands',
          kind: NoteKind.checklist,
          checklist: const [
            ChecklistEntry(id: '1', text: 'Milk', isDone: true),
            ChecklistEntry(id: '2', text: 'Bread', isDone: false),
          ],
        ),
      ];

      final result = processor.processQuery('I bought bread', notes);
      expect(result.didMutate, true);
      expect(result.nextItem, isNull);
      expect(result.spokenReply.toLowerCase(), contains('complete'));
    });

    test('adds an item to a named checklist and reads notes', () {
      final addRes = processor.processQuery(
        'add butter to grocery',
        sampleNotes(),
      );
      expect(addRes.intent, RimmiIntentType.addItem);
      expect(addRes.didMutate, true);
      expect(addRes.updatedNote?.checklist.last.text, 'Butter');
      expect(addRes.spokenReply, contains('Butter'));

      final readRes = processor.processQuery(
        'read mom birthday gift note',
        sampleNotes(),
      );
      expect(readRes.intent, RimmiIntentType.readNote);
      expect(readRes.spokenReply, contains('silk scarf'));
    });

    test('wakeOnly analyzes active checklists and supports Done / Skip follow-ups',
        () {
      final notes = sampleNotes();

      final wake = processor.processRawTranscript(
        'Yeh Rimmi',
        notes,
        requireWakeWord: true,
      );
      expect(wake?.intent, RimmiIntentType.wakeOnly);
      expect(wake?.referencedNote?.id, 'c1');
      expect(wake?.nextItem?.text, 'Bananas');
      expect(wake?.spokenReply, contains('Grocery has 3 items left'));

      final summary = processor.processQuery('Analyze my checklists', notes);
      expect(summary.intent, RimmiIntentType.checklistSummary);
      expect(summary.nextItem?.text, 'Bananas');

      final doneFollowUp = processor.processQuery(
        'Done',
        notes,
        activeChecklistId: summary.referencedNote?.id,
        lastReferencedItemId: summary.nextItem?.id,
      );
      expect(doneFollowUp.intent, RimmiIntentType.checkItem);
      expect(doneFollowUp.didMutate, true);
      expect(doneFollowUp.matchedItem?.text, 'Bananas');
      expect(doneFollowUp.nextItem?.text, 'Milk');

      final skipFollowUp = processor.processQuery(
        'Skip',
        [doneFollowUp.updatedNote!],
        activeChecklistId: doneFollowUp.updatedNote!.id,
        lastReferencedItemId: doneFollowUp.nextItem?.id,
      );
      expect(skipFollowUp.intent, RimmiIntentType.nextInChecklist);
      expect(skipFollowUp.nextItem?.text, 'Bread');
    });

    test('VoiceReminderSettings persists Rimmi hands-free & background flags', () {
      const settings = VoiceReminderSettings(
        rimmiHandsFreeEnabled: true,
        rimmiBackgroundWakeEnabled: true,
      );
      final restored = VoiceReminderSettings.fromJson(settings.toJson());
      expect(restored.rimmiHandsFreeEnabled, true);
      expect(restored.rimmiBackgroundWakeEnabled, true);

      final legacy = VoiceReminderSettings.fromJson(const {'enabled': true});
      expect(legacy.rimmiHandsFreeEnabled, false);
      expect(legacy.rimmiBackgroundWakeEnabled, false);
    });
  });

  group('RimmiAssistantSheet & NotesScreen UI', () {
    testWidgets('tapping Ask Rimmi and running suggestion checks off item live',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = FamilyController(
        StorageService(),
        _RimmiFakeNotificationService(),
      );
      await controller.loadMembers();
      await controller.addNote(
        AppNote(
          id: 'g1',
          title: 'Grocery',
          kind: NoteKind.checklist,
          checklist: const [
            ChecklistEntry(id: 'b1', text: 'Bananas'),
            ChecklistEntry(id: 'b2', text: 'Milk'),
          ],
        ),
      );
      RimmiVoiceAssistant()
        ..clearHistory()
        ..resetConversationContext();

      await tester.pumpWidget(
        FamilyScope(
          controller: controller,
          child: const MaterialApp(
            home: NotesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ask Rimmi by Voice'), findsOneWidget);

      await tester.tap(find.text('Ask Rimmi by Voice'));
      await tester.pumpAndSettle();

      expect(find.text('Rimmi Assistant'), findsOneWidget);
      await tester.tap(find.text("I bought bananas, what's next?"));
      await tester.pumpAndSettle();

      expect(controller.getNoteById('g1')?.checklist.first.isDone, true);
      expect(find.textContaining('Checked off Bananas'), findsAtLeastNWidgets(1));
      expect(find.text('Checked "Bananas" • Next: Milk'), findsOneWidget);
    });
  });
}
