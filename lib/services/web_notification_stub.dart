class WebNotificationHelper {
  static Future<bool> requestPermission() async => true;
  static Future<bool> isPermissionGranted() async => true;
  static void playChime() {}
  static Future<bool> showNotification(String title, String body, [String? icon]) async => true;
  static Future<bool> scheduleNotification(int seconds, String title, String body, [String? icon]) async => true;
  static void setOnNotificationTriggered(void Function(String title, String body) callback) {}
}
