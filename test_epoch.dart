import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tz.initializeTimeZones();
  
  DateTime localTime = DateTime(2026, 8, 29, 12, 9);
  tz.TZDateTime tzTime = tz.TZDateTime.from(localTime.toUtc(), tz.UTC);
  
  print('Local epoch: ${localTime.millisecondsSinceEpoch}');
  print('TZ epoch: ${tzTime.millisecondsSinceEpoch}');
}
