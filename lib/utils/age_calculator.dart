class UpcomingBirthdayInfo {
  final DateTime nextBirthdayDate;
  final int daysRemaining;
  final int turningAge;
  final bool isToday;

  const UpcomingBirthdayInfo({
    required this.nextBirthdayDate,
    required this.daysRemaining,
    required this.turningAge,
    required this.isToday,
  });
}

class UpcomingSpecialDateInfo {
  final DateTime nextOccurrenceDate;
  final int daysRemaining;
  final int yearsElapsed;
  final bool isToday;

  const UpcomingSpecialDateInfo({
    required this.nextOccurrenceDate,
    required this.daysRemaining,
    required this.yearsElapsed,
    required this.isToday,
  });
}

class AgeCalculator {
  /// Calculates the exact current age based on [dob] and [asOfDate] (defaults to today).
  /// Accurately checks year, month, and day, including Feb 29 leap-year edge cases.
  static int calculateAge(DateTime dob, [DateTime? asOfDate]) {
    final now = asOfDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final birthDate = DateTime(dob.year, dob.month, dob.day);

    if (birthDate.isAfter(today)) {
      return 0;
    }

    int age = today.year - birthDate.year;

    // In a non-leap year, a Feb 29 birthday is celebrated on Feb 28
    int birthDay = birthDate.day;
    if (birthDate.month == 2 && birthDate.day == 29 && !_isLeapYear(today.year)) {
      birthDay = 28;
    }

    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDay)) {
      age--;
    }

    return age < 0 ? 0 : age;
  }

  /// Calculates upcoming birthday details including the next birthday date,
  /// remaining days, the age they will turn, and whether the birthday is today.
  static UpcomingBirthdayInfo calculateUpcomingBirthday(DateTime dob, [DateTime? asOfDate]) {
    final now = asOfDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Normalize effective birth day for Feb 29 in non-leap year
    final effectiveDay = (dob.month == 2 && dob.day == 29 && !_isLeapYear(today.year)) ? 28 : dob.day;
    
    // Check if birthday is today
    if (today.month == dob.month && today.day == effectiveDay) {
      final currentAge = calculateAge(dob, today);
      return UpcomingBirthdayInfo(
        nextBirthdayDate: today,
        daysRemaining: 0,
        turningAge: currentAge,
        isToday: true,
      );
    }

    // Determine birthday for this year safely (handling leap year Feb 29)
    DateTime thisYearBirthday = _resolveBirthdayDate(today.year, dob.month, dob.day);

    DateTime nextBirthday;
    if (thisYearBirthday.isAfter(today)) {
      nextBirthday = thisYearBirthday;
    } else {
      nextBirthday = _resolveBirthdayDate(today.year + 1, dob.month, dob.day);
    }

    final daysRemaining = nextBirthday.difference(today).inDays;
    final turningAge = calculateAge(dob, nextBirthday);

    return UpcomingBirthdayInfo(
      nextBirthdayDate: nextBirthday,
      daysRemaining: daysRemaining,
      turningAge: turningAge,
      isToday: false,
    );
  }

  /// Calculates upcoming details for a special date (anniversary, memorial, milestone).
  static UpcomingSpecialDateInfo calculateUpcomingSpecialDate(DateTime date, [DateTime? asOfDate]) {
    final now = asOfDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (today.month == date.month && today.day == date.day) {
      final years = today.year - date.year;
      return UpcomingSpecialDateInfo(
        nextOccurrenceDate: today,
        daysRemaining: 0,
        yearsElapsed: years < 0 ? 0 : years,
        isToday: true,
      );
    }

    DateTime thisYearOccurrence = _resolveBirthdayDate(today.year, date.month, date.day);
    DateTime nextOccurrence;
    if (thisYearOccurrence.isAfter(today)) {
      nextOccurrence = thisYearOccurrence;
    } else {
      nextOccurrence = _resolveBirthdayDate(today.year + 1, date.month, date.day);
    }

    final daysRemaining = nextOccurrence.difference(today).inDays;
    final yearsElapsed = nextOccurrence.year - date.year;

    return UpcomingSpecialDateInfo(
      nextOccurrenceDate: nextOccurrence,
      daysRemaining: daysRemaining,
      yearsElapsed: yearsElapsed < 0 ? 0 : yearsElapsed,
      isToday: false,
    );
  }

  /// Returns ordinal string (e.g. 1st, 2nd, 3rd, 25th)
  static String getOrdinal(int number) {
    if (number <= 0) return '';
    if (number % 100 >= 11 && number % 100 <= 13) {
      return '${number}th';
    }
    switch (number % 10) {
      case 1:
        return '${number}st';
      case 2:
        return '${number}nd';
      case 3:
        return '${number}rd';
      default:
        return '${number}th';
    }
  }

  /// Resolves a valid date for month and day in a given target year.
  /// Handles Feb 29 leap-day birthdays in non-leap years by using Feb 28.
  static DateTime _resolveBirthdayDate(int year, int month, int day) {
    if (month == 2 && day == 29 && !_isLeapYear(year)) {
      return DateTime(year, 2, 28);
    }
    return DateTime(year, month, day);
  }

  /// Checks whether a year is a leap year.
  static bool _isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }
}
