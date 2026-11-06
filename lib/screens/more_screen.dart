import 'package:flutter/material.dart';
import '../models/date_category.dart';
import '../widgets/edit_user_name_dialog.dart';
import '../widgets/family_scope.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'all_special_dates_screen.dart';
import 'date_category_screen.dart';
import 'family_members_screen.dart';
import 'auth_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _navigateToCategory(BuildContext context, DateCategory category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DateCategoryScreen(category: category),
      ),
    );
  }

  void _navigateToSpecialDates(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AllSpecialDatesScreen(),
      ),
    );
  }

  void _navigateToFamilyMembers(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FamilyMembersScreen(),
      ),
    );
  }

  void _showNotificationDialog(BuildContext context) {
    final controller = FamilyScope.read(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A0E27),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
        ),
        title: const Text('🔔 Reminders & Notifications', style: TextStyle(color: Colors.white)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Birthday and Special Date notifications are automatically calculated and scheduled for 9:00 AM on the respective day.',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            SizedBox(height: 12),
            Text(
              'Tap "Test Notification" below to verify notification delivery on your device.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Colors.white54)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00D4FF),
              foregroundColor: const Color(0xFF0A0E27),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final hasPermission = await controller.notificationService.requestPermissions();
              if (!hasPermission && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notifications are blocked! Please enable them in your Android Settings.', style: TextStyle(color: Colors.white)),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }

              final error = await controller.notificationService.showTestNotification(
                title: '🔔 Reminders Test',
                body: 'Birthday & Special Date reminders are active! 🎉',
              );
              if (context.mounted) {
                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $error', style: const TextStyle(color: Colors.white)),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Test notification sent! Check your notification tray.'),
                      backgroundColor: Color(0xFF10B981),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: const Text('Test Notification'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A0E27),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
        ),
        title: const Text('Family DOB & Special Dates', style: TextStyle(color: Colors.white)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version 1.0.0', style: TextStyle(color: Colors.white)),
            SizedBox(height: 8),
            Text(
              'Cherish every bond, celebrate every moment 💖\nA simple, beautiful app to track family birthdays, anniversaries, marriage dates, and special milestones.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(color: Color(0xFF00D4FF))),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF131B3A),
          title: const Text('Delete Account', style: TextStyle(color: Colors.white)),
          content: const Text(
            'Are you sure you want to delete your account?\n\n'
            'Your account will be scheduled for deletion in 30 days. '
            'If you log back in within 30 days, you can restore your account.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showFinalDeleteConfirmation(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('Continue', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showFinalDeleteConfirmation(BuildContext outerContext) {
    final controller = TextEditingController();
    
    showDialog(
      context: outerContext,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (innerContext, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF131B3A),
              title: const Text('Final Confirmation', style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'To confirm account deletion, please type the word "DELETE" below.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'DELETE',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF0A0E27),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.redAccent),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.redAccent),
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  onPressed: controller.text == 'DELETE'
                      ? () async {
                          // Pop the Final Confirmation dialog
                          Navigator.pop(ctx);
                          
                          // Show loading dialog using the outer context (MoreScreen)
                          showDialog(
                            context: outerContext,
                            barrierDismissible: false,
                            builder: (c) => const Center(child: CircularProgressIndicator(color: Color(0xFF00D4FF))),
                          );
                          
                          try {
                            // Schedule deletion
                            final familyController = FamilyScope.read(outerContext);
                            await familyController.scheduleAccountDeletion();
                            
                            // Sign out
                            await Supabase.instance.client.auth.signOut();
                            
                            if (outerContext.mounted) {
                              Navigator.pop(outerContext); // Close loading dialog
                              // Navigate to AuthScreen manually
                              Navigator.of(outerContext).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const AuthScreen()),
                                (route) => false,
                              );
                            }
                          } catch (e) {
                            if (outerContext.mounted) {
                              Navigator.pop(outerContext); // Close loading dialog
                              ScaffoldMessenger.of(outerContext).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to schedule deletion. Error: $e'),
                                  backgroundColor: Colors.redAccent,
                                  duration: const Duration(seconds: 5),
                                ),
                              );
                            }
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    disabledBackgroundColor: Colors.redAccent.withValues(alpha: 0.3),
                  ),
                  child: const Text('Delete Account', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E27),
        elevation: 0,
        title: const Text(
          'More',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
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
                color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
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
                            color: Colors.white,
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
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D4FF).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 34)),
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
              iconColor: const Color(0xFFDB2777),
              iconBgColor: const Color(0xFFFDF0F5),
              title: 'Birthday Reminders & Testing',
              onTap: () => _showNotificationDialog(context),
            ),

            _buildMenuOption(
              context: context,
              icon: Icons.calendar_month_outlined,
              iconColor: const Color(0xFF2563EB),
              iconBgColor: const Color(0xFFEBF3FF),
              title: 'All Special Dates',
              onTap: () => _navigateToSpecialDates(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.search_rounded,
              iconColor: const Color(0xFF2563EB),
              iconBgColor: const Color(0xFFEBF3FF),
              title: 'Search Members',
              onTap: () => _navigateToFamilyMembers(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.tune_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBgColor: const Color(0xFFF6F0FD),
              title: 'Sort & Filter',
              onTap: () => _navigateToFamilyMembers(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.edit_note_outlined,
              iconColor: const Color(0xFFD97706),
              iconBgColor: const Color(0xFFFEF6EE),
              title: 'Edit Your Name',
              onTap: () => EditUserNameDialog.show(context),
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.cloud_sync_outlined,
              iconColor: const Color(0xFF059669),
              iconBgColor: const Color(0xFFEFFBF4),
              title: 'Backup & Restore',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Data is automatically saved on device locally.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            _buildMenuOption(
              context: context,
              icon: Icons.info_outline_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBgColor: const Color(0xFFF6F0FD),
              title: 'About App',
              onTap: () => _showAboutDialog(context),
            ),
            const SizedBox(height: 20),
            _buildMenuOption(
              context: context,
              icon: Icons.logout_rounded,
              iconColor: const Color(0xFFDC2626),
              iconBgColor: const Color(0xFFFEF2F2),
              title: 'Sign Out',
              onTap: () async {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (ctx) => const Center(child: CircularProgressIndicator(color: Color(0xFF00D4FF))),
                );
                
                try {
                  await Supabase.instance.client.auth.signOut();
                  if (context.mounted) {
                    Navigator.pop(context); // close dialog
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                      (route) => false,
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    Navigator.pop(context); // close dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to sign out: $e'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 20),
            _buildMenuOption(
              context: context,
              icon: Icons.person_off_outlined,
              iconColor: const Color(0xFF991B1B),
              iconBgColor: const Color(0xFFFEF2F2),
              title: 'Delete Account',
              onTap: () => _showDeleteAccountDialog(context),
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
        color: const Color(0xFF131B3A).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D4FF).withValues(alpha: 0.05),
            blurRadius: 6,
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
                      color: Colors.white,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF00D4FF),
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
