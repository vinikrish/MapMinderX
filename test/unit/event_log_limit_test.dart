import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';

void main() {
  test('activity log keeps the newest 500 entries', () async {
    final db = AppDatabase(NativeDatabase.memory());
    for (var i = 0; i < 520; i++) {
      await db.logEvent('test', 'entry $i');
    }
    final rows = await db.allEvents();
    expect(rows, hasLength(500));
    expect(rows.first.message, 'entry 20');
    expect(rows.last.message, 'entry 519');
    await db.close();
  });
}
