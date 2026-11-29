import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';
import '../services/notification_service.dart';
import 'celebration_notification_banner.dart';

class ReminderSettingsDialog extends StatefulWidget {
  final ReminderSettings initialSettings;
  final String personName;

  const ReminderSettingsDialog({
    super.key,
    required this.initialSettings,
    required this.personName,
  });

  static Future<ReminderSettings?> show(
    BuildContext context, {
    required ReminderSettings initialSettings,
    required String personName,
  }) {
    return showModalBottomSheet<ReminderSettings>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ReminderSettingsDialog(
        initialSettings: initialSettings,
        personName: personName,
      ),
    );
  }

  @override
  State<ReminderSettingsDialog> createState() => _ReminderSettingsDialogState();
}

class _ReminderSettingsDialogState extends State<ReminderSettingsDialog> {
  late bool _isCustom;
  late bool _enableDayBefore;
  late bool _enableDayOf;
  late int _customHour;
  late int _customMinute;
  late int _customDaysBefore;

  @override
  void initState() {
    super.initState();
    _isCustom = widget.initialSettings.isCustom;
    _enableDayBefore = widget.initialSettings.enableDayBefore;
    _enableDayOf = widget.initialSettings.enableDayOf;
    _customHour = widget.initialSettings.customHour;
    _customMinute = widget.initialSettings.customMinute;
    _customDaysBefore = widget.initialSettings.customDaysBefore;
  }

  Future<void> _pickCustomTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _customHour, minute: _customMinute),
      helpText: 'Select Reminder Time',
    );

    if (picked != null) {
      setState(() {
        _customHour = picked.hour;
        _customMinute = picked.minute;
      });
    }
  }

  String _formatTime(int hour, int minute) {
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final displayMin = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$displayHour:$displayMin $period';
  }

  @override
  Widget build(BuildContext context) {
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;
    final systemBottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + systemBottomPadding + keyboardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🔔 ', style: TextStyle(fontSize: 20)),
                Expanded(
                  child: Text(
                    'Reminders for ${widget.personName}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2238),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF6B7280)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Mode Selector: Default vs Custom
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _isCustom = false),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: !_isCustom ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: !_isCustom 
                              ? Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.3))
                              : null,
                          boxShadow: !_isCustom
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF1E2238).withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Default (Dual)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: !_isCustom ? const Color(0xFFFF6B6B) : const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _isCustom = true),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _isCustom ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: _isCustom 
                              ? Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.3))
                              : null,
                          boxShadow: _isCustom
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF1E2238).withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Custom Time',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _isCustom ? const Color(0xFFFF6B6B) : const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!_isCustom) ...[
              // Default mode info & toggles
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FD),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '1 Day Before Reminder',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '8:00 PM evening before the special day',
                                style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableDayBefore,
                          activeTrackColor: const Color(0xFFFF6B6B),
                          onChanged: (val) => setState(() => _enableDayBefore = val),
                        ),
                      ],
                    ),
                    Divider(height: 16, color: const Color(0xFF1E2238).withValues(alpha: 0.08)),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'On the Special Day',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '9:00 AM on the day of celebration',
                                style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableDayOf,
                          activeTrackColor: const Color(0xFFFF6B6B),
                          onChanged: (val) => setState(() => _enableDayOf = val),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Custom Mode configuration
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FD),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'When to notify:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('On the Day', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 0,
                          selectedColor: const Color(0xFFFF6B6B),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: _customDaysBefore == 0 ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 0 ? Colors.white : const Color(0xFF1E2238),
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (sel) {
                            if (sel) setState(() => _customDaysBefore = 0);
                          },
                        ),
                        ChoiceChip(
                          label: const Text('1 Day Before', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 1,
                          selectedColor: const Color(0xFFFF6B6B),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: _customDaysBefore == 1 ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 1 ? Colors.white : const Color(0xFF1E2238),
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (sel) {
                            if (sel) setState(() => _customDaysBefore = 1);
                          },
                        ),
                        ChoiceChip(
                          label: const Text('2 Days Before', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 2,
                          selectedColor: const Color(0xFFFF6B6B),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: _customDaysBefore == 2 ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 2 ? Colors.white : const Color(0xFF1E2238),
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (sel) {
                            if (sel) setState(() => _customDaysBefore = 2);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Reminder Time:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _pickCustomTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded, color: Color(0xFFFF6B6B), size: 20),
                                const SizedBox(width: 10),
                                Text(
                                  _formatTime(_customHour, _customMinute),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E2238),
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              'Change Time',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFFF6B6B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Testing Buttons Row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFF6B6B),
                      side: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.notifications_active_outlined, size: 16),
                    label: const Text('Instant Test', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    onPressed: () async {
                      final notifService = NotificationService();
                      await notifService.requestPermissions();

                      final testTitle = "🎉 ${widget.personName}'s Special Day!";
                      const testBody = "Don't forget to celebrate and send your warm wishes. 💖";

                      final error = await notifService.showTestNotification(
                        title: testTitle,
                        body: testBody,
                      );
                      // Instantly display rich celebratory banner globally
                      CelebrationBanner.showGlobal(
                        title: testTitle,
                        body: testBody,
                      );

                      if (context.mounted) {
                        if (error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Notification Error: $error'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Instant notification sent with sound! 🔔'),
                              backgroundColor: Color(0xFF10B981),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6B7280),
                      side: BorderSide(color: const Color(0xFF1E2238).withValues(alpha: 0.15)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.timer_outlined, size: 16),
                    label: const Text('10s Alarm Test', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    onPressed: () async {
                      final notifService = NotificationService();
                      await notifService.requestPermissions();
                      await notifService.requestExactAlarmsPermission();

                      final error = await notifService.scheduleTestNotificationInSeconds(10);
                      final alertTitle = "🎉 ${widget.personName}'s Special Day!";
                      const alertBody = "Don't forget to celebrate and send your warm wishes. 💖";

                      CelebrationBanner.startCountdownAlarm(
                        seconds: 10,
                        title: alertTitle,
                        body: alertBody,
                      );

                      if (context.mounted) {

                        if (error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $error'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Alarm scheduled! Rings in 10s (Check screen/notification). ⏰'),
                              backgroundColor: Color(0xFF10B981),
                              duration: Duration(seconds: 4),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B6B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  // Request permissions if not already granted
                  NotificationService().requestPermissions();

                  final updated = ReminderSettings(
                    isCustom: _isCustom,
                    enableDayBefore: _enableDayBefore,
                    enableDayOf: _enableDayOf,
                    customDaysBefore: _customDaysBefore,
                    customHour: _customHour,
                    customMinute: _customMinute,
                  );
                  Navigator.pop(context, updated);
                },
                child: const Text('Save Reminder Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
