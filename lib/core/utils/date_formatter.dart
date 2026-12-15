import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static String toKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime fromKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return DateTime.now();
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? DateTime.now().month,
      int.tryParse(parts[2]) ?? DateTime.now().day,
    );
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String shortWeekday(DateTime date, String localeCode) {
    return DateFormat.E(localeCode).format(date);
  }

  static String monthDay(DateTime date, String localeCode) {
    return DateFormat.MMMd(localeCode).format(date);
  }
}
