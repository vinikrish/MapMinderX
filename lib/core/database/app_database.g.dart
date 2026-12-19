// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocationReminderIndexTable extends LocationReminderIndex
    with TableInfo<$LocationReminderIndexTable, LocationReminderIndexData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocationReminderIndexTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  @override
  late final GeneratedColumn<String> reminderId = GeneratedColumn<String>(
    'reminder_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _radiusMetersMeta = const VerificationMeta(
    'radiusMeters',
  );
  @override
  late final GeneratedColumn<double> radiusMeters = GeneratedColumn<double>(
    'radius_meters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cooldownSecondsMeta = const VerificationMeta(
    'cooldownSeconds',
  );
  @override
  late final GeneratedColumn<int> cooldownSeconds = GeneratedColumn<int>(
    'cooldown_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1800),
  );
  static const VerificationMeta _lastTriggeredAtMeta = const VerificationMeta(
    'lastTriggeredAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastTriggeredAt =
      GeneratedColumn<DateTime>(
        'last_triggered_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presenceMeta = const VerificationMeta(
    'presence',
  );
  @override
  late final GeneratedColumn<String> presence = GeneratedColumn<String>(
    'presence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _presenceChangedAtMeta = const VerificationMeta(
    'presenceChangedAt',
  );
  @override
  late final GeneratedColumn<DateTime> presenceChangedAt =
      GeneratedColumn<DateTime>(
        'presence_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _entryCreatedAtMeta = const VerificationMeta(
    'entryCreatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> entryCreatedAt =
      GeneratedColumn<DateTime>(
        'entry_created_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    reminderId,
    entryId,
    title,
    body,
    latitude,
    longitude,
    radiusMeters,
    cooldownSeconds,
    lastTriggeredAt,
    enabled,
    updatedAt,
    presence,
    presenceChangedAt,
    entryCreatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'location_reminder_index';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocationReminderIndexData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reminderIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('radius_meters')) {
      context.handle(
        _radiusMetersMeta,
        radiusMeters.isAcceptableOrUnknown(
          data['radius_meters']!,
          _radiusMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_radiusMetersMeta);
    }
    if (data.containsKey('cooldown_seconds')) {
      context.handle(
        _cooldownSecondsMeta,
        cooldownSeconds.isAcceptableOrUnknown(
          data['cooldown_seconds']!,
          _cooldownSecondsMeta,
        ),
      );
    }
    if (data.containsKey('last_triggered_at')) {
      context.handle(
        _lastTriggeredAtMeta,
        lastTriggeredAt.isAcceptableOrUnknown(
          data['last_triggered_at']!,
          _lastTriggeredAtMeta,
        ),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('presence')) {
      context.handle(
        _presenceMeta,
        presence.isAcceptableOrUnknown(data['presence']!, _presenceMeta),
      );
    }
    if (data.containsKey('presence_changed_at')) {
      context.handle(
        _presenceChangedAtMeta,
        presenceChangedAt.isAcceptableOrUnknown(
          data['presence_changed_at']!,
          _presenceChangedAtMeta,
        ),
      );
    }
    if (data.containsKey('entry_created_at')) {
      context.handle(
        _entryCreatedAtMeta,
        entryCreatedAt.isAcceptableOrUnknown(
          data['entry_created_at']!,
          _entryCreatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reminderId};
  @override
  LocationReminderIndexData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocationReminderIndexData(
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      radiusMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}radius_meters'],
      )!,
      cooldownSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cooldown_seconds'],
      )!,
      lastTriggeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_triggered_at'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      presence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}presence'],
      ),
      presenceChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}presence_changed_at'],
      ),
      entryCreatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entry_created_at'],
      ),
    );
  }

  @override
  $LocationReminderIndexTable createAlias(String alias) {
    return $LocationReminderIndexTable(attachedDatabase, alias);
  }
}

class LocationReminderIndexData extends DataClass
    implements Insertable<LocationReminderIndexData> {
  final String reminderId;
  final String entryId;
  final String title;
  final String body;
  final double latitude;
  final double longitude;
  final double radiusMeters;

  /// Minimum seconds between two notifications of this reminder.
  final int cooldownSeconds;

  /// Last time this reminder produced a notification (cooldown reference).
  final DateTime? lastTriggeredAt;
  final bool enabled;
  final DateTime updatedAt;

  /// Where Map Minder believes the user is for this place: 'inside',
  /// 'outside', or null (unknown). Used to ignore "entered" events when the
  /// user never really left (GPS jumps, especially indoors at night).
  final String? presence;
  final DateTime? presenceChangedAt;

  /// When the place was created. Reminders that fire together are announced
  /// oldest place first.
  final DateTime? entryCreatedAt;
  const LocationReminderIndexData({
    required this.reminderId,
    required this.entryId,
    required this.title,
    required this.body,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.cooldownSeconds,
    this.lastTriggeredAt,
    required this.enabled,
    required this.updatedAt,
    this.presence,
    this.presenceChangedAt,
    this.entryCreatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['reminder_id'] = Variable<String>(reminderId);
    map['entry_id'] = Variable<String>(entryId);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['radius_meters'] = Variable<double>(radiusMeters);
    map['cooldown_seconds'] = Variable<int>(cooldownSeconds);
    if (!nullToAbsent || lastTriggeredAt != null) {
      map['last_triggered_at'] = Variable<DateTime>(lastTriggeredAt);
    }
    map['enabled'] = Variable<bool>(enabled);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || presence != null) {
      map['presence'] = Variable<String>(presence);
    }
    if (!nullToAbsent || presenceChangedAt != null) {
      map['presence_changed_at'] = Variable<DateTime>(presenceChangedAt);
    }
    if (!nullToAbsent || entryCreatedAt != null) {
      map['entry_created_at'] = Variable<DateTime>(entryCreatedAt);
    }
    return map;
  }

  LocationReminderIndexCompanion toCompanion(bool nullToAbsent) {
    return LocationReminderIndexCompanion(
      reminderId: Value(reminderId),
      entryId: Value(entryId),
      title: Value(title),
      body: Value(body),
      latitude: Value(latitude),
      longitude: Value(longitude),
      radiusMeters: Value(radiusMeters),
      cooldownSeconds: Value(cooldownSeconds),
      lastTriggeredAt: lastTriggeredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTriggeredAt),
      enabled: Value(enabled),
      updatedAt: Value(updatedAt),
      presence: presence == null && nullToAbsent
          ? const Value.absent()
          : Value(presence),
      presenceChangedAt: presenceChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(presenceChangedAt),
      entryCreatedAt: entryCreatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(entryCreatedAt),
    );
  }

  factory LocationReminderIndexData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocationReminderIndexData(
      reminderId: serializer.fromJson<String>(json['reminderId']),
      entryId: serializer.fromJson<String>(json['entryId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      radiusMeters: serializer.fromJson<double>(json['radiusMeters']),
      cooldownSeconds: serializer.fromJson<int>(json['cooldownSeconds']),
      lastTriggeredAt: serializer.fromJson<DateTime?>(json['lastTriggeredAt']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      presence: serializer.fromJson<String?>(json['presence']),
      presenceChangedAt: serializer.fromJson<DateTime?>(
        json['presenceChangedAt'],
      ),
      entryCreatedAt: serializer.fromJson<DateTime?>(json['entryCreatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reminderId': serializer.toJson<String>(reminderId),
      'entryId': serializer.toJson<String>(entryId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'radiusMeters': serializer.toJson<double>(radiusMeters),
      'cooldownSeconds': serializer.toJson<int>(cooldownSeconds),
      'lastTriggeredAt': serializer.toJson<DateTime?>(lastTriggeredAt),
      'enabled': serializer.toJson<bool>(enabled),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'presence': serializer.toJson<String?>(presence),
      'presenceChangedAt': serializer.toJson<DateTime?>(presenceChangedAt),
      'entryCreatedAt': serializer.toJson<DateTime?>(entryCreatedAt),
    };
  }

  LocationReminderIndexData copyWith({
    String? reminderId,
    String? entryId,
    String? title,
    String? body,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    int? cooldownSeconds,
    Value<DateTime?> lastTriggeredAt = const Value.absent(),
    bool? enabled,
    DateTime? updatedAt,
    Value<String?> presence = const Value.absent(),
    Value<DateTime?> presenceChangedAt = const Value.absent(),
    Value<DateTime?> entryCreatedAt = const Value.absent(),
  }) => LocationReminderIndexData(
    reminderId: reminderId ?? this.reminderId,
    entryId: entryId ?? this.entryId,
    title: title ?? this.title,
    body: body ?? this.body,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    radiusMeters: radiusMeters ?? this.radiusMeters,
    cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
    lastTriggeredAt: lastTriggeredAt.present
        ? lastTriggeredAt.value
        : this.lastTriggeredAt,
    enabled: enabled ?? this.enabled,
    updatedAt: updatedAt ?? this.updatedAt,
    presence: presence.present ? presence.value : this.presence,
    presenceChangedAt: presenceChangedAt.present
        ? presenceChangedAt.value
        : this.presenceChangedAt,
    entryCreatedAt: entryCreatedAt.present
        ? entryCreatedAt.value
        : this.entryCreatedAt,
  );
  LocationReminderIndexData copyWithCompanion(
    LocationReminderIndexCompanion data,
  ) {
    return LocationReminderIndexData(
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      radiusMeters: data.radiusMeters.present
          ? data.radiusMeters.value
          : this.radiusMeters,
      cooldownSeconds: data.cooldownSeconds.present
          ? data.cooldownSeconds.value
          : this.cooldownSeconds,
      lastTriggeredAt: data.lastTriggeredAt.present
          ? data.lastTriggeredAt.value
          : this.lastTriggeredAt,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      presence: data.presence.present ? data.presence.value : this.presence,
      presenceChangedAt: data.presenceChangedAt.present
          ? data.presenceChangedAt.value
          : this.presenceChangedAt,
      entryCreatedAt: data.entryCreatedAt.present
          ? data.entryCreatedAt.value
          : this.entryCreatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocationReminderIndexData(')
          ..write('reminderId: $reminderId, ')
          ..write('entryId: $entryId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('cooldownSeconds: $cooldownSeconds, ')
          ..write('lastTriggeredAt: $lastTriggeredAt, ')
          ..write('enabled: $enabled, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('presence: $presence, ')
          ..write('presenceChangedAt: $presenceChangedAt, ')
          ..write('entryCreatedAt: $entryCreatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    reminderId,
    entryId,
    title,
    body,
    latitude,
    longitude,
    radiusMeters,
    cooldownSeconds,
    lastTriggeredAt,
    enabled,
    updatedAt,
    presence,
    presenceChangedAt,
    entryCreatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocationReminderIndexData &&
          other.reminderId == this.reminderId &&
          other.entryId == this.entryId &&
          other.title == this.title &&
          other.body == this.body &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.radiusMeters == this.radiusMeters &&
          other.cooldownSeconds == this.cooldownSeconds &&
          other.lastTriggeredAt == this.lastTriggeredAt &&
          other.enabled == this.enabled &&
          other.updatedAt == this.updatedAt &&
          other.presence == this.presence &&
          other.presenceChangedAt == this.presenceChangedAt &&
          other.entryCreatedAt == this.entryCreatedAt);
}

class LocationReminderIndexCompanion
    extends UpdateCompanion<LocationReminderIndexData> {
  final Value<String> reminderId;
  final Value<String> entryId;
  final Value<String> title;
  final Value<String> body;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<double> radiusMeters;
  final Value<int> cooldownSeconds;
  final Value<DateTime?> lastTriggeredAt;
  final Value<bool> enabled;
  final Value<DateTime> updatedAt;
  final Value<String?> presence;
  final Value<DateTime?> presenceChangedAt;
  final Value<DateTime?> entryCreatedAt;
  final Value<int> rowid;
  const LocationReminderIndexCompanion({
    this.reminderId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.radiusMeters = const Value.absent(),
    this.cooldownSeconds = const Value.absent(),
    this.lastTriggeredAt = const Value.absent(),
    this.enabled = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.presence = const Value.absent(),
    this.presenceChangedAt = const Value.absent(),
    this.entryCreatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocationReminderIndexCompanion.insert({
    required String reminderId,
    required String entryId,
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    required double latitude,
    required double longitude,
    required double radiusMeters,
    this.cooldownSeconds = const Value.absent(),
    this.lastTriggeredAt = const Value.absent(),
    this.enabled = const Value.absent(),
    required DateTime updatedAt,
    this.presence = const Value.absent(),
    this.presenceChangedAt = const Value.absent(),
    this.entryCreatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : reminderId = Value(reminderId),
       entryId = Value(entryId),
       latitude = Value(latitude),
       longitude = Value(longitude),
       radiusMeters = Value(radiusMeters),
       updatedAt = Value(updatedAt);
  static Insertable<LocationReminderIndexData> custom({
    Expression<String>? reminderId,
    Expression<String>? entryId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? radiusMeters,
    Expression<int>? cooldownSeconds,
    Expression<DateTime>? lastTriggeredAt,
    Expression<bool>? enabled,
    Expression<DateTime>? updatedAt,
    Expression<String>? presence,
    Expression<DateTime>? presenceChangedAt,
    Expression<DateTime>? entryCreatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (reminderId != null) 'reminder_id': reminderId,
      if (entryId != null) 'entry_id': entryId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (radiusMeters != null) 'radius_meters': radiusMeters,
      if (cooldownSeconds != null) 'cooldown_seconds': cooldownSeconds,
      if (lastTriggeredAt != null) 'last_triggered_at': lastTriggeredAt,
      if (enabled != null) 'enabled': enabled,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (presence != null) 'presence': presence,
      if (presenceChangedAt != null) 'presence_changed_at': presenceChangedAt,
      if (entryCreatedAt != null) 'entry_created_at': entryCreatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocationReminderIndexCompanion copyWith({
    Value<String>? reminderId,
    Value<String>? entryId,
    Value<String>? title,
    Value<String>? body,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<double>? radiusMeters,
    Value<int>? cooldownSeconds,
    Value<DateTime?>? lastTriggeredAt,
    Value<bool>? enabled,
    Value<DateTime>? updatedAt,
    Value<String?>? presence,
    Value<DateTime?>? presenceChangedAt,
    Value<DateTime?>? entryCreatedAt,
    Value<int>? rowid,
  }) {
    return LocationReminderIndexCompanion(
      reminderId: reminderId ?? this.reminderId,
      entryId: entryId ?? this.entryId,
      title: title ?? this.title,
      body: body ?? this.body,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
      enabled: enabled ?? this.enabled,
      updatedAt: updatedAt ?? this.updatedAt,
      presence: presence ?? this.presence,
      presenceChangedAt: presenceChangedAt ?? this.presenceChangedAt,
      entryCreatedAt: entryCreatedAt ?? this.entryCreatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reminderId.present) {
      map['reminder_id'] = Variable<String>(reminderId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (radiusMeters.present) {
      map['radius_meters'] = Variable<double>(radiusMeters.value);
    }
    if (cooldownSeconds.present) {
      map['cooldown_seconds'] = Variable<int>(cooldownSeconds.value);
    }
    if (lastTriggeredAt.present) {
      map['last_triggered_at'] = Variable<DateTime>(lastTriggeredAt.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (presence.present) {
      map['presence'] = Variable<String>(presence.value);
    }
    if (presenceChangedAt.present) {
      map['presence_changed_at'] = Variable<DateTime>(presenceChangedAt.value);
    }
    if (entryCreatedAt.present) {
      map['entry_created_at'] = Variable<DateTime>(entryCreatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocationReminderIndexCompanion(')
          ..write('reminderId: $reminderId, ')
          ..write('entryId: $entryId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('cooldownSeconds: $cooldownSeconds, ')
          ..write('lastTriggeredAt: $lastTriggeredAt, ')
          ..write('enabled: $enabled, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('presence: $presence, ')
          ..write('presenceChangedAt: $presenceChangedAt, ')
          ..write('entryCreatedAt: $entryCreatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActiveGeofencesTable extends ActiveGeofences
    with TableInfo<$ActiveGeofencesTable, ActiveGeofence> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActiveGeofencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _geofenceIdMeta = const VerificationMeta(
    'geofenceId',
  );
  @override
  late final GeneratedColumn<String> geofenceId = GeneratedColumn<String>(
    'geofence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _radiusMetersMeta = const VerificationMeta(
    'radiusMeters',
  );
  @override
  late final GeneratedColumn<double> radiusMeters = GeneratedColumn<double>(
    'radius_meters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registeredAtMeta = const VerificationMeta(
    'registeredAt',
  );
  @override
  late final GeneratedColumn<DateTime> registeredAt = GeneratedColumn<DateTime>(
    'registered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    geofenceId,
    entryId,
    latitude,
    longitude,
    radiusMeters,
    registeredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'active_geofences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActiveGeofence> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('geofence_id')) {
      context.handle(
        _geofenceIdMeta,
        geofenceId.isAcceptableOrUnknown(data['geofence_id']!, _geofenceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_geofenceIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('radius_meters')) {
      context.handle(
        _radiusMetersMeta,
        radiusMeters.isAcceptableOrUnknown(
          data['radius_meters']!,
          _radiusMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_radiusMetersMeta);
    }
    if (data.containsKey('registered_at')) {
      context.handle(
        _registeredAtMeta,
        registeredAt.isAcceptableOrUnknown(
          data['registered_at']!,
          _registeredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_registeredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {geofenceId};
  @override
  ActiveGeofence map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActiveGeofence(
      geofenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geofence_id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      radiusMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}radius_meters'],
      )!,
      registeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}registered_at'],
      )!,
    );
  }

  @override
  $ActiveGeofencesTable createAlias(String alias) {
    return $ActiveGeofencesTable(attachedDatabase, alias);
  }
}

class ActiveGeofence extends DataClass implements Insertable<ActiveGeofence> {
  final String geofenceId;
  final String entryId;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final DateTime registeredAt;
  const ActiveGeofence({
    required this.geofenceId,
    required this.entryId,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.registeredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['geofence_id'] = Variable<String>(geofenceId);
    map['entry_id'] = Variable<String>(entryId);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['radius_meters'] = Variable<double>(radiusMeters);
    map['registered_at'] = Variable<DateTime>(registeredAt);
    return map;
  }

  ActiveGeofencesCompanion toCompanion(bool nullToAbsent) {
    return ActiveGeofencesCompanion(
      geofenceId: Value(geofenceId),
      entryId: Value(entryId),
      latitude: Value(latitude),
      longitude: Value(longitude),
      radiusMeters: Value(radiusMeters),
      registeredAt: Value(registeredAt),
    );
  }

  factory ActiveGeofence.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActiveGeofence(
      geofenceId: serializer.fromJson<String>(json['geofenceId']),
      entryId: serializer.fromJson<String>(json['entryId']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      radiusMeters: serializer.fromJson<double>(json['radiusMeters']),
      registeredAt: serializer.fromJson<DateTime>(json['registeredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'geofenceId': serializer.toJson<String>(geofenceId),
      'entryId': serializer.toJson<String>(entryId),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'radiusMeters': serializer.toJson<double>(radiusMeters),
      'registeredAt': serializer.toJson<DateTime>(registeredAt),
    };
  }

  ActiveGeofence copyWith({
    String? geofenceId,
    String? entryId,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    DateTime? registeredAt,
  }) => ActiveGeofence(
    geofenceId: geofenceId ?? this.geofenceId,
    entryId: entryId ?? this.entryId,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    radiusMeters: radiusMeters ?? this.radiusMeters,
    registeredAt: registeredAt ?? this.registeredAt,
  );
  ActiveGeofence copyWithCompanion(ActiveGeofencesCompanion data) {
    return ActiveGeofence(
      geofenceId: data.geofenceId.present
          ? data.geofenceId.value
          : this.geofenceId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      radiusMeters: data.radiusMeters.present
          ? data.radiusMeters.value
          : this.radiusMeters,
      registeredAt: data.registeredAt.present
          ? data.registeredAt.value
          : this.registeredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActiveGeofence(')
          ..write('geofenceId: $geofenceId, ')
          ..write('entryId: $entryId, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('registeredAt: $registeredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    geofenceId,
    entryId,
    latitude,
    longitude,
    radiusMeters,
    registeredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActiveGeofence &&
          other.geofenceId == this.geofenceId &&
          other.entryId == this.entryId &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.radiusMeters == this.radiusMeters &&
          other.registeredAt == this.registeredAt);
}

class ActiveGeofencesCompanion extends UpdateCompanion<ActiveGeofence> {
  final Value<String> geofenceId;
  final Value<String> entryId;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<double> radiusMeters;
  final Value<DateTime> registeredAt;
  final Value<int> rowid;
  const ActiveGeofencesCompanion({
    this.geofenceId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.radiusMeters = const Value.absent(),
    this.registeredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActiveGeofencesCompanion.insert({
    required String geofenceId,
    required String entryId,
    required double latitude,
    required double longitude,
    required double radiusMeters,
    required DateTime registeredAt,
    this.rowid = const Value.absent(),
  }) : geofenceId = Value(geofenceId),
       entryId = Value(entryId),
       latitude = Value(latitude),
       longitude = Value(longitude),
       radiusMeters = Value(radiusMeters),
       registeredAt = Value(registeredAt);
  static Insertable<ActiveGeofence> custom({
    Expression<String>? geofenceId,
    Expression<String>? entryId,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? radiusMeters,
    Expression<DateTime>? registeredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (geofenceId != null) 'geofence_id': geofenceId,
      if (entryId != null) 'entry_id': entryId,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (radiusMeters != null) 'radius_meters': radiusMeters,
      if (registeredAt != null) 'registered_at': registeredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActiveGeofencesCompanion copyWith({
    Value<String>? geofenceId,
    Value<String>? entryId,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<double>? radiusMeters,
    Value<DateTime>? registeredAt,
    Value<int>? rowid,
  }) {
    return ActiveGeofencesCompanion(
      geofenceId: geofenceId ?? this.geofenceId,
      entryId: entryId ?? this.entryId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      registeredAt: registeredAt ?? this.registeredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (geofenceId.present) {
      map['geofence_id'] = Variable<String>(geofenceId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (radiusMeters.present) {
      map['radius_meters'] = Variable<double>(radiusMeters.value);
    }
    if (registeredAt.present) {
      map['registered_at'] = Variable<DateTime>(registeredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActiveGeofencesCompanion(')
          ..write('geofenceId: $geofenceId, ')
          ..write('entryId: $entryId, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('registeredAt: $registeredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingEntrySyncTable extends PendingEntrySync
    with TableInfo<$PendingEntrySyncTable, PendingEntrySyncData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingEntrySyncTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mutationTypeMeta = const VerificationMeta(
    'mutationType',
  );
  @override
  late final GeneratedColumn<String> mutationType = GeneratedColumn<String>(
    'mutation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    mutationType,
    payloadJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_entry_sync';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingEntrySyncData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('mutation_type')) {
      context.handle(
        _mutationTypeMeta,
        mutationType.isAcceptableOrUnknown(
          data['mutation_type']!,
          _mutationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mutationTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, mutationType};
  @override
  PendingEntrySyncData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingEntrySyncData(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      mutationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingEntrySyncTable createAlias(String alias) {
    return $PendingEntrySyncTable(attachedDatabase, alias);
  }
}

class PendingEntrySyncData extends DataClass
    implements Insertable<PendingEntrySyncData> {
  final String entryId;
  final String mutationType;
  final String payloadJson;
  final DateTime createdAt;
  const PendingEntrySyncData({
    required this.entryId,
    required this.mutationType,
    required this.payloadJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['mutation_type'] = Variable<String>(mutationType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingEntrySyncCompanion toCompanion(bool nullToAbsent) {
    return PendingEntrySyncCompanion(
      entryId: Value(entryId),
      mutationType: Value(mutationType),
      payloadJson: Value(payloadJson),
      createdAt: Value(createdAt),
    );
  }

  factory PendingEntrySyncData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingEntrySyncData(
      entryId: serializer.fromJson<String>(json['entryId']),
      mutationType: serializer.fromJson<String>(json['mutationType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'mutationType': serializer.toJson<String>(mutationType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingEntrySyncData copyWith({
    String? entryId,
    String? mutationType,
    String? payloadJson,
    DateTime? createdAt,
  }) => PendingEntrySyncData(
    entryId: entryId ?? this.entryId,
    mutationType: mutationType ?? this.mutationType,
    payloadJson: payloadJson ?? this.payloadJson,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingEntrySyncData copyWithCompanion(PendingEntrySyncCompanion data) {
    return PendingEntrySyncData(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      mutationType: data.mutationType.present
          ? data.mutationType.value
          : this.mutationType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingEntrySyncData(')
          ..write('entryId: $entryId, ')
          ..write('mutationType: $mutationType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(entryId, mutationType, payloadJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingEntrySyncData &&
          other.entryId == this.entryId &&
          other.mutationType == this.mutationType &&
          other.payloadJson == this.payloadJson &&
          other.createdAt == this.createdAt);
}

class PendingEntrySyncCompanion extends UpdateCompanion<PendingEntrySyncData> {
  final Value<String> entryId;
  final Value<String> mutationType;
  final Value<String> payloadJson;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PendingEntrySyncCompanion({
    this.entryId = const Value.absent(),
    this.mutationType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingEntrySyncCompanion.insert({
    required String entryId,
    required String mutationType,
    required String payloadJson,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       mutationType = Value(mutationType),
       payloadJson = Value(payloadJson),
       createdAt = Value(createdAt);
  static Insertable<PendingEntrySyncData> custom({
    Expression<String>? entryId,
    Expression<String>? mutationType,
    Expression<String>? payloadJson,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (mutationType != null) 'mutation_type': mutationType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingEntrySyncCompanion copyWith({
    Value<String>? entryId,
    Value<String>? mutationType,
    Value<String>? payloadJson,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PendingEntrySyncCompanion(
      entryId: entryId ?? this.entryId,
      mutationType: mutationType ?? this.mutationType,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (mutationType.present) {
      map['mutation_type'] = Variable<String>(mutationType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingEntrySyncCompanion(')
          ..write('entryId: $entryId, ')
          ..write('mutationType: $mutationType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderEventLogsTable extends ReminderEventLogs
    with TableInfo<$ReminderEventLogsTable, ReminderEventLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderEventLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  @override
  late final GeneratedColumn<String> reminderId = GeneratedColumn<String>(
    'reminder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    occurredAt,
    kind,
    reminderId,
    message,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_event_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderEventLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderEventLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderEventLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_id'],
      ),
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
    );
  }

  @override
  $ReminderEventLogsTable createAlias(String alias) {
    return $ReminderEventLogsTable(attachedDatabase, alias);
  }
}

class ReminderEventLog extends DataClass
    implements Insertable<ReminderEventLog> {
  final int id;
  final DateTime occurredAt;

  /// e.g. 'location_fired', 'location_suppressed', 'geofence_sync', 'error'.
  final String kind;
  final String? reminderId;
  final String message;
  const ReminderEventLog({
    required this.id,
    required this.occurredAt,
    required this.kind,
    this.reminderId,
    required this.message,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || reminderId != null) {
      map['reminder_id'] = Variable<String>(reminderId);
    }
    map['message'] = Variable<String>(message);
    return map;
  }

  ReminderEventLogsCompanion toCompanion(bool nullToAbsent) {
    return ReminderEventLogsCompanion(
      id: Value(id),
      occurredAt: Value(occurredAt),
      kind: Value(kind),
      reminderId: reminderId == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderId),
      message: Value(message),
    );
  }

  factory ReminderEventLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderEventLog(
      id: serializer.fromJson<int>(json['id']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      kind: serializer.fromJson<String>(json['kind']),
      reminderId: serializer.fromJson<String?>(json['reminderId']),
      message: serializer.fromJson<String>(json['message']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'kind': serializer.toJson<String>(kind),
      'reminderId': serializer.toJson<String?>(reminderId),
      'message': serializer.toJson<String>(message),
    };
  }

  ReminderEventLog copyWith({
    int? id,
    DateTime? occurredAt,
    String? kind,
    Value<String?> reminderId = const Value.absent(),
    String? message,
  }) => ReminderEventLog(
    id: id ?? this.id,
    occurredAt: occurredAt ?? this.occurredAt,
    kind: kind ?? this.kind,
    reminderId: reminderId.present ? reminderId.value : this.reminderId,
    message: message ?? this.message,
  );
  ReminderEventLog copyWithCompanion(ReminderEventLogsCompanion data) {
    return ReminderEventLog(
      id: data.id.present ? data.id.value : this.id,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      message: data.message.present ? data.message.value : this.message,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderEventLog(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('reminderId: $reminderId, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, occurredAt, kind, reminderId, message);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderEventLog &&
          other.id == this.id &&
          other.occurredAt == this.occurredAt &&
          other.kind == this.kind &&
          other.reminderId == this.reminderId &&
          other.message == this.message);
}

class ReminderEventLogsCompanion extends UpdateCompanion<ReminderEventLog> {
  final Value<int> id;
  final Value<DateTime> occurredAt;
  final Value<String> kind;
  final Value<String?> reminderId;
  final Value<String> message;
  const ReminderEventLogsCompanion({
    this.id = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.reminderId = const Value.absent(),
    this.message = const Value.absent(),
  });
  ReminderEventLogsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime occurredAt,
    required String kind,
    this.reminderId = const Value.absent(),
    required String message,
  }) : occurredAt = Value(occurredAt),
       kind = Value(kind),
       message = Value(message);
  static Insertable<ReminderEventLog> custom({
    Expression<int>? id,
    Expression<DateTime>? occurredAt,
    Expression<String>? kind,
    Expression<String>? reminderId,
    Expression<String>? message,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (kind != null) 'kind': kind,
      if (reminderId != null) 'reminder_id': reminderId,
      if (message != null) 'message': message,
    });
  }

  ReminderEventLogsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? occurredAt,
    Value<String>? kind,
    Value<String?>? reminderId,
    Value<String>? message,
  }) {
    return ReminderEventLogsCompanion(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      kind: kind ?? this.kind,
      reminderId: reminderId ?? this.reminderId,
      message: message ?? this.message,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (reminderId.present) {
      map['reminder_id'] = Variable<String>(reminderId.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderEventLogsCompanion(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('reminderId: $reminderId, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }
}

class $AnnouncementQueueTable extends AnnouncementQueue
    with TableInfo<$AnnouncementQueueTable, AnnouncementQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnouncementQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  @override
  late final GeneratedColumn<String> reminderId = GeneratedColumn<String>(
    'reminder_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soundMeta = const VerificationMeta('sound');
  @override
  late final GeneratedColumn<String> sound = GeneratedColumn<String>(
    'sound',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _styleMeta = const VerificationMeta('style');
  @override
  late final GeneratedColumn<String> style = GeneratedColumn<String>(
    'style',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryCreatedAtMeta = const VerificationMeta(
    'entryCreatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> entryCreatedAt =
      GeneratedColumn<DateTime>(
        'entry_created_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _startAtMsMeta = const VerificationMeta(
    'startAtMs',
  );
  @override
  late final GeneratedColumn<int> startAtMs = GeneratedColumn<int>(
    'start_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    reminderId,
    entryId,
    title,
    body,
    sound,
    style,
    entryCreatedAt,
    startAtMs,
    durationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'announcement_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnnouncementQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reminderIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('sound')) {
      context.handle(
        _soundMeta,
        sound.isAcceptableOrUnknown(data['sound']!, _soundMeta),
      );
    }
    if (data.containsKey('style')) {
      context.handle(
        _styleMeta,
        style.isAcceptableOrUnknown(data['style']!, _styleMeta),
      );
    } else if (isInserting) {
      context.missing(_styleMeta);
    }
    if (data.containsKey('entry_created_at')) {
      context.handle(
        _entryCreatedAtMeta,
        entryCreatedAt.isAcceptableOrUnknown(
          data['entry_created_at']!,
          _entryCreatedAtMeta,
        ),
      );
    }
    if (data.containsKey('start_at_ms')) {
      context.handle(
        _startAtMsMeta,
        startAtMs.isAcceptableOrUnknown(data['start_at_ms']!, _startAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startAtMsMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reminderId};
  @override
  AnnouncementQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnnouncementQueueData(
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      sound: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sound'],
      ),
      style: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}style'],
      )!,
      entryCreatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entry_created_at'],
      ),
      startAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_at_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
    );
  }

  @override
  $AnnouncementQueueTable createAlias(String alias) {
    return $AnnouncementQueueTable(attachedDatabase, alias);
  }
}

class AnnouncementQueueData extends DataClass
    implements Insertable<AnnouncementQueueData> {
  final String reminderId;
  final String entryId;
  final String title;
  final String body;
  final String? sound;
  final String style;
  final DateTime? entryCreatedAt;

  /// Milliseconds since epoch (Drift stores DateTime in whole seconds).
  final int startAtMs;
  final int durationMs;
  const AnnouncementQueueData({
    required this.reminderId,
    required this.entryId,
    required this.title,
    required this.body,
    this.sound,
    required this.style,
    this.entryCreatedAt,
    required this.startAtMs,
    required this.durationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['reminder_id'] = Variable<String>(reminderId);
    map['entry_id'] = Variable<String>(entryId);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || sound != null) {
      map['sound'] = Variable<String>(sound);
    }
    map['style'] = Variable<String>(style);
    if (!nullToAbsent || entryCreatedAt != null) {
      map['entry_created_at'] = Variable<DateTime>(entryCreatedAt);
    }
    map['start_at_ms'] = Variable<int>(startAtMs);
    map['duration_ms'] = Variable<int>(durationMs);
    return map;
  }

  AnnouncementQueueCompanion toCompanion(bool nullToAbsent) {
    return AnnouncementQueueCompanion(
      reminderId: Value(reminderId),
      entryId: Value(entryId),
      title: Value(title),
      body: Value(body),
      sound: sound == null && nullToAbsent
          ? const Value.absent()
          : Value(sound),
      style: Value(style),
      entryCreatedAt: entryCreatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(entryCreatedAt),
      startAtMs: Value(startAtMs),
      durationMs: Value(durationMs),
    );
  }

  factory AnnouncementQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnnouncementQueueData(
      reminderId: serializer.fromJson<String>(json['reminderId']),
      entryId: serializer.fromJson<String>(json['entryId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      sound: serializer.fromJson<String?>(json['sound']),
      style: serializer.fromJson<String>(json['style']),
      entryCreatedAt: serializer.fromJson<DateTime?>(json['entryCreatedAt']),
      startAtMs: serializer.fromJson<int>(json['startAtMs']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reminderId': serializer.toJson<String>(reminderId),
      'entryId': serializer.toJson<String>(entryId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'sound': serializer.toJson<String?>(sound),
      'style': serializer.toJson<String>(style),
      'entryCreatedAt': serializer.toJson<DateTime?>(entryCreatedAt),
      'startAtMs': serializer.toJson<int>(startAtMs),
      'durationMs': serializer.toJson<int>(durationMs),
    };
  }

  AnnouncementQueueData copyWith({
    String? reminderId,
    String? entryId,
    String? title,
    String? body,
    Value<String?> sound = const Value.absent(),
    String? style,
    Value<DateTime?> entryCreatedAt = const Value.absent(),
    int? startAtMs,
    int? durationMs,
  }) => AnnouncementQueueData(
    reminderId: reminderId ?? this.reminderId,
    entryId: entryId ?? this.entryId,
    title: title ?? this.title,
    body: body ?? this.body,
    sound: sound.present ? sound.value : this.sound,
    style: style ?? this.style,
    entryCreatedAt: entryCreatedAt.present
        ? entryCreatedAt.value
        : this.entryCreatedAt,
    startAtMs: startAtMs ?? this.startAtMs,
    durationMs: durationMs ?? this.durationMs,
  );
  AnnouncementQueueData copyWithCompanion(AnnouncementQueueCompanion data) {
    return AnnouncementQueueData(
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      sound: data.sound.present ? data.sound.value : this.sound,
      style: data.style.present ? data.style.value : this.style,
      entryCreatedAt: data.entryCreatedAt.present
          ? data.entryCreatedAt.value
          : this.entryCreatedAt,
      startAtMs: data.startAtMs.present ? data.startAtMs.value : this.startAtMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnnouncementQueueData(')
          ..write('reminderId: $reminderId, ')
          ..write('entryId: $entryId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('sound: $sound, ')
          ..write('style: $style, ')
          ..write('entryCreatedAt: $entryCreatedAt, ')
          ..write('startAtMs: $startAtMs, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    reminderId,
    entryId,
    title,
    body,
    sound,
    style,
    entryCreatedAt,
    startAtMs,
    durationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnnouncementQueueData &&
          other.reminderId == this.reminderId &&
          other.entryId == this.entryId &&
          other.title == this.title &&
          other.body == this.body &&
          other.sound == this.sound &&
          other.style == this.style &&
          other.entryCreatedAt == this.entryCreatedAt &&
          other.startAtMs == this.startAtMs &&
          other.durationMs == this.durationMs);
}

class AnnouncementQueueCompanion
    extends UpdateCompanion<AnnouncementQueueData> {
  final Value<String> reminderId;
  final Value<String> entryId;
  final Value<String> title;
  final Value<String> body;
  final Value<String?> sound;
  final Value<String> style;
  final Value<DateTime?> entryCreatedAt;
  final Value<int> startAtMs;
  final Value<int> durationMs;
  final Value<int> rowid;
  const AnnouncementQueueCompanion({
    this.reminderId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.sound = const Value.absent(),
    this.style = const Value.absent(),
    this.entryCreatedAt = const Value.absent(),
    this.startAtMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnnouncementQueueCompanion.insert({
    required String reminderId,
    required String entryId,
    required String title,
    required String body,
    this.sound = const Value.absent(),
    required String style,
    this.entryCreatedAt = const Value.absent(),
    required int startAtMs,
    required int durationMs,
    this.rowid = const Value.absent(),
  }) : reminderId = Value(reminderId),
       entryId = Value(entryId),
       title = Value(title),
       body = Value(body),
       style = Value(style),
       startAtMs = Value(startAtMs),
       durationMs = Value(durationMs);
  static Insertable<AnnouncementQueueData> custom({
    Expression<String>? reminderId,
    Expression<String>? entryId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? sound,
    Expression<String>? style,
    Expression<DateTime>? entryCreatedAt,
    Expression<int>? startAtMs,
    Expression<int>? durationMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (reminderId != null) 'reminder_id': reminderId,
      if (entryId != null) 'entry_id': entryId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (sound != null) 'sound': sound,
      if (style != null) 'style': style,
      if (entryCreatedAt != null) 'entry_created_at': entryCreatedAt,
      if (startAtMs != null) 'start_at_ms': startAtMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnnouncementQueueCompanion copyWith({
    Value<String>? reminderId,
    Value<String>? entryId,
    Value<String>? title,
    Value<String>? body,
    Value<String?>? sound,
    Value<String>? style,
    Value<DateTime?>? entryCreatedAt,
    Value<int>? startAtMs,
    Value<int>? durationMs,
    Value<int>? rowid,
  }) {
    return AnnouncementQueueCompanion(
      reminderId: reminderId ?? this.reminderId,
      entryId: entryId ?? this.entryId,
      title: title ?? this.title,
      body: body ?? this.body,
      sound: sound ?? this.sound,
      style: style ?? this.style,
      entryCreatedAt: entryCreatedAt ?? this.entryCreatedAt,
      startAtMs: startAtMs ?? this.startAtMs,
      durationMs: durationMs ?? this.durationMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reminderId.present) {
      map['reminder_id'] = Variable<String>(reminderId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (sound.present) {
      map['sound'] = Variable<String>(sound.value);
    }
    if (style.present) {
      map['style'] = Variable<String>(style.value);
    }
    if (entryCreatedAt.present) {
      map['entry_created_at'] = Variable<DateTime>(entryCreatedAt.value);
    }
    if (startAtMs.present) {
      map['start_at_ms'] = Variable<int>(startAtMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnouncementQueueCompanion(')
          ..write('reminderId: $reminderId, ')
          ..write('entryId: $entryId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('sound: $sound, ')
          ..write('style: $style, ')
          ..write('entryCreatedAt: $entryCreatedAt, ')
          ..write('startAtMs: $startAtMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocationReminderIndexTable locationReminderIndex =
      $LocationReminderIndexTable(this);
  late final $ActiveGeofencesTable activeGeofences = $ActiveGeofencesTable(
    this,
  );
  late final $PendingEntrySyncTable pendingEntrySync = $PendingEntrySyncTable(
    this,
  );
  late final $ReminderEventLogsTable reminderEventLogs =
      $ReminderEventLogsTable(this);
  late final $AnnouncementQueueTable announcementQueue =
      $AnnouncementQueueTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    locationReminderIndex,
    activeGeofences,
    pendingEntrySync,
    reminderEventLogs,
    announcementQueue,
  ];
}

typedef $$LocationReminderIndexTableCreateCompanionBuilder =
    LocationReminderIndexCompanion Function({
      required String reminderId,
      required String entryId,
      Value<String> title,
      Value<String> body,
      required double latitude,
      required double longitude,
      required double radiusMeters,
      Value<int> cooldownSeconds,
      Value<DateTime?> lastTriggeredAt,
      Value<bool> enabled,
      required DateTime updatedAt,
      Value<String?> presence,
      Value<DateTime?> presenceChangedAt,
      Value<DateTime?> entryCreatedAt,
      Value<int> rowid,
    });
typedef $$LocationReminderIndexTableUpdateCompanionBuilder =
    LocationReminderIndexCompanion Function({
      Value<String> reminderId,
      Value<String> entryId,
      Value<String> title,
      Value<String> body,
      Value<double> latitude,
      Value<double> longitude,
      Value<double> radiusMeters,
      Value<int> cooldownSeconds,
      Value<DateTime?> lastTriggeredAt,
      Value<bool> enabled,
      Value<DateTime> updatedAt,
      Value<String?> presence,
      Value<DateTime?> presenceChangedAt,
      Value<DateTime?> entryCreatedAt,
      Value<int> rowid,
    });

class $$LocationReminderIndexTableFilterComposer
    extends Composer<_$AppDatabase, $LocationReminderIndexTable> {
  $$LocationReminderIndexTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cooldownSeconds => $composableBuilder(
    column: $table.cooldownSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastTriggeredAt => $composableBuilder(
    column: $table.lastTriggeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get presence => $composableBuilder(
    column: $table.presence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get presenceChangedAt => $composableBuilder(
    column: $table.presenceChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocationReminderIndexTableOrderingComposer
    extends Composer<_$AppDatabase, $LocationReminderIndexTable> {
  $$LocationReminderIndexTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cooldownSeconds => $composableBuilder(
    column: $table.cooldownSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastTriggeredAt => $composableBuilder(
    column: $table.lastTriggeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get presence => $composableBuilder(
    column: $table.presence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get presenceChangedAt => $composableBuilder(
    column: $table.presenceChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocationReminderIndexTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocationReminderIndexTable> {
  $$LocationReminderIndexTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cooldownSeconds => $composableBuilder(
    column: $table.cooldownSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastTriggeredAt => $composableBuilder(
    column: $table.lastTriggeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get presence =>
      $composableBuilder(column: $table.presence, builder: (column) => column);

  GeneratedColumn<DateTime> get presenceChangedAt => $composableBuilder(
    column: $table.presenceChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => column,
  );
}

class $$LocationReminderIndexTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocationReminderIndexTable,
          LocationReminderIndexData,
          $$LocationReminderIndexTableFilterComposer,
          $$LocationReminderIndexTableOrderingComposer,
          $$LocationReminderIndexTableAnnotationComposer,
          $$LocationReminderIndexTableCreateCompanionBuilder,
          $$LocationReminderIndexTableUpdateCompanionBuilder,
          (
            LocationReminderIndexData,
            BaseReferences<
              _$AppDatabase,
              $LocationReminderIndexTable,
              LocationReminderIndexData
            >,
          ),
          LocationReminderIndexData,
          PrefetchHooks Function()
        > {
  $$LocationReminderIndexTableTableManager(
    _$AppDatabase db,
    $LocationReminderIndexTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocationReminderIndexTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocationReminderIndexTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocationReminderIndexTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> reminderId = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<double> radiusMeters = const Value.absent(),
                Value<int> cooldownSeconds = const Value.absent(),
                Value<DateTime?> lastTriggeredAt = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> presence = const Value.absent(),
                Value<DateTime?> presenceChangedAt = const Value.absent(),
                Value<DateTime?> entryCreatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationReminderIndexCompanion(
                reminderId: reminderId,
                entryId: entryId,
                title: title,
                body: body,
                latitude: latitude,
                longitude: longitude,
                radiusMeters: radiusMeters,
                cooldownSeconds: cooldownSeconds,
                lastTriggeredAt: lastTriggeredAt,
                enabled: enabled,
                updatedAt: updatedAt,
                presence: presence,
                presenceChangedAt: presenceChangedAt,
                entryCreatedAt: entryCreatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String reminderId,
                required String entryId,
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                required double latitude,
                required double longitude,
                required double radiusMeters,
                Value<int> cooldownSeconds = const Value.absent(),
                Value<DateTime?> lastTriggeredAt = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                required DateTime updatedAt,
                Value<String?> presence = const Value.absent(),
                Value<DateTime?> presenceChangedAt = const Value.absent(),
                Value<DateTime?> entryCreatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationReminderIndexCompanion.insert(
                reminderId: reminderId,
                entryId: entryId,
                title: title,
                body: body,
                latitude: latitude,
                longitude: longitude,
                radiusMeters: radiusMeters,
                cooldownSeconds: cooldownSeconds,
                lastTriggeredAt: lastTriggeredAt,
                enabled: enabled,
                updatedAt: updatedAt,
                presence: presence,
                presenceChangedAt: presenceChangedAt,
                entryCreatedAt: entryCreatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocationReminderIndexTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocationReminderIndexTable,
      LocationReminderIndexData,
      $$LocationReminderIndexTableFilterComposer,
      $$LocationReminderIndexTableOrderingComposer,
      $$LocationReminderIndexTableAnnotationComposer,
      $$LocationReminderIndexTableCreateCompanionBuilder,
      $$LocationReminderIndexTableUpdateCompanionBuilder,
      (
        LocationReminderIndexData,
        BaseReferences<
          _$AppDatabase,
          $LocationReminderIndexTable,
          LocationReminderIndexData
        >,
      ),
      LocationReminderIndexData,
      PrefetchHooks Function()
    >;
typedef $$ActiveGeofencesTableCreateCompanionBuilder =
    ActiveGeofencesCompanion Function({
      required String geofenceId,
      required String entryId,
      required double latitude,
      required double longitude,
      required double radiusMeters,
      required DateTime registeredAt,
      Value<int> rowid,
    });
typedef $$ActiveGeofencesTableUpdateCompanionBuilder =
    ActiveGeofencesCompanion Function({
      Value<String> geofenceId,
      Value<String> entryId,
      Value<double> latitude,
      Value<double> longitude,
      Value<double> radiusMeters,
      Value<DateTime> registeredAt,
      Value<int> rowid,
    });

class $$ActiveGeofencesTableFilterComposer
    extends Composer<_$AppDatabase, $ActiveGeofencesTable> {
  $$ActiveGeofencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get geofenceId => $composableBuilder(
    column: $table.geofenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActiveGeofencesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActiveGeofencesTable> {
  $$ActiveGeofencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get geofenceId => $composableBuilder(
    column: $table.geofenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActiveGeofencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActiveGeofencesTable> {
  $$ActiveGeofencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get geofenceId => $composableBuilder(
    column: $table.geofenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => column,
  );
}

class $$ActiveGeofencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActiveGeofencesTable,
          ActiveGeofence,
          $$ActiveGeofencesTableFilterComposer,
          $$ActiveGeofencesTableOrderingComposer,
          $$ActiveGeofencesTableAnnotationComposer,
          $$ActiveGeofencesTableCreateCompanionBuilder,
          $$ActiveGeofencesTableUpdateCompanionBuilder,
          (
            ActiveGeofence,
            BaseReferences<
              _$AppDatabase,
              $ActiveGeofencesTable,
              ActiveGeofence
            >,
          ),
          ActiveGeofence,
          PrefetchHooks Function()
        > {
  $$ActiveGeofencesTableTableManager(
    _$AppDatabase db,
    $ActiveGeofencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActiveGeofencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActiveGeofencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActiveGeofencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> geofenceId = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<double> radiusMeters = const Value.absent(),
                Value<DateTime> registeredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActiveGeofencesCompanion(
                geofenceId: geofenceId,
                entryId: entryId,
                latitude: latitude,
                longitude: longitude,
                radiusMeters: radiusMeters,
                registeredAt: registeredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String geofenceId,
                required String entryId,
                required double latitude,
                required double longitude,
                required double radiusMeters,
                required DateTime registeredAt,
                Value<int> rowid = const Value.absent(),
              }) => ActiveGeofencesCompanion.insert(
                geofenceId: geofenceId,
                entryId: entryId,
                latitude: latitude,
                longitude: longitude,
                radiusMeters: radiusMeters,
                registeredAt: registeredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActiveGeofencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActiveGeofencesTable,
      ActiveGeofence,
      $$ActiveGeofencesTableFilterComposer,
      $$ActiveGeofencesTableOrderingComposer,
      $$ActiveGeofencesTableAnnotationComposer,
      $$ActiveGeofencesTableCreateCompanionBuilder,
      $$ActiveGeofencesTableUpdateCompanionBuilder,
      (
        ActiveGeofence,
        BaseReferences<_$AppDatabase, $ActiveGeofencesTable, ActiveGeofence>,
      ),
      ActiveGeofence,
      PrefetchHooks Function()
    >;
typedef $$PendingEntrySyncTableCreateCompanionBuilder =
    PendingEntrySyncCompanion Function({
      required String entryId,
      required String mutationType,
      required String payloadJson,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PendingEntrySyncTableUpdateCompanionBuilder =
    PendingEntrySyncCompanion Function({
      Value<String> entryId,
      Value<String> mutationType,
      Value<String> payloadJson,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PendingEntrySyncTableFilterComposer
    extends Composer<_$AppDatabase, $PendingEntrySyncTable> {
  $$PendingEntrySyncTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mutationType => $composableBuilder(
    column: $table.mutationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingEntrySyncTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingEntrySyncTable> {
  $$PendingEntrySyncTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mutationType => $composableBuilder(
    column: $table.mutationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingEntrySyncTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingEntrySyncTable> {
  $$PendingEntrySyncTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get mutationType => $composableBuilder(
    column: $table.mutationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingEntrySyncTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingEntrySyncTable,
          PendingEntrySyncData,
          $$PendingEntrySyncTableFilterComposer,
          $$PendingEntrySyncTableOrderingComposer,
          $$PendingEntrySyncTableAnnotationComposer,
          $$PendingEntrySyncTableCreateCompanionBuilder,
          $$PendingEntrySyncTableUpdateCompanionBuilder,
          (
            PendingEntrySyncData,
            BaseReferences<
              _$AppDatabase,
              $PendingEntrySyncTable,
              PendingEntrySyncData
            >,
          ),
          PendingEntrySyncData,
          PrefetchHooks Function()
        > {
  $$PendingEntrySyncTableTableManager(
    _$AppDatabase db,
    $PendingEntrySyncTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingEntrySyncTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingEntrySyncTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingEntrySyncTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> mutationType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingEntrySyncCompanion(
                entryId: entryId,
                mutationType: mutationType,
                payloadJson: payloadJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String mutationType,
                required String payloadJson,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingEntrySyncCompanion.insert(
                entryId: entryId,
                mutationType: mutationType,
                payloadJson: payloadJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingEntrySyncTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingEntrySyncTable,
      PendingEntrySyncData,
      $$PendingEntrySyncTableFilterComposer,
      $$PendingEntrySyncTableOrderingComposer,
      $$PendingEntrySyncTableAnnotationComposer,
      $$PendingEntrySyncTableCreateCompanionBuilder,
      $$PendingEntrySyncTableUpdateCompanionBuilder,
      (
        PendingEntrySyncData,
        BaseReferences<
          _$AppDatabase,
          $PendingEntrySyncTable,
          PendingEntrySyncData
        >,
      ),
      PendingEntrySyncData,
      PrefetchHooks Function()
    >;
typedef $$ReminderEventLogsTableCreateCompanionBuilder =
    ReminderEventLogsCompanion Function({
      Value<int> id,
      required DateTime occurredAt,
      required String kind,
      Value<String?> reminderId,
      required String message,
    });
typedef $$ReminderEventLogsTableUpdateCompanionBuilder =
    ReminderEventLogsCompanion Function({
      Value<int> id,
      Value<DateTime> occurredAt,
      Value<String> kind,
      Value<String?> reminderId,
      Value<String> message,
    });

class $$ReminderEventLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderEventLogsTable> {
  $$ReminderEventLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderEventLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderEventLogsTable> {
  $$ReminderEventLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderEventLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderEventLogsTable> {
  $$ReminderEventLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);
}

class $$ReminderEventLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderEventLogsTable,
          ReminderEventLog,
          $$ReminderEventLogsTableFilterComposer,
          $$ReminderEventLogsTableOrderingComposer,
          $$ReminderEventLogsTableAnnotationComposer,
          $$ReminderEventLogsTableCreateCompanionBuilder,
          $$ReminderEventLogsTableUpdateCompanionBuilder,
          (
            ReminderEventLog,
            BaseReferences<
              _$AppDatabase,
              $ReminderEventLogsTable,
              ReminderEventLog
            >,
          ),
          ReminderEventLog,
          PrefetchHooks Function()
        > {
  $$ReminderEventLogsTableTableManager(
    _$AppDatabase db,
    $ReminderEventLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderEventLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderEventLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderEventLogsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> reminderId = const Value.absent(),
                Value<String> message = const Value.absent(),
              }) => ReminderEventLogsCompanion(
                id: id,
                occurredAt: occurredAt,
                kind: kind,
                reminderId: reminderId,
                message: message,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime occurredAt,
                required String kind,
                Value<String?> reminderId = const Value.absent(),
                required String message,
              }) => ReminderEventLogsCompanion.insert(
                id: id,
                occurredAt: occurredAt,
                kind: kind,
                reminderId: reminderId,
                message: message,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderEventLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderEventLogsTable,
      ReminderEventLog,
      $$ReminderEventLogsTableFilterComposer,
      $$ReminderEventLogsTableOrderingComposer,
      $$ReminderEventLogsTableAnnotationComposer,
      $$ReminderEventLogsTableCreateCompanionBuilder,
      $$ReminderEventLogsTableUpdateCompanionBuilder,
      (
        ReminderEventLog,
        BaseReferences<
          _$AppDatabase,
          $ReminderEventLogsTable,
          ReminderEventLog
        >,
      ),
      ReminderEventLog,
      PrefetchHooks Function()
    >;
typedef $$AnnouncementQueueTableCreateCompanionBuilder =
    AnnouncementQueueCompanion Function({
      required String reminderId,
      required String entryId,
      required String title,
      required String body,
      Value<String?> sound,
      required String style,
      Value<DateTime?> entryCreatedAt,
      required int startAtMs,
      required int durationMs,
      Value<int> rowid,
    });
typedef $$AnnouncementQueueTableUpdateCompanionBuilder =
    AnnouncementQueueCompanion Function({
      Value<String> reminderId,
      Value<String> entryId,
      Value<String> title,
      Value<String> body,
      Value<String?> sound,
      Value<String> style,
      Value<DateTime?> entryCreatedAt,
      Value<int> startAtMs,
      Value<int> durationMs,
      Value<int> rowid,
    });

class $$AnnouncementQueueTableFilterComposer
    extends Composer<_$AppDatabase, $AnnouncementQueueTable> {
  $$AnnouncementQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sound => $composableBuilder(
    column: $table.sound,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get style => $composableBuilder(
    column: $table.style,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAtMs => $composableBuilder(
    column: $table.startAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnnouncementQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnouncementQueueTable> {
  $$AnnouncementQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sound => $composableBuilder(
    column: $table.sound,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get style => $composableBuilder(
    column: $table.style,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAtMs => $composableBuilder(
    column: $table.startAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnnouncementQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnouncementQueueTable> {
  $$AnnouncementQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get reminderId => $composableBuilder(
    column: $table.reminderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get sound =>
      $composableBuilder(column: $table.sound, builder: (column) => column);

  GeneratedColumn<String> get style =>
      $composableBuilder(column: $table.style, builder: (column) => column);

  GeneratedColumn<DateTime> get entryCreatedAt => $composableBuilder(
    column: $table.entryCreatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startAtMs =>
      $composableBuilder(column: $table.startAtMs, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );
}

class $$AnnouncementQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnnouncementQueueTable,
          AnnouncementQueueData,
          $$AnnouncementQueueTableFilterComposer,
          $$AnnouncementQueueTableOrderingComposer,
          $$AnnouncementQueueTableAnnotationComposer,
          $$AnnouncementQueueTableCreateCompanionBuilder,
          $$AnnouncementQueueTableUpdateCompanionBuilder,
          (
            AnnouncementQueueData,
            BaseReferences<
              _$AppDatabase,
              $AnnouncementQueueTable,
              AnnouncementQueueData
            >,
          ),
          AnnouncementQueueData,
          PrefetchHooks Function()
        > {
  $$AnnouncementQueueTableTableManager(
    _$AppDatabase db,
    $AnnouncementQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnouncementQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnouncementQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnouncementQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> reminderId = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> sound = const Value.absent(),
                Value<String> style = const Value.absent(),
                Value<DateTime?> entryCreatedAt = const Value.absent(),
                Value<int> startAtMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnnouncementQueueCompanion(
                reminderId: reminderId,
                entryId: entryId,
                title: title,
                body: body,
                sound: sound,
                style: style,
                entryCreatedAt: entryCreatedAt,
                startAtMs: startAtMs,
                durationMs: durationMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String reminderId,
                required String entryId,
                required String title,
                required String body,
                Value<String?> sound = const Value.absent(),
                required String style,
                Value<DateTime?> entryCreatedAt = const Value.absent(),
                required int startAtMs,
                required int durationMs,
                Value<int> rowid = const Value.absent(),
              }) => AnnouncementQueueCompanion.insert(
                reminderId: reminderId,
                entryId: entryId,
                title: title,
                body: body,
                sound: sound,
                style: style,
                entryCreatedAt: entryCreatedAt,
                startAtMs: startAtMs,
                durationMs: durationMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnnouncementQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnnouncementQueueTable,
      AnnouncementQueueData,
      $$AnnouncementQueueTableFilterComposer,
      $$AnnouncementQueueTableOrderingComposer,
      $$AnnouncementQueueTableAnnotationComposer,
      $$AnnouncementQueueTableCreateCompanionBuilder,
      $$AnnouncementQueueTableUpdateCompanionBuilder,
      (
        AnnouncementQueueData,
        BaseReferences<
          _$AppDatabase,
          $AnnouncementQueueTable,
          AnnouncementQueueData
        >,
      ),
      AnnouncementQueueData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocationReminderIndexTableTableManager get locationReminderIndex =>
      $$LocationReminderIndexTableTableManager(_db, _db.locationReminderIndex);
  $$ActiveGeofencesTableTableManager get activeGeofences =>
      $$ActiveGeofencesTableTableManager(_db, _db.activeGeofences);
  $$PendingEntrySyncTableTableManager get pendingEntrySync =>
      $$PendingEntrySyncTableTableManager(_db, _db.pendingEntrySync);
  $$ReminderEventLogsTableTableManager get reminderEventLogs =>
      $$ReminderEventLogsTableTableManager(_db, _db.reminderEventLogs);
  $$AnnouncementQueueTableTableManager get announcementQueue =>
      $$AnnouncementQueueTableTableManager(_db, _db.announcementQueue);
}
