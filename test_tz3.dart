import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tz.initializeTimeZones();
  
  // User wants 12:09 local time
  DateTime localTime = DateTime(2026, 8, 29, 12, 9);
  
  // Convert to UTC
  DateTime utcTime = localTime.toUtc();
  
  // Create TZDateTime in UTC location
  tz.TZDateTime tzTime = tz.TZDateTime.from(utcTime, tz.UTC);
  
  print('Local: $localTime');
  print('UTC: $utcTime');
  print('TZTime: $tzTime');
}
