import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/family_member.dart';
import '../models/reminder_payload.dart';
import '../models/special_date.dart';
import '../utils/age_calculator.dart';
import '../widgets/celebration_notification_banner.dart';
import 'voice_assistant_service.dart';
import 'voice_script_generator.dart';
import 'web_notification_helper.dart';

class SmartReminderActionEvent {
  final String actionId; // 'tap' | 'action_speak' | 'action_wish' | 'action_snooze'
  final ReminderNotificationPayload payload;

  const SmartReminderActionEvent({
    required this.actionId,
    required this.payload,
  });
}

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (response.actionId == 'action_snooze') {
    try {
      final payload = ReminderNotificationPayload.fromPayload(response.payload);
      if (payload != null) {
        await NotificationService().initialize();
        await NotificationService().snoozeReminder(
          payload,
          const Duration(minutes: 15),
          scheduleNativeVoice: false,
        );
      }
    } catch (_) {}
  }
}

abstract class INotificationService {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<bool> areNotificationsEnabled();
  Future<bool> requestExactAlarmsPermission();

  Future<void> scheduleSpecialDateNotification(
    FamilyMember member,
    SpecialDate specialDate,
  );
  Future<void> syncAllNotifications(List<FamilyMember> members);
  Future<void> cancelMemberNotifications(
    String memberId, {
    List<String> specialDateIds = const [],
  });
  Future<void> cancelAllNotifications();
  Future<void> snoozeReminder(
    ReminderNotificationPayload payload,
    Duration delay, {
    bool scheduleNativeVoice = true,
  });
  Future<String?> showTestNotification({
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  });
  Future<String?> scheduleTestNotificationInSeconds(
    int seconds, {
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  });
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

  final StreamController<SmartReminderActionEvent> _actionController =
      StreamController<SmartReminderActionEvent>.broadcast();

  Stream<SmartReminderActionEvent> get actionStream => _actionController.stream;
  SmartReminderActionEvent? _pendingLaunchAction;

  SmartReminderActionEvent? consumePendingLaunchAction() {
    final action = _pendingLaunchAction;
    _pendingLaunchAction = null;
    return action;
  }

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
          debugPrint(
            'Notification clicked: action=${response.actionId}, payload=${response.payload}',
          );
          _handleNotificationResponse(response, isColdLaunch: false);
        },
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true &&
          launchDetails?.notificationResponse != null) {
        _handleNotificationResponse(
          launchDetails!.notificationResponse!,
          isColdLaunch: true,
        );
      }

      // Create high-importance Android channel with sound and vibration
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        try {
          await androidImplementation
              .deleteNotificationChannel('family_reminders_channel_v6');
          await androidImplementation
              .deleteNotificationChannel('dob_reminders_channel_v2');
          await androidImplementation
              .deleteNotificationChannel('dob_reminders_channel');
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

  void _handleNotificationResponse(
    NotificationResponse response, {
    required bool isColdLaunch,
  }) {
    final payload = ReminderNotificationPayload.fromPayload(response.payload);
    if (payload == null) return;

    final actionId = (response.actionId != null && response.actionId!.isNotEmpty)
        ? response.actionId!
        : 'tap';

    if (actionId == 'action_snooze') {
      snoozeReminder(payload, const Duration(minutes: 15));
      CelebrationBanner.showGlobal(
        title: '⏰ Reminder Snoozed',
        body: "We'll remind you again about ${payload.memberName} in 15 minutes.",
      );
      return;
    }

    final event = SmartReminderActionEvent(
      actionId: actionId,
      payload: payload,
    );

    if (isColdLaunch) {
      _pendingLaunchAction = event;
    }

    _actionController.add(event);

    if (actionId == 'action_speak' && payload.voiceScript.isNotEmpty) {
      VoiceAssistantService().speakAnnouncement(
        payload.voiceScript,
        force: true,
      );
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
        final granted =
            await androidImplementation.requestExactAlarmsPermission();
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
      // Current minute target: trigger cleanly in 5 seconds
      targetDateTime = now.add(const Duration(seconds: 5));
    } else if (targetDateTime.isBefore(now)) {
      final nextYearTarget =
          DateTime(baseDate.year + 1, baseDate.month, baseDate.day);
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

  List<AndroidNotificationAction> _buildNotificationActions(
    SpecialDateType type,
  ) {
    final String wishLabel;
    switch (type) {
      case SpecialDateType.birthday:
        wishLabel = '🎂 Birthday Wish';
        break;
      case SpecialDateType.anniversary:
      case SpecialDateType.marriage:
        wishLabel = '💍 Anniversary Wish';
        break;
      case SpecialDateType.death:
      case SpecialDateType.other:
        wishLabel = '📋 View Details';
        break;
    }

    return [
      const AndroidNotificationAction(
        'action_speak',
        '🔊 Play Voice',
        showsUserInterface: true,
        cancelNotification: false,
      ),
      AndroidNotificationAction(
        'action_wish',
        wishLabel,
        showsUserInterface: true,
        cancelNotification: true,
      ),
      const AndroidNotificationAction(
        'action_snooze',
        '⏰ Remind Later',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ];
  }

  NotificationDetails _buildNotificationDetails({
    required String title,
    required String body,
    required SpecialDateType occasionType,
    bool includeActions = true,
  }) {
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
      actions: includeActions ? _buildNotificationActions(occasionType) : null,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'Special Remainder Assistant',
      ),
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(
        sound: 'default',
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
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
        debugPrint(
          'Scheduled alarm [$id] at $scheduledDate (exactAllowWhileIdle)',
        );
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

  List<Map<String, dynamic>> _collectNativeVoiceAlarms(
    FamilyMember member,
    SpecialDate specialDate,
  ) {
    final alarms = <Map<String, dynamic>>[];
    final voiceService = VoiceAssistantService();
    final voiceSettings = voiceService.currentSettings;
    final info = AgeCalculator.calculateUpcomingSpecialDate(specialDate.date);
    final nextDate = info.nextOccurrenceDate;
    final ageOrYears = specialDate.type == SpecialDateType.birthday
        ? AgeCalculator.calculateUpcomingBirthday(specialDate.date).turningAge
        : info.yearsElapsed;
    final loc = _getLocation();
    final settings = specialDate.reminderSettings;

    void addAlarm({
      required int offset,
      required int daysBefore,
      required int hour,
      required int minute,
    }) {
      if (!voiceSettings.shouldSpeakFor(specialDate.type, daysBefore: daysBefore)) {
        return;
      }
      final scheduledTime = _computeScheduledTime(
        loc,
        nextDate,
        daysBefore,
        hour,
        minute,
      );
      final speechText = VoiceScriptGenerator.generateVoiceAnnouncement(
        member: member,
        specialDate: specialDate,
        daysBefore: daysBefore,
        languageCode: voiceSettings.languageCode,
        referenceTime: DateTime(
          scheduledTime.year,
          scheduledTime.month,
          scheduledTime.day,
          hour,
          minute,
        ),
        ageOrYears: ageOrYears,
      );
      final dedupeKey =
          '${specialDate.id}_${scheduledTime.year}_${scheduledTime.month}_${scheduledTime.day}_${hour}_${minute}_$daysBefore';

      alarms.add({
        'id': _getNotificationId(specialDate.id, offset),
        'triggerAtEpochMs': scheduledTime.millisecondsSinceEpoch,
        'speechText': speechText,
        'occasionType': specialDate.type.name,
        'daysBefore': daysBefore,
        'dedupeKey': dedupeKey,
        'baseMonth': specialDate.date.month,
        'baseDay': specialDate.date.day,
        'targetHour': hour,
        'targetMinute': minute,
      });
    }

    if (settings.isCustom) {
      addAlarm(
        offset: 200000,
        daysBefore: settings.customDaysBefore,
        hour: settings.customHour,
        minute: settings.customMinute,
      );
    } else {
      if (settings.enableDayBefore) {
        addAlarm(
          offset: 300000,
          daysBefore: 1,
          hour: 20,
          minute: 0,
        );
      }
      if (settings.enableDayOf) {
        addAlarm(
          offset: 200000,
          daysBefore: 0,
          hour: 9,
          minute: 0,
        );
      }
    }

    return alarms;
  }

  @override
  Future<void> scheduleSpecialDateNotification(
    FamilyMember member,
    SpecialDate specialDate,
  ) async {
    final voiceSettings = VoiceAssistantService().currentSettings;

    if (kIsWeb) {
      try {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final info =
            AgeCalculator.calculateUpcomingSpecialDate(specialDate.date, today);
        final nextOccurrence = info.nextOccurrenceDate;
        final settings = specialDate.reminderSettings;

        final daysBefore = settings.isCustom ? settings.customDaysBefore : 0;
        final targetDay =
            nextOccurrence.subtract(Duration(days: daysBefore));
        final targetHour = settings.isCustom ? settings.customHour : 9;
        final targetMinute = settings.isCustom ? settings.customMinute : 0;

        DateTime targetTime = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          targetHour,
          targetMinute,
        );

        final ageOrYears = specialDate.type == SpecialDateType.birthday
            ? AgeCalculator.calculateUpcomingBirthday(specialDate.date).turningAge
            : info.yearsElapsed;
        final content = VoiceScriptGenerator.generateNotificationContent(
          member: member,
          specialDate: specialDate,
          daysBefore: daysBefore,
          ageOrYears: ageOrYears,
        );
        final voiceText = VoiceScriptGenerator.generateVoiceAnnouncement(
          member: member,
          specialDate: specialDate,
          daysBefore: daysBefore,
          languageCode: voiceSettings.languageCode,
          referenceTime: targetTime,
          ageOrYears: ageOrYears,
        );
        final dedupeKey =
            '${specialDate.id}_${targetTime.year}_${targetTime.month}_${targetTime.day}_${targetHour}_${targetMinute}_$daysBefore';

        final isTodayTarget = targetDay.year == now.year &&
            targetDay.month == now.month &&
            targetDay.day == now.day;

        if (isTodayTarget &&
            now.hour == targetHour &&
            now.minute == targetMinute &&
            !_triggeredTodayKeys.contains(dedupeKey)) {
          _triggeredTodayKeys.add(dedupeKey);
          await WebNotificationHelper.showNotification(
            content.title,
            content.body,
          );
          final payload = ReminderNotificationPayload(
            memberId: member.id,
            memberName: member.name,
            relation: member.relation,
            specialDateId: specialDate.id,
            occasionTitle: specialDate.title,
            occasionType: specialDate.type,
            daysBefore: daysBefore,
            ageOrYears: ageOrYears,
            notifTitle: content.title,
            notifBody: content.body,
            voiceScript: voiceText,
            triggerKey: dedupeKey,
          );
          CelebrationBanner.showGlobal(
            title: content.title,
            body: content.body,
            onTap: () => _actionController.add(
              SmartReminderActionEvent(actionId: 'tap', payload: payload),
            ),
          );
          if (voiceSettings.shouldSpeakFor(
            specialDate.type,
            daysBefore: daysBefore,
          )) {
            VoiceAssistantService().speakAnnouncement(
              voiceText,
              settings: voiceSettings,
              dedupeKey: dedupeKey,
            );
          }
          return;
        }

        if (targetTime.isBefore(now)) {
          final nextYearOccurrence = DateTime(
            nextOccurrence.year + 1,
            nextOccurrence.month,
            nextOccurrence.day,
          );
          final nextYearDay =
              nextYearOccurrence.subtract(Duration(days: daysBefore));
          targetTime = DateTime(
            nextYearDay.year,
            nextYearDay.month,
            nextYearDay.day,
            targetHour,
            targetMinute,
          );
        }

        final diffSeconds = targetTime.difference(now).inSeconds;
        if (diffSeconds > 0 && diffSeconds <= 86400 * 30) {
          await WebNotificationHelper.scheduleNotification(
            diffSeconds,
            content.title,
            content.body,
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
      final ageOrYears = specialDate.type == SpecialDateType.birthday
          ? AgeCalculator.calculateUpcomingBirthday(specialDate.date).turningAge
          : info.yearsElapsed;
      final loc = _getLocation();
      final settings = specialDate.reminderSettings;

      Future<void> scheduleSlot({
        required int notifId,
        required int daysBefore,
        required int hour,
        required int minute,
      }) async {
        final scheduledTime = _computeScheduledTime(
          loc,
          nextDate,
          daysBefore,
          hour,
          minute,
        );
        final content = VoiceScriptGenerator.generateNotificationContent(
          member: member,
          specialDate: specialDate,
          daysBefore: daysBefore,
          ageOrYears: ageOrYears,
        );
        final voiceScript = VoiceScriptGenerator.generateVoiceAnnouncement(
          member: member,
          specialDate: specialDate,
          daysBefore: daysBefore,
          languageCode: voiceSettings.languageCode,
          referenceTime: DateTime(
            scheduledTime.year,
            scheduledTime.month,
            scheduledTime.day,
            hour,
            minute,
          ),
          ageOrYears: ageOrYears,
        );
        final dedupeKey =
            '${specialDate.id}_${scheduledTime.year}_${scheduledTime.month}_${scheduledTime.day}_${hour}_${minute}_$daysBefore';

        final payload = ReminderNotificationPayload(
          type: 'reminder',
          memberId: member.id,
          memberName: member.name,
          relation: member.relation,
          specialDateId: specialDate.id,
          occasionTitle: specialDate.title,
          occasionType: specialDate.type,
          daysBefore: daysBefore,
          ageOrYears: ageOrYears,
          notifTitle: content.title,
          notifBody: content.body,
          voiceScript: voiceScript,
          triggerKey: dedupeKey,
          notificationId: notifId,
        );

        final details = _buildNotificationDetails(
          title: content.title,
          body: content.body,
          occasionType: specialDate.type,
        );

        await _scheduleWithFallback(
          notifId,
          content.title,
          content.body,
          scheduledTime,
          details,
          payload.toJsonString(),
        );
      }

      if (settings.isCustom) {
        await scheduleSlot(
          notifId: dayOfId,
          daysBefore: settings.customDaysBefore,
          hour: settings.customHour,
          minute: settings.customMinute,
        );
      } else {
        if (settings.enableDayBefore) {
          await scheduleSlot(
            notifId: dayBeforeId,
            daysBefore: 1,
            hour: 20,
            minute: 0,
          );
        }
        if (settings.enableDayOf) {
          await scheduleSlot(
            notifId: dayOfId,
            daysBefore: 0,
            hour: 9,
            minute: 0,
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
    _foregroundTicker = Timer.periodic(const Duration(seconds: 4), (_) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final voiceSettings = VoiceAssistantService().currentSettings;

      for (final member in _cachedMembers) {
        for (final special in member.specialDates) {
          final info = AgeCalculator.calculateUpcomingSpecialDate(
            special.date,
            today,
          );
          final ageOrYears = special.type == SpecialDateType.birthday
              ? AgeCalculator.calculateUpcomingBirthday(special.date, today)
                  .turningAge
              : info.yearsElapsed;
          final settings = special.reminderSettings;

          final candidateSlots =
              <({int daysBefore, int hour, int minute})>[];
          if (settings.isCustom) {
            candidateSlots.add((
              daysBefore: settings.customDaysBefore,
              hour: settings.customHour,
              minute: settings.customMinute,
            ));
          } else {
            if (settings.enableDayBefore) {
              candidateSlots.add((daysBefore: 1, hour: 20, minute: 0));
            }
            if (settings.enableDayOf) {
              candidateSlots.add((daysBefore: 0, hour: 9, minute: 0));
            }
          }

          for (final slot in candidateSlots) {
            if (info.daysRemaining != slot.daysBefore) continue;
            if (now.hour != slot.hour || now.minute != slot.minute) continue;

            final dedupeKey =
                '${special.id}_${now.year}_${now.month}_${now.day}_${slot.hour}_${slot.minute}_${slot.daysBefore}';

            if (_triggeredTodayKeys.contains(dedupeKey)) continue;
            _triggeredTodayKeys.add(dedupeKey);

            final content = VoiceScriptGenerator.generateNotificationContent(
              member: member,
              specialDate: special,
              daysBefore: slot.daysBefore,
              ageOrYears: ageOrYears,
            );
            final voiceText = VoiceScriptGenerator.generateVoiceAnnouncement(
              member: member,
              specialDate: special,
              daysBefore: slot.daysBefore,
              languageCode: voiceSettings.languageCode,
              referenceTime: now,
              ageOrYears: ageOrYears,
            );

            final payload = ReminderNotificationPayload(
              type: 'reminder',
              memberId: member.id,
              memberName: member.name,
              relation: member.relation,
              specialDateId: special.id,
              occasionTitle: special.title,
              occasionType: special.type,
              daysBefore: slot.daysBefore,
              ageOrYears: ageOrYears,
              notifTitle: content.title,
              notifBody: content.body,
              voiceScript: voiceText,
              triggerKey: dedupeKey,
            );

            if (kIsWeb) {
              WebNotificationHelper.showNotification(
                content.title,
                content.body,
              );
            }

            CelebrationBanner.showGlobal(
              title: content.title,
              body: content.body,
              onTap: () => _actionController.add(
                SmartReminderActionEvent(actionId: 'tap', payload: payload),
              ),
            );

            if (voiceSettings.shouldSpeakFor(
              special.type,
              daysBefore: slot.daysBefore,
            )) {
              VoiceAssistantService().speakAnnouncement(
                voiceText,
                settings: voiceSettings,
                dedupeKey: dedupeKey,
                initialDelay: const Duration(milliseconds: 1400),
              );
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

      final nativeAlarms = <Map<String, dynamic>>[];

      for (final member in members) {
        for (final special in member.specialDates) {
          await scheduleSpecialDateNotification(member, special);
          nativeAlarms.addAll(_collectNativeVoiceAlarms(member, special));
        }
      }

      await VoiceAssistantService().syncNativeVoiceAlarms(
        nativeAlarms,
        VoiceAssistantService().currentSettings,
      );

      _startForegroundTicker(members);
    } catch (_) {}
  }

  @override
  Future<void> cancelMemberNotifications(
    String memberId, {
    List<String> specialDateIds = const [],
  }) async {
    if (kIsWeb) return;

    try {
      final idsToCancel = <int>{
        _getNotificationId(memberId, 0),
        _getNotificationId(memberId, 100000),
      };
      for (final sdId in specialDateIds) {
        idsToCancel.add(_getNotificationId(sdId, 0));
        idsToCancel.add(_getNotificationId(sdId, 100000));
      }
      for (final id in idsToCancel) {
        await _notificationsPlugin.cancel(id);
      }
    } catch (_) {}
  }

  @override
  Future<void> cancelAllNotifications() async {
    if (kIsWeb) return;

    try {
      await _notificationsPlugin.cancelAll();
      await VoiceAssistantService().cancelAllNativeVoiceAlarms();
    } catch (_) {}
  }

  @override
  Future<void> snoozeReminder(
    ReminderNotificationPayload payload,
    Duration delay, {
    bool scheduleNativeVoice = true,
  }) async {
    final now = DateTime.now();
    final target = now.add(delay);
    final snoozeId = _getNotificationId(
      '${payload.specialDateId}_${payload.memberId}_snooze',
      500000,
    );
    final snoozeDedupeKey =
        'snooze_${payload.specialDateId}_${target.millisecondsSinceEpoch}';

    final snoozedPayload = payload.copyWith(
      type: 'snooze',
      triggerKey: snoozeDedupeKey,
      notificationId: snoozeId,
    );

    if (kIsWeb) {
      await WebNotificationHelper.scheduleNotification(
        delay.inSeconds,
        payload.notifTitle,
        payload.notifBody,
      );
      return;
    }

    try {
      if (!_isInitialized) await initialize();
      final loc = _getLocation();
      final scheduled = tz.TZDateTime.from(target, loc);
      final details = _buildNotificationDetails(
        title: payload.notifTitle,
        body: payload.notifBody,
        occasionType: payload.occasionType,
      );

      await _scheduleWithFallback(
        snoozeId,
        payload.notifTitle,
        payload.notifBody,
        scheduled,
        details,
        snoozedPayload.toJsonString(),
      );

      if (scheduleNativeVoice && payload.voiceScript.isNotEmpty) {
        await VoiceAssistantService().scheduleNativeSnoozeVoiceAlarm(
          id: snoozeId + 700000,
          triggerAtEpochMs: target.millisecondsSinceEpoch,
          speechText: payload.voiceScript,
          occasionType: payload.occasionType.name,
          daysBefore: payload.daysBefore,
          dedupeKey: snoozeDedupeKey,
        );
      }
    } catch (e) {
      debugPrint('Snooze schedule error: $e');
    }
  }

  @override
  Future<String?> showTestNotification({
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  }) async {
    final voiceSettings = VoiceAssistantService().currentSettings;
    final sampleVoice =
        VoiceScriptGenerator.sampleAnnouncement(voiceSettings.languageCode);

    final effectivePayload = customPayload ??
        ReminderNotificationPayload(
          type: 'test',
          memberId: 'sample_rahul',
          memberName: 'Rahul',
          relation: 'Friend',
          specialDateId: 'sample_bday',
          occasionTitle: 'Birthday',
          occasionType: SpecialDateType.birthday,
          daysBefore: 0,
          ageOrYears: 24,
          notifTitle: title ?? "🎉 Rahul's Birthday Today!",
          notifBody: body ??
              "Rahul turns 24 today! Tap to hear or send a birthday wish. 💖",
          voiceScript: sampleVoice,
          triggerKey: 'instant_test_${DateTime.now().millisecondsSinceEpoch}',
          notificationId: 999999,
        );

    if (kIsWeb) {
      try {
        final granted = await WebNotificationHelper.isPermissionGranted();
        if (!granted) {
          await WebNotificationHelper.requestPermission();
        }
        WebNotificationHelper.showNotification(
          effectivePayload.notifTitle,
          effectivePayload.notifBody,
        );
      } catch (_) {}
      if (voiceSettings.shouldSpeakFor(effectivePayload.occasionType)) {
        VoiceAssistantService().speakAnnouncement(
          effectivePayload.voiceScript,
          settings: voiceSettings,
          dedupeKey: effectivePayload.triggerKey,
        );
      }
      return null;
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final details = _buildNotificationDetails(
        title: effectivePayload.notifTitle,
        body: effectivePayload.notifBody,
        occasionType: effectivePayload.occasionType,
      );

      try {
        await _notificationsPlugin.show(
          999999,
          effectivePayload.notifTitle,
          effectivePayload.notifBody,
          details,
          payload: effectivePayload.toJsonString(),
        );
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
          effectivePayload.notifTitle,
          effectivePayload.notifBody,
          NotificationDetails(android: basicAndroid),
          payload: effectivePayload.toJsonString(),
        );
      }

      if (voiceSettings.shouldSpeakFor(effectivePayload.occasionType)) {
        VoiceAssistantService().speakAnnouncement(
          effectivePayload.voiceScript,
          settings: voiceSettings,
          dedupeKey: effectivePayload.triggerKey,
          initialDelay: const Duration(milliseconds: 1200),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  @override
  Future<String?> scheduleTestNotificationInSeconds(
    int seconds, {
    String? title,
    String? body,
    ReminderNotificationPayload? customPayload,
  }) async {
    final voiceSettings = VoiceAssistantService().currentSettings;
    final sampleVoice =
        VoiceScriptGenerator.sampleAnnouncement(voiceSettings.languageCode);

    final dedupeKey = 'test_alarm_${DateTime.now().millisecondsSinceEpoch}';
    final effectivePayload = customPayload ??
        ReminderNotificationPayload(
          type: 'test',
          memberId: 'sample_rahul',
          memberName: 'Rahul',
          relation: 'Friend',
          specialDateId: 'sample_bday',
          occasionTitle: 'Birthday',
          occasionType: SpecialDateType.birthday,
          daysBefore: 0,
          ageOrYears: 24,
          notifTitle: title ?? "🎉 Rahul's Birthday (10s Test)",
          notifBody: body ??
              "Rahul is turning 24 today! Tap to open Smart Voice Assistant. 💖",
          voiceScript: sampleVoice,
          triggerKey: dedupeKey,
          notificationId: 888888,
        );

    if (kIsWeb) {
      try {
        final granted = await WebNotificationHelper.isPermissionGranted();
        if (!granted) {
          await WebNotificationHelper.requestPermission();
        }
      } catch (_) {}

      await WebNotificationHelper.scheduleNotification(
        seconds,
        effectivePayload.notifTitle,
        effectivePayload.notifBody,
      );

      Timer(Duration(seconds: seconds), () {
        if (voiceSettings.shouldSpeakFor(effectivePayload.occasionType)) {
          VoiceAssistantService().speakAnnouncement(
            effectivePayload.voiceScript,
            settings: voiceSettings,
            dedupeKey: effectivePayload.triggerKey,
          );
        }
      });
      return null;
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final now = DateTime.now();
      final target = now.add(Duration(seconds: seconds));
      final loc = _getLocation();
      final scheduled = tz.TZDateTime.from(target, loc);

      final details = _buildNotificationDetails(
        title: effectivePayload.notifTitle,
        body: effectivePayload.notifBody,
        occasionType: effectivePayload.occasionType,
      );

      try {
        await _notificationsPlugin.cancel(888888);
      } catch (_) {}

      await _scheduleWithFallback(
        888888,
        effectivePayload.notifTitle,
        effectivePayload.notifBody,
        scheduled,
        details,
        effectivePayload.toJsonString(),
      );

      // Schedule native background voice alarm for the exact same time
      if (voiceSettings.shouldSpeakFor(effectivePayload.occasionType)) {
        await VoiceAssistantService().scheduleNativeSnoozeVoiceAlarm(
          id: 888999,
          triggerAtEpochMs: target.millisecondsSinceEpoch,
          speechText: effectivePayload.voiceScript,
          occasionType: effectivePayload.occasionType.name,
          daysBefore: 0,
          dedupeKey: dedupeKey,
        );
      }

      // Foreground voice & assistant trigger when app stays open
      Timer(Duration(seconds: seconds), () {
        if (voiceSettings.shouldSpeakFor(effectivePayload.occasionType)) {
          VoiceAssistantService().speakAnnouncement(
            effectivePayload.voiceScript,
            settings: voiceSettings,
            dedupeKey: dedupeKey,
            initialDelay: const Duration(milliseconds: 1400),
          );
        }
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
