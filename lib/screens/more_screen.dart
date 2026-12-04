import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/reminder_payload.dart';
import '../models/special_date.dart';
import '../services/backup_file_helper.dart';
import '../services/voice_script_generator.dart';
import '../widgets/celebration_notification_banner.dart';
import '../widgets/edit_user_name_dialog.dart';
import '../widgets/family_scope.dart';
import '../widgets/smart_reminder_assistant_sheet.dart';
import 'all_special_dates_screen.dart';
import 'family_members_screen.dart';
import 'news_screen.dart';
import 'notes_screen.dart';
import 'voice_settings_screen.dart';
import 'weather_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _navigateToSpecialDates(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AllSpecialDatesScreen()),
    );
  }

  void _navigateToFamilyMembers(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FamilyMembersScreen()),
    );
  }

  void _navigateToVoiceSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const VoiceReminderSettingsScreen(),
      ),
    );
  }

  ReminderNotificationPayload _buildSamplePayload(
    BuildContext context, {
    required String type,
  }) {
    final controller = FamilyScope.read(context);
    final voiceLang = controller.voiceSettings.languageCode;
    final sampleVoice = VoiceScriptGenerator.sampleAnnouncement(voiceLang);
    return ReminderNotificationPayload(
      type: type,
      memberId: 'sample_rahul',
      memberName: 'Rahul',
      relation: 'Friend',
      specialDateId: 'sample_bday',
      occasionTitle: 'Birthday',
      occasionType: SpecialDateType.birthday,
      daysBefore: 0,
      ageOrYears: 24,
      notifTitle: "🎉 Rahul's Birthday Today!",
      notifBody:
          "Rahul is turning 24 today! Don't forget to send warm wishes. 💖",
      voiceScript: sampleVoice,
      triggerKey: '${type}_rahul_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  void _showNotificationDialog(BuildContext context) {
    final controller = FamilyScope.read(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
          ),
        ),
        title: const Text(
          '🔔 Reminders & Notifications',
          style: TextStyle(color: Color(0xFF1E2238)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Birthday and Special Date notifications are automatically calculated and scheduled for 9:00 AM on the respective day.',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 12),
            Text(
              kIsWeb
                  ? 'On Web browser, click below to test notifications. Make sure to allow notifications in your browser address bar when prompted.'
                  : 'Tap "Instant Test" below to verify notification delivery on your device.',
              style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Close',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFF6B6B),
              side: BorderSide(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final samplePayload = _buildSamplePayload(context, type: 'test_10s');
              Navigator.pop(ctx);
              await controller.notificationService.requestPermissions();
              await controller.notificationService.requestExactAlarmsPermission();

              final error = await controller.notificationService
                  .scheduleTestNotificationInSeconds(
                    10,
                    customPayload: samplePayload,
                  );

              CelebrationBanner.startCountdownAlarm(
                seconds: 10,
                title: samplePayload.notifTitle,
                body: samplePayload.notifBody,
                onTap: () {
                  final navCtx = CelebrationBanner.globalNavigatorKey.currentContext;
                  if (navCtx != null) {
                    SmartReminderAssistantSheet.show(
                      navCtx,
                      payload: samplePayload,
                    );
                  }
                },
              );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          error == null ? Icons.alarm_on : Icons.error_outline,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            error == null
                                ? '⏰ 10s Alarm Scheduled! Rings in 10s with sound, alert & voice.'
                                : 'Error: $error',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: error == null
                        ? const Color(0xFF10B981)
                        : Colors.red,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            child: const Text('10s Test Alarm'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final samplePayload = _buildSamplePayload(context, type: 'test_now');
              Navigator.pop(ctx);
              await controller.notificationService.requestPermissions();

              final error = await controller.notificationService
                  .showTestNotification(
                    title: samplePayload.notifTitle,
                    body: samplePayload.notifBody,
                    customPayload: samplePayload,
                  );

              // Instantly display rich celebratory banner globally
              CelebrationBanner.showGlobal(
                title: samplePayload.notifTitle,
                body: samplePayload.notifBody,
                actionLabel: 'Open Smart Voice Assistant',
                onTap: () {
                  final navCtx = CelebrationBanner.globalNavigatorKey.currentContext;
                  if (navCtx != null) {
                    SmartReminderAssistantSheet.show(
                      navCtx,
                      payload: samplePayload,
                    );
                  }
                },
              );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          error == null
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            error == null
                                ? '🔔 Notification Sent with Sound! Check notification bar & banner above.'
                                : 'Error: $error',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: error == null
                        ? const Color(0xFF10B981)
                        : Colors.red,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            },
            child: const Text('Instant Test'),
          ),
        ],
      ),
    );
  }

  Future<void> _runBackupExport(
    BuildContext context, {
    required bool shareSheet,
  }) async {
    final controller = FamilyScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Preparing backup file...'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
    final jsonStr = await controller.exportBackup();
    final fileName = generateBackupFileName();
    final result = shareSheet
        ? await exportBackupToFile(jsonContent: jsonStr, fileName: fileName)
        : await saveBackupToDevice(jsonContent: jsonStr, fileName: fileName);

    messenger.hideCurrentSnackBar();
    if (result.cancelled) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Save cancelled.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? (shareSheet
                  ? 'Shared: ${result.fileName} (${result.formattedSize})'
                  : 'Backup saved: ${result.fileName} (${result.formattedSize})')
              : (result.errorMessage ?? 'Export failed'),
        ),
        backgroundColor:
            result.success ? const Color(0xFF10B981) : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showBackupRestoreDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
          ),
        ),
        title: const Row(
          children: [
            Icon(Icons.cloud_sync_outlined, color: Color(0xFFFF6B6B)),
            SizedBox(width: 10),
            Text(
              'Backup & Restore',
              style: TextStyle(color: Color(0xFF1E2238), fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your data is saved 100% locally on this device/browser without any cloud dependency.',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.save_alt_rounded,
                  color: Color(0xFFFF6B6B),
                ),
              ),
              title: const Text(
                'Save Backup (.json File)',
                style: TextStyle(
                  color: Color(0xFF1E2238),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Save .json directly to Downloads / Files',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _runBackupExport(context, shareSheet: false);
              },
            ),
            if (!kIsWeb) ...[
              Divider(color: const Color(0xFF1E2238).withValues(alpha: 0.08)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.share_outlined,
                    color: Color(0xFFFF7E67),
                  ),
                ),
                title: const Text(
                  'Share Backup (.json File)',
                  style: TextStyle(
                    color: Color(0xFF1E2238),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Send to WhatsApp, Google Drive, or Email',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _runBackupExport(context, shareSheet: true);
                },
              ),
            ],
            Divider(color: const Color(0xFF1E2238).withValues(alpha: 0.08)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.file_upload_outlined,
                  color: Color(0xFF10B981),
                ),
              ),
              title: const Text(
                'Restore from Backup',
                style: TextStyle(
                  color: Color(0xFF1E2238),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Choose a .json backup file (or paste JSON)',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showImportDialog(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Close',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndRestoreFile(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Backup (.json) File',
        type: kIsWeb ? FileType.custom : FileType.any,
        allowedExtensions: kIsWeb ? const ['json'] : null,
      );
      if (picked == null) return;

      final ext = (picked.extension ?? '').toLowerCase();
      if (ext.isNotEmpty && ext != 'json') {
        if (!context.mounted) return;
        await _showRestoreErrorDialog(
          context,
          'Unsupported file type ".${picked.extension}". Please select a .json backup file.',
        );
        return;
      }

      final bytes = await picked.readAsBytes();
      final String rawJson;
      try {
        rawJson = utf8.decode(bytes);
      } catch (_) {
        if (!context.mounted) return;
        await _showRestoreErrorDialog(
          context,
          'Could not read "${picked.name}" as UTF-8 text. Make sure it is a valid .json backup file.',
        );
        return;
      }

      if (!context.mounted) return;
      await _validateAndConfirmRestore(context, rawJson, fileName: picked.name);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not open file picker: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showRestoreErrorDialog(
    BuildContext context,
    String errorMessage,
  ) {
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
        ),
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text(
              'Backup Validation Failed',
              style: TextStyle(color: Color(0xFF1E2238), fontSize: 17),
            ),
          ],
        ),
        content: Text(
          '$errorMessage\n\nYour existing data was not modified.',
          style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _validateAndConfirmRestore(
    BuildContext context,
    String rawJson, {
    String? fileName,
  }) async {
    final controller = FamilyScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final validated = controller.validateBackup(rawJson);

    if (!validated.isValid) {
      await _showRestoreErrorDialog(
        context,
        validated.errorMessage ?? 'Invalid backup file.',
      );
      return;
    }

    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.25),
          ),
        ),
        title: const Row(
          children: [
            Icon(Icons.restore_rounded, color: Color(0xFFFF6B6B)),
            SizedBox(width: 8),
            Text(
              'Confirm Restore',
              style: TextStyle(color: Color(0xFF1E2238), fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fileName != null) ...[
              Text(
                'File: $fileName',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E2238),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7F6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                'Backup v${validated.version}\n'
                '• ${validated.memberCount} family ${validated.memberCount == 1 ? 'member' : 'members'}\n'
                '• ${validated.eventCount} special ${validated.eventCount == 1 ? 'event' : 'events'}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF1E2238),
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Restoring will replace your current ${controller.totalCount} members and ${controller.totalSpecialDatesCount} events. Continue?',
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore Now'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await controller.applyValidatedBackup(validated);
    if (result.success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${result.memberCount} members, ${result.eventCount} events restored 🎉',
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Failed to restore backup.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final selection = await showDialog<_RestoreDialogResult>(
      context: context,
      builder: (ctx) => const _RestoreBackupDialog(),
    );
    if (selection == null || !context.mounted) return;

    if (selection.pickFile) {
      await _pickAndRestoreFile(context);
    } else if (selection.pastedJson != null) {
      await _validateAndConfirmRestore(context, selection.pastedJson!);
    }
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
          ),
        ),
        title: const Text(
          'Family DOB & Special Dates',
          style: TextStyle(color: Color(0xFF1E2238)),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version 2.0 (Offline & Local)',
              style: TextStyle(color: Color(0xFF1E2238)),
            ),
            SizedBox(height: 8),
            Text(
              'Cherish every bond, celebrate every moment 💖\nA simple, fast and beautiful app to track family birthdays, anniversaries, marriage dates, and special milestones.\n\nNow 100% private, works completely offline on both Web browser and Mobile app.',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(color: Color(0xFFFF6B6B))),
          ),
        ],
      ),
    );
  }

  void _showClearAllDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
        ),
        title: const Text(
          'Clear All Local Data',
          style: TextStyle(color: Color(0xFF1E2238)),
        ),
        content: const Text(
          'Are you sure you want to delete all saved family members and special dates from this device/browser?\n\nThis cannot be undone unless you have a backup.',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final controller = FamilyScope.read(context);
              await controller.clearAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All local data cleared.'),
                    backgroundColor: Colors.redAccent,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text(
              'Clear All',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final voiceSettings = FamilyScope.of(context).voiceSettings;
    final voiceBadge = voiceSettings.enabled
        ? (voiceSettings.isHindi ? 'On • HI' : 'On • EN')
        : 'Off';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        title: const Text(
          'More',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E2238),
          ),
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          children: [
            // Family Quote & Illustration Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Family is where life begins and love never ends. 💖',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E2238),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 70,
                    height: 70,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF0ED),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        '👨‍👩‍👧‍👦',
                        style: TextStyle(fontSize: 34),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Menu Options List
            _buildMenuOption(
              context: context,
              icon: Icons.checklist_rounded,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Notes & Checklists',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotesScreen(showBackButton: true),
                  ),
                );
              },
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.wb_sunny_rounded,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Weather Forecast',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const WeatherScreen(),
                  ),
                );
              },
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.newspaper_rounded,
              iconColor: const Color(0xFF1A56DB),
              iconBgColor: const Color(0xFFEFF6FF),
              title: 'Daily News',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NewsScreen(),
                  ),
                );
              },
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.record_voice_over_rounded,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Voice Reminder Assistant ($voiceBadge)',
              onTap: () => _navigateToVoiceSettings(context),
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.notifications_active_outlined,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Birthday Reminders & Testing',
              onTap: () => _showNotificationDialog(context),
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.calendar_month_outlined,
              iconColor: const Color(0xFFFF7E67),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'All Special Dates',
              onTap: () => _navigateToSpecialDates(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.search_rounded,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Search Members',
              onTap: () => _navigateToFamilyMembers(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.tune_rounded,
              iconColor: const Color(0xFFFF7E67),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'Sort & Filter',
              onTap: () => _navigateToFamilyMembers(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.edit_note_outlined,
              iconColor: const Color(0xFFFFB020),
              iconBgColor: const Color(0xFFFFF8E1),
              title: 'Edit Your Name',
              onTap: () => EditUserNameDialog.show(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.cloud_sync_outlined,
              iconColor: const Color(0xFF10B981),
              iconBgColor: const Color(0xFFEFFBF4),
              title: 'Backup & Restore (Offline)',
              onTap: () => _showBackupRestoreDialog(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.info_outline_rounded,
              iconColor: const Color(0xFFFF6B6B),
              iconBgColor: const Color(0xFFFFF0ED),
              title: 'About App',
              onTap: () => _showAboutDialog(context),
            ),
            const SizedBox(height: 20),
            _buildMenuOption(
              context: context,
              icon: Icons.delete_sweep_outlined,
              iconColor: const Color(0xFFDC2626),
              iconBgColor: const Color(0xFFFEF2F2),
              title: 'Clear All Local Data',
              onTap: () => _showClearAllDataDialog(context),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuOption({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E2238).withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E2238),
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFFF6B6B),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestoreDialogResult {
  final bool pickFile;
  final String? pastedJson;

  const _RestoreDialogResult({this.pickFile = false, this.pastedJson});
}

class _RestoreBackupDialog extends StatefulWidget {
  const _RestoreBackupDialog();

  @override
  State<_RestoreBackupDialog> createState() => _RestoreBackupDialogState();
}

class _RestoreBackupDialogState extends State<_RestoreBackupDialog> {
  final TextEditingController _textController = TextEditingController();
  bool _showPasteFallback = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
        ),
      ),
      title: const Text(
        'Restore from Backup',
        style: TextStyle(color: Color(0xFF1E2238), fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose your exported .json backup file to validate and restore all members, events, and photos safely.',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(
                  context,
                  const _RestoreDialogResult(pickFile: true),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B6B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text(
                  'Choose .json Backup File',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () =>
                  setState(() => _showPasteFallback = !_showPasteFallback),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      _showPasteFallback
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: const Color(0xFF6B7280),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Paste JSON instead (for small backups)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showPasteFallback) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _textController,
                maxLines: 5,
                style: const TextStyle(
                  color: Color(0xFF1E2238),
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
                decoration: InputDecoration(
                  hintText: '{\n  "version": "1.0",\n  "members": [...]\n}',
                  hintStyle: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8F9FD),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    final raw = _textController.text.trim();
                    if (raw.isEmpty) return;
                    Navigator.pop(
                      context,
                      _RestoreDialogResult(pastedJson: raw),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFF6B6B),
                    side: BorderSide(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Validate & Restore Pasted JSON'),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Color(0xFF6B7280)),
          ),
        ),
      ],
    );
  }
}
