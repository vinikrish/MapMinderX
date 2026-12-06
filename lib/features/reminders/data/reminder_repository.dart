import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/reminder.dart';

abstract class ReminderRepository {
  /// Streams every reminder owned by [userId].
  Stream<List<Reminder>> watchReminders(String userId);

  /// Creates or replaces a reminder (deterministic id, so never duplicates).
  Future<void> upsert(Reminder reminder);

  /// Deletes one reminder.
  Future<void> delete(String reminderId);

  /// Deletes all reminders of a place (used when the place is deleted).
  Future<void> deleteForEntry(String entryId, String userId);
}

class FirestoreReminderRepository implements ReminderRepository {
  FirestoreReminderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Reminder> get _collection =>
      _firestore.collection('reminders').withConverter<Reminder>(
            fromFirestore: Reminder.fromFirestore,
            toFirestore: (reminder, _) => reminder.toFirestore(),
          );

  @override
  Stream<List<Reminder>> watchReminders(String userId) {
    // Equality-only query: served by Firestore's automatic index.
    return _collection
        .where('ownerId', isEqualTo: userId)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  @override
  Future<void> upsert(Reminder reminder) async {
    await _collection.doc(reminder.id).set(reminder);
  }

  @override
  Future<void> delete(String reminderId) async {
    await _collection.doc(reminderId).delete();
  }

  @override
  Future<void> deleteForEntry(String entryId, String userId) async {
    final batch = _firestore.batch();
    for (final type in ReminderType.values) {
      batch.delete(
          _firestore.collection('reminders').doc(Reminder.idFor(entryId, type)));
    }
    await batch.commit();
  }
}
