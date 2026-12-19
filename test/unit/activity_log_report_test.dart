import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/settings/domain/activity_log_report.dart';

void main() {
  test('report has header details and entries oldest first', () {
    final text = buildActivityLogReport(
      entries: [
        LogLine(DateTime(2026, 12, 12, 9, 22, 27), 'location_fired',
            'Entered "Brookshire\'s": notification shown.'),
        LogLine(DateTime(2026, 12, 12, 7, 40, 10), 'error', 'Could not speak'),
      ],
      details: {'App': '1.0.0 (2)', 'Platform': 'iOS'},
      now: DateTime(2026, 12, 12, 10, 0, 0),
    );
    expect(text, contains('App: 1.0.0 (2)'));
    expect(text, contains('2 entries'));
    final first = text.indexOf('2026-12-12 07:40:10  [error]');
    final second = text.indexOf('2026-12-12 09:22:27  [location_fired]');
    expect(first, greaterThan(0));
    expect(second, greaterThan(first));
  });
}
