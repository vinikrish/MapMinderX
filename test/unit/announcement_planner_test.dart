import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/geofence/domain/announcement_planner.dart';

void main() {
  final now = DateTime(2026, 12, 11, 12, 9, 58);
  const fourSec = Duration(seconds: 4);

  Announcement a(String id, {DateTime? created, DateTime? start, Duration? d}) =>
      Announcement(
        id: id,
        startAt: start ?? now,
        duration: d ?? fourSec,
        placeCreatedAt: created,
      );

  test('first announcement waits the gather window', () {
    final r = layoutAnnouncements(
        existing: const [], newItem: a('walmart', created: DateTime(2026, 11)), now: now);
    expect(r['walmart'], ceilToSecond(now.add(kAnnouncementGatherWindow)));
  });

  test('Walmart and Chipotle at the same second: older place first, no overlap', () {
    // Walmart (created Nov) fired first; Chipotle (created Dec) right after.
    final first = layoutAnnouncements(
        existing: const [],
        newItem: a('walmart', created: DateTime(2026, 11, 20)),
        now: now);
    final second = layoutAnnouncements(
      existing: [a('walmart', created: DateTime(2026, 11, 20), start: first['walmart'])],
      newItem: a('chipotle', created: DateTime(2026, 12, 11)),
      now: now.add(const Duration(milliseconds: 50)),
    );
    expect(second['walmart']!.isBefore(second['chipotle']!), isTrue);
    // Never overlapping, and starting on whole seconds.
    expect(second['chipotle']!.difference(second['walmart']!) >=
        fourSec + kAnnouncementGap, isTrue);
    expect(second['chipotle']!.millisecond, 0);
  });

  test('an older place arriving second is moved ahead', () {
    final first = layoutAnnouncements(
        existing: const [],
        newItem: a('chipotle', created: DateTime(2026, 12, 11)),
        now: now);
    final second = layoutAnnouncements(
      existing: [a('chipotle', created: DateTime(2026, 12, 11), start: first['chipotle'])],
      newItem: a('walmart', created: DateTime(2026, 11, 20)),
      now: now.add(const Duration(milliseconds: 50)),
    );
    expect(second['walmart']!.isBefore(second['chipotle']!), isTrue);
  });

  test('one that is already playing keeps its slot; the new one waits', () {
    final playing = a('walmart',
        created: DateTime(2026, 12, 11), start: now.subtract(const Duration(seconds: 1)));
    final r = layoutAnnouncements(
        existing: [playing],
        newItem: a('target', created: DateTime(2026, 1, 1)), // older, but too late
        now: now);
    expect(r.containsKey('walmart'), isFalse);
    expect(r['target'], ceilToSecond(playing.endAt.add(kAnnouncementGap)));
  });

  test('long finished announcements do not delay new ones', () {
    final old = a('x', start: now.subtract(const Duration(minutes: 5)));
    final r = layoutAnnouncements(existing: [old], newItem: a('y'), now: now);
    expect(r['y'], ceilToSecond(now.add(kAnnouncementGatherWindow)));
  });

  test('ceilToSecond', () {
    expect(ceilToSecond(DateTime(2026, 1, 1, 0, 0, 1, 1)), DateTime(2026, 1, 1, 0, 0, 2));
    expect(ceilToSecond(DateTime(2026, 1, 1, 0, 0, 1)), DateTime(2026, 1, 1, 0, 0, 1));
  });

  test('orderByPlaceAge sorts oldest first, unknown last', () {
    final created = {
      'b': DateTime(2026, 12, 1),
      'a': DateTime(2026, 11, 1),
      'c': null,
    };
    expect(orderByPlaceAge(['c', 'b', 'a'], (id) => created[id]), ['a', 'b', 'c']);
  });
}
