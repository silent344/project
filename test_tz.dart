import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tz.initializeTimeZones();
  try {
    tz.getLocation('Asia/Calcutta');
    print('Asia/Calcutta found');
  } catch (e) {
    print('Asia/Calcutta ERROR: $e');
  }
}
