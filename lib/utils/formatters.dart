import 'package:intl/intl.dart';

String formatMoney(double v, {String currency = 'USD', bool sign = false}) {
  final f = NumberFormat.simpleCurrency(name: currency);
  final s = f.format(v.abs());
  if (!sign) return s;
  if (v == 0) return s;
  return v < 0 ? '−$s' : '+$s';
}

String formatCompactMoney(double v, {String currency = 'USD'}) {
  final f = NumberFormat.compactSimpleCurrency(name: currency);
  return f.format(v);
}

String formatDateShort(DateTime d) => DateFormat.MMMd().format(d);
String formatDayHeader(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(d.year, d.month, d.day);
  final diff = today.difference(that).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7 && diff > 0) return DateFormat.EEEE().format(d);
  return DateFormat.yMMMMd().format(d);
}

String formatMonth(DateTime d) => DateFormat.yMMMM().format(d);
