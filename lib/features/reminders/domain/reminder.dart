import 'package:cloud_firestore/cloud_firestore.dart';

import 'repeat_rule.dart';

/// Kind of reminder. A place has at most one reminder of each kind.
enum ReminderType { location, time }

/// A reminder attached to a saved place. Immutable.
///
/// Reminder documents have a deterministic id (`<entryId>_<type>`), so saving
/// the same reminder twice can never create duplicates.
class Reminder {
  const Reminder({
    required this.id,
    required this.ownerId,
    required this.entryId,
    required this.type,
    this.enabled = true,
    this.radiusMeters,
    this.scheduledLocal,
    this.timezone,
    this.repeat = RepeatRule.none,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String entryId;
  final ReminderType type;
  final bool enabled;

  /// Location reminders only: trigger radius in meters.
  final double? radiusMeters;

  /// Time reminders only: first occurrence as a wall-clock local time.
  final DateTime? scheduledLocal;

  /// Time reminders only: IANA time zone the reminder was created in
  /// (informational; scheduling follows the device's current local time).
  final String? timezone;

  /// Time reminders only: repeat rule.
  final RepeatRule repeat;

  final DateTime createdAt;
  final DateTime updatedAt;

  static String idFor(String entryId, ReminderType type) =>
      '${entryId}_${type.name}';

  bool get isLocation => type == ReminderType.location;
  bool get isTime => type == ReminderType.time;

  Reminder copyWith({
    bool? enabled,
    double? radiusMeters,
    DateTime? scheduledLocal,
    String? timezone,
    RepeatRule? repeat,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id,
      ownerId: ownerId,
      entryId: entryId,
      type: type,
      enabled: enabled ?? this.enabled,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      scheduledLocal: scheduledLocal ?? this.scheduledLocal,
      timezone: timezone ?? this.timezone,
      repeat: repeat ?? this.repeat,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toFirestore() => {
        'ownerId': ownerId,
        'entryId': entryId,
        'type': type.name,
        'enabled': enabled,
        'radiusMeters': radiusMeters,
        'scheduledLocal': scheduledLocal?.toIso8601String(),
        'timezone': timezone,
        'repeat': repeat.toMap(),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory Reminder.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? {};
    DateTime ts(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

    final typeName = data['type'] as String?;
    return Reminder(
      id: snapshot.id,
      ownerId: (data['ownerId'] as String?) ?? '',
      entryId: (data['entryId'] as String?) ?? '',
      type: typeName == ReminderType.time.name
          ? ReminderType.time
          : ReminderType.location,
      enabled: (data['enabled'] as bool?) ?? true,
      radiusMeters: (data['radiusMeters'] as num?)?.toDouble(),
      scheduledLocal: data['scheduledLocal'] is String
          ? DateTime.tryParse(data['scheduledLocal'] as String)
          : null,
      timezone: data['timezone'] as String?,
      repeat: RepeatRule.fromMap(data['repeat'] as Map<String, dynamic>?),
      createdAt: ts(data['createdAt']),
      updatedAt: ts(data['updatedAt']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Reminder && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
