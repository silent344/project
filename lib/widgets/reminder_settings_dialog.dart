import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';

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

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + keyboardPadding),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0E27),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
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
                      color: Colors.white,
                      shadows: [Shadow(color: Color(0xFF00D4FF), blurRadius: 4)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Mode Selector: Default vs Custom
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF131B3A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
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
                          color: !_isCustom ? const Color(0xFF00D4FF).withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: !_isCustom 
                              ? Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.5))
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Default (Dual)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: !_isCustom ? const Color(0xFF00D4FF) : Colors.white70,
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
                          color: _isCustom ? const Color(0xFF00D4FF).withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: _isCustom 
                              ? Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.5))
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Custom Time',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _isCustom ? const Color(0xFF00D4FF) : Colors.white70,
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
                  color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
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
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '8:00 PM evening before the special day',
                                style: TextStyle(fontSize: 12, color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableDayBefore,
                          activeTrackColor: const Color(0xFF00D4FF),
                          onChanged: (val) => setState(() => _enableDayBefore = val),
                        ),
                      ],
                    ),
                    Divider(height: 16, color: const Color(0xFF00D4FF).withValues(alpha: 0.2)),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'On the Special Day',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '9:00 AM on the day of celebration',
                                style: TextStyle(fontSize: 12, color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableDayOf,
                          activeTrackColor: const Color(0xFF00D4FF),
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
                  color: const Color(0xFF131B3A).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'When to notify:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('On the Day', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 0,
                          selectedColor: const Color(0xFF00D4FF),
                          backgroundColor: const Color(0xFF131B3A),
                          side: BorderSide(color: _customDaysBefore == 0 ? const Color(0xFF00D4FF) : const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 0 ? const Color(0xFF0A0E27) : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (sel) {
                            if (sel) setState(() => _customDaysBefore = 0);
                          },
                        ),
                        ChoiceChip(
                          label: const Text('1 Day Before', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 1,
                          selectedColor: const Color(0xFF00D4FF),
                          backgroundColor: const Color(0xFF131B3A),
                          side: BorderSide(color: _customDaysBefore == 1 ? const Color(0xFF00D4FF) : const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 1 ? const Color(0xFF0A0E27) : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (sel) {
                            if (sel) setState(() => _customDaysBefore = 1);
                          },
                        ),
                        ChoiceChip(
                          label: const Text('2 Days Before', style: TextStyle(fontSize: 12)),
                          selected: _customDaysBefore == 2,
                          selectedColor: const Color(0xFF00D4FF),
                          backgroundColor: const Color(0xFF131B3A),
                          side: BorderSide(color: _customDaysBefore == 2 ? const Color(0xFF00D4FF) : const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                          labelStyle: TextStyle(
                            color: _customDaysBefore == 2 ? const Color(0xFF0A0E27) : Colors.white,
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
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _pickCustomTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0E27),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded, color: Color(0xFF00D4FF), size: 20),
                                const SizedBox(width: 10),
                                Text(
                                  _formatTime(_customHour, _customMinute),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              'Change Time',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF00D4FF),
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

            const SizedBox(height: 20),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00D4FF),
                  foregroundColor: const Color(0xFF0A0E27),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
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
