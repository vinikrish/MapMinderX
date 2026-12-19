/// Lays out place reminders that fire at about the same time (e.g. two shops
/// in one mall) so they are announced one after another, oldest place first,
/// instead of all at once.
library;

/// One announcement (a spoken reminder or a chime notification).
class Announcement {
  const Announcement({
    required this.id,
    required this.startAt,
    required this.duration,
    this.placeCreatedAt,
  });

  final String id;

  /// When it plays. Ignored for the new announcement passed to the planner.
  final DateTime startAt;
  final Duration duration;

  /// When the place was created; older places go first. Null sorts last.
  final DateTime? placeCreatedAt;

  DateTime get endAt => startAt.add(duration);
}

/// How long to wait before the first announcement, so that a second place
/// firing at nearly the same moment can be put in order before anything plays.
const Duration kAnnouncementGatherWindow = Duration(milliseconds: 1500);

/// Silence between two announcements.
const Duration kAnnouncementGap = Duration(milliseconds: 800);

/// Announcements starting this soon are treated as already playing.
const Duration _lockAhead = Duration(milliseconds: 500);

/// New start times for every announcement that has not started yet,
/// including [newItem]. Already started (or imminent) ones keep their slot.
Map<String, DateTime> layoutAnnouncements({
  required List<Announcement> existing,
  required Announcement newItem,
  required DateTime now,
  Duration gather = kAnnouncementGatherWindow,
  Duration gap = kAnnouncementGap,
}) {
  final lock = now.add(_lockAhead);
  final fixed = <Announcement>[];
  final pending = <Announcement>[];
  for (final a in existing) {
    if (a.id == newItem.id) continue; // replaced by the new one
    (a.startAt.isAfter(lock) ? pending : fixed).add(a);
  }
  pending.add(newItem);
  pending.sort((a, b) {
    final ca = a.placeCreatedAt, cb = b.placeCreatedAt;
    if (ca != null && cb != null && ca != cb) return ca.compareTo(cb);
    if (ca == null && cb != null) return 1;
    if (ca != null && cb == null) return -1;
    return a.id.compareTo(b.id);
  });

  var cursor = now.add(gather);
  for (final f in fixed) {
    final free = f.endAt.add(gap);
    if (free.isAfter(cursor)) cursor = free;
  }
  final result = <String, DateTime>{};
  for (final p in pending) {
    // iOS schedules notifications to the whole second (it drops fractions),
    // so start on a whole second; otherwise a sound could start early.
    final start = ceilToSecond(cursor);
    result[p.id] = start;
    cursor = start.add(p.duration).add(gap);
  }
  return result;
}

/// [t] rounded up to the next whole second (unchanged if already whole).
DateTime ceilToSecond(DateTime t) {
  final ms = t.millisecondsSinceEpoch;
  final rem = ms % 1000;
  return rem == 0
      ? t
      : DateTime.fromMillisecondsSinceEpoch(ms - rem + 1000, isUtc: t.isUtc);
}

/// Orders reminder ids that arrived in the same event: oldest place first.
List<String> orderByPlaceAge(
    List<String> ids, DateTime? Function(String id) createdAt) {
  final sorted = [...ids];
  sorted.sort((a, b) {
    final ca = createdAt(a), cb = createdAt(b);
    if (ca != null && cb != null && ca != cb) return ca.compareTo(cb);
    if (ca == null && cb != null) return 1;
    if (ca != null && cb == null) return -1;
    return 0;
  });
  return sorted;
}
