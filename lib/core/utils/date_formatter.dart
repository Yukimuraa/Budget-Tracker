import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static final DateFormat _fullDate = DateFormat('EEEE, MMM d, y');
  static final DateFormat _shortDate = DateFormat('MMM d, y');
  static final DateFormat _monthYear = DateFormat('MMMM y');
  static final DateFormat _dayMonth = DateFormat('MMM d');

  static String fullDate(DateTime date) => _fullDate.format(date);
  static String shortDate(DateTime date) => _shortDate.format(date);
  static String monthYear(DateTime date) => _monthYear.format(date);
  static String dayMonth(DateTime date) => _dayMonth.format(date);
}
