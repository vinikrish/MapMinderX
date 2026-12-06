import 'package:cloud_firestore/cloud_firestore.dart';

/// Predefined tag choices shown in the entry form.
const kDefaultTags = [
  'Shopping',
  'Birding',
  'Photography',
  'Travel',
  'Personal',
  'Other',
];

/// Immutable model representing a saved map entry.
class Entry {
  const Entry({
    required this.id,
    required this.ownerId,
    required this.title,
    this.notes = '',
    required this.latitude,
    required this.longitude,
    this.locationName,
    this.tags = const [],
    this.photoUrls = const [],
    required this.createdAt,
    required this.updatedAt,
    this.archived = false,
    this.deletedAt,
  });

  final String id;
  final String ownerId;
  final String title;
  final String notes;
  final double latitude;
  final double longitude;
  final String? locationName;
  final List<String> tags;
  final List<String> photoUrls;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool archived;
  final DateTime? deletedAt;

  Entry copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? notes,
    double? latitude,
    double? longitude,
    String? locationName,
    List<String>? tags,
    List<String>? photoUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? archived,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    bool clearLocationName = false,
  }) {
    return Entry(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName:
          clearLocationName ? null : (locationName ?? this.locationName),
      tags: tags ?? this.tags,
      photoUrls: photoUrls ?? this.photoUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      archived: archived ?? this.archived,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  /// Deserialises from a Firestore [DocumentSnapshot].
  /// All fields are read defensively to handle missing / null values.
  factory Entry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? {};

    DateTime toDateTime(Object? value, DateTime fallback) {
      if (value is Timestamp) return value.toDate();
      return fallback;
    }

    final now = DateTime.now();

    return Entry(
      id: snapshot.id,
      ownerId: (data['ownerId'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      notes: (data['notes'] as String?) ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      locationName: data['locationName'] as String?,
      tags: List<String>.from((data['tags'] as List<dynamic>?) ?? []),
      photoUrls:
          List<String>.from((data['photoUrls'] as List<dynamic>?) ?? []),
      createdAt: toDateTime(data['createdAt'], now),
      updatedAt: toDateTime(data['updatedAt'], now),
      archived: (data['archived'] as bool?) ?? false,
      deletedAt: data['deletedAt'] != null
          ? toDateTime(data['deletedAt'], now)
          : null,
    );
  }

  /// Serialises to a Firestore-compatible map.
  Map<String, Object?> toFirestore() {
    return {
      'ownerId': ownerId,
      'title': title,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
      'tags': tags,
      'photoUrls': photoUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'archived': archived,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Entry && other.id == id && other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(id, updatedAt);

  @override
  String toString() =>
      'Entry(id: $id, title: $title, lat: $latitude, lng: $longitude)';
}
