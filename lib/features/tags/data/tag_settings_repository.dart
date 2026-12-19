import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/tag_settings.dart';

/// Stores tag colors and custom tags in `users/{uid}` (owner-only by the
/// Firestore rules), so they are the same on every device of the account.
class TagSettingsRepository {
  TagSettingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('users').doc(uid);

  Stream<TagSettings> watch(String uid) =>
      _doc(uid).snapshots().map((s) => TagSettings.fromMap(s.data()));

  Future<void> setColor(String uid, String tag, int argb) =>
      _doc(uid).set({
        'tagColors': {tag: argb},
      }, SetOptions(merge: true));

  Future<void> addCustomTag(String uid, String tag, int argb) =>
      _doc(uid).set({
        'customTags': FieldValue.arrayUnion([tag]),
        'tagColors': {tag: argb},
      }, SetOptions(merge: true));

  /// Removes the tag from the list. Places that use it keep the tag text.
  Future<void> removeCustomTag(String uid, String tag) =>
      _doc(uid).set({
        'customTags': FieldValue.arrayRemove([tag]),
        'tagColors': {tag: FieldValue.delete()},
      }, SetOptions(merge: true));
}
