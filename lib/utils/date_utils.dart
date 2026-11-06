class AppDateFormatter {
  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Returns standard formatted date, e.g. "15 Aug 2005"
  static String formatDate(DateTime date) {
    final day = date.day.toString();
    final month = _shortMonths[date.month - 1];
    final year = date.year.toString();
    return '$day $month $year';
  }

  /// Returns full date with month name, e.g. "15 August 2005"
  static String formatFullDate(DateTime date) {
    final day = date.day.toString();
    final month = _months[date.month - 1];
    final year = date.year.toString();
    return '$day $month $year';
  }

  /// Returns day and full month, e.g. "12 September"
  static String formatDayMonth(DateTime date) {
    final day = date.day.toString();
    final month = _months[date.month - 1];
    return '$day $month';
  }

  /// Returns day and short month, e.g. "12 Sep"
  static String formatShortDayMonth(DateTime date) {
    final day = date.day.toString();
    final month = _shortMonths[date.month - 1];
    return '$day $month';
  }

  /// Returns weekday and date, e.g. "Friday, 15 Aug 2005"
  static String formatWithWeekday(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    return '$weekday, ${formatDate(date)}';
  }

  /// Returns month name (1 = January, 12 = December)
  static String getMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return _months[month - 1];
  }

  /// Returns short month name (1 = Jan, 12 = Dec)
  static String getShortMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return _shortMonths[month - 1];
  }
}
