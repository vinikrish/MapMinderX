import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/reminders/domain/reminder_texts.dart';

void main() {
  test('counts like reminders do: spaces and line breaks collapsed', () {
    expect(reminderNotesLength('  Buy   milk\n\neggs  '), 'Buy milk eggs'.length);
    expect(reminderNotesLength(''), 0);
  });

  test('notes over the limit are cut in reminders', () {
    final long = 'a' * (kReminderNotesMaxChars + 30);
    expect(reminderNotesLength(long), kReminderNotesMaxChars + 30);
    final body = timeReminderBody(long);
    expect(body.length, kReminderNotesMaxChars);
    expect(body.endsWith('…'), isTrue);
  });

  test('notes at the limit are kept whole', () {
    final exact = 'b' * kReminderNotesMaxChars;
    expect(timeReminderBody(exact), exact);
  });
}
