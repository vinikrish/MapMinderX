import 'package:spoken_alert/spoken_alert.dart';

import '../../../core/database/app_database.dart';

/// Activity log kind for native background work (Android background check,
/// iOS background relaunch).
const String kBackgroundLogKind = 'background';

/// Copies notes written by native background code into the activity log.
/// Never throws.
Future<void> importBackgroundNotes(AppDatabase db,
    {SpokenAlert plugin = const SpokenAlert()}) async {
  try {
    final notes = await plugin.takeBackgroundNotes();
    for (final n in notes) {
      if (n.text.isEmpty) continue;
      await db.logEvent(kBackgroundLogKind, n.text,
          occurredAt: n.at.millisecondsSinceEpoch > 0 ? n.at : null);
    }
  } catch (_) {}
}
