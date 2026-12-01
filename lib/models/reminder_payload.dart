import 'dart:convert';
import 'special_date.dart';

class ReminderNotificationPayload {
  final String type; // 'reminder' | 'snooze' | 'test'
  final String memberId;
  final String memberName;
  final String relation;
  final String specialDateId;
  final String occasionTitle;
  final SpecialDateType occasionType;
  final int daysBefore;
  final int ageOrYears;
  final String notifTitle;
  final String notifBody;
  final String voiceScript;
  final String triggerKey;
  final int notificationId;

  const ReminderNotificationPayload({
    this.type = 'reminder',
    required this.memberId,
    required this.memberName,
    required this.relation,
    required this.specialDateId,
    required this.occasionTitle,
    required this.occasionType,
    required this.daysBefore,
    this.ageOrYears = 0,
    required this.notifTitle,
    required this.notifBody,
    required this.voiceScript,
    required this.triggerKey,
    this.notificationId = 0,
  });

  bool get isSnoozeEligible => memberName.isNotEmpty;

  String toJsonString() {
    return jsonEncode({
      'type': type,
      'memberId': memberId,
      'memberName': memberName,
      'relation': relation,
      'specialDateId': specialDateId,
      'occasionTitle': occasionTitle,
      'occasionType': occasionType.name,
      'daysBefore': daysBefore,
      'ageOrYears': ageOrYears,
      'notifTitle': notifTitle,
      'notifBody': notifBody,
      'voiceScript': voiceScript,
      'triggerKey': triggerKey,
      'notificationId': notificationId,
    });
  }

  ReminderNotificationPayload copyWith({
    String? type,
    String? notifTitle,
    String? notifBody,
    String? voiceScript,
    String? triggerKey,
    int? notificationId,
  }) {
    return ReminderNotificationPayload(
      type: type ?? this.type,
      memberId: memberId,
      memberName: memberName,
      relation: relation,
      specialDateId: specialDateId,
      occasionTitle: occasionTitle,
      occasionType: occasionType,
      daysBefore: daysBefore,
      ageOrYears: ageOrYears,
      notifTitle: notifTitle ?? this.notifTitle,
      notifBody: notifBody ?? this.notifBody,
      voiceScript: voiceScript ?? this.voiceScript,
      triggerKey: triggerKey ?? this.triggerKey,
      notificationId: notificationId ?? this.notificationId,
    );
  }

  static ReminderNotificationPayload? fromPayload(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ReminderNotificationPayload(
          type: decoded['type']?.toString() ?? 'reminder',
          memberId: decoded['memberId']?.toString() ?? '',
          memberName: decoded['memberName']?.toString() ?? 'Someone Special',
          relation: decoded['relation']?.toString() ?? '',
          specialDateId: decoded['specialDateId']?.toString() ?? '',
          occasionTitle: decoded['occasionTitle']?.toString() ?? 'Special Day',
          occasionType:
              SpecialDateType.fromString(decoded['occasionType']?.toString()),
          daysBefore: (decoded['daysBefore'] as num?)?.toInt() ?? 0,
          ageOrYears: (decoded['ageOrYears'] as num?)?.toInt() ?? 0,
          notifTitle: decoded['notifTitle']?.toString() ?? 'Special Reminder',
          notifBody: decoded['notifBody']?.toString() ?? '',
          voiceScript: decoded['voiceScript']?.toString() ?? '',
          triggerKey: decoded['triggerKey']?.toString() ?? '',
          notificationId: (decoded['notificationId'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {
      // Fallback for legacy 'title|||body|||memberId' payload format
      final parts = raw.split('|||');
      if (parts.length >= 2) {
        final title = parts[0];
        final body = parts[1];
        final memberId = parts.length >= 3 ? parts[2] : '';
        return ReminderNotificationPayload(
          type: 'reminder',
          memberId: memberId,
          memberName: '',
          relation: '',
          specialDateId: '',
          occasionTitle: 'Special Day',
          occasionType: SpecialDateType.other,
          daysBefore: 0,
          notifTitle: title,
          notifBody: body,
          voiceScript: body,
          triggerKey: 'legacy_${title.hashCode}',
        );
      }
    }
    return null;
  }
}
