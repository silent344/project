import 'date_category.dart';
import 'reminder_settings.dart';

enum SpecialDateType {
  anniversary('Anniversary', '💍', DateCategory.anniversary),
  marriage('Marriage Date', '💒', DateCategory.marriage),
  birthday('Birthday', '🎂', DateCategory.birthday),
  death('Memorial / Death Date', '🕊️', DateCategory.special),
  other('Special Date', '⭐', DateCategory.special);

  final String label;
  final String icon;
  final DateCategory category;
  const SpecialDateType(this.label, this.icon, this.category);

  static SpecialDateType fromString(String? type) {
    if (type == null) return SpecialDateType.other;
    final query = type.toLowerCase().trim();
    return SpecialDateType.values.firstWhere(
      (e) => e.name.toLowerCase() == query || e.label.toLowerCase() == query,
      orElse: () => SpecialDateType.other,
    );
  }
}

class SpecialDate {
  final String id;
  final String title;
  final DateTime date;
  final SpecialDateType type;
  final String? notes;
  final ReminderSettings reminderSettings;

  SpecialDate({
    required this.id,
    required this.title,
    required this.date,
    this.type = SpecialDateType.other,
    this.notes,
    ReminderSettings? reminderSettings,
  }) : reminderSettings = reminderSettings ?? const ReminderSettings();

  SpecialDate copyWith({
    String? id,
    String? title,
    DateTime? date,
    SpecialDateType? type,
    String? notes,
    ReminderSettings? reminderSettings,
  }) {
    return SpecialDate(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      reminderSettings: reminderSettings ?? this.reminderSettings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'type': type.name,
      'notes': notes,
      'reminderSettings': reminderSettings.toJson(),
    };
  }

  factory SpecialDate.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date']?.toString();
    DateTime parsedDate = DateTime.now();
    if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    ReminderSettings parsedSettings = const ReminderSettings();
    if (json['reminderSettings'] is Map<String, dynamic>) {
      parsedSettings = ReminderSettings.fromJson(json['reminderSettings'] as Map<String, dynamic>);
    } else if (json['reminderSettings'] is Map) {
      parsedSettings = ReminderSettings.fromJson(Map<String, dynamic>.from(json['reminderSettings']));
    }

    return SpecialDate(
      id: json['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title']?.toString() ?? 'Special Date',
      date: parsedDate,
      type: SpecialDateType.fromString(json['type']?.toString()),
      notes: json['notes']?.toString(),
      reminderSettings: parsedSettings,
    );
  }
}
