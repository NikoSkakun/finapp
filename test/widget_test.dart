import 'package:finapp/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatMoney basics', () {
    expect(formatMoney(0), isNotEmpty);
    expect(formatMoney(12.5).contains('12.50'), isTrue);
    final signed = formatMoney(-12.5, sign: true);
    expect(signed.startsWith('−'), isTrue);
  });

  test('formatMonth returns non-empty', () {
    expect(formatMonth(DateTime(2026, 5, 24)), isNotEmpty);
  });

  test('day header — today', () {
    expect(formatDayHeader(DateTime.now()), 'Today');
  });
}
