import 'dart:math' as math;

import '../../../core/database/app_database.dart';

/// iOS: places smaller than this get precise GPS tracking near arrival,
/// because iOS region monitoring often misses small areas while driving.
const double kPreciseMaxRadiusMeters = 1500;

bool needsPreciseTracking(double radiusMeters) =>
    radiusMeters < kPreciseMaxRadiusMeters;

/// The bigger "warning" area registered with iOS for a small place: enough
/// room (about 30 s at highway speed) for GPS to start before the real
/// distance is reached.
double preciseOuterRadius(double radiusMeters) =>
    math.max(radiusMeters + 800, 1200);

/// One fire reported by the native tracker.
class PreciseFire {
  const PreciseFire(
      {required this.reminderId, required this.at, required this.spoken});
  final String reminderId;
  final DateTime at;
  final bool spoken;

  static PreciseFire? fromMap(Map<String, String> m) {
    final id = m['id'];
    final ms = int.tryParse(m['atMs'] ?? '');
    if (id == null || ms == null) return null;
    return PreciseFire(
      reminderId: id,
      at: DateTime.fromMillisecondsSinceEpoch(ms),
      spoken: m['spoken'] == '1',
    );
  }
}

/// Adds the native tracker's fires to the database: cooldown, presence and
/// the activity log (with the time they happened).
Future<int> importPreciseFires(AppDatabase db, List<PreciseFire> fires) async {
  var n = 0;
  for (final f in fires) {
    final row = await db.locationReminderById(f.reminderId);
    if (row == null) continue;
    final last = row.lastTriggeredAt;
    if (last == null || f.at.isAfter(last)) {
      await db.markLocationTriggered(f.reminderId, f.at);
    }
    await db.setPresence(f.reminderId, 'inside', f.at);
    final title = row.title.isEmpty ? 'Saved place' : row.title;
    await db.logEvent(
      'location_fired',
      'Entered "$title": notification shown (precise GPS).',
      reminderId: f.reminderId,
      occurredAt: f.at,
    );
    if (f.spoken) {
      await db.logEvent(
        'location_spoken',
        'Spoke "$title" aloud (as the notification sound).',
        reminderId: f.reminderId,
        occurredAt: f.at,
      );
    }
    n++;
  }
  return n;
}
