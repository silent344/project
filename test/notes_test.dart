import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/controllers/family_controller.dart';
import 'package:dob_app/models/family_member.dart';
import 'package:dob_app/models/note_item.dart';
import 'package:dob_app/models/special_date.dart';
import 'package:dob_app/screens/note_editor_screen.dart';
import 'package:dob_app/screens/notes_screen.dart';
import 'package:dob_app/services/notification_service.dart';
import 'package:dob_app/services/storage_service.dart';
import 'package:dob_app/widgets/family_scope.dart';

class _NotesFakeNotificationService implements INotificationService {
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
  group('AppNote & ChecklistEntry model', () {
    test('serializes checklist order, pin state, and nextUncheckedAfterIndex',
        () {
      final note = AppNote(
        id: 'n1',
        title: 'Grocery List',
        kind: NoteKind.checklist,
        isPinned: true,
        checklist: const [
          ChecklistEntry(id: 'i1', text: 'Milk', isDone: true),
          ChecklistEntry(id: 'i2', text: 'Bananas', isDone: true),
          ChecklistEntry(id: 'i3', text: 'Bread', isDone: false),
          ChecklistEntry(id: 'i4', text: 'Eggs', isDone: false),
        ],
      );

      final restored = AppNote.fromJson(note.toJson());
      expect(restored.title, 'Grocery List');
      expect(restored.kind, NoteKind.checklist);
      expect(restored.isPinned, true);
      expect(restored.completedCount, 2);
      expect(restored.totalCount, 4);
      expect(restored.nextUncheckedAfterIndex(1)?.text, 'Bread');
    });
  });

  group('StorageService & FamilyController Notes CRUD', () {
    test('creates, toggles, pins, deletes notes and includes them in backups',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final controller =
          FamilyController(storage, _NotesFakeNotificationService());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final grocery = AppNote(
        id: 'n1',
        title: 'Shopping',
        kind: NoteKind.checklist,
        checklist: const [
          ChecklistEntry(id: 'c1', text: 'Bananas'),
          ChecklistEntry(id: 'c2', text: 'Coffee'),
        ],
      );
      final quickNote = AppNote(
        id: 'n2',
        title: 'Gift Ideas',
        kind: NoteKind.note,
        content: 'Watch or wireless earbuds for Rahul',
      );

      expect(await controller.addNote(grocery), true);
      expect(await controller.addNote(quickNote), true);
      expect(controller.totalNotesCount, 2);

      // Pin grocery so it moves first
      await controller.toggleNotePin('n1');
      expect(controller.allNotes.first.id, 'n1');
      expect(controller.allNotes.first.isPinned, true);

      // Toggle 'Bananas' done
      await controller.toggleChecklistEntry('n1', 'c1');
      expect(controller.getNoteById('n1')!.completedCount, 1);
      expect(controller.getNoteById('n1')!.nextUncheckedItem?.text, 'Coffee');

      // Export backup includes notes
      final exported = await controller.exportBackup();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect((decoded['notes'] as List).length, 2);

      // Delete quickNote, then restore backup to recover both notes
      await controller.deleteNote('n2');
      expect(controller.totalNotesCount, 1);

      final validation = controller.validateBackup(exported);
      expect(validation.isValid, true);
      expect(validation.noteCount, 2);

      final restoreRes = await controller.applyValidatedBackup(validation);
      expect(restoreRes.success, true);
      expect(controller.totalNotesCount, 2);
    });
  });

  group('Notes UI Widget Tests', () {
    testWidgets('NotesScreen and NoteEditorScreen create and toggle checklist',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller =
          FamilyController(StorageService(), _NotesFakeNotificationService());

      await tester.pumpWidget(
        FamilyScope(
          controller: controller,
          child: const MaterialApp(home: NotesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Notes or Checklists Yet'), findsOneWidget);

      await tester.tap(find.text('Checklist'));
      await tester.pumpAndSettle();

      expect(find.byType(NoteEditorScreen), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Checklist title (e.g. Grocery List)'),
        'Morning Market',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Add item (e.g. Bananas, Milk)...'),
        'Bananas',
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Add item (e.g. Bananas, Milk)...'),
        'Milk',
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Checklist'));
      await tester.pumpAndSettle();

      expect(find.text('Morning Market'), findsOneWidget);
      expect(find.text('0/2 done'), findsOneWidget);

      await tester.tap(find.text('Bananas'));
      await tester.pumpAndSettle();
      expect(find.text('1/2 done'), findsOneWidget);
    });
  });
}
