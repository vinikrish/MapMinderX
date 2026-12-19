import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Offline index of ALL enabled location reminders.
///
/// This is the source of truth for the background geofence handler, which
/// cannot reach Firestore. Each row carries everything needed to show the
/// notification and to apply the cooldown.
class LocationReminderIndex extends Table {
  TextColumn get reminderId => text()();
  TextColumn get entryId => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  RealColumn get radiusMeters => real()();

  /// Minimum seconds between two notifications of this reminder.
  IntColumn get cooldownSeconds =>
      integer().withDefault(const Constant(1800))();

  /// Last time this reminder produced a notification (cooldown reference).
  DateTimeColumn get lastTriggeredAt => dateTime().nullable()();

  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  /// Where Map Minder believes the user is for this place: 'inside',
  /// 'outside', or null (unknown). Used to ignore "entered" events when the
  /// user never really left (GPS jumps, especially indoors at night).
  TextColumn get presence => text().nullable()();
  DateTimeColumn get presenceChangedAt => dateTime().nullable()();

  /// When the place was created. Reminders that fire together are announced
  /// oldest place first.
  DateTimeColumn get entryCreatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {reminderId};
}

/// Geofences currently registered with the OS (diagnostics).
class ActiveGeofences extends Table {
  TextColumn get geofenceId => text()();
  TextColumn get entryId => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  RealColumn get radiusMeters => real()();
  DateTimeColumn get registeredAt => dateTime()();

  @override
  Set<Column> get primaryKey => {geofenceId};
}

/// Queued offline entry mutations to be synced with Cloud Firestore.
class PendingEntrySync extends Table {
  TextColumn get entryId => text()();
  TextColumn get mutationType => text()(); // 'CREATE', 'UPDATE', 'DELETE'
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {entryId, mutationType};
}

/// iOS: place reminders waiting for their turn to be announced, so that
/// reminders firing together play one after another instead of at once.
class AnnouncementQueue extends Table {
  TextColumn get reminderId => text()();
  TextColumn get entryId => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get sound => text().nullable()();
  TextColumn get style => text()();
  DateTimeColumn get entryCreatedAt => dateTime().nullable()();
  /// Milliseconds since epoch (Drift stores DateTime in whole seconds).
  IntColumn get startAtMs => integer()();
  IntColumn get durationMs => integer()();

  @override
  Set<Column> get primaryKey => {reminderId};
}

/// Diagnostic log of reminder activity (shown in Settings).
class ReminderEventLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get occurredAt => dateTime()();

  /// e.g. 'location_fired', 'location_suppressed', 'geofence_sync', 'error'.
  TextColumn get kind => text()();
  TextColumn get reminderId => text().nullable()();
  TextColumn get message => text()();
}

@DriftDatabase(
  tables: [
    LocationReminderIndex,
    ActiveGeofences,
    PendingEntrySync,
    ReminderEventLogs,
    AnnouncementQueue,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Every table here is a rebuildable local cache, so upgrading simply
        // recreates the schema. (Reminders themselves live in Firestore.)
        onUpgrade: (m, from, to) async {
          if (from >= 2 && from <= 3) {
            // Keep cooldowns and the activity log; just add what is new.
            if (from < 3) {
              await m.addColumn(
                  locationReminderIndex, locationReminderIndex.presence);
              await m.addColumn(locationReminderIndex,
                  locationReminderIndex.presenceChangedAt);
            }
            await m.addColumn(
                locationReminderIndex, locationReminderIndex.entryCreatedAt);
            await m.createTable(announcementQueue);
            return;
          }
          for (final table in allTables.toList().reversed) {
            await m.deleteTable(table.actualTableName);
          }
          await m.createAll();
        },
      );

  // ── location reminder index ────────────────────────────────────────────────

  Future<List<LocationReminderIndexData>> enabledLocationReminders() {
    return (select(locationReminderIndex)
          ..where((t) => t.enabled.equals(true)))
        .get();
  }

  Future<LocationReminderIndexData?> locationReminderById(String reminderId) {
    return (select(locationReminderIndex)
          ..where((t) => t.reminderId.equals(reminderId)))
        .getSingleOrNull();
  }

  /// Makes the index equal to [rows]: upserts every row and deletes rows that
  /// are no longer wanted. `lastTriggeredAt` of existing rows is preserved so
  /// that syncing never resets a running cooldown.
  Future<void> replaceLocationIndex(
    List<LocationReminderIndexCompanion> rows,
  ) async {
    await transaction(() async {
      final keepIds = rows.map((r) => r.reminderId.value).toSet();
      await (delete(locationReminderIndex)
            ..where((t) => t.reminderId.isNotIn(keepIds)))
          .go();
      for (final row in rows) {
        await into(locationReminderIndex).insertOnConflictUpdate(row);
      }
    });
  }

  Future<void> clearLocationIndex() => delete(locationReminderIndex).go();

  Future<void> markLocationTriggered(String reminderId, DateTime at) {
    return (update(locationReminderIndex)
          ..where((t) => t.reminderId.equals(reminderId)))
        .write(LocationReminderIndexCompanion(lastTriggeredAt: Value(at)));
  }

  /// Records whether the user is inside or outside a place.
  Future<void> setPresence(String reminderId, String presence, DateTime at) {
    return (update(locationReminderIndex)
          ..where((t) => t.reminderId.equals(reminderId)))
        .write(LocationReminderIndexCompanion(
      presence: Value(presence),
      presenceChangedAt: Value(at),
    ));
  }

  // ── announcement queue (iOS) ───────────────────────────────────────────────

  Future<List<AnnouncementQueueData>> announcements() =>
      select(announcementQueue).get();

  Future<void> putAnnouncement(AnnouncementQueueCompanion row) =>
      into(announcementQueue).insertOnConflictUpdate(row);

  Future<void> deleteAnnouncementsEndedBefore(DateTime t) async {
    final rows = await announcements();
    for (final r in rows) {
      if (r.startAtMs + r.durationMs < t.millisecondsSinceEpoch) {
        await (delete(announcementQueue)
              ..where((x) => x.reminderId.equals(r.reminderId)))
            .go();
      }
    }
  }

  // ── event log ──────────────────────────────────────────────────────────────

  Future<void> logEvent(String kind, String message,
      {String? reminderId, DateTime? occurredAt}) async {
    await into(reminderEventLogs).insert(
      ReminderEventLogsCompanion.insert(
        occurredAt: occurredAt ?? DateTime.now(),
        kind: kind,
        message: message,
        reminderId: Value(reminderId),
      ),
    );
    // Keep the log small.
    await customStatement(
      'DELETE FROM reminder_event_logs WHERE id NOT IN '
      '(SELECT id FROM reminder_event_logs ORDER BY id DESC LIMIT 500)',
    );
  }

  Stream<List<ReminderEventLog>> watchRecentEvents({int limit = 100}) {
    return (select(reminderEventLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .watch();
  }

  Future<void> clearEvents() => delete(reminderEventLogs).go();

  /// When an event of [kind] for [reminderId] was last logged, or null.
  Future<DateTime?> lastEventAt(String kind, String reminderId) async {
    final row = await (select(reminderEventLogs)
          ..where((t) => t.kind.equals(kind) & t.reminderId.equals(reminderId))
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .getSingleOrNull();
    return row?.occurredAt;
  }

  /// Every stored entry (at most 500), for exporting.
  Future<List<ReminderEventLog>> allEvents() =>
      (select(reminderEventLogs)..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'mapminder.sqlite'));
    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        // The app and the background geofence handler open the same file from
        // different isolates: WAL + a busy timeout avoids "database is locked".
        db.execute('PRAGMA journal_mode=WAL;');
        db.execute('PRAGMA busy_timeout=5000;');
      },
    );
  });
}
