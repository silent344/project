import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tz.initializeTimeZones();
  try {
    tz.getLocation('GMT+05:30');
    print('GMT+05:30 found');
  } catch (e) {
    print('ERROR: $e');
  }
}
