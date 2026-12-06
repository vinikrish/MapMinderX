import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/entry.dart';

// ── Abstract interface ────────────────────────────────────────────────────────

abstract class EntryRepository {
  /// Streams non-deleted entries owned by [userId], newest first.
  Stream<List<Entry>> watchEntries(String userId);

  /// Persists a new entry and returns it with the Firestore-assigned ID.
  Future<Entry> createEntry(Entry entry);

  /// Overwrites an existing entry and returns the updated value.
  Future<Entry> updateEntry(Entry entry);

  /// Soft-deletes an entry by setting [deletedAt] to the server timestamp.
  Future<void> deleteEntry(String entryId, String userId);

  /// Fetches a single entry; returns null when not found or already deleted.
  Future<Entry?> getEntry(String entryId, String userId);
}

// ── Firestore implementation ──────────────────────────────────────────────────

class FirestoreEntryRepository implements EntryRepository {
  FirestoreEntryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Type-safe reference to the root `entries` collection.
  CollectionReference<Entry> get _collection =>
      _firestore.collection('entries').withConverter<Entry>(
            fromFirestore: Entry.fromFirestore,
            toFirestore: (entry, _) => entry.toFirestore(),
          );

  @override
  Stream<List<Entry>> watchEntries(String userId) {
    // Equality-only query: served by Firestore's automatic single-field
    // index, so no composite index is required. Sorting and soft-delete
    // filtering happen in memory.
    return _collection
        .where('ownerId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final entries = snapshot.docs
          .map((d) => d.data())
          .where((e) => e.deletedAt == null)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return entries;
    });
  }

  @override
  Future<Entry> createEntry(Entry entry) async {
    final now = DateTime.now();
    final toSave = entry.copyWith(
      createdAt: now,
      updatedAt: now,
    );
    final docRef = await _collection.add(toSave);
    // Return the entry with the real Firestore ID.
    return toSave.copyWith(id: docRef.id);
  }

  @override
  Future<Entry> updateEntry(Entry entry) async {
    final toSave = entry.copyWith(updatedAt: DateTime.now());
    await _collection.doc(entry.id).set(toSave);
    return toSave;
  }

  @override
  Future<void> deleteEntry(String entryId, String userId) async {
    // Verify ownership before mutating.
    final snapshot = await _collection.doc(entryId).get();
    if (!snapshot.exists) return;
    final existing = snapshot.data();
    if (existing == null || existing.ownerId != userId) return;

    await _firestore.collection('entries').doc(entryId).update({
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<Entry?> getEntry(String entryId, String userId) async {
    final snapshot = await _collection.doc(entryId).get();
    if (!snapshot.exists) return null;
    final entry = snapshot.data();
    if (entry == null || entry.ownerId != userId || entry.deletedAt != null) {
      return null;
    }
    return entry;
  }
}
