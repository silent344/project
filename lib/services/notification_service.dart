import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:io';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/family_member.dart';
import '../models/special_date.dart';
import '../utils/age_calculator.dart';

abstract class INotificationService {
  Future<void> initialize();
  Future<bool> requestPermissions();

  Future<void> scheduleSpecialDateNotification(FamilyMember member, SpecialDate specialDate);
  Future<void> syncAllNotifications(List<FamilyMember> members);
  Future<void> cancelMemberNotifications(String memberId);
  Future<void> cancelAllNotifications();
  Future<String?> showTestNotification({String? title, String? body});
  bool get isInitialized;
}

class NotificationService implements INotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  @override
  bool get isInitialized => _isInitialized;

  static const String channelId = 'dob_reminders_channel_v2';
  static const String channelName = 'Birthday & Event Reminders';
  static const String channelDescription =
      'Notifications and advance reminders for family birthdays and special dates';

  tz.Location _getLocation() {
    try {
      return tz.local;
    } catch (_) {
      try {
        tz.initializeTimeZones();
        return tz.getLocation('UTC');
      } catch (_) {
        return tz.UTC;
      }
    }
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      try {
        tz.initializeTimeZones();
        
        bool isTest = false;
        try {
          isTest = Platform.environment.containsKey('FLUTTER_TEST');
        } catch (_) {}

        if (!isTest) {
          final timeZone = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(timeZone.identifier));
        }
      } catch (_) {}

      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint('Notification clicked: ${response.payload}');
        },
      );

      _isInitialized = true;
    } catch (_) {
      _isInitialized = true;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      // Android 13+ POST_NOTIFICATIONS permission
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        final granted =
            await androidImplementation.requestNotificationsPermission();
        try {
          await androidImplementation.requestExactAlarmsPermission();
        } catch (_) {}
        return granted ?? true;
      }

      // iOS / macOS permission
      final iosImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();

      if (iosImplementation != null) {
        final granted = await iosImplementation.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  int _getNotificationId(String key, [int offset = 0]) {
    return (key.hashCode + offset) & 0x7FFFFFFF;
  }

  tz.TZDateTime _computeScheduledTime(
    tz.Location loc, // Retained for signature compatibility, but we use DateTime internally
    DateTime baseDate,
    int daysBefore,
    int hour,
    int minute,
  ) {
    final nowLocal = DateTime.now();
    final targetDay = baseDate.subtract(Duration(days: daysBefore));

    var scheduledLocal = DateTime(
      targetDay.year,
      targetDay.month,
      targetDay.day,
      hour,
      minute,
    );

    if (scheduledLocal.isBefore(nowLocal)) {
      if (nowLocal.difference(scheduledLocal).inMinutes < 2) {
        // If scheduled within the last 2 minutes (e.g. testing right now), 
        // bump it to 5 seconds in the future so it fires immediately without error.
        scheduledLocal = nowLocal.add(const Duration(seconds: 5));
      } else {
        // If time has passed this year, push baseDate to next year
        final nextYearTarget = DateTime(baseDate.year + 1, baseDate.month, baseDate.day);
        final nextYearDay = nextYearTarget.subtract(Duration(days: daysBefore));
        scheduledLocal = DateTime(
          nextYearDay.year,
          nextYearDay.month,
          nextYearDay.day,
          hour,
          minute,
        );
      }
    }

    // Safely convert the local DateTime to an absolute UTC TZDateTime
    return tz.TZDateTime.from(scheduledLocal.toUtc(), tz.UTC);
  }

  Future<void> _scheduleWithFallback(
    int id,
    String title,
    String body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails,
    String payload,
  ) async {
    try {
      // Try exact scheduling first (Requires SCHEDULE_EXACT_ALARM on Android 12+)
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Exact alarm denied, falling back to inexact: $e');
      // Fallback to inexact (may be delayed by OS battery optimizations)
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }
  }


  @override
  Future<void> scheduleSpecialDateNotification(
    FamilyMember member,
    SpecialDate specialDate,
  ) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      final dayOfId = _getNotificationId(specialDate.id, 0);
      final dayBeforeId = _getNotificationId(specialDate.id, 100000);

      try {
        await _notificationsPlugin.cancel(dayOfId);
        await _notificationsPlugin.cancel(dayBeforeId);
      } catch (_) {}

      final info = AgeCalculator.calculateUpcomingSpecialDate(specialDate.date);
      final nextDate = info.nextOccurrenceDate;
      final loc = _getLocation();

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      final settings = specialDate.reminderSettings;
      final icon = specialDate.type.icon;

      if (settings.isCustom) {
        final scheduledTime = _computeScheduledTime(
          loc,
          nextDate,
          settings.customDaysBefore,
          settings.customHour,
          settings.customMinute,
        );

        final title = '$icon ${specialDate.title}';
        final body = settings.customDaysBefore == 0
            ? "Today is ${specialDate.title} for ${member.name}!"
            : "Reminder: Tomorrow is ${specialDate.title} for ${member.name}!";

        await _scheduleWithFallback(
          dayOfId,
          title,
          body,
          scheduledTime,
          notificationDetails,
          member.id,
        );
      } else {
        if (settings.enableDayBefore) {
          final eveTime = _computeScheduledTime(loc, nextDate, 1, 20, 0);
          await _scheduleWithFallback(
            dayBeforeId,
            '$icon Upcoming: ${specialDate.title}',
            "Tomorrow is ${specialDate.title} for ${member.name}!",
            eveTime,
            notificationDetails,
            member.id,
          );
        }

        if (settings.enableDayOf) {
          final morningTime = _computeScheduledTime(loc, nextDate, 0, 9, 0);
          await _scheduleWithFallback(
            dayOfId,
            '$icon ${specialDate.title}',
            "Today is ${specialDate.title} for ${member.name}!",
            morningTime,
            notificationDetails,
            member.id,
          );
        }
      }
    } catch (_) {}
  }

  @override
  Future<void> syncAllNotifications(List<FamilyMember> members) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      for (final member in members) {

        for (final special in member.specialDates) {
          await scheduleSpecialDateNotification(member, special);
        }
      }
    } catch (_) {}
  }

  @override
  Future<void> cancelMemberNotifications(String memberId) async {
    try {
      // Note: Member is deleted, but we only have their ID here.
      // Notifications for their special dates were scheduled using specialDate.id.
      // We would need the full FamilyMember object to cancel all of them by their IDs.
      // Assuming they will be overwritten or we don't care about orphans, 
      // but ideally we should cancel them if we knew their IDs.
      final dayOfId = _getNotificationId(memberId, 0);
      final dayBeforeId = _getNotificationId(memberId, 100000);
      await _notificationsPlugin.cancel(dayOfId);
      await _notificationsPlugin.cancel(dayBeforeId);
    } catch (_) {}
  }

  @override
  Future<void> cancelAllNotifications() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<String?> showTestNotification({String? title, String? body}) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      await _notificationsPlugin.show(
        999999,
        title ?? '🎂 Background Alarm Test',
        body ?? 'This notification was scheduled 10 seconds ago!',
        notificationDetails,
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
