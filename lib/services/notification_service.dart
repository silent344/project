import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/family_member.dart';
import '../models/special_date.dart';
import '../utils/age_calculator.dart';
import '../widgets/celebration_notification_banner.dart';
import 'web_notification_helper.dart';

abstract class INotificationService {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<bool> areNotificationsEnabled();
  Future<bool> requestExactAlarmsPermission();

  Future<void> scheduleSpecialDateNotification(FamilyMember member, SpecialDate specialDate);
  Future<void> syncAllNotifications(List<FamilyMember> members);
  Future<void> cancelMemberNotifications(String memberId);
  Future<void> cancelAllNotifications();
  Future<String?> showTestNotification({String? title, String? body});
  Future<String?> scheduleTestNotificationInSeconds(int seconds, {String? title, String? body});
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

  static const String channelId = 'family_reminders_alarm_channel_v8';
  static const String channelName = 'Reminders & Alarms';
  static const String channelDescription =
      'Sound alerts and exact reminders for family birthdays, anniversaries, and special events';

  /// Resolves the actual local timezone safely, handling Indian/OEM anomalies
  tz.Location _resolveLocation([String? identifier]) {
    if (identifier != null && identifier.trim().isNotEmpty) {
      final id = identifier.trim();
      try {
        return tz.getLocation(id);
      } catch (_) {}

      if (id.contains('Calcutta') || id.contains('5:30') || id == 'IST') {
        try {
          return tz.getLocation('Asia/Kolkata');
        } catch (_) {}
      }
    }

    final deviceOffset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == deviceOffset.inMilliseconds) {
        return location;
      }
    }

    try {
      return tz.getLocation('Asia/Kolkata');
    } catch (_) {
      try {
        return tz.local;
      } catch (_) {
        return tz.UTC;
      }
    }
  }

  tz.Location _getLocation() {
    try {
      return tz.local;
    } catch (_) {
      return _resolveLocation();
    }
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    try {
      tz.initializeTimeZones();

      try {
        final timeZone = await FlutterTimezone.getLocalTimezone();
        final resolved = _resolveLocation(timeZone.identifier);
        tz.setLocalLocation(resolved);
        debugPrint('Timezone initialized to: ${resolved.name}');
      } catch (e) {
        final fallback = _resolveLocation();
        tz.setLocalLocation(fallback);
        debugPrint('Timezone fallback to: ${fallback.name}');
      }

      // Use dedicated notification small icon from res/drawable
      const androidSettings = AndroidInitializationSettings('ic_notification');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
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
          _handleNotificationPayload(response.payload);
        },
      );

      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _handleNotificationPayload(
            launchDetails?.notificationResponse?.payload);
      }

      // Create high-importance Android channel with sound and vibration
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        // Delete stale/muted channels
        try {
          await androidImplementation.deleteNotificationChannel('family_reminders_channel_v6');
          await androidImplementation.deleteNotificationChannel('dob_reminders_channel_v2');
          await androidImplementation.deleteNotificationChannel('dob_reminders_channel');
        } catch (_) {}

        final vibrationPattern = Int64List.fromList([0, 500, 250, 500]);

        await androidImplementation.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            vibrationPattern: vibrationPattern,
            enableLights: true,
            showBadge: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing notification service: $e');
      _isInitialized = true;
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (kIsWeb) return await WebNotificationHelper.isPermissionGranted();
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        return (await androidImplementation.areNotificationsEnabled()) ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    if (kIsWeb) return true;
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        final granted = await androidImplementation.requestExactAlarmsPermission();
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb) return await WebNotificationHelper.requestPermission();

    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        final notifGranted =
            await androidImplementation.requestNotificationsPermission();
        try {
          await androidImplementation.requestExactAlarmsPermission();
        } catch (_) {}
        final enabled = await androidImplementation.areNotificationsEnabled();
        return enabled ?? notifGranted ?? true;
      }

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

  void _handleNotificationPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final parts = payload.split('|||');
      if (parts.length >= 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          CelebrationBanner.showGlobal(
            title: parts[0],
            body: parts[1],
          );
        });
      }
    } catch (_) {}
  }

  tz.TZDateTime _computeScheduledTime(
    tz.Location loc,
    DateTime baseDate,
    int daysBefore,
    int hour,
    int minute,
  ) {
    final now = DateTime.now();
    final targetDay = baseDate.subtract(Duration(days: daysBefore));

    var targetDateTime = DateTime(
      targetDay.year,
      targetDay.month,
      targetDay.day,
      hour,
      minute,
      0,
    );

    final isSameDay = targetDay.year == now.year &&
        targetDay.month == now.month &&
        targetDay.day == now.day;

    if (isSameDay && now.hour == hour && now.minute == minute) {
      // Current minute target: trigger immediately (5 seconds buffer)
      targetDateTime = now.add(const Duration(seconds: 5));
    } else if (targetDateTime.isBefore(now)) {
      final nextYearTarget = DateTime(baseDate.year + 1, baseDate.month, baseDate.day);
      final nextYearDay = nextYearTarget.subtract(Duration(days: daysBefore));
      targetDateTime = DateTime(
        nextYearDay.year,
        nextYearDay.month,
        nextYearDay.day,
        hour,
        minute,
        0,
      );
    }

    return tz.TZDateTime.from(targetDateTime, loc);
  }

  Future<void> _scheduleWithFallback(
    int id,
    String title,
    String body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails,
    String payload,
  ) async {
    if (kIsWeb) return;
    try {
      // 1. AndroidScheduleMode.alarmClock (Highest priority in Android OS: exact to the second, wakes device)
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      debugPrint('Scheduled alarm [$id] at $scheduledDate (alarmClock)');
    } catch (e) {
      debugPrint('AlarmClock scheduling note: $e, trying exactAllowWhileIdle');
      try {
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
        debugPrint('Scheduled alarm [$id] at $scheduledDate (exactAllowWhileIdle)');
      } catch (e2) {
        debugPrint('Exact alarm denied or rich failed, falling back: $e2');
        final basicAndroid = AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          icon: 'ic_notification',
          audioAttributesUsage: AudioAttributesUsage.alarm,
          category: AndroidNotificationCategory.alarm,
        );
        final fallbackDetails = NotificationDetails(android: basicAndroid);
        try {
          await _notificationsPlugin.zonedSchedule(
            id,
            title,
            body,
            scheduledDate,
            fallbackDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: payload,
          );
        } catch (_) {
          try {
            await _notificationsPlugin.zonedSchedule(
              id,
              title,
              body,
              scheduledDate,
              fallbackDetails,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: payload,
            );
          } catch (_) {}
        }
      }
    }
  }

  @override
  Future<void> scheduleSpecialDateNotification(
    FamilyMember member,
    SpecialDate specialDate,
  ) async {
    if (kIsWeb) {
      try {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final info = AgeCalculator.calculateUpcomingSpecialDate(specialDate.date, today);
        final nextOccurrence = info.nextOccurrenceDate;
        final settings = specialDate.reminderSettings;

        final targetDay = settings.isCustom
            ? nextOccurrence.subtract(Duration(days: settings.customDaysBefore))
            : nextOccurrence;
        final targetHour = settings.isCustom ? settings.customHour : 9;
        final targetMinute = settings.isCustom ? settings.customMinute : 0;

        DateTime targetTime = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          targetHour,
          targetMinute,
        );

        final isTodayTarget = targetDay.year == now.year &&
            targetDay.month == now.month &&
            targetDay.day == now.day;

        // If today and within current minute, trigger immediately!
        if (isTodayTarget && now.hour == targetHour && now.minute == targetMinute) {
          final title = '🎉 ${member.name}\'s ${specialDate.title} Today!';
          final body = "Today is ${member.name}'s ${specialDate.title}! Don't forget to celebrate and send your warm wishes. 💖";
          await WebNotificationHelper.showNotification(title, body);
          CelebrationBanner.showGlobal(title: title, body: body);
          return;
        }

        if (targetTime.isBefore(now)) {
          final nextYearOccurrence = DateTime(nextOccurrence.year + 1, nextOccurrence.month, nextOccurrence.day);
          final nextYearDay = settings.isCustom
              ? nextYearOccurrence.subtract(Duration(days: settings.customDaysBefore))
              : nextYearOccurrence;
          targetTime = DateTime(
            nextYearDay.year,
            nextYearDay.month,
            nextYearDay.day,
            targetHour,
            targetMinute,
          );
        }

        final diffSeconds = targetTime.difference(now).inSeconds;
        debugPrint('Web Reminder: ${specialDate.title} for ${member.name} in $diffSeconds secs ($targetTime)');

        if (diffSeconds > 0 && diffSeconds <= 86400 * 30) {
          final isDayOf = settings.isCustom ? (settings.customDaysBefore == 0) : true;
          final title = isDayOf
              ? '🎉 ${member.name}\'s ${specialDate.title} Today!'
              : '⏰ Tomorrow is ${member.name}\'s ${specialDate.title}!';
          final body = isDayOf
              ? "Today is ${member.name}'s ${specialDate.title}! Don't forget to celebrate and send your warm wishes. 💖"
              : "Reminder: Tomorrow is ${member.name}'s special day! Get ready to celebrate. 🎈";

          await WebNotificationHelper.scheduleNotification(
            diffSeconds,
            title,
            body,
          );
        }
      } catch (e) {
        debugPrint('Web schedule special date error: $e');
      }
      return;
    }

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

      final settings = specialDate.reminderSettings;
      final isDayOf = settings.isCustom ? (settings.customDaysBefore == 0) : true;
      final notifTitle = isDayOf
          ? '🎉 ${member.name}\'s ${specialDate.title} Today!'
          : '⏰ Tomorrow is ${member.name}\'s ${specialDate.title}!';
      final notifBody = isDayOf
          ? "Today is ${member.name}'s ${specialDate.title}! Don't forget to celebrate and send your warm wishes. 💖"
          : "Reminder: Tomorrow is ${member.name}'s special day! Get ready to celebrate. 🎈";

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        icon: 'ic_notification',
        color: const Color(0xFFFF6B6B),
        largeIcon: const DrawableResourceAndroidBitmap('ic_cake'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        styleInformation: BigTextStyleInformation(
          notifBody,
          contentTitle: notifTitle,
          summaryText: 'Special Date Reminder',
        ),
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          sound: 'default',
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      if (settings.isCustom) {
        final scheduledTime = _computeScheduledTime(
          loc,
          nextDate,
          settings.customDaysBefore,
          settings.customHour,
          settings.customMinute,
        );

        final payload = '$notifTitle|||$notifBody|||${member.id}';
        await _scheduleWithFallback(
          dayOfId,
          notifTitle,
          notifBody,
          scheduledTime,
          notificationDetails,
          payload,
        );
      } else {
        if (settings.enableDayBefore) {
          final eveTime = _computeScheduledTime(loc, nextDate, 1, 20, 0);
          final eveTitle = '⏰ Tomorrow is ${member.name}\'s ${specialDate.title}!';
          final eveBody = "Reminder: Tomorrow is ${member.name}'s special day! Get ready to celebrate. 🎈";
          final eveDetails = NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              channelDescription: channelDescription,
              importance: Importance.max,
              priority: Priority.max,
              playSound: true,
              enableVibration: true,
              enableLights: true,
              icon: 'ic_notification',
              color: const Color(0xFFFF6B6B),
              largeIcon: const DrawableResourceAndroidBitmap('ic_cake'),
              audioAttributesUsage: AudioAttributesUsage.alarm,
              category: AndroidNotificationCategory.alarm,
              fullScreenIntent: true,
              styleInformation: BigTextStyleInformation(
                eveBody,
                contentTitle: eveTitle,
                summaryText: 'Special Date Reminder',
              ),
            ),
            iOS: const DarwinNotificationDetails(
              sound: 'default',
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          );

          final evePayload = '$eveTitle|||$eveBody|||${member.id}';
          await _scheduleWithFallback(
            dayBeforeId,
            eveTitle,
            eveBody,
            eveTime,
            eveDetails,
            evePayload,
          );
        }

        if (settings.enableDayOf) {
          final morningTime = _computeScheduledTime(loc, nextDate, 0, 9, 0);
          final payload = '$notifTitle|||$notifBody|||${member.id}';
          await _scheduleWithFallback(
            dayOfId,
            notifTitle,
            notifBody,
            morningTime,
            notificationDetails,
            payload,
          );
        }
      }
    } catch (e) {
      debugPrint('Error scheduling special date notification: $e');
    }
  }

  Timer? _foregroundTicker;
  final Set<String> _triggeredTodayKeys = {};
  List<FamilyMember> _cachedMembers = [];

  void _startForegroundTicker(List<FamilyMember> members) {
    _cachedMembers = List.from(members);
    _foregroundTicker?.cancel();
    _foregroundTicker = Timer.periodic(const Duration(seconds: 5), (_) {
      final now = DateTime.now();
      for (final member in _cachedMembers) {
        for (final special in member.specialDates) {
          final info = AgeCalculator.calculateUpcomingSpecialDate(
            special.date,
            DateTime(now.year, now.month, now.day),
          );
          if (info.isToday) {
            final settings = special.reminderSettings;
            final targetHour = settings.isCustom ? settings.customHour : 9;
            final targetMinute = settings.isCustom ? settings.customMinute : 0;
            final key =
                '${special.id}_${now.year}_${now.month}_${now.day}_${targetHour}_$targetMinute';

            if (now.hour == targetHour &&
                now.minute == targetMinute &&
                !_triggeredTodayKeys.contains(key)) {
              _triggeredTodayKeys.add(key);
              final title = "🎉 ${member.name}'s ${special.title} Today!";
              final body =
                  "Today is ${member.name}'s ${special.title}! Don't forget to celebrate and send your warm wishes. 💖";

              if (kIsWeb) {
                WebNotificationHelper.showNotification(title, body);
              }
              CelebrationBanner.showGlobal(title: title, body: body);
            }
          }
        }
      }
    });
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

      _startForegroundTicker(members);
    } catch (_) {}
  }

  @override
  Future<void> cancelMemberNotifications(String memberId) async {
    if (kIsWeb) return;

    try {
      final dayOfId = _getNotificationId(memberId, 0);
      final dayBeforeId = _getNotificationId(memberId, 100000);
      await _notificationsPlugin.cancel(dayOfId);
      await _notificationsPlugin.cancel(dayBeforeId);
    } catch (_) {}
  }

  @override
  Future<void> cancelAllNotifications() async {
    if (kIsWeb) return;

    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<String?> showTestNotification({String? title, String? body}) async {
    if (kIsWeb) {
      try {
        final granted = await WebNotificationHelper.isPermissionGranted();
        if (!granted) {
          await WebNotificationHelper.requestPermission();
        }
        WebNotificationHelper.showNotification(
          title ?? '🔔 DOB Reminders Active',
          body ?? 'Birthday and event notifications are working in your browser! 🎉',
        );
      } catch (_) {}
      return null;
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final notifTitle = title ?? "🎉 Rahul's Birthday Today!";
      final notifBody = body ?? "Rahul is turning 24 today! Don't forget to send warm wishes. 💖";

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        icon: 'ic_notification',
        color: const Color(0xFFFF6B6B),
        largeIcon: const DrawableResourceAndroidBitmap('ic_cake'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        styleInformation: BigTextStyleInformation(
          notifBody,
          contentTitle: notifTitle,
          summaryText: 'Special Date Reminder',
        ),
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          sound: 'default',
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      try {
        await _notificationsPlugin.show(
          999999,
          notifTitle,
          notifBody,
          notificationDetails,
        );
        return null;
      } catch (e) {
        debugPrint('Rich notification failed, trying fallback: $e');
        final basicAndroid = AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          icon: 'ic_notification',
          audioAttributesUsage: AudioAttributesUsage.alarm,
          category: AndroidNotificationCategory.alarm,
        );
        await _notificationsPlugin.show(
          999999,
          notifTitle,
          notifBody,
          NotificationDetails(android: basicAndroid),
        );
        return null;
      }
    } catch (e) {
      return e.toString();
    }
  }

  @override
  Future<String?> scheduleTestNotificationInSeconds(
    int seconds, {
    String? title,
    String? body,
  }) async {
    if (kIsWeb) {
      final notifTitle = title ?? '⏰ Alarm Test ($seconds Secs)';
      final notifBody = body ?? 'Scheduled reminder triggered right on time in your browser! 🚀';
      try {
        final granted = await WebNotificationHelper.isPermissionGranted();
        if (!granted) {
          await WebNotificationHelper.requestPermission();
        }
      } catch (_) {}

      // Schedule exact notification via Web Worker & Service Worker (survives tab minimization)
      await WebNotificationHelper.scheduleNotification(
        seconds,
        notifTitle,
        notifBody,
      );
      return null;
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final now = DateTime.now();
      final loc = _getLocation();
      final scheduled = tz.TZDateTime.from(now.add(Duration(seconds: seconds)), loc);

      final testTitle = title ?? "🎉 Rahul's Birthday (10s Test)";
      final testBody = body ?? "Rahul is turning 24 today! Don't forget to celebrate and send wishes. 💖";

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        icon: 'ic_notification',
        color: const Color(0xFFFF6B6B),
        largeIcon: const DrawableResourceAndroidBitmap('ic_cake'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        styleInformation: BigTextStyleInformation(
          testBody,
          contentTitle: testTitle,
          summaryText: 'Special Date Reminder',
        ),
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          sound: 'default',
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      try {
        await _notificationsPlugin.cancel(888888);
      } catch (_) {}

      // 1. Primary: System AlarmManager
      final testPayload = '$testTitle|||$testBody';
      await _scheduleWithFallback(
        888888,
        testTitle,
        testBody,
        scheduled,
        notificationDetails,
        testPayload,
      );

      // 2. Dual Fallback: Fires if app is active in foreground
      Timer(Duration(seconds: seconds), () async {
        try {
          await _notificationsPlugin.show(
            888888,
            testTitle,
            testBody,
            notificationDetails,
          );
        } catch (_) {}
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
