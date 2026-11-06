class ReminderSettings {
  final bool enableDayBefore;
  final bool enableDayOf;
  final bool isCustom;
  final int customHour;
  final int customMinute;
  final int customDaysBefore; // 0 = on the day, 1 = 1 day before, 2 = 2 days before

  const ReminderSettings({
    this.enableDayBefore = true,
    this.enableDayOf = true,
    this.isCustom = false,
    this.customHour = 20, // Default 8:00 PM
    this.customMinute = 0,
    this.customDaysBefore = 1,
  });

  ReminderSettings copyWith({
    bool? enableDayBefore,
    bool? enableDayOf,
    bool? isCustom,
    int? customHour,
    int? customMinute,
    int? customDaysBefore,
  }) {
    return ReminderSettings(
      enableDayBefore: enableDayBefore ?? this.enableDayBefore,
      enableDayOf: enableDayOf ?? this.enableDayOf,
      isCustom: isCustom ?? this.isCustom,
      customHour: customHour ?? this.customHour,
      customMinute: customMinute ?? this.customMinute,
      customDaysBefore: customDaysBefore ?? this.customDaysBefore,
    );
  }

  String get formattedCustomTime {
    final hour = customHour % 12 == 0 ? 12 : customHour % 12;
    final minute = customMinute.toString().padLeft(2, '0');
    final period = customHour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String get summaryText {
    if (isCustom) {
      final daysText = customDaysBefore == 0
          ? 'On the Day'
          : customDaysBefore == 1
              ? '1 Day Before'
              : '$customDaysBefore Days Before';
      return 'Custom: $daysText at $formattedCustomTime';
    }

    final parts = <String>[];
    if (enableDayBefore) {
      parts.add('1 Day Before (8:00 PM)');
    }
    if (enableDayOf) {
      parts.add('On the Day (9:00 AM)');
    }

    if (parts.isEmpty) return 'Reminders Off';
    return parts.join(' & ');
  }

  Map<String, dynamic> toJson() {
    return {
      'enableDayBefore': enableDayBefore,
      'enableDayOf': enableDayOf,
      'isCustom': isCustom,
      'customHour': customHour,
      'customMinute': customMinute,
      'customDaysBefore': customDaysBefore,
    };
  }

  factory ReminderSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ReminderSettings();
    }
    return ReminderSettings(
      enableDayBefore: json['enableDayBefore'] as bool? ?? true,
      enableDayOf: json['enableDayOf'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
      customHour: json['customHour'] as int? ?? 20,
      customMinute: json['customMinute'] as int? ?? 0,
      customDaysBefore: json['customDaysBefore'] as int? ?? 1,
    );
  }
}
