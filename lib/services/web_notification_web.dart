// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:js' as js;

class WebNotificationHelper {
  static Future<bool> requestPermission() async {
    try {
      if (js.context.hasProperty('requestWebNotificationPermission')) {
        final res = js.context.callMethod('requestWebNotificationPermission', []);
        return res == 'granted';
      }
      if (!html.Notification.supported) return false;
      final perm = await html.Notification.requestPermission();
      return perm == 'granted';
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isPermissionGranted() async {
    try {
      if (!html.Notification.supported) return false;
      return html.Notification.permission == 'granted';
    } catch (_) {
      return false;
    }
  }

  static void playChime() {
    try {
      if (js.context.hasProperty('playNotificationChime')) {
        js.context.callMethod('playNotificationChime', []);
      }
    } catch (_) {}
  }

  static final Map<String, DateTime> _recentShownNotifications = {};

  static Future<bool> showNotification(String title, String body, [String? icon]) async {
    try {
      final key = '$title|$body';
      final now = DateTime.now();
      if (_recentShownNotifications.containsKey(key) &&
          now.difference(_recentShownNotifications[key]!).inSeconds < 15) {
        return true;
      }
      _recentShownNotifications[key] = now;

      if (js.context.hasProperty('showWebNotification')) {
        final res = js.context.callMethod('showWebNotification', [
          title,
          body,
          icon ?? 'favicon.png',
        ]);
        return res == true || res == 1 || res != null;
      }
      if (!html.Notification.supported) return false;
      if (html.Notification.permission == 'granted') {
        html.Notification(
          title,
          body: body,
          icon: icon ?? 'favicon.png',
        );
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> scheduleNotification(
    int seconds,
    String title,
    String body, [
    String? icon,
  ]) async {
    try {
      if (js.context.hasProperty('scheduleWebNotification')) {
        final res = js.context.callMethod('scheduleWebNotification', [
          seconds,
          title,
          body,
          icon ?? 'favicon.png',
        ]);
        return res == true || res == 1 || res != null;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static void setOnNotificationTriggered(
    void Function(String title, String body) callback,
  ) {
    try {
      js.context['onDobNotificationTriggered'] = (dynamic title, dynamic body) {
        callback(title?.toString() ?? '', body?.toString() ?? '');
      };
    } catch (_) {}
  }
}
