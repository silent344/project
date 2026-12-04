import 'special_date.dart';

class VoiceReminderSettings {
  final bool enabled;
  final String languageCode;
  final double speechRate; // 0.25 to 0.85 (FlutterTTS / Android normalized)
  final double volume; // 0.0 to 1.0
  final bool allowBirthdays;
  final bool allowAnniversaries;
  final bool allowSpecialDates;
  final bool allowUpcomingReminders;
  final bool playWhenBackground;
  final bool playWhenLocked;
  final bool rimmiHandsFreeEnabled;
  final bool rimmiBackgroundWakeEnabled;

  const VoiceReminderSettings({
    this.enabled = true,
    this.languageCode = 'en-IN',
    this.speechRate = 0.48,
    this.volume = 1.0,
    this.allowBirthdays = true,
    this.allowAnniversaries = true,
    this.allowSpecialDates = true,
    this.allowUpcomingReminders = true,
    this.playWhenBackground = true,
    this.playWhenLocked = true,
    this.rimmiHandsFreeEnabled = false,
    this.rimmiBackgroundWakeEnabled = false,
  });

  bool get isHindi => languageCode.toLowerCase().startsWith('hi');

  String get categoryScopeSummary {
    if (!enabled) return 'Off';
    if (allowBirthdays && allowAnniversaries && allowSpecialDates) {
      return 'All Reminders';
    }
    final active = <String>[];
    if (allowBirthdays) active.add('Birthdays');
    if (allowAnniversaries) active.add('Anniversaries');
    if (allowSpecialDates) active.add('Special Dates');
    if (active.isEmpty) return 'No Categories Selected';
    return active.join(', ');
  }

  bool shouldSpeakFor(SpecialDateType type, {int daysBefore = 0}) {
    if (!enabled) return false;
    if (daysBefore > 0 && !allowUpcomingReminders) return false;

    switch (type) {
      case SpecialDateType.birthday:
        return allowBirthdays;
      case SpecialDateType.anniversary:
      case SpecialDateType.marriage:
        return allowAnniversaries;
      case SpecialDateType.death:
      case SpecialDateType.other:
        return allowSpecialDates;
    }
  }

  VoiceReminderSettings copyWith({
    bool? enabled,
    String? languageCode,
    double? speechRate,
    double? volume,
    bool? allowBirthdays,
    bool? allowAnniversaries,
    bool? allowSpecialDates,
    bool? allowUpcomingReminders,
    bool? playWhenBackground,
    bool? playWhenLocked,
    bool? rimmiHandsFreeEnabled,
    bool? rimmiBackgroundWakeEnabled,
  }) {
    return VoiceReminderSettings(
      enabled: enabled ?? this.enabled,
      languageCode: languageCode ?? this.languageCode,
      speechRate: (speechRate ?? this.speechRate).clamp(0.25, 0.85),
      volume: (volume ?? this.volume).clamp(0.0, 1.0),
      allowBirthdays: allowBirthdays ?? this.allowBirthdays,
      allowAnniversaries: allowAnniversaries ?? this.allowAnniversaries,
      allowSpecialDates: allowSpecialDates ?? this.allowSpecialDates,
      allowUpcomingReminders:
          allowUpcomingReminders ?? this.allowUpcomingReminders,
      playWhenBackground: playWhenBackground ?? this.playWhenBackground,
      playWhenLocked: playWhenLocked ?? this.playWhenLocked,
      rimmiHandsFreeEnabled:
          rimmiHandsFreeEnabled ?? this.rimmiHandsFreeEnabled,
      rimmiBackgroundWakeEnabled:
          rimmiBackgroundWakeEnabled ?? this.rimmiBackgroundWakeEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'languageCode': languageCode,
      'speechRate': speechRate,
      'volume': volume,
      'allowBirthdays': allowBirthdays,
      'allowAnniversaries': allowAnniversaries,
      'allowSpecialDates': allowSpecialDates,
      'allowUpcomingReminders': allowUpcomingReminders,
      'playWhenBackground': playWhenBackground,
      'playWhenLocked': playWhenLocked,
      'rimmiHandsFreeEnabled': rimmiHandsFreeEnabled,
      'rimmiBackgroundWakeEnabled': rimmiBackgroundWakeEnabled,
    };
  }

  factory VoiceReminderSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const VoiceReminderSettings();
    return VoiceReminderSettings(
      enabled: json['enabled'] as bool? ?? true,
      languageCode: json['languageCode'] as String? ?? 'en-IN',
      speechRate: ((json['speechRate'] as num?)?.toDouble() ?? 0.48)
          .clamp(0.25, 0.85),
      volume: ((json['volume'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      allowBirthdays: json['allowBirthdays'] as bool? ?? true,
      allowAnniversaries: json['allowAnniversaries'] as bool? ?? true,
      allowSpecialDates: json['allowSpecialDates'] as bool? ?? true,
      allowUpcomingReminders: json['allowUpcomingReminders'] as bool? ?? true,
      playWhenBackground: json['playWhenBackground'] as bool? ?? true,
      playWhenLocked: json['playWhenLocked'] as bool? ?? true,
      rimmiHandsFreeEnabled: json['rimmiHandsFreeEnabled'] as bool? ?? false,
      rimmiBackgroundWakeEnabled:
          json['rimmiBackgroundWakeEnabled'] as bool? ?? false,
    );
  }
}
