import 'package:flutter/material.dart';
import '../models/special_date.dart';
import '../utils/date_utils.dart';
import '../models/reminder_settings.dart';
import 'reminder_settings_dialog.dart';

class AddSpecialDateSheet extends StatefulWidget {
  final SpecialDate? initialSpecialDate;
  final ValueChanged<SpecialDate> onSave;

  const AddSpecialDateSheet({
    super.key,
    this.initialSpecialDate,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    SpecialDate? initialSpecialDate,
    required ValueChanged<SpecialDate> onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddSpecialDateSheet(
        initialSpecialDate: initialSpecialDate,
        onSave: onSave,
      ),
    );
  }

  @override
  State<AddSpecialDateSheet> createState() => _AddSpecialDateSheetState();
}

class _AddSpecialDateSheetState extends State<AddSpecialDateSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _notesController;

  late SpecialDateType _selectedType;
  DateTime? _selectedDate;
  late ReminderSettings _reminderSettings;

  @override
  void initState() {
    super.initState();
    if (widget.initialSpecialDate != null) {
      _selectedType = widget.initialSpecialDate!.type;
      _titleController = TextEditingController(
        text: widget.initialSpecialDate!.title,
      );
      _notesController = TextEditingController(
        text: widget.initialSpecialDate!.notes ?? '',
      );
      _selectedDate = widget.initialSpecialDate!.date;
      _reminderSettings = widget.initialSpecialDate!.reminderSettings;
    } else {
      _selectedType = SpecialDateType.birthday;
      _titleController = TextEditingController(
        text: SpecialDateType.anniversary.label,
      );
      _notesController = TextEditingController();
      _selectedDate = DateTime.now();
      _reminderSettings = const ReminderSettings();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Select Special Date',
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _openReminderSettings() {
    ReminderSettingsDialog.show(
      context,
      initialSettings: _reminderSettings,
      personName: _titleController.text.trim().isEmpty
          ? 'this event'
          : _titleController.text.trim(),
    ).then((newSettings) {
      if (newSettings != null) {
        setState(() {
          _reminderSettings = newSettings;
        });
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please pick a date')));
      return;
    }

    final specialDate = SpecialDate(
      id:
          widget.initialSpecialDate?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      date: _selectedDate!,
      type: _selectedType,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      reminderSettings: _reminderSettings,
    );

    widget.onSave(specialDate);
    Navigator.of(context).pop();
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
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.initialSpecialDate != null
                        ? 'Edit Special Date'
                        : 'Add Special Date',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2238),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF6B7280),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Event Type Selector Chips
              const Text(
                'Select Type',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SpecialDateType.values.map((type) {
                  final isSelected = _selectedType == type;
                  return ChoiceChip(
                    label: Text('${type.icon} ${type.label}'),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF1E2238),
                    ),
                    selected: isSelected,
                    selectedColor: const Color(0xFFFF6B6B),
                    backgroundColor: const Color(0xFFF3F4F6),
                    side: BorderSide(color: isSelected ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedType = type;
                          if (_titleController.text.isEmpty ||
                              SpecialDateType.values.any(
                                (t) => t.label == _titleController.text,
                              )) {
                            _titleController.text = type.label;
                          }
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Title Field
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: Color(0xFF1E2238)),
                decoration: InputDecoration(
                  labelText: 'Title / Event Name',
                  labelStyle: const TextStyle(color: Color(0xFF6B7280)),
                  hintText: 'e.g. Wedding Anniversary, Memorial Date',
                  hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixIcon: const Icon(
                    Icons.event_rounded,
                    color: Color(0xFFFF6B6B),
                    size: 20,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8F9FD),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Date Picker
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: IgnorePointer(
                  child: TextFormField(
                    readOnly: true,
                    style: const TextStyle(color: Color(0xFF1E2238)),
                    decoration: InputDecoration(
                      labelText: 'Date of Event',
                      labelStyle: const TextStyle(color: Color(0xFF6B7280)),
                      hintText: _selectedDate != null
                          ? AppDateFormatter.formatDate(_selectedDate!)
                          : 'Select Date',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixIcon: const Icon(
                        Icons.calendar_today_outlined,
                        color: Color(0xFFFF6B6B),
                        size: 20,
                      ),
                      suffixIcon: const Icon(
                        Icons.calendar_month_outlined,
                        color: Color(0xFFFF6B6B),
                        size: 20,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8F9FD),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Notes / Write about that
              TextFormField(
                controller: _notesController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                style: const TextStyle(color: Color(0xFF1E2238)),
                decoration: InputDecoration(
                  labelText: 'Notes / Write about this date',
                  labelStyle: const TextStyle(color: Color(0xFF6B7280)),
                  hintText:
                      'Add thoughts, memories, traditions, or celebration plans...',
                  hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(
                      Icons.edit_note_outlined,
                      color: Color(0xFFFF6B6B),
                      size: 22,
                    ),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8F9FD),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- REMINDER SETTINGS ---
              InkWell(
                onTap: _openReminderSettings,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FD),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0ED),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Color(0xFFFF6B6B),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Reminders',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2238),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _reminderSettings.summaryText,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _openReminderSettings,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFF6B6B),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                        child: const Text(
                          'Customize',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    widget.initialSpecialDate != null
                        ? 'Update Special Date'
                        : 'Save Special Date',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
