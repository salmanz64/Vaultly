import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:vaultly/core/utils/app_date.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en_IN', null);
    await initializeDateFormatting('en_US', null);
    Intl.defaultLocale = 'en_IN';
  });

  test('formats Indian locale labels without locale-data exceptions', () {
    final date = DateTime(2026, 12, 12, 15, 30);
    expect(AppDate.monthLabel(date), 'December 2026');
    expect(AppDate.shortMonthLabel(date), 'Dec');
    expect(AppDate.dayLabel(date), contains('12 Dec'));
    expect(AppDate.fullDayLabel(date), contains('12 December 2026'));
    expect(AppDate.budgetPeriodKey(date), '2026-12');
  });

  test('week start is Monday', () {
    // 12 Dec 2026 is a Saturday.
    final start = AppDate.weekStart(DateTime(2026, 12, 12));
    expect(start.weekday, DateTime.monday);
    expect(start.day, 7);
  });
}
