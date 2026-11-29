import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/celebration_notification_banner.dart';
import '../widgets/edit_user_name_dialog.dart';
import '../widgets/family_scope.dart';
import 'all_special_dates_screen.dart';
import 'family_members_screen.dart';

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
              Navigator.pop(ctx);
              await controller.notificationService.requestPermissions();
              await controller.notificationService.requestExactAlarmsPermission();

              final error = await controller.notificationService
                  .scheduleTestNotificationInSeconds(10);

              const alertTitle = "🎉 Rahul's Birthday Today!";
              const alertBody = "Rahul is turning 24 today! Don't forget to send warm wishes. 💖";

              CelebrationBanner.startCountdownAlarm(
                seconds: 10,
                title: alertTitle,
                body: alertBody,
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
                                ? '⏰ 10s Alarm Scheduled! Rings in 10s with sound and alert.'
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
              Navigator.pop(ctx);
              await controller.notificationService.requestPermissions();

              const testTitle = "🎉 Rahul's Birthday Today!";
              const testBody = "Rahul is turning 24 today! Don't forget to send warm wishes. 💖";

              final error = await controller.notificationService
                  .showTestNotification(
                    title: testTitle,
                    body: testBody,
                  );

              // Instantly display rich celebratory banner globally
              CelebrationBanner.showGlobal(
                title: testTitle,
                body: testBody,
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

  void _showBackupRestoreDialog(BuildContext context) {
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
                  Icons.file_download_outlined,
                  color: Color(0xFFFF6B6B),
                ),
              ),
              title: const Text(
                'Export Backup (JSON)',
                style: TextStyle(
                  color: Color(0xFF1E2238),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Copy all family records & photos to clipboard',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                final jsonStr = await controller.exportBackup();
                await Clipboard.setData(ClipboardData(text: jsonStr));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Backup JSON copied to clipboard! You can paste and save it anywhere.',
                      ),
                      backgroundColor: Color(0xFF10B981),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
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
                'Paste backup JSON to restore all data',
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

  void _showImportDialog(BuildContext context) {
    final textController = TextEditingController();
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
          'Restore Data',
          style: TextStyle(color: Color(0xFF1E2238), fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste your backup JSON text below to restore your family members and dates:',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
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
            onPressed: () async {
              final raw = textController.text.trim();
              if (raw.isEmpty) return;

              Navigator.pop(ctx);
              final success = await controller.importBackup(raw);
              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup restored successfully! 🎉'),
                      backgroundColor: Color(0xFF10B981),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Invalid backup JSON. Please check and try again.',
                      ),
                      backgroundColor: Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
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
