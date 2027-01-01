// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $UserProfilesTable extends UserProfiles
    with TableInfo<$UserProfilesTable, UserProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _goalMeta = const VerificationMeta('goal');
  @override
  late final GeneratedColumn<String> goal = GeneratedColumn<String>(
    'goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dislikesMeta = const VerificationMeta(
    'dislikes',
  );
  @override
  late final GeneratedColumn<String> dislikes = GeneratedColumn<String>(
    'dislikes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _depthPrefMeta = const VerificationMeta(
    'depthPref',
  );
  @override
  late final GeneratedColumn<String> depthPref = GeneratedColumn<String>(
    'depth_pref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('解读'),
  );
  static const VerificationMeta _knownDomainsMeta = const VerificationMeta(
    'knownDomains',
  );
  @override
  late final GeneratedColumn<String> knownDomains = GeneratedColumn<String>(
    'known_domains',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stage,
    goal,
    dislikes,
    depthPref,
    knownDomains,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    }
    if (data.containsKey('goal')) {
      context.handle(
        _goalMeta,
        goal.isAcceptableOrUnknown(data['goal']!, _goalMeta),
      );
    }
    if (data.containsKey('dislikes')) {
      context.handle(
        _dislikesMeta,
        dislikes.isAcceptableOrUnknown(data['dislikes']!, _dislikesMeta),
      );
    }
    if (data.containsKey('depth_pref')) {
      context.handle(
        _depthPrefMeta,
        depthPref.isAcceptableOrUnknown(data['depth_pref']!, _depthPrefMeta),
      );
    }
    if (data.containsKey('known_domains')) {
      context.handle(
        _knownDomainsMeta,
        knownDomains.isAcceptableOrUnknown(
          data['known_domains']!,
          _knownDomainsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      )!,
      goal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal'],
      )!,
      dislikes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dislikes'],
      )!,
      depthPref: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}depth_pref'],
      )!,
      knownDomains: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}known_domains'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserProfilesTable createAlias(String alias) {
    return $UserProfilesTable(attachedDatabase, alias);
  }
}

class UserProfile extends DataClass implements Insertable<UserProfile> {
  final int id;
  final String stage;
  final String goal;
  final String dislikes;
  final String depthPref;
  final String knownDomains;
  final DateTime createdAt;
  final DateTime updatedAt;
  const UserProfile({
    required this.id,
    required this.stage,
    required this.goal,
    required this.dislikes,
    required this.depthPref,
    required this.knownDomains,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['stage'] = Variable<String>(stage);
    map['goal'] = Variable<String>(goal);
    map['dislikes'] = Variable<String>(dislikes);
    map['depth_pref'] = Variable<String>(depthPref);
    map['known_domains'] = Variable<String>(knownDomains);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      id: Value(id),
      stage: Value(stage),
      goal: Value(goal),
      dislikes: Value(dislikes),
      depthPref: Value(depthPref),
      knownDomains: Value(knownDomains),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfile(
      id: serializer.fromJson<int>(json['id']),
      stage: serializer.fromJson<String>(json['stage']),
      goal: serializer.fromJson<String>(json['goal']),
      dislikes: serializer.fromJson<String>(json['dislikes']),
      depthPref: serializer.fromJson<String>(json['depthPref']),
      knownDomains: serializer.fromJson<String>(json['knownDomains']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stage': serializer.toJson<String>(stage),
      'goal': serializer.toJson<String>(goal),
      'dislikes': serializer.toJson<String>(dislikes),
      'depthPref': serializer.toJson<String>(depthPref),
      'knownDomains': serializer.toJson<String>(knownDomains),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserProfile copyWith({
    int? id,
    String? stage,
    String? goal,
    String? dislikes,
    String? depthPref,
    String? knownDomains,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserProfile(
    id: id ?? this.id,
    stage: stage ?? this.stage,
    goal: goal ?? this.goal,
    dislikes: dislikes ?? this.dislikes,
    depthPref: depthPref ?? this.depthPref,
    knownDomains: knownDomains ?? this.knownDomains,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserProfile copyWithCompanion(UserProfilesCompanion data) {
    return UserProfile(
      id: data.id.present ? data.id.value : this.id,
      stage: data.stage.present ? data.stage.value : this.stage,
      goal: data.goal.present ? data.goal.value : this.goal,
      dislikes: data.dislikes.present ? data.dislikes.value : this.dislikes,
      depthPref: data.depthPref.present ? data.depthPref.value : this.depthPref,
      knownDomains: data.knownDomains.present
          ? data.knownDomains.value
          : this.knownDomains,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfile(')
          ..write('id: $id, ')
          ..write('stage: $stage, ')
          ..write('goal: $goal, ')
          ..write('dislikes: $dislikes, ')
          ..write('depthPref: $depthPref, ')
          ..write('knownDomains: $knownDomains, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stage,
    goal,
    dislikes,
    depthPref,
    knownDomains,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfile &&
          other.id == this.id &&
          other.stage == this.stage &&
          other.goal == this.goal &&
          other.dislikes == this.dislikes &&
          other.depthPref == this.depthPref &&
          other.knownDomains == this.knownDomains &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfile> {
  final Value<int> id;
  final Value<String> stage;
  final Value<String> goal;
  final Value<String> dislikes;
  final Value<String> depthPref;
  final Value<String> knownDomains;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const UserProfilesCompanion({
    this.id = const Value.absent(),
    this.stage = const Value.absent(),
    this.goal = const Value.absent(),
    this.dislikes = const Value.absent(),
    this.depthPref = const Value.absent(),
    this.knownDomains = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.stage = const Value.absent(),
    this.goal = const Value.absent(),
    this.dislikes = const Value.absent(),
    this.depthPref = const Value.absent(),
    this.knownDomains = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<UserProfile> custom({
    Expression<int>? id,
    Expression<String>? stage,
    Expression<String>? goal,
    Expression<String>? dislikes,
    Expression<String>? depthPref,
    Expression<String>? knownDomains,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stage != null) 'stage': stage,
      if (goal != null) 'goal': goal,
      if (dislikes != null) 'dislikes': dislikes,
      if (depthPref != null) 'depth_pref': depthPref,
      if (knownDomains != null) 'known_domains': knownDomains,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  UserProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? stage,
    Value<String>? goal,
    Value<String>? dislikes,
    Value<String>? depthPref,
    Value<String>? knownDomains,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return UserProfilesCompanion(
      id: id ?? this.id,
      stage: stage ?? this.stage,
      goal: goal ?? this.goal,
      dislikes: dislikes ?? this.dislikes,
      depthPref: depthPref ?? this.depthPref,
      knownDomains: knownDomains ?? this.knownDomains,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (goal.present) {
      map['goal'] = Variable<String>(goal.value);
    }
    if (dislikes.present) {
      map['dislikes'] = Variable<String>(dislikes.value);
    }
    if (depthPref.present) {
      map['depth_pref'] = Variable<String>(depthPref.value);
    }
    if (knownDomains.present) {
      map['known_domains'] = Variable<String>(knownDomains.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfilesCompanion(')
          ..write('id: $id, ')
          ..write('stage: $stage, ')
          ..write('goal: $goal, ')
          ..write('dislikes: $dislikes, ')
          ..write('depthPref: $depthPref, ')
          ..write('knownDomains: $knownDomains, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, Subscription> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('rss'),
  );
  static const VerificationMeta _groupNameMeta = const VerificationMeta(
    'groupName',
  );
  @override
  late final GeneratedColumn<String> groupName = GeneratedColumn<String>(
    'group_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('未分组'),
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
  static const VerificationMeta _lastFetchAtMeta = const VerificationMeta(
    'lastFetchAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastFetchAt = GeneratedColumn<DateTime>(
    'last_fetch_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
    'etag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastModifiedMeta = const VerificationMeta(
    'lastModified',
  );
  @override
  late final GeneratedColumn<String> lastModified = GeneratedColumn<String>(
    'last_modified',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorCountMeta = const VerificationMeta(
    'errorCount',
  );
  @override
  late final GeneratedColumn<int> errorCount = GeneratedColumn<int>(
    'error_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    url,
    title,
    type,
    groupName,
    enabled,
    lastFetchAt,
    etag,
    lastModified,
    errorCount,
    lastError,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Subscription> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('group_name')) {
      context.handle(
        _groupNameMeta,
        groupName.isAcceptableOrUnknown(data['group_name']!, _groupNameMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('last_fetch_at')) {
      context.handle(
        _lastFetchAtMeta,
        lastFetchAt.isAcceptableOrUnknown(
          data['last_fetch_at']!,
          _lastFetchAtMeta,
        ),
      );
    }
    if (data.containsKey('etag')) {
      context.handle(
        _etagMeta,
        etag.isAcceptableOrUnknown(data['etag']!, _etagMeta),
      );
    }
    if (data.containsKey('last_modified')) {
      context.handle(
        _lastModifiedMeta,
        lastModified.isAcceptableOrUnknown(
          data['last_modified']!,
          _lastModifiedMeta,
        ),
      );
    }
    if (data.containsKey('error_count')) {
      context.handle(
        _errorCountMeta,
        errorCount.isAcceptableOrUnknown(data['error_count']!, _errorCountMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {url},
  ];
  @override
  Subscription map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Subscription(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      groupName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_name'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      lastFetchAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_fetch_at'],
      ),
      etag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etag'],
      ),
      lastModified: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_modified'],
      ),
      errorCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}error_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }
}

class Subscription extends DataClass implements Insertable<Subscription> {
  final int id;
  final String url;
  final String title;
  final String type;
  final String groupName;
  final bool enabled;
  final DateTime? lastFetchAt;
  final String? etag;
  final String? lastModified;
  final int errorCount;
  final String? lastError;
  final DateTime createdAt;
  const Subscription({
    required this.id,
    required this.url,
    required this.title,
    required this.type,
    required this.groupName,
    required this.enabled,
    this.lastFetchAt,
    this.etag,
    this.lastModified,
    required this.errorCount,
    this.lastError,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['url'] = Variable<String>(url);
    map['title'] = Variable<String>(title);
    map['type'] = Variable<String>(type);
    map['group_name'] = Variable<String>(groupName);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || lastFetchAt != null) {
      map['last_fetch_at'] = Variable<DateTime>(lastFetchAt);
    }
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    if (!nullToAbsent || lastModified != null) {
      map['last_modified'] = Variable<String>(lastModified);
    }
    map['error_count'] = Variable<int>(errorCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      id: Value(id),
      url: Value(url),
      title: Value(title),
      type: Value(type),
      groupName: Value(groupName),
      enabled: Value(enabled),
      lastFetchAt: lastFetchAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastFetchAt),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      lastModified: lastModified == null && nullToAbsent
          ? const Value.absent()
          : Value(lastModified),
      errorCount: Value(errorCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
    );
  }

  factory Subscription.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Subscription(
      id: serializer.fromJson<int>(json['id']),
      url: serializer.fromJson<String>(json['url']),
      title: serializer.fromJson<String>(json['title']),
      type: serializer.fromJson<String>(json['type']),
      groupName: serializer.fromJson<String>(json['groupName']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      lastFetchAt: serializer.fromJson<DateTime?>(json['lastFetchAt']),
      etag: serializer.fromJson<String?>(json['etag']),
      lastModified: serializer.fromJson<String?>(json['lastModified']),
      errorCount: serializer.fromJson<int>(json['errorCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'url': serializer.toJson<String>(url),
      'title': serializer.toJson<String>(title),
      'type': serializer.toJson<String>(type),
      'groupName': serializer.toJson<String>(groupName),
      'enabled': serializer.toJson<bool>(enabled),
      'lastFetchAt': serializer.toJson<DateTime?>(lastFetchAt),
      'etag': serializer.toJson<String?>(etag),
      'lastModified': serializer.toJson<String?>(lastModified),
      'errorCount': serializer.toJson<int>(errorCount),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Subscription copyWith({
    int? id,
    String? url,
    String? title,
    String? type,
    String? groupName,
    bool? enabled,
    Value<DateTime?> lastFetchAt = const Value.absent(),
    Value<String?> etag = const Value.absent(),
    Value<String?> lastModified = const Value.absent(),
    int? errorCount,
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
  }) => Subscription(
    id: id ?? this.id,
    url: url ?? this.url,
    title: title ?? this.title,
    type: type ?? this.type,
    groupName: groupName ?? this.groupName,
    enabled: enabled ?? this.enabled,
    lastFetchAt: lastFetchAt.present ? lastFetchAt.value : this.lastFetchAt,
    etag: etag.present ? etag.value : this.etag,
    lastModified: lastModified.present ? lastModified.value : this.lastModified,
    errorCount: errorCount ?? this.errorCount,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
  );
  Subscription copyWithCompanion(SubscriptionsCompanion data) {
    return Subscription(
      id: data.id.present ? data.id.value : this.id,
      url: data.url.present ? data.url.value : this.url,
      title: data.title.present ? data.title.value : this.title,
      type: data.type.present ? data.type.value : this.type,
      groupName: data.groupName.present ? data.groupName.value : this.groupName,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      lastFetchAt: data.lastFetchAt.present
          ? data.lastFetchAt.value
          : this.lastFetchAt,
      etag: data.etag.present ? data.etag.value : this.etag,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
      errorCount: data.errorCount.present
          ? data.errorCount.value
          : this.errorCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Subscription(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('groupName: $groupName, ')
          ..write('enabled: $enabled, ')
          ..write('lastFetchAt: $lastFetchAt, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('errorCount: $errorCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    url,
    title,
    type,
    groupName,
    enabled,
    lastFetchAt,
    etag,
    lastModified,
    errorCount,
    lastError,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Subscription &&
          other.id == this.id &&
          other.url == this.url &&
          other.title == this.title &&
          other.type == this.type &&
          other.groupName == this.groupName &&
          other.enabled == this.enabled &&
          other.lastFetchAt == this.lastFetchAt &&
          other.etag == this.etag &&
          other.lastModified == this.lastModified &&
          other.errorCount == this.errorCount &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt);
}

class SubscriptionsCompanion extends UpdateCompanion<Subscription> {
  final Value<int> id;
  final Value<String> url;
  final Value<String> title;
  final Value<String> type;
  final Value<String> groupName;
  final Value<bool> enabled;
  final Value<DateTime?> lastFetchAt;
  final Value<String?> etag;
  final Value<String?> lastModified;
  final Value<int> errorCount;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  const SubscriptionsCompanion({
    this.id = const Value.absent(),
    this.url = const Value.absent(),
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.groupName = const Value.absent(),
    this.enabled = const Value.absent(),
    this.lastFetchAt = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.errorCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    this.id = const Value.absent(),
    required String url,
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.groupName = const Value.absent(),
    this.enabled = const Value.absent(),
    this.lastFetchAt = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.errorCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : url = Value(url);
  static Insertable<Subscription> custom({
    Expression<int>? id,
    Expression<String>? url,
    Expression<String>? title,
    Expression<String>? type,
    Expression<String>? groupName,
    Expression<bool>? enabled,
    Expression<DateTime>? lastFetchAt,
    Expression<String>? etag,
    Expression<String>? lastModified,
    Expression<int>? errorCount,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      if (title != null) 'title': title,
      if (type != null) 'type': type,
      if (groupName != null) 'group_name': groupName,
      if (enabled != null) 'enabled': enabled,
      if (lastFetchAt != null) 'last_fetch_at': lastFetchAt,
      if (etag != null) 'etag': etag,
      if (lastModified != null) 'last_modified': lastModified,
      if (errorCount != null) 'error_count': errorCount,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<int>? id,
    Value<String>? url,
    Value<String>? title,
    Value<String>? type,
    Value<String>? groupName,
    Value<bool>? enabled,
    Value<DateTime?>? lastFetchAt,
    Value<String?>? etag,
    Value<String?>? lastModified,
    Value<int>? errorCount,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
  }) {
    return SubscriptionsCompanion(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      type: type ?? this.type,
      groupName: groupName ?? this.groupName,
      enabled: enabled ?? this.enabled,
      lastFetchAt: lastFetchAt ?? this.lastFetchAt,
      etag: etag ?? this.etag,
      lastModified: lastModified ?? this.lastModified,
      errorCount: errorCount ?? this.errorCount,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (groupName.present) {
      map['group_name'] = Variable<String>(groupName.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (lastFetchAt.present) {
      map['last_fetch_at'] = Variable<DateTime>(lastFetchAt.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<String>(lastModified.value);
    }
    if (errorCount.present) {
      map['error_count'] = Variable<int>(errorCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('groupName: $groupName, ')
          ..write('enabled: $enabled, ')
          ..write('lastFetchAt: $lastFetchAt, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('errorCount: $errorCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ArticlesTable extends Articles with TableInfo<$ArticlesTable, Article> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArticlesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _subscriptionIdMeta = const VerificationMeta(
    'subscriptionId',
  );
  @override
  late final GeneratedColumn<int> subscriptionId = GeneratedColumn<int>(
    'subscription_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta(
    'publishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _contentHtmlCacheMeta = const VerificationMeta(
    'contentHtmlCache',
  );
  @override
  late final GeneratedColumn<String> contentHtmlCache = GeneratedColumn<String>(
    'content_html_cache',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plainTextCacheMeta = const VerificationMeta(
    'plainTextCache',
  );
  @override
  late final GeneratedColumn<String> plainTextCache = GeneratedColumn<String>(
    'plain_text_cache',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _topicsMeta = const VerificationMeta('topics');
  @override
  late final GeneratedColumn<String> topics = GeneratedColumn<String>(
    'topics',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _depthTagMeta = const VerificationMeta(
    'depthTag',
  );
  @override
  late final GeneratedColumn<String> depthTag = GeneratedColumn<String>(
    'depth_tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('fetched'),
  );
  static const VerificationMeta _aiScoreMeta = const VerificationMeta(
    'aiScore',
  );
  @override
  late final GeneratedColumn<double> aiScore = GeneratedColumn<double>(
    'ai_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonTextMeta = const VerificationMeta(
    'reasonText',
  );
  @override
  late final GeneratedColumn<String> reasonText = GeneratedColumn<String>(
    'reason_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skipCountMeta = const VerificationMeta(
    'skipCount',
  );
  @override
  late final GeneratedColumn<int> skipCount = GeneratedColumn<int>(
    'skip_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _favoritedAtMeta = const VerificationMeta(
    'favoritedAt',
  );
  @override
  late final GeneratedColumn<DateTime> favoritedAt = GeneratedColumn<DateTime>(
    'favorited_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    subscriptionId,
    externalId,
    title,
    url,
    author,
    publishedAt,
    fetchedAt,
    contentHtmlCache,
    plainTextCache,
    summary,
    topics,
    depthTag,
    status,
    aiScore,
    reasonText,
    readAt,
    skipCount,
    favoritedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'articles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Article> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('subscription_id')) {
      context.handle(
        _subscriptionIdMeta,
        subscriptionId.isAcceptableOrUnknown(
          data['subscription_id']!,
          _subscriptionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriptionIdMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_externalIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(
          data['published_at']!,
          _publishedAtMeta,
        ),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    }
    if (data.containsKey('content_html_cache')) {
      context.handle(
        _contentHtmlCacheMeta,
        contentHtmlCache.isAcceptableOrUnknown(
          data['content_html_cache']!,
          _contentHtmlCacheMeta,
        ),
      );
    }
    if (data.containsKey('plain_text_cache')) {
      context.handle(
        _plainTextCacheMeta,
        plainTextCache.isAcceptableOrUnknown(
          data['plain_text_cache']!,
          _plainTextCacheMeta,
        ),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('topics')) {
      context.handle(
        _topicsMeta,
        topics.isAcceptableOrUnknown(data['topics']!, _topicsMeta),
      );
    }
    if (data.containsKey('depth_tag')) {
      context.handle(
        _depthTagMeta,
        depthTag.isAcceptableOrUnknown(data['depth_tag']!, _depthTagMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('ai_score')) {
      context.handle(
        _aiScoreMeta,
        aiScore.isAcceptableOrUnknown(data['ai_score']!, _aiScoreMeta),
      );
    }
    if (data.containsKey('reason_text')) {
      context.handle(
        _reasonTextMeta,
        reasonText.isAcceptableOrUnknown(data['reason_text']!, _reasonTextMeta),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('skip_count')) {
      context.handle(
        _skipCountMeta,
        skipCount.isAcceptableOrUnknown(data['skip_count']!, _skipCountMeta),
      );
    }
    if (data.containsKey('favorited_at')) {
      context.handle(
        _favoritedAtMeta,
        favoritedAt.isAcceptableOrUnknown(
          data['favorited_at']!,
          _favoritedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {url},
  ];
  @override
  Article map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Article(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      subscriptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscription_id'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      contentHtmlCache: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_html_cache'],
      ),
      plainTextCache: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plain_text_cache'],
      ),
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      ),
      topics: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topics'],
      )!,
      depthTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}depth_tag'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      aiScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ai_score'],
      ),
      reasonText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_text'],
      ),
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      ),
      skipCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}skip_count'],
      )!,
      favoritedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}favorited_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ArticlesTable createAlias(String alias) {
    return $ArticlesTable(attachedDatabase, alias);
  }
}

class Article extends DataClass implements Insertable<Article> {
  final int id;
  final int subscriptionId;
  final String externalId;
  final String title;
  final String url;
  final String? author;
  final DateTime? publishedAt;
  final DateTime fetchedAt;
  final String? contentHtmlCache;
  final String? plainTextCache;
  final String? summary;
  final String topics;
  final String? depthTag;
  final String status;
  final double? aiScore;
  final String? reasonText;
  final DateTime? readAt;
  final int skipCount;
  final DateTime? favoritedAt;
  final DateTime createdAt;
  const Article({
    required this.id,
    required this.subscriptionId,
    required this.externalId,
    required this.title,
    required this.url,
    this.author,
    this.publishedAt,
    required this.fetchedAt,
    this.contentHtmlCache,
    this.plainTextCache,
    this.summary,
    required this.topics,
    this.depthTag,
    required this.status,
    this.aiScore,
    this.reasonText,
    this.readAt,
    required this.skipCount,
    this.favoritedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['subscription_id'] = Variable<int>(subscriptionId);
    map['external_id'] = Variable<String>(externalId);
    map['title'] = Variable<String>(title);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || publishedAt != null) {
      map['published_at'] = Variable<DateTime>(publishedAt);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || contentHtmlCache != null) {
      map['content_html_cache'] = Variable<String>(contentHtmlCache);
    }
    if (!nullToAbsent || plainTextCache != null) {
      map['plain_text_cache'] = Variable<String>(plainTextCache);
    }
    if (!nullToAbsent || summary != null) {
      map['summary'] = Variable<String>(summary);
    }
    map['topics'] = Variable<String>(topics);
    if (!nullToAbsent || depthTag != null) {
      map['depth_tag'] = Variable<String>(depthTag);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || aiScore != null) {
      map['ai_score'] = Variable<double>(aiScore);
    }
    if (!nullToAbsent || reasonText != null) {
      map['reason_text'] = Variable<String>(reasonText);
    }
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<DateTime>(readAt);
    }
    map['skip_count'] = Variable<int>(skipCount);
    if (!nullToAbsent || favoritedAt != null) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ArticlesCompanion toCompanion(bool nullToAbsent) {
    return ArticlesCompanion(
      id: Value(id),
      subscriptionId: Value(subscriptionId),
      externalId: Value(externalId),
      title: Value(title),
      url: Value(url),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      publishedAt: publishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedAt),
      fetchedAt: Value(fetchedAt),
      contentHtmlCache: contentHtmlCache == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHtmlCache),
      plainTextCache: plainTextCache == null && nullToAbsent
          ? const Value.absent()
          : Value(plainTextCache),
      summary: summary == null && nullToAbsent
          ? const Value.absent()
          : Value(summary),
      topics: Value(topics),
      depthTag: depthTag == null && nullToAbsent
          ? const Value.absent()
          : Value(depthTag),
      status: Value(status),
      aiScore: aiScore == null && nullToAbsent
          ? const Value.absent()
          : Value(aiScore),
      reasonText: reasonText == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonText),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
      skipCount: Value(skipCount),
      favoritedAt: favoritedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(favoritedAt),
      createdAt: Value(createdAt),
    );
  }

  factory Article.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Article(
      id: serializer.fromJson<int>(json['id']),
      subscriptionId: serializer.fromJson<int>(json['subscriptionId']),
      externalId: serializer.fromJson<String>(json['externalId']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String>(json['url']),
      author: serializer.fromJson<String?>(json['author']),
      publishedAt: serializer.fromJson<DateTime?>(json['publishedAt']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      contentHtmlCache: serializer.fromJson<String?>(json['contentHtmlCache']),
      plainTextCache: serializer.fromJson<String?>(json['plainTextCache']),
      summary: serializer.fromJson<String?>(json['summary']),
      topics: serializer.fromJson<String>(json['topics']),
      depthTag: serializer.fromJson<String?>(json['depthTag']),
      status: serializer.fromJson<String>(json['status']),
      aiScore: serializer.fromJson<double?>(json['aiScore']),
      reasonText: serializer.fromJson<String?>(json['reasonText']),
      readAt: serializer.fromJson<DateTime?>(json['readAt']),
      skipCount: serializer.fromJson<int>(json['skipCount']),
      favoritedAt: serializer.fromJson<DateTime?>(json['favoritedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'subscriptionId': serializer.toJson<int>(subscriptionId),
      'externalId': serializer.toJson<String>(externalId),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String>(url),
      'author': serializer.toJson<String?>(author),
      'publishedAt': serializer.toJson<DateTime?>(publishedAt),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'contentHtmlCache': serializer.toJson<String?>(contentHtmlCache),
      'plainTextCache': serializer.toJson<String?>(plainTextCache),
      'summary': serializer.toJson<String?>(summary),
      'topics': serializer.toJson<String>(topics),
      'depthTag': serializer.toJson<String?>(depthTag),
      'status': serializer.toJson<String>(status),
      'aiScore': serializer.toJson<double?>(aiScore),
      'reasonText': serializer.toJson<String?>(reasonText),
      'readAt': serializer.toJson<DateTime?>(readAt),
      'skipCount': serializer.toJson<int>(skipCount),
      'favoritedAt': serializer.toJson<DateTime?>(favoritedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Article copyWith({
    int? id,
    int? subscriptionId,
    String? externalId,
    String? title,
    String? url,
    Value<String?> author = const Value.absent(),
    Value<DateTime?> publishedAt = const Value.absent(),
    DateTime? fetchedAt,
    Value<String?> contentHtmlCache = const Value.absent(),
    Value<String?> plainTextCache = const Value.absent(),
    Value<String?> summary = const Value.absent(),
    String? topics,
    Value<String?> depthTag = const Value.absent(),
    String? status,
    Value<double?> aiScore = const Value.absent(),
    Value<String?> reasonText = const Value.absent(),
    Value<DateTime?> readAt = const Value.absent(),
    int? skipCount,
    Value<DateTime?> favoritedAt = const Value.absent(),
    DateTime? createdAt,
  }) => Article(
    id: id ?? this.id,
    subscriptionId: subscriptionId ?? this.subscriptionId,
    externalId: externalId ?? this.externalId,
    title: title ?? this.title,
    url: url ?? this.url,
    author: author.present ? author.value : this.author,
    publishedAt: publishedAt.present ? publishedAt.value : this.publishedAt,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    contentHtmlCache: contentHtmlCache.present
        ? contentHtmlCache.value
        : this.contentHtmlCache,
    plainTextCache: plainTextCache.present
        ? plainTextCache.value
        : this.plainTextCache,
    summary: summary.present ? summary.value : this.summary,
    topics: topics ?? this.topics,
    depthTag: depthTag.present ? depthTag.value : this.depthTag,
    status: status ?? this.status,
    aiScore: aiScore.present ? aiScore.value : this.aiScore,
    reasonText: reasonText.present ? reasonText.value : this.reasonText,
    readAt: readAt.present ? readAt.value : this.readAt,
    skipCount: skipCount ?? this.skipCount,
    favoritedAt: favoritedAt.present ? favoritedAt.value : this.favoritedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  Article copyWithCompanion(ArticlesCompanion data) {
    return Article(
      id: data.id.present ? data.id.value : this.id,
      subscriptionId: data.subscriptionId.present
          ? data.subscriptionId.value
          : this.subscriptionId,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      author: data.author.present ? data.author.value : this.author,
      publishedAt: data.publishedAt.present
          ? data.publishedAt.value
          : this.publishedAt,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      contentHtmlCache: data.contentHtmlCache.present
          ? data.contentHtmlCache.value
          : this.contentHtmlCache,
      plainTextCache: data.plainTextCache.present
          ? data.plainTextCache.value
          : this.plainTextCache,
      summary: data.summary.present ? data.summary.value : this.summary,
      topics: data.topics.present ? data.topics.value : this.topics,
      depthTag: data.depthTag.present ? data.depthTag.value : this.depthTag,
      status: data.status.present ? data.status.value : this.status,
      aiScore: data.aiScore.present ? data.aiScore.value : this.aiScore,
      reasonText: data.reasonText.present
          ? data.reasonText.value
          : this.reasonText,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      skipCount: data.skipCount.present ? data.skipCount.value : this.skipCount,
      favoritedAt: data.favoritedAt.present
          ? data.favoritedAt.value
          : this.favoritedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Article(')
          ..write('id: $id, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('externalId: $externalId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('author: $author, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('contentHtmlCache: $contentHtmlCache, ')
          ..write('plainTextCache: $plainTextCache, ')
          ..write('summary: $summary, ')
          ..write('topics: $topics, ')
          ..write('depthTag: $depthTag, ')
          ..write('status: $status, ')
          ..write('aiScore: $aiScore, ')
          ..write('reasonText: $reasonText, ')
          ..write('readAt: $readAt, ')
          ..write('skipCount: $skipCount, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    subscriptionId,
    externalId,
    title,
    url,
    author,
    publishedAt,
    fetchedAt,
    contentHtmlCache,
    plainTextCache,
    summary,
    topics,
    depthTag,
    status,
    aiScore,
    reasonText,
    readAt,
    skipCount,
    favoritedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Article &&
          other.id == this.id &&
          other.subscriptionId == this.subscriptionId &&
          other.externalId == this.externalId &&
          other.title == this.title &&
          other.url == this.url &&
          other.author == this.author &&
          other.publishedAt == this.publishedAt &&
          other.fetchedAt == this.fetchedAt &&
          other.contentHtmlCache == this.contentHtmlCache &&
          other.plainTextCache == this.plainTextCache &&
          other.summary == this.summary &&
          other.topics == this.topics &&
          other.depthTag == this.depthTag &&
          other.status == this.status &&
          other.aiScore == this.aiScore &&
          other.reasonText == this.reasonText &&
          other.readAt == this.readAt &&
          other.skipCount == this.skipCount &&
          other.favoritedAt == this.favoritedAt &&
          other.createdAt == this.createdAt);
}

class ArticlesCompanion extends UpdateCompanion<Article> {
  final Value<int> id;
  final Value<int> subscriptionId;
  final Value<String> externalId;
  final Value<String> title;
  final Value<String> url;
  final Value<String?> author;
  final Value<DateTime?> publishedAt;
  final Value<DateTime> fetchedAt;
  final Value<String?> contentHtmlCache;
  final Value<String?> plainTextCache;
  final Value<String?> summary;
  final Value<String> topics;
  final Value<String?> depthTag;
  final Value<String> status;
  final Value<double?> aiScore;
  final Value<String?> reasonText;
  final Value<DateTime?> readAt;
  final Value<int> skipCount;
  final Value<DateTime?> favoritedAt;
  final Value<DateTime> createdAt;
  const ArticlesCompanion({
    this.id = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.externalId = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.author = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.contentHtmlCache = const Value.absent(),
    this.plainTextCache = const Value.absent(),
    this.summary = const Value.absent(),
    this.topics = const Value.absent(),
    this.depthTag = const Value.absent(),
    this.status = const Value.absent(),
    this.aiScore = const Value.absent(),
    this.reasonText = const Value.absent(),
    this.readAt = const Value.absent(),
    this.skipCount = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ArticlesCompanion.insert({
    this.id = const Value.absent(),
    required int subscriptionId,
    required String externalId,
    required String title,
    required String url,
    this.author = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.contentHtmlCache = const Value.absent(),
    this.plainTextCache = const Value.absent(),
    this.summary = const Value.absent(),
    this.topics = const Value.absent(),
    this.depthTag = const Value.absent(),
    this.status = const Value.absent(),
    this.aiScore = const Value.absent(),
    this.reasonText = const Value.absent(),
    this.readAt = const Value.absent(),
    this.skipCount = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : subscriptionId = Value(subscriptionId),
       externalId = Value(externalId),
       title = Value(title),
       url = Value(url);
  static Insertable<Article> custom({
    Expression<int>? id,
    Expression<int>? subscriptionId,
    Expression<String>? externalId,
    Expression<String>? title,
    Expression<String>? url,
    Expression<String>? author,
    Expression<DateTime>? publishedAt,
    Expression<DateTime>? fetchedAt,
    Expression<String>? contentHtmlCache,
    Expression<String>? plainTextCache,
    Expression<String>? summary,
    Expression<String>? topics,
    Expression<String>? depthTag,
    Expression<String>? status,
    Expression<double>? aiScore,
    Expression<String>? reasonText,
    Expression<DateTime>? readAt,
    Expression<int>? skipCount,
    Expression<DateTime>? favoritedAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      if (externalId != null) 'external_id': externalId,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (author != null) 'author': author,
      if (publishedAt != null) 'published_at': publishedAt,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (contentHtmlCache != null) 'content_html_cache': contentHtmlCache,
      if (plainTextCache != null) 'plain_text_cache': plainTextCache,
      if (summary != null) 'summary': summary,
      if (topics != null) 'topics': topics,
      if (depthTag != null) 'depth_tag': depthTag,
      if (status != null) 'status': status,
      if (aiScore != null) 'ai_score': aiScore,
      if (reasonText != null) 'reason_text': reasonText,
      if (readAt != null) 'read_at': readAt,
      if (skipCount != null) 'skip_count': skipCount,
      if (favoritedAt != null) 'favorited_at': favoritedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ArticlesCompanion copyWith({
    Value<int>? id,
    Value<int>? subscriptionId,
    Value<String>? externalId,
    Value<String>? title,
    Value<String>? url,
    Value<String?>? author,
    Value<DateTime?>? publishedAt,
    Value<DateTime>? fetchedAt,
    Value<String?>? contentHtmlCache,
    Value<String?>? plainTextCache,
    Value<String?>? summary,
    Value<String>? topics,
    Value<String?>? depthTag,
    Value<String>? status,
    Value<double?>? aiScore,
    Value<String?>? reasonText,
    Value<DateTime?>? readAt,
    Value<int>? skipCount,
    Value<DateTime?>? favoritedAt,
    Value<DateTime>? createdAt,
  }) {
    return ArticlesCompanion(
      id: id ?? this.id,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      externalId: externalId ?? this.externalId,
      title: title ?? this.title,
      url: url ?? this.url,
      author: author ?? this.author,
      publishedAt: publishedAt ?? this.publishedAt,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      contentHtmlCache: contentHtmlCache ?? this.contentHtmlCache,
      plainTextCache: plainTextCache ?? this.plainTextCache,
      summary: summary ?? this.summary,
      topics: topics ?? this.topics,
      depthTag: depthTag ?? this.depthTag,
      status: status ?? this.status,
      aiScore: aiScore ?? this.aiScore,
      reasonText: reasonText ?? this.reasonText,
      readAt: readAt ?? this.readAt,
      skipCount: skipCount ?? this.skipCount,
      favoritedAt: favoritedAt ?? this.favoritedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (subscriptionId.present) {
      map['subscription_id'] = Variable<int>(subscriptionId.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (contentHtmlCache.present) {
      map['content_html_cache'] = Variable<String>(contentHtmlCache.value);
    }
    if (plainTextCache.present) {
      map['plain_text_cache'] = Variable<String>(plainTextCache.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (topics.present) {
      map['topics'] = Variable<String>(topics.value);
    }
    if (depthTag.present) {
      map['depth_tag'] = Variable<String>(depthTag.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (aiScore.present) {
      map['ai_score'] = Variable<double>(aiScore.value);
    }
    if (reasonText.present) {
      map['reason_text'] = Variable<String>(reasonText.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    if (skipCount.present) {
      map['skip_count'] = Variable<int>(skipCount.value);
    }
    if (favoritedAt.present) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArticlesCompanion(')
          ..write('id: $id, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('externalId: $externalId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('author: $author, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('contentHtmlCache: $contentHtmlCache, ')
          ..write('plainTextCache: $plainTextCache, ')
          ..write('summary: $summary, ')
          ..write('topics: $topics, ')
          ..write('depthTag: $depthTag, ')
          ..write('status: $status, ')
          ..write('aiScore: $aiScore, ')
          ..write('reasonText: $reasonText, ')
          ..write('readAt: $readAt, ')
          ..write('skipCount: $skipCount, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DomainsTable extends Domains with TableInfo<$DomainsTable, Domain> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DomainsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('用户自定义'),
  );
  static const VerificationMeta _waterLevelMeta = const VerificationMeta(
    'waterLevel',
  );
  @override
  late final GeneratedColumn<int> waterLevel = GeneratedColumn<int>(
    'water_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _levelUpdatedAtMeta = const VerificationMeta(
    'levelUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> levelUpdatedAt =
      GeneratedColumn<DateTime>(
        'level_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    parentId,
    source,
    waterLevel,
    levelUpdatedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'domains';
  @override
  VerificationContext validateIntegrity(
    Insertable<Domain> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('water_level')) {
      context.handle(
        _waterLevelMeta,
        waterLevel.isAcceptableOrUnknown(data['water_level']!, _waterLevelMeta),
      );
    }
    if (data.containsKey('level_updated_at')) {
      context.handle(
        _levelUpdatedAtMeta,
        levelUpdatedAt.isAcceptableOrUnknown(
          data['level_updated_at']!,
          _levelUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {name},
  ];
  @override
  Domain map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Domain(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      waterLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_level'],
      )!,
      levelUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}level_updated_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DomainsTable createAlias(String alias) {
    return $DomainsTable(attachedDatabase, alias);
  }
}

class Domain extends DataClass implements Insertable<Domain> {
  final int id;
  final String name;
  final int? parentId;
  final String source;
  final int waterLevel;
  final DateTime levelUpdatedAt;
  final DateTime createdAt;
  const Domain({
    required this.id,
    required this.name,
    this.parentId,
    required this.source,
    required this.waterLevel,
    required this.levelUpdatedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    map['source'] = Variable<String>(source);
    map['water_level'] = Variable<int>(waterLevel);
    map['level_updated_at'] = Variable<DateTime>(levelUpdatedAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DomainsCompanion toCompanion(bool nullToAbsent) {
    return DomainsCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      source: Value(source),
      waterLevel: Value(waterLevel),
      levelUpdatedAt: Value(levelUpdatedAt),
      createdAt: Value(createdAt),
    );
  }

  factory Domain.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Domain(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      source: serializer.fromJson<String>(json['source']),
      waterLevel: serializer.fromJson<int>(json['waterLevel']),
      levelUpdatedAt: serializer.fromJson<DateTime>(json['levelUpdatedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<int?>(parentId),
      'source': serializer.toJson<String>(source),
      'waterLevel': serializer.toJson<int>(waterLevel),
      'levelUpdatedAt': serializer.toJson<DateTime>(levelUpdatedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Domain copyWith({
    int? id,
    String? name,
    Value<int?> parentId = const Value.absent(),
    String? source,
    int? waterLevel,
    DateTime? levelUpdatedAt,
    DateTime? createdAt,
  }) => Domain(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
    source: source ?? this.source,
    waterLevel: waterLevel ?? this.waterLevel,
    levelUpdatedAt: levelUpdatedAt ?? this.levelUpdatedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  Domain copyWithCompanion(DomainsCompanion data) {
    return Domain(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      source: data.source.present ? data.source.value : this.source,
      waterLevel: data.waterLevel.present
          ? data.waterLevel.value
          : this.waterLevel,
      levelUpdatedAt: data.levelUpdatedAt.present
          ? data.levelUpdatedAt.value
          : this.levelUpdatedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Domain(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('source: $source, ')
          ..write('waterLevel: $waterLevel, ')
          ..write('levelUpdatedAt: $levelUpdatedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    parentId,
    source,
    waterLevel,
    levelUpdatedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Domain &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId &&
          other.source == this.source &&
          other.waterLevel == this.waterLevel &&
          other.levelUpdatedAt == this.levelUpdatedAt &&
          other.createdAt == this.createdAt);
}

class DomainsCompanion extends UpdateCompanion<Domain> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> parentId;
  final Value<String> source;
  final Value<int> waterLevel;
  final Value<DateTime> levelUpdatedAt;
  final Value<DateTime> createdAt;
  const DomainsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
    this.source = const Value.absent(),
    this.waterLevel = const Value.absent(),
    this.levelUpdatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DomainsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.parentId = const Value.absent(),
    this.source = const Value.absent(),
    this.waterLevel = const Value.absent(),
    this.levelUpdatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Domain> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? parentId,
    Expression<String>? source,
    Expression<int>? waterLevel,
    Expression<DateTime>? levelUpdatedAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (source != null) 'source': source,
      if (waterLevel != null) 'water_level': waterLevel,
      if (levelUpdatedAt != null) 'level_updated_at': levelUpdatedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DomainsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? parentId,
    Value<String>? source,
    Value<int>? waterLevel,
    Value<DateTime>? levelUpdatedAt,
    Value<DateTime>? createdAt,
  }) {
    return DomainsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      source: source ?? this.source,
      waterLevel: waterLevel ?? this.waterLevel,
      levelUpdatedAt: levelUpdatedAt ?? this.levelUpdatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (waterLevel.present) {
      map['water_level'] = Variable<int>(waterLevel.value);
    }
    if (levelUpdatedAt.present) {
      map['level_updated_at'] = Variable<DateTime>(levelUpdatedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DomainsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('source: $source, ')
          ..write('waterLevel: $waterLevel, ')
          ..write('levelUpdatedAt: $levelUpdatedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $WaterLevelLogsTable extends WaterLevelLogs
    with TableInfo<$WaterLevelLogsTable, WaterLevelLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaterLevelLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _domainIdMeta = const VerificationMeta(
    'domainId',
  );
  @override
  late final GeneratedColumn<int> domainId = GeneratedColumn<int>(
    'domain_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldLevelMeta = const VerificationMeta(
    'oldLevel',
  );
  @override
  late final GeneratedColumn<int> oldLevel = GeneratedColumn<int>(
    'old_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _newLevelMeta = const VerificationMeta(
    'newLevel',
  );
  @override
  late final GeneratedColumn<int> newLevel = GeneratedColumn<int>(
    'new_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerTypeMeta = const VerificationMeta(
    'triggerType',
  );
  @override
  late final GeneratedColumn<String> triggerType = GeneratedColumn<String>(
    'trigger_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evidenceRefsMeta = const VerificationMeta(
    'evidenceRefs',
  );
  @override
  late final GeneratedColumn<String> evidenceRefs = GeneratedColumn<String>(
    'evidence_refs',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    domainId,
    oldLevel,
    newLevel,
    triggerType,
    evidenceRefs,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'water_level_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<WaterLevelLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('domain_id')) {
      context.handle(
        _domainIdMeta,
        domainId.isAcceptableOrUnknown(data['domain_id']!, _domainIdMeta),
      );
    } else if (isInserting) {
      context.missing(_domainIdMeta);
    }
    if (data.containsKey('old_level')) {
      context.handle(
        _oldLevelMeta,
        oldLevel.isAcceptableOrUnknown(data['old_level']!, _oldLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_oldLevelMeta);
    }
    if (data.containsKey('new_level')) {
      context.handle(
        _newLevelMeta,
        newLevel.isAcceptableOrUnknown(data['new_level']!, _newLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_newLevelMeta);
    }
    if (data.containsKey('trigger_type')) {
      context.handle(
        _triggerTypeMeta,
        triggerType.isAcceptableOrUnknown(
          data['trigger_type']!,
          _triggerTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerTypeMeta);
    }
    if (data.containsKey('evidence_refs')) {
      context.handle(
        _evidenceRefsMeta,
        evidenceRefs.isAcceptableOrUnknown(
          data['evidence_refs']!,
          _evidenceRefsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WaterLevelLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WaterLevelLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      domainId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}domain_id'],
      )!,
      oldLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}old_level'],
      )!,
      newLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}new_level'],
      )!,
      triggerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_type'],
      )!,
      evidenceRefs: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_refs'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WaterLevelLogsTable createAlias(String alias) {
    return $WaterLevelLogsTable(attachedDatabase, alias);
  }
}

class WaterLevelLog extends DataClass implements Insertable<WaterLevelLog> {
  final int id;
  final int domainId;
  final int oldLevel;
  final int newLevel;
  final String triggerType;
  final String evidenceRefs;
  final DateTime createdAt;
  const WaterLevelLog({
    required this.id,
    required this.domainId,
    required this.oldLevel,
    required this.newLevel,
    required this.triggerType,
    required this.evidenceRefs,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['domain_id'] = Variable<int>(domainId);
    map['old_level'] = Variable<int>(oldLevel);
    map['new_level'] = Variable<int>(newLevel);
    map['trigger_type'] = Variable<String>(triggerType);
    map['evidence_refs'] = Variable<String>(evidenceRefs);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WaterLevelLogsCompanion toCompanion(bool nullToAbsent) {
    return WaterLevelLogsCompanion(
      id: Value(id),
      domainId: Value(domainId),
      oldLevel: Value(oldLevel),
      newLevel: Value(newLevel),
      triggerType: Value(triggerType),
      evidenceRefs: Value(evidenceRefs),
      createdAt: Value(createdAt),
    );
  }

  factory WaterLevelLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WaterLevelLog(
      id: serializer.fromJson<int>(json['id']),
      domainId: serializer.fromJson<int>(json['domainId']),
      oldLevel: serializer.fromJson<int>(json['oldLevel']),
      newLevel: serializer.fromJson<int>(json['newLevel']),
      triggerType: serializer.fromJson<String>(json['triggerType']),
      evidenceRefs: serializer.fromJson<String>(json['evidenceRefs']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'domainId': serializer.toJson<int>(domainId),
      'oldLevel': serializer.toJson<int>(oldLevel),
      'newLevel': serializer.toJson<int>(newLevel),
      'triggerType': serializer.toJson<String>(triggerType),
      'evidenceRefs': serializer.toJson<String>(evidenceRefs),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WaterLevelLog copyWith({
    int? id,
    int? domainId,
    int? oldLevel,
    int? newLevel,
    String? triggerType,
    String? evidenceRefs,
    DateTime? createdAt,
  }) => WaterLevelLog(
    id: id ?? this.id,
    domainId: domainId ?? this.domainId,
    oldLevel: oldLevel ?? this.oldLevel,
    newLevel: newLevel ?? this.newLevel,
    triggerType: triggerType ?? this.triggerType,
    evidenceRefs: evidenceRefs ?? this.evidenceRefs,
    createdAt: createdAt ?? this.createdAt,
  );
  WaterLevelLog copyWithCompanion(WaterLevelLogsCompanion data) {
    return WaterLevelLog(
      id: data.id.present ? data.id.value : this.id,
      domainId: data.domainId.present ? data.domainId.value : this.domainId,
      oldLevel: data.oldLevel.present ? data.oldLevel.value : this.oldLevel,
      newLevel: data.newLevel.present ? data.newLevel.value : this.newLevel,
      triggerType: data.triggerType.present
          ? data.triggerType.value
          : this.triggerType,
      evidenceRefs: data.evidenceRefs.present
          ? data.evidenceRefs.value
          : this.evidenceRefs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WaterLevelLog(')
          ..write('id: $id, ')
          ..write('domainId: $domainId, ')
          ..write('oldLevel: $oldLevel, ')
          ..write('newLevel: $newLevel, ')
          ..write('triggerType: $triggerType, ')
          ..write('evidenceRefs: $evidenceRefs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    domainId,
    oldLevel,
    newLevel,
    triggerType,
    evidenceRefs,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WaterLevelLog &&
          other.id == this.id &&
          other.domainId == this.domainId &&
          other.oldLevel == this.oldLevel &&
          other.newLevel == this.newLevel &&
          other.triggerType == this.triggerType &&
          other.evidenceRefs == this.evidenceRefs &&
          other.createdAt == this.createdAt);
}

class WaterLevelLogsCompanion extends UpdateCompanion<WaterLevelLog> {
  final Value<int> id;
  final Value<int> domainId;
  final Value<int> oldLevel;
  final Value<int> newLevel;
  final Value<String> triggerType;
  final Value<String> evidenceRefs;
  final Value<DateTime> createdAt;
  const WaterLevelLogsCompanion({
    this.id = const Value.absent(),
    this.domainId = const Value.absent(),
    this.oldLevel = const Value.absent(),
    this.newLevel = const Value.absent(),
    this.triggerType = const Value.absent(),
    this.evidenceRefs = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  WaterLevelLogsCompanion.insert({
    this.id = const Value.absent(),
    required int domainId,
    required int oldLevel,
    required int newLevel,
    required String triggerType,
    this.evidenceRefs = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : domainId = Value(domainId),
       oldLevel = Value(oldLevel),
       newLevel = Value(newLevel),
       triggerType = Value(triggerType);
  static Insertable<WaterLevelLog> custom({
    Expression<int>? id,
    Expression<int>? domainId,
    Expression<int>? oldLevel,
    Expression<int>? newLevel,
    Expression<String>? triggerType,
    Expression<String>? evidenceRefs,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (domainId != null) 'domain_id': domainId,
      if (oldLevel != null) 'old_level': oldLevel,
      if (newLevel != null) 'new_level': newLevel,
      if (triggerType != null) 'trigger_type': triggerType,
      if (evidenceRefs != null) 'evidence_refs': evidenceRefs,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  WaterLevelLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? domainId,
    Value<int>? oldLevel,
    Value<int>? newLevel,
    Value<String>? triggerType,
    Value<String>? evidenceRefs,
    Value<DateTime>? createdAt,
  }) {
    return WaterLevelLogsCompanion(
      id: id ?? this.id,
      domainId: domainId ?? this.domainId,
      oldLevel: oldLevel ?? this.oldLevel,
      newLevel: newLevel ?? this.newLevel,
      triggerType: triggerType ?? this.triggerType,
      evidenceRefs: evidenceRefs ?? this.evidenceRefs,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (domainId.present) {
      map['domain_id'] = Variable<int>(domainId.value);
    }
    if (oldLevel.present) {
      map['old_level'] = Variable<int>(oldLevel.value);
    }
    if (newLevel.present) {
      map['new_level'] = Variable<int>(newLevel.value);
    }
    if (triggerType.present) {
      map['trigger_type'] = Variable<String>(triggerType.value);
    }
    if (evidenceRefs.present) {
      map['evidence_refs'] = Variable<String>(evidenceRefs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaterLevelLogsCompanion(')
          ..write('id: $id, ')
          ..write('domainId: $domainId, ')
          ..write('oldLevel: $oldLevel, ')
          ..write('newLevel: $newLevel, ')
          ..write('triggerType: $triggerType, ')
          ..write('evidenceRefs: $evidenceRefs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $UserNotesTable extends UserNotes
    with TableInfo<$UserNotesTable, UserNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserNotesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quoteTextMeta = const VerificationMeta(
    'quoteText',
  );
  @override
  late final GeneratedColumn<String> quoteText = GeneratedColumn<String>(
    'quote_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _offsetStartMeta = const VerificationMeta(
    'offsetStart',
  );
  @override
  late final GeneratedColumn<int> offsetStart = GeneratedColumn<int>(
    'offset_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _offsetEndMeta = const VerificationMeta(
    'offsetEnd',
  );
  @override
  late final GeneratedColumn<int> offsetEnd = GeneratedColumn<int>(
    'offset_end',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _selfRatingMeta = const VerificationMeta(
    'selfRating',
  );
  @override
  late final GeneratedColumn<String> selfRating = GeneratedColumn<String>(
    'self_rating',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteTextMeta = const VerificationMeta(
    'noteText',
  );
  @override
  late final GeneratedColumn<String> noteText = GeneratedColumn<String>(
    'note_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _surfacedCountMeta = const VerificationMeta(
    'surfacedCount',
  );
  @override
  late final GeneratedColumn<int> surfacedCount = GeneratedColumn<int>(
    'surfaced_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    articleId,
    quoteText,
    offsetStart,
    offsetEnd,
    selfRating,
    noteText,
    createdAt,
    surfacedCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_articleIdMeta);
    }
    if (data.containsKey('quote_text')) {
      context.handle(
        _quoteTextMeta,
        quoteText.isAcceptableOrUnknown(data['quote_text']!, _quoteTextMeta),
      );
    }
    if (data.containsKey('offset_start')) {
      context.handle(
        _offsetStartMeta,
        offsetStart.isAcceptableOrUnknown(
          data['offset_start']!,
          _offsetStartMeta,
        ),
      );
    }
    if (data.containsKey('offset_end')) {
      context.handle(
        _offsetEndMeta,
        offsetEnd.isAcceptableOrUnknown(data['offset_end']!, _offsetEndMeta),
      );
    }
    if (data.containsKey('self_rating')) {
      context.handle(
        _selfRatingMeta,
        selfRating.isAcceptableOrUnknown(data['self_rating']!, _selfRatingMeta),
      );
    }
    if (data.containsKey('note_text')) {
      context.handle(
        _noteTextMeta,
        noteText.isAcceptableOrUnknown(data['note_text']!, _noteTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('surfaced_count')) {
      context.handle(
        _surfacedCountMeta,
        surfacedCount.isAcceptableOrUnknown(
          data['surfaced_count']!,
          _surfacedCountMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserNote(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      )!,
      quoteText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_text'],
      )!,
      offsetStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_start'],
      )!,
      offsetEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_end'],
      )!,
      selfRating: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}self_rating'],
      ),
      noteText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_text'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      surfacedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surfaced_count'],
      )!,
    );
  }

  @override
  $UserNotesTable createAlias(String alias) {
    return $UserNotesTable(attachedDatabase, alias);
  }
}

class UserNote extends DataClass implements Insertable<UserNote> {
  final int id;
  final int articleId;
  final String quoteText;
  final int offsetStart;
  final int offsetEnd;
  final String? selfRating;
  final String noteText;
  final DateTime createdAt;
  final int surfacedCount;
  const UserNote({
    required this.id,
    required this.articleId,
    required this.quoteText,
    required this.offsetStart,
    required this.offsetEnd,
    this.selfRating,
    required this.noteText,
    required this.createdAt,
    required this.surfacedCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['article_id'] = Variable<int>(articleId);
    map['quote_text'] = Variable<String>(quoteText);
    map['offset_start'] = Variable<int>(offsetStart);
    map['offset_end'] = Variable<int>(offsetEnd);
    if (!nullToAbsent || selfRating != null) {
      map['self_rating'] = Variable<String>(selfRating);
    }
    map['note_text'] = Variable<String>(noteText);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['surfaced_count'] = Variable<int>(surfacedCount);
    return map;
  }

  UserNotesCompanion toCompanion(bool nullToAbsent) {
    return UserNotesCompanion(
      id: Value(id),
      articleId: Value(articleId),
      quoteText: Value(quoteText),
      offsetStart: Value(offsetStart),
      offsetEnd: Value(offsetEnd),
      selfRating: selfRating == null && nullToAbsent
          ? const Value.absent()
          : Value(selfRating),
      noteText: Value(noteText),
      createdAt: Value(createdAt),
      surfacedCount: Value(surfacedCount),
    );
  }

  factory UserNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserNote(
      id: serializer.fromJson<int>(json['id']),
      articleId: serializer.fromJson<int>(json['articleId']),
      quoteText: serializer.fromJson<String>(json['quoteText']),
      offsetStart: serializer.fromJson<int>(json['offsetStart']),
      offsetEnd: serializer.fromJson<int>(json['offsetEnd']),
      selfRating: serializer.fromJson<String?>(json['selfRating']),
      noteText: serializer.fromJson<String>(json['noteText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      surfacedCount: serializer.fromJson<int>(json['surfacedCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'articleId': serializer.toJson<int>(articleId),
      'quoteText': serializer.toJson<String>(quoteText),
      'offsetStart': serializer.toJson<int>(offsetStart),
      'offsetEnd': serializer.toJson<int>(offsetEnd),
      'selfRating': serializer.toJson<String?>(selfRating),
      'noteText': serializer.toJson<String>(noteText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'surfacedCount': serializer.toJson<int>(surfacedCount),
    };
  }

  UserNote copyWith({
    int? id,
    int? articleId,
    String? quoteText,
    int? offsetStart,
    int? offsetEnd,
    Value<String?> selfRating = const Value.absent(),
    String? noteText,
    DateTime? createdAt,
    int? surfacedCount,
  }) => UserNote(
    id: id ?? this.id,
    articleId: articleId ?? this.articleId,
    quoteText: quoteText ?? this.quoteText,
    offsetStart: offsetStart ?? this.offsetStart,
    offsetEnd: offsetEnd ?? this.offsetEnd,
    selfRating: selfRating.present ? selfRating.value : this.selfRating,
    noteText: noteText ?? this.noteText,
    createdAt: createdAt ?? this.createdAt,
    surfacedCount: surfacedCount ?? this.surfacedCount,
  );
  UserNote copyWithCompanion(UserNotesCompanion data) {
    return UserNote(
      id: data.id.present ? data.id.value : this.id,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      quoteText: data.quoteText.present ? data.quoteText.value : this.quoteText,
      offsetStart: data.offsetStart.present
          ? data.offsetStart.value
          : this.offsetStart,
      offsetEnd: data.offsetEnd.present ? data.offsetEnd.value : this.offsetEnd,
      selfRating: data.selfRating.present
          ? data.selfRating.value
          : this.selfRating,
      noteText: data.noteText.present ? data.noteText.value : this.noteText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      surfacedCount: data.surfacedCount.present
          ? data.surfacedCount.value
          : this.surfacedCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserNote(')
          ..write('id: $id, ')
          ..write('articleId: $articleId, ')
          ..write('quoteText: $quoteText, ')
          ..write('offsetStart: $offsetStart, ')
          ..write('offsetEnd: $offsetEnd, ')
          ..write('selfRating: $selfRating, ')
          ..write('noteText: $noteText, ')
          ..write('createdAt: $createdAt, ')
          ..write('surfacedCount: $surfacedCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    articleId,
    quoteText,
    offsetStart,
    offsetEnd,
    selfRating,
    noteText,
    createdAt,
    surfacedCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserNote &&
          other.id == this.id &&
          other.articleId == this.articleId &&
          other.quoteText == this.quoteText &&
          other.offsetStart == this.offsetStart &&
          other.offsetEnd == this.offsetEnd &&
          other.selfRating == this.selfRating &&
          other.noteText == this.noteText &&
          other.createdAt == this.createdAt &&
          other.surfacedCount == this.surfacedCount);
}

class UserNotesCompanion extends UpdateCompanion<UserNote> {
  final Value<int> id;
  final Value<int> articleId;
  final Value<String> quoteText;
  final Value<int> offsetStart;
  final Value<int> offsetEnd;
  final Value<String?> selfRating;
  final Value<String> noteText;
  final Value<DateTime> createdAt;
  final Value<int> surfacedCount;
  const UserNotesCompanion({
    this.id = const Value.absent(),
    this.articleId = const Value.absent(),
    this.quoteText = const Value.absent(),
    this.offsetStart = const Value.absent(),
    this.offsetEnd = const Value.absent(),
    this.selfRating = const Value.absent(),
    this.noteText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.surfacedCount = const Value.absent(),
  });
  UserNotesCompanion.insert({
    this.id = const Value.absent(),
    required int articleId,
    this.quoteText = const Value.absent(),
    this.offsetStart = const Value.absent(),
    this.offsetEnd = const Value.absent(),
    this.selfRating = const Value.absent(),
    this.noteText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.surfacedCount = const Value.absent(),
  }) : articleId = Value(articleId);
  static Insertable<UserNote> custom({
    Expression<int>? id,
    Expression<int>? articleId,
    Expression<String>? quoteText,
    Expression<int>? offsetStart,
    Expression<int>? offsetEnd,
    Expression<String>? selfRating,
    Expression<String>? noteText,
    Expression<DateTime>? createdAt,
    Expression<int>? surfacedCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (articleId != null) 'article_id': articleId,
      if (quoteText != null) 'quote_text': quoteText,
      if (offsetStart != null) 'offset_start': offsetStart,
      if (offsetEnd != null) 'offset_end': offsetEnd,
      if (selfRating != null) 'self_rating': selfRating,
      if (noteText != null) 'note_text': noteText,
      if (createdAt != null) 'created_at': createdAt,
      if (surfacedCount != null) 'surfaced_count': surfacedCount,
    });
  }

  UserNotesCompanion copyWith({
    Value<int>? id,
    Value<int>? articleId,
    Value<String>? quoteText,
    Value<int>? offsetStart,
    Value<int>? offsetEnd,
    Value<String?>? selfRating,
    Value<String>? noteText,
    Value<DateTime>? createdAt,
    Value<int>? surfacedCount,
  }) {
    return UserNotesCompanion(
      id: id ?? this.id,
      articleId: articleId ?? this.articleId,
      quoteText: quoteText ?? this.quoteText,
      offsetStart: offsetStart ?? this.offsetStart,
      offsetEnd: offsetEnd ?? this.offsetEnd,
      selfRating: selfRating ?? this.selfRating,
      noteText: noteText ?? this.noteText,
      createdAt: createdAt ?? this.createdAt,
      surfacedCount: surfacedCount ?? this.surfacedCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (quoteText.present) {
      map['quote_text'] = Variable<String>(quoteText.value);
    }
    if (offsetStart.present) {
      map['offset_start'] = Variable<int>(offsetStart.value);
    }
    if (offsetEnd.present) {
      map['offset_end'] = Variable<int>(offsetEnd.value);
    }
    if (selfRating.present) {
      map['self_rating'] = Variable<String>(selfRating.value);
    }
    if (noteText.present) {
      map['note_text'] = Variable<String>(noteText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (surfacedCount.present) {
      map['surfaced_count'] = Variable<int>(surfacedCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserNotesCompanion(')
          ..write('id: $id, ')
          ..write('articleId: $articleId, ')
          ..write('quoteText: $quoteText, ')
          ..write('offsetStart: $offsetStart, ')
          ..write('offsetEnd: $offsetEnd, ')
          ..write('selfRating: $selfRating, ')
          ..write('noteText: $noteText, ')
          ..write('createdAt: $createdAt, ')
          ..write('surfacedCount: $surfacedCount')
          ..write(')'))
        .toString();
  }
}

class $DailyPicksTable extends DailyPicks
    with TableInfo<$DailyPicksTable, DailyPick> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyPicksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonTextMeta = const VerificationMeta(
    'reasonText',
  );
  @override
  late final GeneratedColumn<String> reasonText = GeneratedColumn<String>(
    'reason_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waterMarkMeta = const VerificationMeta(
    'waterMark',
  );
  @override
  late final GeneratedColumn<String> waterMark = GeneratedColumn<String>(
    'water_mark',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('待读'),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    articleId,
    position,
    reasonText,
    waterMark,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_picks';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyPick> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_articleIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('reason_text')) {
      context.handle(
        _reasonTextMeta,
        reasonText.isAcceptableOrUnknown(data['reason_text']!, _reasonTextMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonTextMeta);
    }
    if (data.containsKey('water_mark')) {
      context.handle(
        _waterMarkMeta,
        waterMark.isAcceptableOrUnknown(data['water_mark']!, _waterMarkMeta),
      );
    } else if (isInserting) {
      context.missing(_waterMarkMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {date, articleId},
  ];
  @override
  DailyPick map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyPick(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      reasonText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_text'],
      )!,
      waterMark: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}water_mark'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DailyPicksTable createAlias(String alias) {
    return $DailyPicksTable(attachedDatabase, alias);
  }
}

class DailyPick extends DataClass implements Insertable<DailyPick> {
  final int id;
  final String date;
  final int articleId;
  final int position;
  final String reasonText;
  final String waterMark;
  final String status;
  final DateTime createdAt;
  const DailyPick({
    required this.id,
    required this.date,
    required this.articleId,
    required this.position,
    required this.reasonText,
    required this.waterMark,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<String>(date);
    map['article_id'] = Variable<int>(articleId);
    map['position'] = Variable<int>(position);
    map['reason_text'] = Variable<String>(reasonText);
    map['water_mark'] = Variable<String>(waterMark);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DailyPicksCompanion toCompanion(bool nullToAbsent) {
    return DailyPicksCompanion(
      id: Value(id),
      date: Value(date),
      articleId: Value(articleId),
      position: Value(position),
      reasonText: Value(reasonText),
      waterMark: Value(waterMark),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory DailyPick.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyPick(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<String>(json['date']),
      articleId: serializer.fromJson<int>(json['articleId']),
      position: serializer.fromJson<int>(json['position']),
      reasonText: serializer.fromJson<String>(json['reasonText']),
      waterMark: serializer.fromJson<String>(json['waterMark']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<String>(date),
      'articleId': serializer.toJson<int>(articleId),
      'position': serializer.toJson<int>(position),
      'reasonText': serializer.toJson<String>(reasonText),
      'waterMark': serializer.toJson<String>(waterMark),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DailyPick copyWith({
    int? id,
    String? date,
    int? articleId,
    int? position,
    String? reasonText,
    String? waterMark,
    String? status,
    DateTime? createdAt,
  }) => DailyPick(
    id: id ?? this.id,
    date: date ?? this.date,
    articleId: articleId ?? this.articleId,
    position: position ?? this.position,
    reasonText: reasonText ?? this.reasonText,
    waterMark: waterMark ?? this.waterMark,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  DailyPick copyWithCompanion(DailyPicksCompanion data) {
    return DailyPick(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      position: data.position.present ? data.position.value : this.position,
      reasonText: data.reasonText.present
          ? data.reasonText.value
          : this.reasonText,
      waterMark: data.waterMark.present ? data.waterMark.value : this.waterMark,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyPick(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('articleId: $articleId, ')
          ..write('position: $position, ')
          ..write('reasonText: $reasonText, ')
          ..write('waterMark: $waterMark, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    date,
    articleId,
    position,
    reasonText,
    waterMark,
    status,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyPick &&
          other.id == this.id &&
          other.date == this.date &&
          other.articleId == this.articleId &&
          other.position == this.position &&
          other.reasonText == this.reasonText &&
          other.waterMark == this.waterMark &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class DailyPicksCompanion extends UpdateCompanion<DailyPick> {
  final Value<int> id;
  final Value<String> date;
  final Value<int> articleId;
  final Value<int> position;
  final Value<String> reasonText;
  final Value<String> waterMark;
  final Value<String> status;
  final Value<DateTime> createdAt;
  const DailyPicksCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.articleId = const Value.absent(),
    this.position = const Value.absent(),
    this.reasonText = const Value.absent(),
    this.waterMark = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DailyPicksCompanion.insert({
    this.id = const Value.absent(),
    required String date,
    required int articleId,
    required int position,
    required String reasonText,
    required String waterMark,
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : date = Value(date),
       articleId = Value(articleId),
       position = Value(position),
       reasonText = Value(reasonText),
       waterMark = Value(waterMark);
  static Insertable<DailyPick> custom({
    Expression<int>? id,
    Expression<String>? date,
    Expression<int>? articleId,
    Expression<int>? position,
    Expression<String>? reasonText,
    Expression<String>? waterMark,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (articleId != null) 'article_id': articleId,
      if (position != null) 'position': position,
      if (reasonText != null) 'reason_text': reasonText,
      if (waterMark != null) 'water_mark': waterMark,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DailyPicksCompanion copyWith({
    Value<int>? id,
    Value<String>? date,
    Value<int>? articleId,
    Value<int>? position,
    Value<String>? reasonText,
    Value<String>? waterMark,
    Value<String>? status,
    Value<DateTime>? createdAt,
  }) {
    return DailyPicksCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      articleId: articleId ?? this.articleId,
      position: position ?? this.position,
      reasonText: reasonText ?? this.reasonText,
      waterMark: waterMark ?? this.waterMark,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (reasonText.present) {
      map['reason_text'] = Variable<String>(reasonText.value);
    }
    if (waterMark.present) {
      map['water_mark'] = Variable<String>(waterMark.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyPicksCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('articleId: $articleId, ')
          ..write('position: $position, ')
          ..write('reasonText: $reasonText, ')
          ..write('waterMark: $waterMark, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AiTasksTable extends AiTasks with TableInfo<$AiTasksTable, AiTask> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiTasksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadRefMeta = const VerificationMeta(
    'payloadRef',
  );
  @override
  late final GeneratedColumn<String> payloadRef = GeneratedColumn<String>(
    'payload_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerConfigIdMeta = const VerificationMeta(
    'providerConfigId',
  );
  @override
  late final GeneratedColumn<int> providerConfigId = GeneratedColumn<int>(
    'provider_config_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('queued'),
  );
  static const VerificationMeta _retriesMeta = const VerificationMeta(
    'retries',
  );
  @override
  late final GeneratedColumn<int> retries = GeneratedColumn<int>(
    'retries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tokensInMeta = const VerificationMeta(
    'tokensIn',
  );
  @override
  late final GeneratedColumn<int> tokensIn = GeneratedColumn<int>(
    'tokens_in',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tokensOutMeta = const VerificationMeta(
    'tokensOut',
  );
  @override
  late final GeneratedColumn<int> tokensOut = GeneratedColumn<int>(
    'tokens_out',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _doneAtMeta = const VerificationMeta('doneAt');
  @override
  late final GeneratedColumn<DateTime> doneAt = GeneratedColumn<DateTime>(
    'done_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    payloadRef,
    providerConfigId,
    state,
    retries,
    errorCode,
    tokensIn,
    tokensOut,
    nextRetryAt,
    createdAt,
    doneAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiTask> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('payload_ref')) {
      context.handle(
        _payloadRefMeta,
        payloadRef.isAcceptableOrUnknown(data['payload_ref']!, _payloadRefMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadRefMeta);
    }
    if (data.containsKey('provider_config_id')) {
      context.handle(
        _providerConfigIdMeta,
        providerConfigId.isAcceptableOrUnknown(
          data['provider_config_id']!,
          _providerConfigIdMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('retries')) {
      context.handle(
        _retriesMeta,
        retries.isAcceptableOrUnknown(data['retries']!, _retriesMeta),
      );
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    if (data.containsKey('tokens_in')) {
      context.handle(
        _tokensInMeta,
        tokensIn.isAcceptableOrUnknown(data['tokens_in']!, _tokensInMeta),
      );
    }
    if (data.containsKey('tokens_out')) {
      context.handle(
        _tokensOutMeta,
        tokensOut.isAcceptableOrUnknown(data['tokens_out']!, _tokensOutMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('done_at')) {
      context.handle(
        _doneAtMeta,
        doneAt.isAcceptableOrUnknown(data['done_at']!, _doneAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AiTask map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiTask(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      payloadRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_ref'],
      )!,
      providerConfigId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}provider_config_id'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      retries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retries'],
      )!,
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      tokensIn: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tokens_in'],
      )!,
      tokensOut: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tokens_out'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      doneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}done_at'],
      ),
    );
  }

  @override
  $AiTasksTable createAlias(String alias) {
    return $AiTasksTable(attachedDatabase, alias);
  }
}

class AiTask extends DataClass implements Insertable<AiTask> {
  final int id;
  final String type;
  final String payloadRef;
  final int? providerConfigId;
  final String state;
  final int retries;
  final String? errorCode;
  final int tokensIn;
  final int tokensOut;
  final DateTime? nextRetryAt;
  final DateTime createdAt;
  final DateTime? doneAt;
  const AiTask({
    required this.id,
    required this.type,
    required this.payloadRef,
    this.providerConfigId,
    required this.state,
    required this.retries,
    this.errorCode,
    required this.tokensIn,
    required this.tokensOut,
    this.nextRetryAt,
    required this.createdAt,
    this.doneAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['payload_ref'] = Variable<String>(payloadRef);
    if (!nullToAbsent || providerConfigId != null) {
      map['provider_config_id'] = Variable<int>(providerConfigId);
    }
    map['state'] = Variable<String>(state);
    map['retries'] = Variable<int>(retries);
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    map['tokens_in'] = Variable<int>(tokensIn);
    map['tokens_out'] = Variable<int>(tokensOut);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || doneAt != null) {
      map['done_at'] = Variable<DateTime>(doneAt);
    }
    return map;
  }

  AiTasksCompanion toCompanion(bool nullToAbsent) {
    return AiTasksCompanion(
      id: Value(id),
      type: Value(type),
      payloadRef: Value(payloadRef),
      providerConfigId: providerConfigId == null && nullToAbsent
          ? const Value.absent()
          : Value(providerConfigId),
      state: Value(state),
      retries: Value(retries),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      tokensIn: Value(tokensIn),
      tokensOut: Value(tokensOut),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      createdAt: Value(createdAt),
      doneAt: doneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(doneAt),
    );
  }

  factory AiTask.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiTask(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      payloadRef: serializer.fromJson<String>(json['payloadRef']),
      providerConfigId: serializer.fromJson<int?>(json['providerConfigId']),
      state: serializer.fromJson<String>(json['state']),
      retries: serializer.fromJson<int>(json['retries']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      tokensIn: serializer.fromJson<int>(json['tokensIn']),
      tokensOut: serializer.fromJson<int>(json['tokensOut']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      doneAt: serializer.fromJson<DateTime?>(json['doneAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'payloadRef': serializer.toJson<String>(payloadRef),
      'providerConfigId': serializer.toJson<int?>(providerConfigId),
      'state': serializer.toJson<String>(state),
      'retries': serializer.toJson<int>(retries),
      'errorCode': serializer.toJson<String?>(errorCode),
      'tokensIn': serializer.toJson<int>(tokensIn),
      'tokensOut': serializer.toJson<int>(tokensOut),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'doneAt': serializer.toJson<DateTime?>(doneAt),
    };
  }

  AiTask copyWith({
    int? id,
    String? type,
    String? payloadRef,
    Value<int?> providerConfigId = const Value.absent(),
    String? state,
    int? retries,
    Value<String?> errorCode = const Value.absent(),
    int? tokensIn,
    int? tokensOut,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> doneAt = const Value.absent(),
  }) => AiTask(
    id: id ?? this.id,
    type: type ?? this.type,
    payloadRef: payloadRef ?? this.payloadRef,
    providerConfigId: providerConfigId.present
        ? providerConfigId.value
        : this.providerConfigId,
    state: state ?? this.state,
    retries: retries ?? this.retries,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    tokensIn: tokensIn ?? this.tokensIn,
    tokensOut: tokensOut ?? this.tokensOut,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    createdAt: createdAt ?? this.createdAt,
    doneAt: doneAt.present ? doneAt.value : this.doneAt,
  );
  AiTask copyWithCompanion(AiTasksCompanion data) {
    return AiTask(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      payloadRef: data.payloadRef.present
          ? data.payloadRef.value
          : this.payloadRef,
      providerConfigId: data.providerConfigId.present
          ? data.providerConfigId.value
          : this.providerConfigId,
      state: data.state.present ? data.state.value : this.state,
      retries: data.retries.present ? data.retries.value : this.retries,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      tokensIn: data.tokensIn.present ? data.tokensIn.value : this.tokensIn,
      tokensOut: data.tokensOut.present ? data.tokensOut.value : this.tokensOut,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      doneAt: data.doneAt.present ? data.doneAt.value : this.doneAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiTask(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('payloadRef: $payloadRef, ')
          ..write('providerConfigId: $providerConfigId, ')
          ..write('state: $state, ')
          ..write('retries: $retries, ')
          ..write('errorCode: $errorCode, ')
          ..write('tokensIn: $tokensIn, ')
          ..write('tokensOut: $tokensOut, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('doneAt: $doneAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    payloadRef,
    providerConfigId,
    state,
    retries,
    errorCode,
    tokensIn,
    tokensOut,
    nextRetryAt,
    createdAt,
    doneAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiTask &&
          other.id == this.id &&
          other.type == this.type &&
          other.payloadRef == this.payloadRef &&
          other.providerConfigId == this.providerConfigId &&
          other.state == this.state &&
          other.retries == this.retries &&
          other.errorCode == this.errorCode &&
          other.tokensIn == this.tokensIn &&
          other.tokensOut == this.tokensOut &&
          other.nextRetryAt == this.nextRetryAt &&
          other.createdAt == this.createdAt &&
          other.doneAt == this.doneAt);
}

class AiTasksCompanion extends UpdateCompanion<AiTask> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> payloadRef;
  final Value<int?> providerConfigId;
  final Value<String> state;
  final Value<int> retries;
  final Value<String?> errorCode;
  final Value<int> tokensIn;
  final Value<int> tokensOut;
  final Value<DateTime?> nextRetryAt;
  final Value<DateTime> createdAt;
  final Value<DateTime?> doneAt;
  const AiTasksCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.payloadRef = const Value.absent(),
    this.providerConfigId = const Value.absent(),
    this.state = const Value.absent(),
    this.retries = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.tokensIn = const Value.absent(),
    this.tokensOut = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.doneAt = const Value.absent(),
  });
  AiTasksCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String payloadRef,
    this.providerConfigId = const Value.absent(),
    this.state = const Value.absent(),
    this.retries = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.tokensIn = const Value.absent(),
    this.tokensOut = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.doneAt = const Value.absent(),
  }) : type = Value(type),
       payloadRef = Value(payloadRef);
  static Insertable<AiTask> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? payloadRef,
    Expression<int>? providerConfigId,
    Expression<String>? state,
    Expression<int>? retries,
    Expression<String>? errorCode,
    Expression<int>? tokensIn,
    Expression<int>? tokensOut,
    Expression<DateTime>? nextRetryAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? doneAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (payloadRef != null) 'payload_ref': payloadRef,
      if (providerConfigId != null) 'provider_config_id': providerConfigId,
      if (state != null) 'state': state,
      if (retries != null) 'retries': retries,
      if (errorCode != null) 'error_code': errorCode,
      if (tokensIn != null) 'tokens_in': tokensIn,
      if (tokensOut != null) 'tokens_out': tokensOut,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (createdAt != null) 'created_at': createdAt,
      if (doneAt != null) 'done_at': doneAt,
    });
  }

  AiTasksCompanion copyWith({
    Value<int>? id,
    Value<String>? type,
    Value<String>? payloadRef,
    Value<int?>? providerConfigId,
    Value<String>? state,
    Value<int>? retries,
    Value<String?>? errorCode,
    Value<int>? tokensIn,
    Value<int>? tokensOut,
    Value<DateTime?>? nextRetryAt,
    Value<DateTime>? createdAt,
    Value<DateTime?>? doneAt,
  }) {
    return AiTasksCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      payloadRef: payloadRef ?? this.payloadRef,
      providerConfigId: providerConfigId ?? this.providerConfigId,
      state: state ?? this.state,
      retries: retries ?? this.retries,
      errorCode: errorCode ?? this.errorCode,
      tokensIn: tokensIn ?? this.tokensIn,
      tokensOut: tokensOut ?? this.tokensOut,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      createdAt: createdAt ?? this.createdAt,
      doneAt: doneAt ?? this.doneAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (payloadRef.present) {
      map['payload_ref'] = Variable<String>(payloadRef.value);
    }
    if (providerConfigId.present) {
      map['provider_config_id'] = Variable<int>(providerConfigId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (retries.present) {
      map['retries'] = Variable<int>(retries.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (tokensIn.present) {
      map['tokens_in'] = Variable<int>(tokensIn.value);
    }
    if (tokensOut.present) {
      map['tokens_out'] = Variable<int>(tokensOut.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (doneAt.present) {
      map['done_at'] = Variable<DateTime>(doneAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AiTasksCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('payloadRef: $payloadRef, ')
          ..write('providerConfigId: $providerConfigId, ')
          ..write('state: $state, ')
          ..write('retries: $retries, ')
          ..write('errorCode: $errorCode, ')
          ..write('tokensIn: $tokensIn, ')
          ..write('tokensOut: $tokensOut, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('doneAt: $doneAt')
          ..write(')'))
        .toString();
  }
}

class $CooldownItemsTable extends CooldownItems
    with TableInfo<$CooldownItemsTable, CooldownItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CooldownItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneMeta = const VerificationMeta('zone');
  @override
  late final GeneratedColumn<String> zone = GeneratedColumn<String>(
    'zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expireAtMeta = const VerificationMeta(
    'expireAt',
  );
  @override
  late final GeneratedColumn<DateTime> expireAt = GeneratedColumn<DateTime>(
    'expire_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activatedMeta = const VerificationMeta(
    'activated',
  );
  @override
  late final GeneratedColumn<bool> activated = GeneratedColumn<bool>(
    'activated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("activated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _domainIdMeta = const VerificationMeta(
    'domainId',
  );
  @override
  late final GeneratedColumn<int> domainId = GeneratedColumn<int>(
    'domain_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _levelAtEntryMeta = const VerificationMeta(
    'levelAtEntry',
  );
  @override
  late final GeneratedColumn<int> levelAtEntry = GeneratedColumn<int>(
    'level_at_entry',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _activatedAtMeta = const VerificationMeta(
    'activatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> activatedAt = GeneratedColumn<DateTime>(
    'activated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    articleId,
    zone,
    expireAt,
    activated,
    reason,
    domainId,
    levelAtEntry,
    activatedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cooldown_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CooldownItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_articleIdMeta);
    }
    if (data.containsKey('zone')) {
      context.handle(
        _zoneMeta,
        zone.isAcceptableOrUnknown(data['zone']!, _zoneMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneMeta);
    }
    if (data.containsKey('expire_at')) {
      context.handle(
        _expireAtMeta,
        expireAt.isAcceptableOrUnknown(data['expire_at']!, _expireAtMeta),
      );
    } else if (isInserting) {
      context.missing(_expireAtMeta);
    }
    if (data.containsKey('activated')) {
      context.handle(
        _activatedMeta,
        activated.isAcceptableOrUnknown(data['activated']!, _activatedMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('domain_id')) {
      context.handle(
        _domainIdMeta,
        domainId.isAcceptableOrUnknown(data['domain_id']!, _domainIdMeta),
      );
    }
    if (data.containsKey('level_at_entry')) {
      context.handle(
        _levelAtEntryMeta,
        levelAtEntry.isAcceptableOrUnknown(
          data['level_at_entry']!,
          _levelAtEntryMeta,
        ),
      );
    }
    if (data.containsKey('activated_at')) {
      context.handle(
        _activatedAtMeta,
        activatedAt.isAcceptableOrUnknown(
          data['activated_at']!,
          _activatedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CooldownItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CooldownItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      )!,
      zone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone'],
      )!,
      expireAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expire_at'],
      )!,
      activated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activated'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      domainId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}domain_id'],
      ),
      levelAtEntry: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level_at_entry'],
      )!,
      activatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}activated_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CooldownItemsTable createAlias(String alias) {
    return $CooldownItemsTable(attachedDatabase, alias);
  }
}

class CooldownItem extends DataClass implements Insertable<CooldownItem> {
  final int id;
  final int articleId;
  final String zone;
  final DateTime expireAt;
  final bool activated;
  final String reason;
  final int? domainId;
  final int levelAtEntry;
  final DateTime? activatedAt;
  final DateTime createdAt;
  const CooldownItem({
    required this.id,
    required this.articleId,
    required this.zone,
    required this.expireAt,
    required this.activated,
    required this.reason,
    this.domainId,
    required this.levelAtEntry,
    this.activatedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['article_id'] = Variable<int>(articleId);
    map['zone'] = Variable<String>(zone);
    map['expire_at'] = Variable<DateTime>(expireAt);
    map['activated'] = Variable<bool>(activated);
    map['reason'] = Variable<String>(reason);
    if (!nullToAbsent || domainId != null) {
      map['domain_id'] = Variable<int>(domainId);
    }
    map['level_at_entry'] = Variable<int>(levelAtEntry);
    if (!nullToAbsent || activatedAt != null) {
      map['activated_at'] = Variable<DateTime>(activatedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CooldownItemsCompanion toCompanion(bool nullToAbsent) {
    return CooldownItemsCompanion(
      id: Value(id),
      articleId: Value(articleId),
      zone: Value(zone),
      expireAt: Value(expireAt),
      activated: Value(activated),
      reason: Value(reason),
      domainId: domainId == null && nullToAbsent
          ? const Value.absent()
          : Value(domainId),
      levelAtEntry: Value(levelAtEntry),
      activatedAt: activatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(activatedAt),
      createdAt: Value(createdAt),
    );
  }

  factory CooldownItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CooldownItem(
      id: serializer.fromJson<int>(json['id']),
      articleId: serializer.fromJson<int>(json['articleId']),
      zone: serializer.fromJson<String>(json['zone']),
      expireAt: serializer.fromJson<DateTime>(json['expireAt']),
      activated: serializer.fromJson<bool>(json['activated']),
      reason: serializer.fromJson<String>(json['reason']),
      domainId: serializer.fromJson<int?>(json['domainId']),
      levelAtEntry: serializer.fromJson<int>(json['levelAtEntry']),
      activatedAt: serializer.fromJson<DateTime?>(json['activatedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'articleId': serializer.toJson<int>(articleId),
      'zone': serializer.toJson<String>(zone),
      'expireAt': serializer.toJson<DateTime>(expireAt),
      'activated': serializer.toJson<bool>(activated),
      'reason': serializer.toJson<String>(reason),
      'domainId': serializer.toJson<int?>(domainId),
      'levelAtEntry': serializer.toJson<int>(levelAtEntry),
      'activatedAt': serializer.toJson<DateTime?>(activatedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CooldownItem copyWith({
    int? id,
    int? articleId,
    String? zone,
    DateTime? expireAt,
    bool? activated,
    String? reason,
    Value<int?> domainId = const Value.absent(),
    int? levelAtEntry,
    Value<DateTime?> activatedAt = const Value.absent(),
    DateTime? createdAt,
  }) => CooldownItem(
    id: id ?? this.id,
    articleId: articleId ?? this.articleId,
    zone: zone ?? this.zone,
    expireAt: expireAt ?? this.expireAt,
    activated: activated ?? this.activated,
    reason: reason ?? this.reason,
    domainId: domainId.present ? domainId.value : this.domainId,
    levelAtEntry: levelAtEntry ?? this.levelAtEntry,
    activatedAt: activatedAt.present ? activatedAt.value : this.activatedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  CooldownItem copyWithCompanion(CooldownItemsCompanion data) {
    return CooldownItem(
      id: data.id.present ? data.id.value : this.id,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      zone: data.zone.present ? data.zone.value : this.zone,
      expireAt: data.expireAt.present ? data.expireAt.value : this.expireAt,
      activated: data.activated.present ? data.activated.value : this.activated,
      reason: data.reason.present ? data.reason.value : this.reason,
      domainId: data.domainId.present ? data.domainId.value : this.domainId,
      levelAtEntry: data.levelAtEntry.present
          ? data.levelAtEntry.value
          : this.levelAtEntry,
      activatedAt: data.activatedAt.present
          ? data.activatedAt.value
          : this.activatedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CooldownItem(')
          ..write('id: $id, ')
          ..write('articleId: $articleId, ')
          ..write('zone: $zone, ')
          ..write('expireAt: $expireAt, ')
          ..write('activated: $activated, ')
          ..write('reason: $reason, ')
          ..write('domainId: $domainId, ')
          ..write('levelAtEntry: $levelAtEntry, ')
          ..write('activatedAt: $activatedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    articleId,
    zone,
    expireAt,
    activated,
    reason,
    domainId,
    levelAtEntry,
    activatedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CooldownItem &&
          other.id == this.id &&
          other.articleId == this.articleId &&
          other.zone == this.zone &&
          other.expireAt == this.expireAt &&
          other.activated == this.activated &&
          other.reason == this.reason &&
          other.domainId == this.domainId &&
          other.levelAtEntry == this.levelAtEntry &&
          other.activatedAt == this.activatedAt &&
          other.createdAt == this.createdAt);
}

class CooldownItemsCompanion extends UpdateCompanion<CooldownItem> {
  final Value<int> id;
  final Value<int> articleId;
  final Value<String> zone;
  final Value<DateTime> expireAt;
  final Value<bool> activated;
  final Value<String> reason;
  final Value<int?> domainId;
  final Value<int> levelAtEntry;
  final Value<DateTime?> activatedAt;
  final Value<DateTime> createdAt;
  const CooldownItemsCompanion({
    this.id = const Value.absent(),
    this.articleId = const Value.absent(),
    this.zone = const Value.absent(),
    this.expireAt = const Value.absent(),
    this.activated = const Value.absent(),
    this.reason = const Value.absent(),
    this.domainId = const Value.absent(),
    this.levelAtEntry = const Value.absent(),
    this.activatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CooldownItemsCompanion.insert({
    this.id = const Value.absent(),
    required int articleId,
    required String zone,
    required DateTime expireAt,
    this.activated = const Value.absent(),
    this.reason = const Value.absent(),
    this.domainId = const Value.absent(),
    this.levelAtEntry = const Value.absent(),
    this.activatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : articleId = Value(articleId),
       zone = Value(zone),
       expireAt = Value(expireAt);
  static Insertable<CooldownItem> custom({
    Expression<int>? id,
    Expression<int>? articleId,
    Expression<String>? zone,
    Expression<DateTime>? expireAt,
    Expression<bool>? activated,
    Expression<String>? reason,
    Expression<int>? domainId,
    Expression<int>? levelAtEntry,
    Expression<DateTime>? activatedAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (articleId != null) 'article_id': articleId,
      if (zone != null) 'zone': zone,
      if (expireAt != null) 'expire_at': expireAt,
      if (activated != null) 'activated': activated,
      if (reason != null) 'reason': reason,
      if (domainId != null) 'domain_id': domainId,
      if (levelAtEntry != null) 'level_at_entry': levelAtEntry,
      if (activatedAt != null) 'activated_at': activatedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CooldownItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? articleId,
    Value<String>? zone,
    Value<DateTime>? expireAt,
    Value<bool>? activated,
    Value<String>? reason,
    Value<int?>? domainId,
    Value<int>? levelAtEntry,
    Value<DateTime?>? activatedAt,
    Value<DateTime>? createdAt,
  }) {
    return CooldownItemsCompanion(
      id: id ?? this.id,
      articleId: articleId ?? this.articleId,
      zone: zone ?? this.zone,
      expireAt: expireAt ?? this.expireAt,
      activated: activated ?? this.activated,
      reason: reason ?? this.reason,
      domainId: domainId ?? this.domainId,
      levelAtEntry: levelAtEntry ?? this.levelAtEntry,
      activatedAt: activatedAt ?? this.activatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (zone.present) {
      map['zone'] = Variable<String>(zone.value);
    }
    if (expireAt.present) {
      map['expire_at'] = Variable<DateTime>(expireAt.value);
    }
    if (activated.present) {
      map['activated'] = Variable<bool>(activated.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (domainId.present) {
      map['domain_id'] = Variable<int>(domainId.value);
    }
    if (levelAtEntry.present) {
      map['level_at_entry'] = Variable<int>(levelAtEntry.value);
    }
    if (activatedAt.present) {
      map['activated_at'] = Variable<DateTime>(activatedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CooldownItemsCompanion(')
          ..write('id: $id, ')
          ..write('articleId: $articleId, ')
          ..write('zone: $zone, ')
          ..write('expireAt: $expireAt, ')
          ..write('activated: $activated, ')
          ..write('reason: $reason, ')
          ..write('domainId: $domainId, ')
          ..write('levelAtEntry: $levelAtEntry, ')
          ..write('activatedAt: $activatedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ProviderConfigsTable extends ProviderConfigs
    with TableInfo<$ProviderConfigsTable, ProviderConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProviderConfigsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apiKeyCipherMeta = const VerificationMeta(
    'apiKeyCipher',
  );
  @override
  late final GeneratedColumn<String> apiKeyCipher = GeneratedColumn<String>(
    'api_key_cipher',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _temperatureMeta = const VerificationMeta(
    'temperature',
  );
  @override
  late final GeneratedColumn<double> temperature = GeneratedColumn<double>(
    'temperature',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.3),
  );
  static const VerificationMeta _timeoutMsMeta = const VerificationMeta(
    'timeoutMs',
  );
  @override
  late final GeneratedColumn<int> timeoutMs = GeneratedColumn<int>(
    'timeout_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(15000),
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
  static const VerificationMeta _lastTestAtMeta = const VerificationMeta(
    'lastTestAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastTestAt = GeneratedColumn<DateTime>(
    'last_test_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastTestResultMeta = const VerificationMeta(
    'lastTestResult',
  );
  @override
  late final GeneratedColumn<String> lastTestResult = GeneratedColumn<String>(
    'last_test_result',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    baseUrl,
    apiKeyCipher,
    model,
    temperature,
    timeoutMs,
    enabled,
    lastTestAt,
    lastTestResult,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'provider_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProviderConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    if (data.containsKey('api_key_cipher')) {
      context.handle(
        _apiKeyCipherMeta,
        apiKeyCipher.isAcceptableOrUnknown(
          data['api_key_cipher']!,
          _apiKeyCipherMeta,
        ),
      );
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    } else if (isInserting) {
      context.missing(_modelMeta);
    }
    if (data.containsKey('temperature')) {
      context.handle(
        _temperatureMeta,
        temperature.isAcceptableOrUnknown(
          data['temperature']!,
          _temperatureMeta,
        ),
      );
    }
    if (data.containsKey('timeout_ms')) {
      context.handle(
        _timeoutMsMeta,
        timeoutMs.isAcceptableOrUnknown(data['timeout_ms']!, _timeoutMsMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('last_test_at')) {
      context.handle(
        _lastTestAtMeta,
        lastTestAt.isAcceptableOrUnknown(
          data['last_test_at']!,
          _lastTestAtMeta,
        ),
      );
    }
    if (data.containsKey('last_test_result')) {
      context.handle(
        _lastTestResultMeta,
        lastTestResult.isAcceptableOrUnknown(
          data['last_test_result']!,
          _lastTestResultMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProviderConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProviderConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
      apiKeyCipher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_key_cipher'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      temperature: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temperature'],
      )!,
      timeoutMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timeout_ms'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      lastTestAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_test_at'],
      ),
      lastTestResult: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_test_result'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ProviderConfigsTable createAlias(String alias) {
    return $ProviderConfigsTable(attachedDatabase, alias);
  }
}

class ProviderConfig extends DataClass implements Insertable<ProviderConfig> {
  final int id;
  final String baseUrl;
  final String apiKeyCipher;
  final String model;
  final double temperature;
  final int timeoutMs;
  final bool enabled;
  final DateTime? lastTestAt;
  final String? lastTestResult;
  final DateTime createdAt;
  const ProviderConfig({
    required this.id,
    required this.baseUrl,
    required this.apiKeyCipher,
    required this.model,
    required this.temperature,
    required this.timeoutMs,
    required this.enabled,
    this.lastTestAt,
    this.lastTestResult,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['base_url'] = Variable<String>(baseUrl);
    map['api_key_cipher'] = Variable<String>(apiKeyCipher);
    map['model'] = Variable<String>(model);
    map['temperature'] = Variable<double>(temperature);
    map['timeout_ms'] = Variable<int>(timeoutMs);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || lastTestAt != null) {
      map['last_test_at'] = Variable<DateTime>(lastTestAt);
    }
    if (!nullToAbsent || lastTestResult != null) {
      map['last_test_result'] = Variable<String>(lastTestResult);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ProviderConfigsCompanion toCompanion(bool nullToAbsent) {
    return ProviderConfigsCompanion(
      id: Value(id),
      baseUrl: Value(baseUrl),
      apiKeyCipher: Value(apiKeyCipher),
      model: Value(model),
      temperature: Value(temperature),
      timeoutMs: Value(timeoutMs),
      enabled: Value(enabled),
      lastTestAt: lastTestAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTestAt),
      lastTestResult: lastTestResult == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTestResult),
      createdAt: Value(createdAt),
    );
  }

  factory ProviderConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProviderConfig(
      id: serializer.fromJson<int>(json['id']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
      apiKeyCipher: serializer.fromJson<String>(json['apiKeyCipher']),
      model: serializer.fromJson<String>(json['model']),
      temperature: serializer.fromJson<double>(json['temperature']),
      timeoutMs: serializer.fromJson<int>(json['timeoutMs']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      lastTestAt: serializer.fromJson<DateTime?>(json['lastTestAt']),
      lastTestResult: serializer.fromJson<String?>(json['lastTestResult']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'baseUrl': serializer.toJson<String>(baseUrl),
      'apiKeyCipher': serializer.toJson<String>(apiKeyCipher),
      'model': serializer.toJson<String>(model),
      'temperature': serializer.toJson<double>(temperature),
      'timeoutMs': serializer.toJson<int>(timeoutMs),
      'enabled': serializer.toJson<bool>(enabled),
      'lastTestAt': serializer.toJson<DateTime?>(lastTestAt),
      'lastTestResult': serializer.toJson<String?>(lastTestResult),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ProviderConfig copyWith({
    int? id,
    String? baseUrl,
    String? apiKeyCipher,
    String? model,
    double? temperature,
    int? timeoutMs,
    bool? enabled,
    Value<DateTime?> lastTestAt = const Value.absent(),
    Value<String?> lastTestResult = const Value.absent(),
    DateTime? createdAt,
  }) => ProviderConfig(
    id: id ?? this.id,
    baseUrl: baseUrl ?? this.baseUrl,
    apiKeyCipher: apiKeyCipher ?? this.apiKeyCipher,
    model: model ?? this.model,
    temperature: temperature ?? this.temperature,
    timeoutMs: timeoutMs ?? this.timeoutMs,
    enabled: enabled ?? this.enabled,
    lastTestAt: lastTestAt.present ? lastTestAt.value : this.lastTestAt,
    lastTestResult: lastTestResult.present
        ? lastTestResult.value
        : this.lastTestResult,
    createdAt: createdAt ?? this.createdAt,
  );
  ProviderConfig copyWithCompanion(ProviderConfigsCompanion data) {
    return ProviderConfig(
      id: data.id.present ? data.id.value : this.id,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      apiKeyCipher: data.apiKeyCipher.present
          ? data.apiKeyCipher.value
          : this.apiKeyCipher,
      model: data.model.present ? data.model.value : this.model,
      temperature: data.temperature.present
          ? data.temperature.value
          : this.temperature,
      timeoutMs: data.timeoutMs.present ? data.timeoutMs.value : this.timeoutMs,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      lastTestAt: data.lastTestAt.present
          ? data.lastTestAt.value
          : this.lastTestAt,
      lastTestResult: data.lastTestResult.present
          ? data.lastTestResult.value
          : this.lastTestResult,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProviderConfig(')
          ..write('id: $id, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKeyCipher: $apiKeyCipher, ')
          ..write('model: $model, ')
          ..write('temperature: $temperature, ')
          ..write('timeoutMs: $timeoutMs, ')
          ..write('enabled: $enabled, ')
          ..write('lastTestAt: $lastTestAt, ')
          ..write('lastTestResult: $lastTestResult, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    baseUrl,
    apiKeyCipher,
    model,
    temperature,
    timeoutMs,
    enabled,
    lastTestAt,
    lastTestResult,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProviderConfig &&
          other.id == this.id &&
          other.baseUrl == this.baseUrl &&
          other.apiKeyCipher == this.apiKeyCipher &&
          other.model == this.model &&
          other.temperature == this.temperature &&
          other.timeoutMs == this.timeoutMs &&
          other.enabled == this.enabled &&
          other.lastTestAt == this.lastTestAt &&
          other.lastTestResult == this.lastTestResult &&
          other.createdAt == this.createdAt);
}

class ProviderConfigsCompanion extends UpdateCompanion<ProviderConfig> {
  final Value<int> id;
  final Value<String> baseUrl;
  final Value<String> apiKeyCipher;
  final Value<String> model;
  final Value<double> temperature;
  final Value<int> timeoutMs;
  final Value<bool> enabled;
  final Value<DateTime?> lastTestAt;
  final Value<String?> lastTestResult;
  final Value<DateTime> createdAt;
  const ProviderConfigsCompanion({
    this.id = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.apiKeyCipher = const Value.absent(),
    this.model = const Value.absent(),
    this.temperature = const Value.absent(),
    this.timeoutMs = const Value.absent(),
    this.enabled = const Value.absent(),
    this.lastTestAt = const Value.absent(),
    this.lastTestResult = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ProviderConfigsCompanion.insert({
    this.id = const Value.absent(),
    required String baseUrl,
    this.apiKeyCipher = const Value.absent(),
    required String model,
    this.temperature = const Value.absent(),
    this.timeoutMs = const Value.absent(),
    this.enabled = const Value.absent(),
    this.lastTestAt = const Value.absent(),
    this.lastTestResult = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : baseUrl = Value(baseUrl),
       model = Value(model);
  static Insertable<ProviderConfig> custom({
    Expression<int>? id,
    Expression<String>? baseUrl,
    Expression<String>? apiKeyCipher,
    Expression<String>? model,
    Expression<double>? temperature,
    Expression<int>? timeoutMs,
    Expression<bool>? enabled,
    Expression<DateTime>? lastTestAt,
    Expression<String>? lastTestResult,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (baseUrl != null) 'base_url': baseUrl,
      if (apiKeyCipher != null) 'api_key_cipher': apiKeyCipher,
      if (model != null) 'model': model,
      if (temperature != null) 'temperature': temperature,
      if (timeoutMs != null) 'timeout_ms': timeoutMs,
      if (enabled != null) 'enabled': enabled,
      if (lastTestAt != null) 'last_test_at': lastTestAt,
      if (lastTestResult != null) 'last_test_result': lastTestResult,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ProviderConfigsCompanion copyWith({
    Value<int>? id,
    Value<String>? baseUrl,
    Value<String>? apiKeyCipher,
    Value<String>? model,
    Value<double>? temperature,
    Value<int>? timeoutMs,
    Value<bool>? enabled,
    Value<DateTime?>? lastTestAt,
    Value<String?>? lastTestResult,
    Value<DateTime>? createdAt,
  }) {
    return ProviderConfigsCompanion(
      id: id ?? this.id,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKeyCipher: apiKeyCipher ?? this.apiKeyCipher,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      timeoutMs: timeoutMs ?? this.timeoutMs,
      enabled: enabled ?? this.enabled,
      lastTestAt: lastTestAt ?? this.lastTestAt,
      lastTestResult: lastTestResult ?? this.lastTestResult,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (apiKeyCipher.present) {
      map['api_key_cipher'] = Variable<String>(apiKeyCipher.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (temperature.present) {
      map['temperature'] = Variable<double>(temperature.value);
    }
    if (timeoutMs.present) {
      map['timeout_ms'] = Variable<int>(timeoutMs.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (lastTestAt.present) {
      map['last_test_at'] = Variable<DateTime>(lastTestAt.value);
    }
    if (lastTestResult.present) {
      map['last_test_result'] = Variable<String>(lastTestResult.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProviderConfigsCompanion(')
          ..write('id: $id, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKeyCipher: $apiKeyCipher, ')
          ..write('model: $model, ')
          ..write('temperature: $temperature, ')
          ..write('timeoutMs: $timeoutMs, ')
          ..write('enabled: $enabled, ')
          ..write('lastTestAt: $lastTestAt, ')
          ..write('lastTestResult: $lastTestResult, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AiArtifactsTable extends AiArtifacts
    with TableInfo<$AiArtifactsTable, AiArtifact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiArtifactsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityKeyMeta = const VerificationMeta(
    'entityKey',
  );
  @override
  late final GeneratedColumn<String> entityKey = GeneratedColumn<String>(
    'entity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentJsonMeta = const VerificationMeta(
    'contentJson',
  );
  @override
  late final GeneratedColumn<String> contentJson = GeneratedColumn<String>(
    'content_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    entityKey,
    contentJson,
    model,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_artifacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiArtifact> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('entity_key')) {
      context.handle(
        _entityKeyMeta,
        entityKey.isAcceptableOrUnknown(data['entity_key']!, _entityKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_entityKeyMeta);
    }
    if (data.containsKey('content_json')) {
      context.handle(
        _contentJsonMeta,
        contentJson.isAcceptableOrUnknown(
          data['content_json']!,
          _contentJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentJsonMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kind, entityKey},
  ];
  @override
  AiArtifact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiArtifact(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      entityKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_key'],
      )!,
      contentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_json'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AiArtifactsTable createAlias(String alias) {
    return $AiArtifactsTable(attachedDatabase, alias);
  }
}

class AiArtifact extends DataClass implements Insertable<AiArtifact> {
  final int id;
  final String kind;
  final String entityKey;
  final String contentJson;
  final String? model;
  final DateTime createdAt;
  const AiArtifact({
    required this.id,
    required this.kind,
    required this.entityKey,
    required this.contentJson,
    this.model,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['entity_key'] = Variable<String>(entityKey);
    map['content_json'] = Variable<String>(contentJson);
    if (!nullToAbsent || model != null) {
      map['model'] = Variable<String>(model);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AiArtifactsCompanion toCompanion(bool nullToAbsent) {
    return AiArtifactsCompanion(
      id: Value(id),
      kind: Value(kind),
      entityKey: Value(entityKey),
      contentJson: Value(contentJson),
      model: model == null && nullToAbsent
          ? const Value.absent()
          : Value(model),
      createdAt: Value(createdAt),
    );
  }

  factory AiArtifact.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiArtifact(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      entityKey: serializer.fromJson<String>(json['entityKey']),
      contentJson: serializer.fromJson<String>(json['contentJson']),
      model: serializer.fromJson<String?>(json['model']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'entityKey': serializer.toJson<String>(entityKey),
      'contentJson': serializer.toJson<String>(contentJson),
      'model': serializer.toJson<String?>(model),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AiArtifact copyWith({
    int? id,
    String? kind,
    String? entityKey,
    String? contentJson,
    Value<String?> model = const Value.absent(),
    DateTime? createdAt,
  }) => AiArtifact(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    entityKey: entityKey ?? this.entityKey,
    contentJson: contentJson ?? this.contentJson,
    model: model.present ? model.value : this.model,
    createdAt: createdAt ?? this.createdAt,
  );
  AiArtifact copyWithCompanion(AiArtifactsCompanion data) {
    return AiArtifact(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      entityKey: data.entityKey.present ? data.entityKey.value : this.entityKey,
      contentJson: data.contentJson.present
          ? data.contentJson.value
          : this.contentJson,
      model: data.model.present ? data.model.value : this.model,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiArtifact(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('entityKey: $entityKey, ')
          ..write('contentJson: $contentJson, ')
          ..write('model: $model, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, entityKey, contentJson, model, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiArtifact &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.entityKey == this.entityKey &&
          other.contentJson == this.contentJson &&
          other.model == this.model &&
          other.createdAt == this.createdAt);
}

class AiArtifactsCompanion extends UpdateCompanion<AiArtifact> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> entityKey;
  final Value<String> contentJson;
  final Value<String?> model;
  final Value<DateTime> createdAt;
  const AiArtifactsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.entityKey = const Value.absent(),
    this.contentJson = const Value.absent(),
    this.model = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  AiArtifactsCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String entityKey,
    required String contentJson,
    this.model = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : kind = Value(kind),
       entityKey = Value(entityKey),
       contentJson = Value(contentJson);
  static Insertable<AiArtifact> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? entityKey,
    Expression<String>? contentJson,
    Expression<String>? model,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (entityKey != null) 'entity_key': entityKey,
      if (contentJson != null) 'content_json': contentJson,
      if (model != null) 'model': model,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  AiArtifactsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? entityKey,
    Value<String>? contentJson,
    Value<String?>? model,
    Value<DateTime>? createdAt,
  }) {
    return AiArtifactsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      entityKey: entityKey ?? this.entityKey,
      contentJson: contentJson ?? this.contentJson,
      model: model ?? this.model,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (entityKey.present) {
      map['entity_key'] = Variable<String>(entityKey.value);
    }
    if (contentJson.present) {
      map['content_json'] = Variable<String>(contentJson.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AiArtifactsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('entityKey: $entityKey, ')
          ..write('contentJson: $contentJson, ')
          ..write('model: $model, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AnalyticsLocalTable extends AnalyticsLocal
    with TableInfo<$AnalyticsLocalTable, AnalyticsRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnalyticsLocalTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _eventMeta = const VerificationMeta('event');
  @override
  late final GeneratedColumn<String> event = GeneratedColumn<String>(
    'event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, event, payload, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'analytics_local';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnalyticsRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event')) {
      context.handle(
        _eventMeta,
        event.isAcceptableOrUnknown(data['event']!, _eventMeta),
      );
    } else if (isInserting) {
      context.missing(_eventMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnalyticsRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnalyticsRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      event: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AnalyticsLocalTable createAlias(String alias) {
    return $AnalyticsLocalTable(attachedDatabase, alias);
  }
}

class AnalyticsRecord extends DataClass implements Insertable<AnalyticsRecord> {
  final int id;
  final String event;
  final String? payload;
  final DateTime createdAt;
  const AnalyticsRecord({
    required this.id,
    required this.event,
    this.payload,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event'] = Variable<String>(event);
    if (!nullToAbsent || payload != null) {
      map['payload'] = Variable<String>(payload);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AnalyticsLocalCompanion toCompanion(bool nullToAbsent) {
    return AnalyticsLocalCompanion(
      id: Value(id),
      event: Value(event),
      payload: payload == null && nullToAbsent
          ? const Value.absent()
          : Value(payload),
      createdAt: Value(createdAt),
    );
  }

  factory AnalyticsRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnalyticsRecord(
      id: serializer.fromJson<int>(json['id']),
      event: serializer.fromJson<String>(json['event']),
      payload: serializer.fromJson<String?>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'event': serializer.toJson<String>(event),
      'payload': serializer.toJson<String?>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AnalyticsRecord copyWith({
    int? id,
    String? event,
    Value<String?> payload = const Value.absent(),
    DateTime? createdAt,
  }) => AnalyticsRecord(
    id: id ?? this.id,
    event: event ?? this.event,
    payload: payload.present ? payload.value : this.payload,
    createdAt: createdAt ?? this.createdAt,
  );
  AnalyticsRecord copyWithCompanion(AnalyticsLocalCompanion data) {
    return AnalyticsRecord(
      id: data.id.present ? data.id.value : this.id,
      event: data.event.present ? data.event.value : this.event,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnalyticsRecord(')
          ..write('id: $id, ')
          ..write('event: $event, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, event, payload, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnalyticsRecord &&
          other.id == this.id &&
          other.event == this.event &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt);
}

class AnalyticsLocalCompanion extends UpdateCompanion<AnalyticsRecord> {
  final Value<int> id;
  final Value<String> event;
  final Value<String?> payload;
  final Value<DateTime> createdAt;
  const AnalyticsLocalCompanion({
    this.id = const Value.absent(),
    this.event = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  AnalyticsLocalCompanion.insert({
    this.id = const Value.absent(),
    required String event,
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : event = Value(event);
  static Insertable<AnalyticsRecord> custom({
    Expression<int>? id,
    Expression<String>? event,
    Expression<String>? payload,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (event != null) 'event': event,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  AnalyticsLocalCompanion copyWith({
    Value<int>? id,
    Value<String>? event,
    Value<String?>? payload,
    Value<DateTime>? createdAt,
  }) {
    return AnalyticsLocalCompanion(
      id: id ?? this.id,
      event: event ?? this.event,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (event.present) {
      map['event'] = Variable<String>(event.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnalyticsLocalCompanion(')
          ..write('id: $id, ')
          ..write('event: $event, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AppStatesTable extends AppStates
    with TableInfo<$AppStatesTable, AppStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppStateRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppStatesTable createAlias(String alias) {
    return $AppStatesTable(attachedDatabase, alias);
  }
}

class AppStateRow extends DataClass implements Insertable<AppStateRow> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const AppStateRow({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppStatesCompanion toCompanion(bool nullToAbsent) {
    return AppStatesCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppStateRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppStateRow copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppStateRow(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppStateRow copyWithCompanion(AppStatesCompanion data) {
    return AppStateRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppStateRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppStateRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppStatesCompanion extends UpdateCompanion<AppStateRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppStatesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppStatesCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppStateRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppStatesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppStatesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppStatesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ArticleEmbeddingsTable extends ArticleEmbeddings
    with TableInfo<$ArticleEmbeddingsTable, ArticleEmbedding> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArticleEmbeddingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vectorMeta = const VerificationMeta('vector');
  @override
  late final GeneratedColumn<Uint8List> vector = GeneratedColumn<Uint8List>(
    'vector',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('bge-small-zh-v1.5'),
  );
  static const VerificationMeta _dimMeta = const VerificationMeta('dim');
  @override
  late final GeneratedColumn<int> dim = GeneratedColumn<int>(
    'dim',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(512),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    articleId,
    vector,
    model,
    dim,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'article_embeddings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ArticleEmbedding> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    }
    if (data.containsKey('vector')) {
      context.handle(
        _vectorMeta,
        vector.isAcceptableOrUnknown(data['vector']!, _vectorMeta),
      );
    } else if (isInserting) {
      context.missing(_vectorMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('dim')) {
      context.handle(
        _dimMeta,
        dim.isAcceptableOrUnknown(data['dim']!, _dimMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {articleId};
  @override
  ArticleEmbedding map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArticleEmbedding(
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      )!,
      vector: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}vector'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      dim: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dim'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ArticleEmbeddingsTable createAlias(String alias) {
    return $ArticleEmbeddingsTable(attachedDatabase, alias);
  }
}

class ArticleEmbedding extends DataClass
    implements Insertable<ArticleEmbedding> {
  final int articleId;
  final Uint8List vector;
  final String model;
  final int dim;
  final DateTime updatedAt;
  const ArticleEmbedding({
    required this.articleId,
    required this.vector,
    required this.model,
    required this.dim,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['article_id'] = Variable<int>(articleId);
    map['vector'] = Variable<Uint8List>(vector);
    map['model'] = Variable<String>(model);
    map['dim'] = Variable<int>(dim);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ArticleEmbeddingsCompanion toCompanion(bool nullToAbsent) {
    return ArticleEmbeddingsCompanion(
      articleId: Value(articleId),
      vector: Value(vector),
      model: Value(model),
      dim: Value(dim),
      updatedAt: Value(updatedAt),
    );
  }

  factory ArticleEmbedding.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArticleEmbedding(
      articleId: serializer.fromJson<int>(json['articleId']),
      vector: serializer.fromJson<Uint8List>(json['vector']),
      model: serializer.fromJson<String>(json['model']),
      dim: serializer.fromJson<int>(json['dim']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'articleId': serializer.toJson<int>(articleId),
      'vector': serializer.toJson<Uint8List>(vector),
      'model': serializer.toJson<String>(model),
      'dim': serializer.toJson<int>(dim),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ArticleEmbedding copyWith({
    int? articleId,
    Uint8List? vector,
    String? model,
    int? dim,
    DateTime? updatedAt,
  }) => ArticleEmbedding(
    articleId: articleId ?? this.articleId,
    vector: vector ?? this.vector,
    model: model ?? this.model,
    dim: dim ?? this.dim,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ArticleEmbedding copyWithCompanion(ArticleEmbeddingsCompanion data) {
    return ArticleEmbedding(
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      vector: data.vector.present ? data.vector.value : this.vector,
      model: data.model.present ? data.model.value : this.model,
      dim: data.dim.present ? data.dim.value : this.dim,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArticleEmbedding(')
          ..write('articleId: $articleId, ')
          ..write('vector: $vector, ')
          ..write('model: $model, ')
          ..write('dim: $dim, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    articleId,
    $driftBlobEquality.hash(vector),
    model,
    dim,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArticleEmbedding &&
          other.articleId == this.articleId &&
          $driftBlobEquality.equals(other.vector, this.vector) &&
          other.model == this.model &&
          other.dim == this.dim &&
          other.updatedAt == this.updatedAt);
}

class ArticleEmbeddingsCompanion extends UpdateCompanion<ArticleEmbedding> {
  final Value<int> articleId;
  final Value<Uint8List> vector;
  final Value<String> model;
  final Value<int> dim;
  final Value<DateTime> updatedAt;
  const ArticleEmbeddingsCompanion({
    this.articleId = const Value.absent(),
    this.vector = const Value.absent(),
    this.model = const Value.absent(),
    this.dim = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ArticleEmbeddingsCompanion.insert({
    this.articleId = const Value.absent(),
    required Uint8List vector,
    this.model = const Value.absent(),
    this.dim = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : vector = Value(vector);
  static Insertable<ArticleEmbedding> custom({
    Expression<int>? articleId,
    Expression<Uint8List>? vector,
    Expression<String>? model,
    Expression<int>? dim,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (articleId != null) 'article_id': articleId,
      if (vector != null) 'vector': vector,
      if (model != null) 'model': model,
      if (dim != null) 'dim': dim,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ArticleEmbeddingsCompanion copyWith({
    Value<int>? articleId,
    Value<Uint8List>? vector,
    Value<String>? model,
    Value<int>? dim,
    Value<DateTime>? updatedAt,
  }) {
    return ArticleEmbeddingsCompanion(
      articleId: articleId ?? this.articleId,
      vector: vector ?? this.vector,
      model: model ?? this.model,
      dim: dim ?? this.dim,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (vector.present) {
      map['vector'] = Variable<Uint8List>(vector.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (dim.present) {
      map['dim'] = Variable<int>(dim.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArticleEmbeddingsCompanion(')
          ..write('articleId: $articleId, ')
          ..write('vector: $vector, ')
          ..write('model: $model, ')
          ..write('dim: $dim, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $LearningPathsTable extends LearningPaths
    with TableInfo<$LearningPathsTable, LearningPath> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LearningPathsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _goalMeta = const VerificationMeta('goal');
  @override
  late final GeneratedColumn<String> goal = GeneratedColumn<String>(
    'goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('7 天主题路线'),
  );
  static const VerificationMeta _focusDomainMeta = const VerificationMeta(
    'focusDomain',
  );
  @override
  late final GeneratedColumn<String> focusDomain = GeneratedColumn<String>(
    'focus_domain',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _daysMeta = const VerificationMeta('days');
  @override
  late final GeneratedColumn<int> days = GeneratedColumn<int>(
    'days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(7),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    goal,
    title,
    focusDomain,
    days,
    status,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'learning_paths';
  @override
  VerificationContext validateIntegrity(
    Insertable<LearningPath> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('goal')) {
      context.handle(
        _goalMeta,
        goal.isAcceptableOrUnknown(data['goal']!, _goalMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('focus_domain')) {
      context.handle(
        _focusDomainMeta,
        focusDomain.isAcceptableOrUnknown(
          data['focus_domain']!,
          _focusDomainMeta,
        ),
      );
    }
    if (data.containsKey('days')) {
      context.handle(
        _daysMeta,
        days.isAcceptableOrUnknown(data['days']!, _daysMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LearningPath map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LearningPath(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      goal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      focusDomain: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}focus_domain'],
      ),
      days: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}days'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LearningPathsTable createAlias(String alias) {
    return $LearningPathsTable(attachedDatabase, alias);
  }
}

class LearningPath extends DataClass implements Insertable<LearningPath> {
  final int id;
  final String goal;
  final String title;
  final String? focusDomain;
  final int days;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  const LearningPath({
    required this.id,
    required this.goal,
    required this.title,
    this.focusDomain,
    required this.days,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['goal'] = Variable<String>(goal);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || focusDomain != null) {
      map['focus_domain'] = Variable<String>(focusDomain);
    }
    map['days'] = Variable<int>(days);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LearningPathsCompanion toCompanion(bool nullToAbsent) {
    return LearningPathsCompanion(
      id: Value(id),
      goal: Value(goal),
      title: Value(title),
      focusDomain: focusDomain == null && nullToAbsent
          ? const Value.absent()
          : Value(focusDomain),
      days: Value(days),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LearningPath.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LearningPath(
      id: serializer.fromJson<int>(json['id']),
      goal: serializer.fromJson<String>(json['goal']),
      title: serializer.fromJson<String>(json['title']),
      focusDomain: serializer.fromJson<String?>(json['focusDomain']),
      days: serializer.fromJson<int>(json['days']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'goal': serializer.toJson<String>(goal),
      'title': serializer.toJson<String>(title),
      'focusDomain': serializer.toJson<String?>(focusDomain),
      'days': serializer.toJson<int>(days),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LearningPath copyWith({
    int? id,
    String? goal,
    String? title,
    Value<String?> focusDomain = const Value.absent(),
    int? days,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => LearningPath(
    id: id ?? this.id,
    goal: goal ?? this.goal,
    title: title ?? this.title,
    focusDomain: focusDomain.present ? focusDomain.value : this.focusDomain,
    days: days ?? this.days,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LearningPath copyWithCompanion(LearningPathsCompanion data) {
    return LearningPath(
      id: data.id.present ? data.id.value : this.id,
      goal: data.goal.present ? data.goal.value : this.goal,
      title: data.title.present ? data.title.value : this.title,
      focusDomain: data.focusDomain.present
          ? data.focusDomain.value
          : this.focusDomain,
      days: data.days.present ? data.days.value : this.days,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LearningPath(')
          ..write('id: $id, ')
          ..write('goal: $goal, ')
          ..write('title: $title, ')
          ..write('focusDomain: $focusDomain, ')
          ..write('days: $days, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    goal,
    title,
    focusDomain,
    days,
    status,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LearningPath &&
          other.id == this.id &&
          other.goal == this.goal &&
          other.title == this.title &&
          other.focusDomain == this.focusDomain &&
          other.days == this.days &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LearningPathsCompanion extends UpdateCompanion<LearningPath> {
  final Value<int> id;
  final Value<String> goal;
  final Value<String> title;
  final Value<String?> focusDomain;
  final Value<int> days;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const LearningPathsCompanion({
    this.id = const Value.absent(),
    this.goal = const Value.absent(),
    this.title = const Value.absent(),
    this.focusDomain = const Value.absent(),
    this.days = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  LearningPathsCompanion.insert({
    this.id = const Value.absent(),
    this.goal = const Value.absent(),
    this.title = const Value.absent(),
    this.focusDomain = const Value.absent(),
    this.days = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<LearningPath> custom({
    Expression<int>? id,
    Expression<String>? goal,
    Expression<String>? title,
    Expression<String>? focusDomain,
    Expression<int>? days,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (goal != null) 'goal': goal,
      if (title != null) 'title': title,
      if (focusDomain != null) 'focus_domain': focusDomain,
      if (days != null) 'days': days,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  LearningPathsCompanion copyWith({
    Value<int>? id,
    Value<String>? goal,
    Value<String>? title,
    Value<String?>? focusDomain,
    Value<int>? days,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return LearningPathsCompanion(
      id: id ?? this.id,
      goal: goal ?? this.goal,
      title: title ?? this.title,
      focusDomain: focusDomain ?? this.focusDomain,
      days: days ?? this.days,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (goal.present) {
      map['goal'] = Variable<String>(goal.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (focusDomain.present) {
      map['focus_domain'] = Variable<String>(focusDomain.value);
    }
    if (days.present) {
      map['days'] = Variable<int>(days.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LearningPathsCompanion(')
          ..write('id: $id, ')
          ..write('goal: $goal, ')
          ..write('title: $title, ')
          ..write('focusDomain: $focusDomain, ')
          ..write('days: $days, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $PathStepsTable extends PathSteps
    with TableInfo<$PathStepsTable, PathStep> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PathStepsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pathIdMeta = const VerificationMeta('pathId');
  @override
  late final GeneratedColumn<int> pathId = GeneratedColumn<int>(
    'path_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayIndexMeta = const VerificationMeta(
    'dayIndex',
  );
  @override
  late final GeneratedColumn<int> dayIndex = GeneratedColumn<int>(
    'day_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offlineItemIdMeta = const VerificationMeta(
    'offlineItemId',
  );
  @override
  late final GeneratedColumn<String> offlineItemId = GeneratedColumn<String>(
    'offline_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _domainMeta = const VerificationMeta('domain');
  @override
  late final GeneratedColumn<String> domain = GeneratedColumn<String>(
    'domain',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _waterZoneMeta = const VerificationMeta(
    'waterZone',
  );
  @override
  late final GeneratedColumn<String> waterZone = GeneratedColumn<String>(
    'water_zone',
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
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _doneAtMeta = const VerificationMeta('doneAt');
  @override
  late final GeneratedColumn<DateTime> doneAt = GeneratedColumn<DateTime>(
    'done_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _evidenceWrittenMeta = const VerificationMeta(
    'evidenceWritten',
  );
  @override
  late final GeneratedColumn<bool> evidenceWritten = GeneratedColumn<bool>(
    'evidence_written',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("evidence_written" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chapterRefMeta = const VerificationMeta(
    'chapterRef',
  );
  @override
  late final GeneratedColumn<int> chapterRef = GeneratedColumn<int>(
    'chapter_ref',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pathId,
    dayIndex,
    position,
    kind,
    articleId,
    offlineItemId,
    title,
    domain,
    waterZone,
    body,
    done,
    doneAt,
    evidenceWritten,
    createdAt,
    optionsJson,
    answer,
    explanation,
    chapterRef,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'path_steps';
  @override
  VerificationContext validateIntegrity(
    Insertable<PathStep> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path_id')) {
      context.handle(
        _pathIdMeta,
        pathId.isAcceptableOrUnknown(data['path_id']!, _pathIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pathIdMeta);
    }
    if (data.containsKey('day_index')) {
      context.handle(
        _dayIndexMeta,
        dayIndex.isAcceptableOrUnknown(data['day_index']!, _dayIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_dayIndexMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    }
    if (data.containsKey('offline_item_id')) {
      context.handle(
        _offlineItemIdMeta,
        offlineItemId.isAcceptableOrUnknown(
          data['offline_item_id']!,
          _offlineItemIdMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('domain')) {
      context.handle(
        _domainMeta,
        domain.isAcceptableOrUnknown(data['domain']!, _domainMeta),
      );
    }
    if (data.containsKey('water_zone')) {
      context.handle(
        _waterZoneMeta,
        waterZone.isAcceptableOrUnknown(data['water_zone']!, _waterZoneMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('done_at')) {
      context.handle(
        _doneAtMeta,
        doneAt.isAcceptableOrUnknown(data['done_at']!, _doneAtMeta),
      );
    }
    if (data.containsKey('evidence_written')) {
      context.handle(
        _evidenceWrittenMeta,
        evidenceWritten.isAcceptableOrUnknown(
          data['evidence_written']!,
          _evidenceWrittenMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('chapter_ref')) {
      context.handle(
        _chapterRefMeta,
        chapterRef.isAcceptableOrUnknown(data['chapter_ref']!, _chapterRefMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PathStep map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PathStep(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pathId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}path_id'],
      )!,
      dayIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_index'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      ),
      offlineItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_item_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      domain: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}domain'],
      )!,
      waterZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}water_zone'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      doneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}done_at'],
      ),
      evidenceWritten: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}evidence_written'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      ),
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      ),
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      chapterRef: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_ref'],
      ),
    );
  }

  @override
  $PathStepsTable createAlias(String alias) {
    return $PathStepsTable(attachedDatabase, alias);
  }
}

class PathStep extends DataClass implements Insertable<PathStep> {
  final int id;
  final int pathId;
  final int dayIndex;
  final int position;
  final String kind;
  final int? articleId;
  final String? offlineItemId;
  final String title;
  final String domain;
  final String waterZone;
  final String body;
  final bool done;
  final DateTime? doneAt;
  final bool evidenceWritten;
  final DateTime createdAt;
  final String? optionsJson;
  final String? answer;
  final String? explanation;
  final int? chapterRef;
  const PathStep({
    required this.id,
    required this.pathId,
    required this.dayIndex,
    required this.position,
    required this.kind,
    this.articleId,
    this.offlineItemId,
    required this.title,
    required this.domain,
    required this.waterZone,
    required this.body,
    required this.done,
    this.doneAt,
    required this.evidenceWritten,
    required this.createdAt,
    this.optionsJson,
    this.answer,
    this.explanation,
    this.chapterRef,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path_id'] = Variable<int>(pathId);
    map['day_index'] = Variable<int>(dayIndex);
    map['position'] = Variable<int>(position);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || articleId != null) {
      map['article_id'] = Variable<int>(articleId);
    }
    if (!nullToAbsent || offlineItemId != null) {
      map['offline_item_id'] = Variable<String>(offlineItemId);
    }
    map['title'] = Variable<String>(title);
    map['domain'] = Variable<String>(domain);
    map['water_zone'] = Variable<String>(waterZone);
    map['body'] = Variable<String>(body);
    map['done'] = Variable<bool>(done);
    if (!nullToAbsent || doneAt != null) {
      map['done_at'] = Variable<DateTime>(doneAt);
    }
    map['evidence_written'] = Variable<bool>(evidenceWritten);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || optionsJson != null) {
      map['options_json'] = Variable<String>(optionsJson);
    }
    if (!nullToAbsent || answer != null) {
      map['answer'] = Variable<String>(answer);
    }
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    if (!nullToAbsent || chapterRef != null) {
      map['chapter_ref'] = Variable<int>(chapterRef);
    }
    return map;
  }

  PathStepsCompanion toCompanion(bool nullToAbsent) {
    return PathStepsCompanion(
      id: Value(id),
      pathId: Value(pathId),
      dayIndex: Value(dayIndex),
      position: Value(position),
      kind: Value(kind),
      articleId: articleId == null && nullToAbsent
          ? const Value.absent()
          : Value(articleId),
      offlineItemId: offlineItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(offlineItemId),
      title: Value(title),
      domain: Value(domain),
      waterZone: Value(waterZone),
      body: Value(body),
      done: Value(done),
      doneAt: doneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(doneAt),
      evidenceWritten: Value(evidenceWritten),
      createdAt: Value(createdAt),
      optionsJson: optionsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(optionsJson),
      answer: answer == null && nullToAbsent
          ? const Value.absent()
          : Value(answer),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      chapterRef: chapterRef == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterRef),
    );
  }

  factory PathStep.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PathStep(
      id: serializer.fromJson<int>(json['id']),
      pathId: serializer.fromJson<int>(json['pathId']),
      dayIndex: serializer.fromJson<int>(json['dayIndex']),
      position: serializer.fromJson<int>(json['position']),
      kind: serializer.fromJson<String>(json['kind']),
      articleId: serializer.fromJson<int?>(json['articleId']),
      offlineItemId: serializer.fromJson<String?>(json['offlineItemId']),
      title: serializer.fromJson<String>(json['title']),
      domain: serializer.fromJson<String>(json['domain']),
      waterZone: serializer.fromJson<String>(json['waterZone']),
      body: serializer.fromJson<String>(json['body']),
      done: serializer.fromJson<bool>(json['done']),
      doneAt: serializer.fromJson<DateTime?>(json['doneAt']),
      evidenceWritten: serializer.fromJson<bool>(json['evidenceWritten']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      optionsJson: serializer.fromJson<String?>(json['optionsJson']),
      answer: serializer.fromJson<String?>(json['answer']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      chapterRef: serializer.fromJson<int?>(json['chapterRef']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pathId': serializer.toJson<int>(pathId),
      'dayIndex': serializer.toJson<int>(dayIndex),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(kind),
      'articleId': serializer.toJson<int?>(articleId),
      'offlineItemId': serializer.toJson<String?>(offlineItemId),
      'title': serializer.toJson<String>(title),
      'domain': serializer.toJson<String>(domain),
      'waterZone': serializer.toJson<String>(waterZone),
      'body': serializer.toJson<String>(body),
      'done': serializer.toJson<bool>(done),
      'doneAt': serializer.toJson<DateTime?>(doneAt),
      'evidenceWritten': serializer.toJson<bool>(evidenceWritten),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'optionsJson': serializer.toJson<String?>(optionsJson),
      'answer': serializer.toJson<String?>(answer),
      'explanation': serializer.toJson<String?>(explanation),
      'chapterRef': serializer.toJson<int?>(chapterRef),
    };
  }

  PathStep copyWith({
    int? id,
    int? pathId,
    int? dayIndex,
    int? position,
    String? kind,
    Value<int?> articleId = const Value.absent(),
    Value<String?> offlineItemId = const Value.absent(),
    String? title,
    String? domain,
    String? waterZone,
    String? body,
    bool? done,
    Value<DateTime?> doneAt = const Value.absent(),
    bool? evidenceWritten,
    DateTime? createdAt,
    Value<String?> optionsJson = const Value.absent(),
    Value<String?> answer = const Value.absent(),
    Value<String?> explanation = const Value.absent(),
    Value<int?> chapterRef = const Value.absent(),
  }) => PathStep(
    id: id ?? this.id,
    pathId: pathId ?? this.pathId,
    dayIndex: dayIndex ?? this.dayIndex,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    articleId: articleId.present ? articleId.value : this.articleId,
    offlineItemId: offlineItemId.present
        ? offlineItemId.value
        : this.offlineItemId,
    title: title ?? this.title,
    domain: domain ?? this.domain,
    waterZone: waterZone ?? this.waterZone,
    body: body ?? this.body,
    done: done ?? this.done,
    doneAt: doneAt.present ? doneAt.value : this.doneAt,
    evidenceWritten: evidenceWritten ?? this.evidenceWritten,
    createdAt: createdAt ?? this.createdAt,
    optionsJson: optionsJson.present ? optionsJson.value : this.optionsJson,
    answer: answer.present ? answer.value : this.answer,
    explanation: explanation.present ? explanation.value : this.explanation,
    chapterRef: chapterRef.present ? chapterRef.value : this.chapterRef,
  );
  PathStep copyWithCompanion(PathStepsCompanion data) {
    return PathStep(
      id: data.id.present ? data.id.value : this.id,
      pathId: data.pathId.present ? data.pathId.value : this.pathId,
      dayIndex: data.dayIndex.present ? data.dayIndex.value : this.dayIndex,
      position: data.position.present ? data.position.value : this.position,
      kind: data.kind.present ? data.kind.value : this.kind,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      offlineItemId: data.offlineItemId.present
          ? data.offlineItemId.value
          : this.offlineItemId,
      title: data.title.present ? data.title.value : this.title,
      domain: data.domain.present ? data.domain.value : this.domain,
      waterZone: data.waterZone.present ? data.waterZone.value : this.waterZone,
      body: data.body.present ? data.body.value : this.body,
      done: data.done.present ? data.done.value : this.done,
      doneAt: data.doneAt.present ? data.doneAt.value : this.doneAt,
      evidenceWritten: data.evidenceWritten.present
          ? data.evidenceWritten.value
          : this.evidenceWritten,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      answer: data.answer.present ? data.answer.value : this.answer,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      chapterRef: data.chapterRef.present
          ? data.chapterRef.value
          : this.chapterRef,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PathStep(')
          ..write('id: $id, ')
          ..write('pathId: $pathId, ')
          ..write('dayIndex: $dayIndex, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('articleId: $articleId, ')
          ..write('offlineItemId: $offlineItemId, ')
          ..write('title: $title, ')
          ..write('domain: $domain, ')
          ..write('waterZone: $waterZone, ')
          ..write('body: $body, ')
          ..write('done: $done, ')
          ..write('doneAt: $doneAt, ')
          ..write('evidenceWritten: $evidenceWritten, ')
          ..write('createdAt: $createdAt, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answer: $answer, ')
          ..write('explanation: $explanation, ')
          ..write('chapterRef: $chapterRef')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pathId,
    dayIndex,
    position,
    kind,
    articleId,
    offlineItemId,
    title,
    domain,
    waterZone,
    body,
    done,
    doneAt,
    evidenceWritten,
    createdAt,
    optionsJson,
    answer,
    explanation,
    chapterRef,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PathStep &&
          other.id == this.id &&
          other.pathId == this.pathId &&
          other.dayIndex == this.dayIndex &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.articleId == this.articleId &&
          other.offlineItemId == this.offlineItemId &&
          other.title == this.title &&
          other.domain == this.domain &&
          other.waterZone == this.waterZone &&
          other.body == this.body &&
          other.done == this.done &&
          other.doneAt == this.doneAt &&
          other.evidenceWritten == this.evidenceWritten &&
          other.createdAt == this.createdAt &&
          other.optionsJson == this.optionsJson &&
          other.answer == this.answer &&
          other.explanation == this.explanation &&
          other.chapterRef == this.chapterRef);
}

class PathStepsCompanion extends UpdateCompanion<PathStep> {
  final Value<int> id;
  final Value<int> pathId;
  final Value<int> dayIndex;
  final Value<int> position;
  final Value<String> kind;
  final Value<int?> articleId;
  final Value<String?> offlineItemId;
  final Value<String> title;
  final Value<String> domain;
  final Value<String> waterZone;
  final Value<String> body;
  final Value<bool> done;
  final Value<DateTime?> doneAt;
  final Value<bool> evidenceWritten;
  final Value<DateTime> createdAt;
  final Value<String?> optionsJson;
  final Value<String?> answer;
  final Value<String?> explanation;
  final Value<int?> chapterRef;
  const PathStepsCompanion({
    this.id = const Value.absent(),
    this.pathId = const Value.absent(),
    this.dayIndex = const Value.absent(),
    this.position = const Value.absent(),
    this.kind = const Value.absent(),
    this.articleId = const Value.absent(),
    this.offlineItemId = const Value.absent(),
    this.title = const Value.absent(),
    this.domain = const Value.absent(),
    this.waterZone = const Value.absent(),
    this.body = const Value.absent(),
    this.done = const Value.absent(),
    this.doneAt = const Value.absent(),
    this.evidenceWritten = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.answer = const Value.absent(),
    this.explanation = const Value.absent(),
    this.chapterRef = const Value.absent(),
  });
  PathStepsCompanion.insert({
    this.id = const Value.absent(),
    required int pathId,
    required int dayIndex,
    required int position,
    required String kind,
    this.articleId = const Value.absent(),
    this.offlineItemId = const Value.absent(),
    required String title,
    this.domain = const Value.absent(),
    this.waterZone = const Value.absent(),
    this.body = const Value.absent(),
    this.done = const Value.absent(),
    this.doneAt = const Value.absent(),
    this.evidenceWritten = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.answer = const Value.absent(),
    this.explanation = const Value.absent(),
    this.chapterRef = const Value.absent(),
  }) : pathId = Value(pathId),
       dayIndex = Value(dayIndex),
       position = Value(position),
       kind = Value(kind),
       title = Value(title);
  static Insertable<PathStep> custom({
    Expression<int>? id,
    Expression<int>? pathId,
    Expression<int>? dayIndex,
    Expression<int>? position,
    Expression<String>? kind,
    Expression<int>? articleId,
    Expression<String>? offlineItemId,
    Expression<String>? title,
    Expression<String>? domain,
    Expression<String>? waterZone,
    Expression<String>? body,
    Expression<bool>? done,
    Expression<DateTime>? doneAt,
    Expression<bool>? evidenceWritten,
    Expression<DateTime>? createdAt,
    Expression<String>? optionsJson,
    Expression<String>? answer,
    Expression<String>? explanation,
    Expression<int>? chapterRef,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pathId != null) 'path_id': pathId,
      if (dayIndex != null) 'day_index': dayIndex,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (articleId != null) 'article_id': articleId,
      if (offlineItemId != null) 'offline_item_id': offlineItemId,
      if (title != null) 'title': title,
      if (domain != null) 'domain': domain,
      if (waterZone != null) 'water_zone': waterZone,
      if (body != null) 'body': body,
      if (done != null) 'done': done,
      if (doneAt != null) 'done_at': doneAt,
      if (evidenceWritten != null) 'evidence_written': evidenceWritten,
      if (createdAt != null) 'created_at': createdAt,
      if (optionsJson != null) 'options_json': optionsJson,
      if (answer != null) 'answer': answer,
      if (explanation != null) 'explanation': explanation,
      if (chapterRef != null) 'chapter_ref': chapterRef,
    });
  }

  PathStepsCompanion copyWith({
    Value<int>? id,
    Value<int>? pathId,
    Value<int>? dayIndex,
    Value<int>? position,
    Value<String>? kind,
    Value<int?>? articleId,
    Value<String?>? offlineItemId,
    Value<String>? title,
    Value<String>? domain,
    Value<String>? waterZone,
    Value<String>? body,
    Value<bool>? done,
    Value<DateTime?>? doneAt,
    Value<bool>? evidenceWritten,
    Value<DateTime>? createdAt,
    Value<String?>? optionsJson,
    Value<String?>? answer,
    Value<String?>? explanation,
    Value<int?>? chapterRef,
  }) {
    return PathStepsCompanion(
      id: id ?? this.id,
      pathId: pathId ?? this.pathId,
      dayIndex: dayIndex ?? this.dayIndex,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      articleId: articleId ?? this.articleId,
      offlineItemId: offlineItemId ?? this.offlineItemId,
      title: title ?? this.title,
      domain: domain ?? this.domain,
      waterZone: waterZone ?? this.waterZone,
      body: body ?? this.body,
      done: done ?? this.done,
      doneAt: doneAt ?? this.doneAt,
      evidenceWritten: evidenceWritten ?? this.evidenceWritten,
      createdAt: createdAt ?? this.createdAt,
      optionsJson: optionsJson ?? this.optionsJson,
      answer: answer ?? this.answer,
      explanation: explanation ?? this.explanation,
      chapterRef: chapterRef ?? this.chapterRef,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pathId.present) {
      map['path_id'] = Variable<int>(pathId.value);
    }
    if (dayIndex.present) {
      map['day_index'] = Variable<int>(dayIndex.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (offlineItemId.present) {
      map['offline_item_id'] = Variable<String>(offlineItemId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (domain.present) {
      map['domain'] = Variable<String>(domain.value);
    }
    if (waterZone.present) {
      map['water_zone'] = Variable<String>(waterZone.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (doneAt.present) {
      map['done_at'] = Variable<DateTime>(doneAt.value);
    }
    if (evidenceWritten.present) {
      map['evidence_written'] = Variable<bool>(evidenceWritten.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (chapterRef.present) {
      map['chapter_ref'] = Variable<int>(chapterRef.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PathStepsCompanion(')
          ..write('id: $id, ')
          ..write('pathId: $pathId, ')
          ..write('dayIndex: $dayIndex, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('articleId: $articleId, ')
          ..write('offlineItemId: $offlineItemId, ')
          ..write('title: $title, ')
          ..write('domain: $domain, ')
          ..write('waterZone: $waterZone, ')
          ..write('body: $body, ')
          ..write('done: $done, ')
          ..write('doneAt: $doneAt, ')
          ..write('evidenceWritten: $evidenceWritten, ')
          ..write('createdAt: $createdAt, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answer: $answer, ')
          ..write('explanation: $explanation, ')
          ..write('chapterRef: $chapterRef')
          ..write(')'))
        .toString();
  }
}

class $PathProgressTable extends PathProgress
    with TableInfo<$PathProgressTable, PathProgressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PathProgressTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pathIdMeta = const VerificationMeta('pathId');
  @override
  late final GeneratedColumn<int> pathId = GeneratedColumn<int>(
    'path_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayIndexMeta = const VerificationMeta(
    'dayIndex',
  );
  @override
  late final GeneratedColumn<int> dayIndex = GeneratedColumn<int>(
    'day_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _domainIdMeta = const VerificationMeta(
    'domainId',
  );
  @override
  late final GeneratedColumn<int> domainId = GeneratedColumn<int>(
    'domain_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _articleIdMeta = const VerificationMeta(
    'articleId',
  );
  @override
  late final GeneratedColumn<int> articleId = GeneratedColumn<int>(
    'article_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _waterOldMeta = const VerificationMeta(
    'waterOld',
  );
  @override
  late final GeneratedColumn<int> waterOld = GeneratedColumn<int>(
    'water_old',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _waterNewMeta = const VerificationMeta(
    'waterNew',
  );
  @override
  late final GeneratedColumn<int> waterNew = GeneratedColumn<int>(
    'water_new',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _answerTextMeta = const VerificationMeta(
    'answerText',
  );
  @override
  late final GeneratedColumn<String> answerText = GeneratedColumn<String>(
    'answer_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answerCorrectMeta = const VerificationMeta(
    'answerCorrect',
  );
  @override
  late final GeneratedColumn<bool> answerCorrect = GeneratedColumn<bool>(
    'answer_correct',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("answer_correct" IN (0, 1))',
    ),
  );
  static const VerificationMeta _feedbackMeta = const VerificationMeta(
    'feedback',
  );
  @override
  late final GeneratedColumn<String> feedback = GeneratedColumn<String>(
    'feedback',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pathId,
    stepId,
    dayIndex,
    kind,
    domainId,
    articleId,
    waterOld,
    waterNew,
    completedAt,
    answerText,
    answerCorrect,
    feedback,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'path_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<PathProgressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path_id')) {
      context.handle(
        _pathIdMeta,
        pathId.isAcceptableOrUnknown(data['path_id']!, _pathIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pathIdMeta);
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('day_index')) {
      context.handle(
        _dayIndexMeta,
        dayIndex.isAcceptableOrUnknown(data['day_index']!, _dayIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_dayIndexMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('domain_id')) {
      context.handle(
        _domainIdMeta,
        domainId.isAcceptableOrUnknown(data['domain_id']!, _domainIdMeta),
      );
    }
    if (data.containsKey('article_id')) {
      context.handle(
        _articleIdMeta,
        articleId.isAcceptableOrUnknown(data['article_id']!, _articleIdMeta),
      );
    }
    if (data.containsKey('water_old')) {
      context.handle(
        _waterOldMeta,
        waterOld.isAcceptableOrUnknown(data['water_old']!, _waterOldMeta),
      );
    }
    if (data.containsKey('water_new')) {
      context.handle(
        _waterNewMeta,
        waterNew.isAcceptableOrUnknown(data['water_new']!, _waterNewMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('answer_text')) {
      context.handle(
        _answerTextMeta,
        answerText.isAcceptableOrUnknown(data['answer_text']!, _answerTextMeta),
      );
    }
    if (data.containsKey('answer_correct')) {
      context.handle(
        _answerCorrectMeta,
        answerCorrect.isAcceptableOrUnknown(
          data['answer_correct']!,
          _answerCorrectMeta,
        ),
      );
    }
    if (data.containsKey('feedback')) {
      context.handle(
        _feedbackMeta,
        feedback.isAcceptableOrUnknown(data['feedback']!, _feedbackMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {pathId, stepId},
  ];
  @override
  PathProgressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PathProgressRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pathId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}path_id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      dayIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_index'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      domainId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}domain_id'],
      ),
      articleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}article_id'],
      ),
      waterOld: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_old'],
      )!,
      waterNew: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_new'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      )!,
      answerText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_text'],
      ),
      answerCorrect: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}answer_correct'],
      ),
      feedback: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feedback'],
      ),
    );
  }

  @override
  $PathProgressTable createAlias(String alias) {
    return $PathProgressTable(attachedDatabase, alias);
  }
}

class PathProgressRow extends DataClass implements Insertable<PathProgressRow> {
  final int id;
  final int pathId;
  final int stepId;
  final int dayIndex;
  final String kind;
  final int? domainId;
  final int? articleId;
  final int waterOld;
  final int waterNew;
  final DateTime completedAt;
  final String? answerText;
  final bool? answerCorrect;
  final String? feedback;
  const PathProgressRow({
    required this.id,
    required this.pathId,
    required this.stepId,
    required this.dayIndex,
    required this.kind,
    this.domainId,
    this.articleId,
    required this.waterOld,
    required this.waterNew,
    required this.completedAt,
    this.answerText,
    this.answerCorrect,
    this.feedback,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path_id'] = Variable<int>(pathId);
    map['step_id'] = Variable<int>(stepId);
    map['day_index'] = Variable<int>(dayIndex);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || domainId != null) {
      map['domain_id'] = Variable<int>(domainId);
    }
    if (!nullToAbsent || articleId != null) {
      map['article_id'] = Variable<int>(articleId);
    }
    map['water_old'] = Variable<int>(waterOld);
    map['water_new'] = Variable<int>(waterNew);
    map['completed_at'] = Variable<DateTime>(completedAt);
    if (!nullToAbsent || answerText != null) {
      map['answer_text'] = Variable<String>(answerText);
    }
    if (!nullToAbsent || answerCorrect != null) {
      map['answer_correct'] = Variable<bool>(answerCorrect);
    }
    if (!nullToAbsent || feedback != null) {
      map['feedback'] = Variable<String>(feedback);
    }
    return map;
  }

  PathProgressCompanion toCompanion(bool nullToAbsent) {
    return PathProgressCompanion(
      id: Value(id),
      pathId: Value(pathId),
      stepId: Value(stepId),
      dayIndex: Value(dayIndex),
      kind: Value(kind),
      domainId: domainId == null && nullToAbsent
          ? const Value.absent()
          : Value(domainId),
      articleId: articleId == null && nullToAbsent
          ? const Value.absent()
          : Value(articleId),
      waterOld: Value(waterOld),
      waterNew: Value(waterNew),
      completedAt: Value(completedAt),
      answerText: answerText == null && nullToAbsent
          ? const Value.absent()
          : Value(answerText),
      answerCorrect: answerCorrect == null && nullToAbsent
          ? const Value.absent()
          : Value(answerCorrect),
      feedback: feedback == null && nullToAbsent
          ? const Value.absent()
          : Value(feedback),
    );
  }

  factory PathProgressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PathProgressRow(
      id: serializer.fromJson<int>(json['id']),
      pathId: serializer.fromJson<int>(json['pathId']),
      stepId: serializer.fromJson<int>(json['stepId']),
      dayIndex: serializer.fromJson<int>(json['dayIndex']),
      kind: serializer.fromJson<String>(json['kind']),
      domainId: serializer.fromJson<int?>(json['domainId']),
      articleId: serializer.fromJson<int?>(json['articleId']),
      waterOld: serializer.fromJson<int>(json['waterOld']),
      waterNew: serializer.fromJson<int>(json['waterNew']),
      completedAt: serializer.fromJson<DateTime>(json['completedAt']),
      answerText: serializer.fromJson<String?>(json['answerText']),
      answerCorrect: serializer.fromJson<bool?>(json['answerCorrect']),
      feedback: serializer.fromJson<String?>(json['feedback']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pathId': serializer.toJson<int>(pathId),
      'stepId': serializer.toJson<int>(stepId),
      'dayIndex': serializer.toJson<int>(dayIndex),
      'kind': serializer.toJson<String>(kind),
      'domainId': serializer.toJson<int?>(domainId),
      'articleId': serializer.toJson<int?>(articleId),
      'waterOld': serializer.toJson<int>(waterOld),
      'waterNew': serializer.toJson<int>(waterNew),
      'completedAt': serializer.toJson<DateTime>(completedAt),
      'answerText': serializer.toJson<String?>(answerText),
      'answerCorrect': serializer.toJson<bool?>(answerCorrect),
      'feedback': serializer.toJson<String?>(feedback),
    };
  }

  PathProgressRow copyWith({
    int? id,
    int? pathId,
    int? stepId,
    int? dayIndex,
    String? kind,
    Value<int?> domainId = const Value.absent(),
    Value<int?> articleId = const Value.absent(),
    int? waterOld,
    int? waterNew,
    DateTime? completedAt,
    Value<String?> answerText = const Value.absent(),
    Value<bool?> answerCorrect = const Value.absent(),
    Value<String?> feedback = const Value.absent(),
  }) => PathProgressRow(
    id: id ?? this.id,
    pathId: pathId ?? this.pathId,
    stepId: stepId ?? this.stepId,
    dayIndex: dayIndex ?? this.dayIndex,
    kind: kind ?? this.kind,
    domainId: domainId.present ? domainId.value : this.domainId,
    articleId: articleId.present ? articleId.value : this.articleId,
    waterOld: waterOld ?? this.waterOld,
    waterNew: waterNew ?? this.waterNew,
    completedAt: completedAt ?? this.completedAt,
    answerText: answerText.present ? answerText.value : this.answerText,
    answerCorrect: answerCorrect.present
        ? answerCorrect.value
        : this.answerCorrect,
    feedback: feedback.present ? feedback.value : this.feedback,
  );
  PathProgressRow copyWithCompanion(PathProgressCompanion data) {
    return PathProgressRow(
      id: data.id.present ? data.id.value : this.id,
      pathId: data.pathId.present ? data.pathId.value : this.pathId,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      dayIndex: data.dayIndex.present ? data.dayIndex.value : this.dayIndex,
      kind: data.kind.present ? data.kind.value : this.kind,
      domainId: data.domainId.present ? data.domainId.value : this.domainId,
      articleId: data.articleId.present ? data.articleId.value : this.articleId,
      waterOld: data.waterOld.present ? data.waterOld.value : this.waterOld,
      waterNew: data.waterNew.present ? data.waterNew.value : this.waterNew,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      answerText: data.answerText.present
          ? data.answerText.value
          : this.answerText,
      answerCorrect: data.answerCorrect.present
          ? data.answerCorrect.value
          : this.answerCorrect,
      feedback: data.feedback.present ? data.feedback.value : this.feedback,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PathProgressRow(')
          ..write('id: $id, ')
          ..write('pathId: $pathId, ')
          ..write('stepId: $stepId, ')
          ..write('dayIndex: $dayIndex, ')
          ..write('kind: $kind, ')
          ..write('domainId: $domainId, ')
          ..write('articleId: $articleId, ')
          ..write('waterOld: $waterOld, ')
          ..write('waterNew: $waterNew, ')
          ..write('completedAt: $completedAt, ')
          ..write('answerText: $answerText, ')
          ..write('answerCorrect: $answerCorrect, ')
          ..write('feedback: $feedback')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pathId,
    stepId,
    dayIndex,
    kind,
    domainId,
    articleId,
    waterOld,
    waterNew,
    completedAt,
    answerText,
    answerCorrect,
    feedback,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PathProgressRow &&
          other.id == this.id &&
          other.pathId == this.pathId &&
          other.stepId == this.stepId &&
          other.dayIndex == this.dayIndex &&
          other.kind == this.kind &&
          other.domainId == this.domainId &&
          other.articleId == this.articleId &&
          other.waterOld == this.waterOld &&
          other.waterNew == this.waterNew &&
          other.completedAt == this.completedAt &&
          other.answerText == this.answerText &&
          other.answerCorrect == this.answerCorrect &&
          other.feedback == this.feedback);
}

class PathProgressCompanion extends UpdateCompanion<PathProgressRow> {
  final Value<int> id;
  final Value<int> pathId;
  final Value<int> stepId;
  final Value<int> dayIndex;
  final Value<String> kind;
  final Value<int?> domainId;
  final Value<int?> articleId;
  final Value<int> waterOld;
  final Value<int> waterNew;
  final Value<DateTime> completedAt;
  final Value<String?> answerText;
  final Value<bool?> answerCorrect;
  final Value<String?> feedback;
  const PathProgressCompanion({
    this.id = const Value.absent(),
    this.pathId = const Value.absent(),
    this.stepId = const Value.absent(),
    this.dayIndex = const Value.absent(),
    this.kind = const Value.absent(),
    this.domainId = const Value.absent(),
    this.articleId = const Value.absent(),
    this.waterOld = const Value.absent(),
    this.waterNew = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.answerText = const Value.absent(),
    this.answerCorrect = const Value.absent(),
    this.feedback = const Value.absent(),
  });
  PathProgressCompanion.insert({
    this.id = const Value.absent(),
    required int pathId,
    required int stepId,
    required int dayIndex,
    required String kind,
    this.domainId = const Value.absent(),
    this.articleId = const Value.absent(),
    this.waterOld = const Value.absent(),
    this.waterNew = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.answerText = const Value.absent(),
    this.answerCorrect = const Value.absent(),
    this.feedback = const Value.absent(),
  }) : pathId = Value(pathId),
       stepId = Value(stepId),
       dayIndex = Value(dayIndex),
       kind = Value(kind);
  static Insertable<PathProgressRow> custom({
    Expression<int>? id,
    Expression<int>? pathId,
    Expression<int>? stepId,
    Expression<int>? dayIndex,
    Expression<String>? kind,
    Expression<int>? domainId,
    Expression<int>? articleId,
    Expression<int>? waterOld,
    Expression<int>? waterNew,
    Expression<DateTime>? completedAt,
    Expression<String>? answerText,
    Expression<bool>? answerCorrect,
    Expression<String>? feedback,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pathId != null) 'path_id': pathId,
      if (stepId != null) 'step_id': stepId,
      if (dayIndex != null) 'day_index': dayIndex,
      if (kind != null) 'kind': kind,
      if (domainId != null) 'domain_id': domainId,
      if (articleId != null) 'article_id': articleId,
      if (waterOld != null) 'water_old': waterOld,
      if (waterNew != null) 'water_new': waterNew,
      if (completedAt != null) 'completed_at': completedAt,
      if (answerText != null) 'answer_text': answerText,
      if (answerCorrect != null) 'answer_correct': answerCorrect,
      if (feedback != null) 'feedback': feedback,
    });
  }

  PathProgressCompanion copyWith({
    Value<int>? id,
    Value<int>? pathId,
    Value<int>? stepId,
    Value<int>? dayIndex,
    Value<String>? kind,
    Value<int?>? domainId,
    Value<int?>? articleId,
    Value<int>? waterOld,
    Value<int>? waterNew,
    Value<DateTime>? completedAt,
    Value<String?>? answerText,
    Value<bool?>? answerCorrect,
    Value<String?>? feedback,
  }) {
    return PathProgressCompanion(
      id: id ?? this.id,
      pathId: pathId ?? this.pathId,
      stepId: stepId ?? this.stepId,
      dayIndex: dayIndex ?? this.dayIndex,
      kind: kind ?? this.kind,
      domainId: domainId ?? this.domainId,
      articleId: articleId ?? this.articleId,
      waterOld: waterOld ?? this.waterOld,
      waterNew: waterNew ?? this.waterNew,
      completedAt: completedAt ?? this.completedAt,
      answerText: answerText ?? this.answerText,
      answerCorrect: answerCorrect ?? this.answerCorrect,
      feedback: feedback ?? this.feedback,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pathId.present) {
      map['path_id'] = Variable<int>(pathId.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (dayIndex.present) {
      map['day_index'] = Variable<int>(dayIndex.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (domainId.present) {
      map['domain_id'] = Variable<int>(domainId.value);
    }
    if (articleId.present) {
      map['article_id'] = Variable<int>(articleId.value);
    }
    if (waterOld.present) {
      map['water_old'] = Variable<int>(waterOld.value);
    }
    if (waterNew.present) {
      map['water_new'] = Variable<int>(waterNew.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (answerText.present) {
      map['answer_text'] = Variable<String>(answerText.value);
    }
    if (answerCorrect.present) {
      map['answer_correct'] = Variable<bool>(answerCorrect.value);
    }
    if (feedback.present) {
      map['feedback'] = Variable<String>(feedback.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PathProgressCompanion(')
          ..write('id: $id, ')
          ..write('pathId: $pathId, ')
          ..write('stepId: $stepId, ')
          ..write('dayIndex: $dayIndex, ')
          ..write('kind: $kind, ')
          ..write('domainId: $domainId, ')
          ..write('articleId: $articleId, ')
          ..write('waterOld: $waterOld, ')
          ..write('waterNew: $waterNew, ')
          ..write('completedAt: $completedAt, ')
          ..write('answerText: $answerText, ')
          ..write('answerCorrect: $answerCorrect, ')
          ..write('feedback: $feedback')
          ..write(')'))
        .toString();
  }
}

class $BooksTable extends Books with TableInfo<$BooksTable, Book> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('txt'),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _totalCharsMeta = const VerificationMeta(
    'totalChars',
  );
  @override
  late final GeneratedColumn<int> totalChars = GeneratedColumn<int>(
    'total_chars',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentChapterIdMeta = const VerificationMeta(
    'currentChapterId',
  );
  @override
  late final GeneratedColumn<int> currentChapterId = GeneratedColumn<int>(
    'current_chapter_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _progressFractionMeta = const VerificationMeta(
    'progressFraction',
  );
  @override
  late final GeneratedColumn<double> progressFraction = GeneratedColumn<double>(
    'progress_fraction',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _needsFileMeta = const VerificationMeta(
    'needsFile',
  );
  @override
  late final GeneratedColumn<bool> needsFile = GeneratedColumn<bool>(
    'needs_file',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_file" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
    'imported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    author,
    format,
    fileName,
    totalChars,
    currentChapterId,
    progressFraction,
    needsFile,
    importedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(
    Insertable<Book> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    }
    if (data.containsKey('total_chars')) {
      context.handle(
        _totalCharsMeta,
        totalChars.isAcceptableOrUnknown(data['total_chars']!, _totalCharsMeta),
      );
    }
    if (data.containsKey('current_chapter_id')) {
      context.handle(
        _currentChapterIdMeta,
        currentChapterId.isAcceptableOrUnknown(
          data['current_chapter_id']!,
          _currentChapterIdMeta,
        ),
      );
    }
    if (data.containsKey('progress_fraction')) {
      context.handle(
        _progressFractionMeta,
        progressFraction.isAcceptableOrUnknown(
          data['progress_fraction']!,
          _progressFractionMeta,
        ),
      );
    }
    if (data.containsKey('needs_file')) {
      context.handle(
        _needsFileMeta,
        needsFile.isAcceptableOrUnknown(data['needs_file']!, _needsFileMeta),
      );
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Book map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Book(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      totalChars: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_chars'],
      )!,
      currentChapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_chapter_id'],
      ),
      progressFraction: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress_fraction'],
      )!,
      needsFile: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_file'],
      )!,
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imported_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }
}

class Book extends DataClass implements Insertable<Book> {
  final int id;
  final String title;
  final String author;
  final String format;
  final String fileName;
  final int totalChars;
  final int? currentChapterId;
  final double progressFraction;
  final bool needsFile;
  final DateTime importedAt;
  final DateTime updatedAt;
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.format,
    required this.fileName,
    required this.totalChars,
    this.currentChapterId,
    required this.progressFraction,
    required this.needsFile,
    required this.importedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    map['format'] = Variable<String>(format);
    map['file_name'] = Variable<String>(fileName);
    map['total_chars'] = Variable<int>(totalChars);
    if (!nullToAbsent || currentChapterId != null) {
      map['current_chapter_id'] = Variable<int>(currentChapterId);
    }
    map['progress_fraction'] = Variable<double>(progressFraction);
    map['needs_file'] = Variable<bool>(needsFile);
    map['imported_at'] = Variable<DateTime>(importedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      id: Value(id),
      title: Value(title),
      author: Value(author),
      format: Value(format),
      fileName: Value(fileName),
      totalChars: Value(totalChars),
      currentChapterId: currentChapterId == null && nullToAbsent
          ? const Value.absent()
          : Value(currentChapterId),
      progressFraction: Value(progressFraction),
      needsFile: Value(needsFile),
      importedAt: Value(importedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Book.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Book(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      format: serializer.fromJson<String>(json['format']),
      fileName: serializer.fromJson<String>(json['fileName']),
      totalChars: serializer.fromJson<int>(json['totalChars']),
      currentChapterId: serializer.fromJson<int?>(json['currentChapterId']),
      progressFraction: serializer.fromJson<double>(json['progressFraction']),
      needsFile: serializer.fromJson<bool>(json['needsFile']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'format': serializer.toJson<String>(format),
      'fileName': serializer.toJson<String>(fileName),
      'totalChars': serializer.toJson<int>(totalChars),
      'currentChapterId': serializer.toJson<int?>(currentChapterId),
      'progressFraction': serializer.toJson<double>(progressFraction),
      'needsFile': serializer.toJson<bool>(needsFile),
      'importedAt': serializer.toJson<DateTime>(importedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Book copyWith({
    int? id,
    String? title,
    String? author,
    String? format,
    String? fileName,
    int? totalChars,
    Value<int?> currentChapterId = const Value.absent(),
    double? progressFraction,
    bool? needsFile,
    DateTime? importedAt,
    DateTime? updatedAt,
  }) => Book(
    id: id ?? this.id,
    title: title ?? this.title,
    author: author ?? this.author,
    format: format ?? this.format,
    fileName: fileName ?? this.fileName,
    totalChars: totalChars ?? this.totalChars,
    currentChapterId: currentChapterId.present
        ? currentChapterId.value
        : this.currentChapterId,
    progressFraction: progressFraction ?? this.progressFraction,
    needsFile: needsFile ?? this.needsFile,
    importedAt: importedAt ?? this.importedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Book copyWithCompanion(BooksCompanion data) {
    return Book(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      format: data.format.present ? data.format.value : this.format,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      totalChars: data.totalChars.present
          ? data.totalChars.value
          : this.totalChars,
      currentChapterId: data.currentChapterId.present
          ? data.currentChapterId.value
          : this.currentChapterId,
      progressFraction: data.progressFraction.present
          ? data.progressFraction.value
          : this.progressFraction,
      needsFile: data.needsFile.present ? data.needsFile.value : this.needsFile,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Book(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('format: $format, ')
          ..write('fileName: $fileName, ')
          ..write('totalChars: $totalChars, ')
          ..write('currentChapterId: $currentChapterId, ')
          ..write('progressFraction: $progressFraction, ')
          ..write('needsFile: $needsFile, ')
          ..write('importedAt: $importedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    author,
    format,
    fileName,
    totalChars,
    currentChapterId,
    progressFraction,
    needsFile,
    importedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Book &&
          other.id == this.id &&
          other.title == this.title &&
          other.author == this.author &&
          other.format == this.format &&
          other.fileName == this.fileName &&
          other.totalChars == this.totalChars &&
          other.currentChapterId == this.currentChapterId &&
          other.progressFraction == this.progressFraction &&
          other.needsFile == this.needsFile &&
          other.importedAt == this.importedAt &&
          other.updatedAt == this.updatedAt);
}

class BooksCompanion extends UpdateCompanion<Book> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> author;
  final Value<String> format;
  final Value<String> fileName;
  final Value<int> totalChars;
  final Value<int?> currentChapterId;
  final Value<double> progressFraction;
  final Value<bool> needsFile;
  final Value<DateTime> importedAt;
  final Value<DateTime> updatedAt;
  const BooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.format = const Value.absent(),
    this.fileName = const Value.absent(),
    this.totalChars = const Value.absent(),
    this.currentChapterId = const Value.absent(),
    this.progressFraction = const Value.absent(),
    this.needsFile = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  BooksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.author = const Value.absent(),
    this.format = const Value.absent(),
    this.fileName = const Value.absent(),
    this.totalChars = const Value.absent(),
    this.currentChapterId = const Value.absent(),
    this.progressFraction = const Value.absent(),
    this.needsFile = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : title = Value(title);
  static Insertable<Book> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? format,
    Expression<String>? fileName,
    Expression<int>? totalChars,
    Expression<int>? currentChapterId,
    Expression<double>? progressFraction,
    Expression<bool>? needsFile,
    Expression<DateTime>? importedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (format != null) 'format': format,
      if (fileName != null) 'file_name': fileName,
      if (totalChars != null) 'total_chars': totalChars,
      if (currentChapterId != null) 'current_chapter_id': currentChapterId,
      if (progressFraction != null) 'progress_fraction': progressFraction,
      if (needsFile != null) 'needs_file': needsFile,
      if (importedAt != null) 'imported_at': importedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  BooksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? author,
    Value<String>? format,
    Value<String>? fileName,
    Value<int>? totalChars,
    Value<int?>? currentChapterId,
    Value<double>? progressFraction,
    Value<bool>? needsFile,
    Value<DateTime>? importedAt,
    Value<DateTime>? updatedAt,
  }) {
    return BooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      format: format ?? this.format,
      fileName: fileName ?? this.fileName,
      totalChars: totalChars ?? this.totalChars,
      currentChapterId: currentChapterId ?? this.currentChapterId,
      progressFraction: progressFraction ?? this.progressFraction,
      needsFile: needsFile ?? this.needsFile,
      importedAt: importedAt ?? this.importedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (totalChars.present) {
      map['total_chars'] = Variable<int>(totalChars.value);
    }
    if (currentChapterId.present) {
      map['current_chapter_id'] = Variable<int>(currentChapterId.value);
    }
    if (progressFraction.present) {
      map['progress_fraction'] = Variable<double>(progressFraction.value);
    }
    if (needsFile.present) {
      map['needs_file'] = Variable<bool>(needsFile.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('format: $format, ')
          ..write('fileName: $fileName, ')
          ..write('totalChars: $totalChars, ')
          ..write('currentChapterId: $currentChapterId, ')
          ..write('progressFraction: $progressFraction, ')
          ..write('needsFile: $needsFile, ')
          ..write('importedAt: $importedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $BookChaptersTable extends BookChapters
    with TableInfo<$BookChaptersTable, BookChapter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookChaptersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idxMeta = const VerificationMeta('idx');
  @override
  late final GeneratedColumn<int> idx = GeneratedColumn<int>(
    'idx',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _charCountMeta = const VerificationMeta(
    'charCount',
  );
  @override
  late final GeneratedColumn<int> charCount = GeneratedColumn<int>(
    'char_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<int> difficulty = GeneratedColumn<int>(
    'difficulty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _domainNameMeta = const VerificationMeta(
    'domainName',
  );
  @override
  late final GeneratedColumn<String> domainName = GeneratedColumn<String>(
    'domain_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _readDoneMeta = const VerificationMeta(
    'readDone',
  );
  @override
  late final GeneratedColumn<bool> readDone = GeneratedColumn<bool>(
    'read_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("read_done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _readDoneAtMeta = const VerificationMeta(
    'readDoneAt',
  );
  @override
  late final GeneratedColumn<DateTime> readDoneAt = GeneratedColumn<DateTime>(
    'read_done_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _progressFractionMeta = const VerificationMeta(
    'progressFraction',
  );
  @override
  late final GeneratedColumn<double> progressFraction = GeneratedColumn<double>(
    'progress_fraction',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    idx,
    title,
    body,
    charCount,
    difficulty,
    domainName,
    readDone,
    readDoneAt,
    progressFraction,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookChapter> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('idx')) {
      context.handle(
        _idxMeta,
        idx.isAcceptableOrUnknown(data['idx']!, _idxMeta),
      );
    } else if (isInserting) {
      context.missing(_idxMeta);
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
    }
    if (data.containsKey('char_count')) {
      context.handle(
        _charCountMeta,
        charCount.isAcceptableOrUnknown(data['char_count']!, _charCountMeta),
      );
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    }
    if (data.containsKey('domain_name')) {
      context.handle(
        _domainNameMeta,
        domainName.isAcceptableOrUnknown(data['domain_name']!, _domainNameMeta),
      );
    }
    if (data.containsKey('read_done')) {
      context.handle(
        _readDoneMeta,
        readDone.isAcceptableOrUnknown(data['read_done']!, _readDoneMeta),
      );
    }
    if (data.containsKey('read_done_at')) {
      context.handle(
        _readDoneAtMeta,
        readDoneAt.isAcceptableOrUnknown(
          data['read_done_at']!,
          _readDoneAtMeta,
        ),
      );
    }
    if (data.containsKey('progress_fraction')) {
      context.handle(
        _progressFractionMeta,
        progressFraction.isAcceptableOrUnknown(
          data['progress_fraction']!,
          _progressFractionMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BookChapter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookChapter(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      idx: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}idx'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      charCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}char_count'],
      )!,
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty'],
      )!,
      domainName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}domain_name'],
      )!,
      readDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}read_done'],
      )!,
      readDoneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_done_at'],
      ),
      progressFraction: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress_fraction'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookChaptersTable createAlias(String alias) {
    return $BookChaptersTable(attachedDatabase, alias);
  }
}

class BookChapter extends DataClass implements Insertable<BookChapter> {
  final int id;
  final int bookId;
  final int idx;
  final String title;
  final String body;
  final int charCount;
  final int difficulty;
  final String domainName;
  final bool readDone;
  final DateTime? readDoneAt;
  final double progressFraction;
  final DateTime createdAt;
  const BookChapter({
    required this.id,
    required this.bookId,
    required this.idx,
    required this.title,
    required this.body,
    required this.charCount,
    required this.difficulty,
    required this.domainName,
    required this.readDone,
    this.readDoneAt,
    required this.progressFraction,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<int>(bookId);
    map['idx'] = Variable<int>(idx);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['char_count'] = Variable<int>(charCount);
    map['difficulty'] = Variable<int>(difficulty);
    map['domain_name'] = Variable<String>(domainName);
    map['read_done'] = Variable<bool>(readDone);
    if (!nullToAbsent || readDoneAt != null) {
      map['read_done_at'] = Variable<DateTime>(readDoneAt);
    }
    map['progress_fraction'] = Variable<double>(progressFraction);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BookChaptersCompanion toCompanion(bool nullToAbsent) {
    return BookChaptersCompanion(
      id: Value(id),
      bookId: Value(bookId),
      idx: Value(idx),
      title: Value(title),
      body: Value(body),
      charCount: Value(charCount),
      difficulty: Value(difficulty),
      domainName: Value(domainName),
      readDone: Value(readDone),
      readDoneAt: readDoneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readDoneAt),
      progressFraction: Value(progressFraction),
      createdAt: Value(createdAt),
    );
  }

  factory BookChapter.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookChapter(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<int>(json['bookId']),
      idx: serializer.fromJson<int>(json['idx']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      charCount: serializer.fromJson<int>(json['charCount']),
      difficulty: serializer.fromJson<int>(json['difficulty']),
      domainName: serializer.fromJson<String>(json['domainName']),
      readDone: serializer.fromJson<bool>(json['readDone']),
      readDoneAt: serializer.fromJson<DateTime?>(json['readDoneAt']),
      progressFraction: serializer.fromJson<double>(json['progressFraction']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<int>(bookId),
      'idx': serializer.toJson<int>(idx),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'charCount': serializer.toJson<int>(charCount),
      'difficulty': serializer.toJson<int>(difficulty),
      'domainName': serializer.toJson<String>(domainName),
      'readDone': serializer.toJson<bool>(readDone),
      'readDoneAt': serializer.toJson<DateTime?>(readDoneAt),
      'progressFraction': serializer.toJson<double>(progressFraction),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BookChapter copyWith({
    int? id,
    int? bookId,
    int? idx,
    String? title,
    String? body,
    int? charCount,
    int? difficulty,
    String? domainName,
    bool? readDone,
    Value<DateTime?> readDoneAt = const Value.absent(),
    double? progressFraction,
    DateTime? createdAt,
  }) => BookChapter(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    idx: idx ?? this.idx,
    title: title ?? this.title,
    body: body ?? this.body,
    charCount: charCount ?? this.charCount,
    difficulty: difficulty ?? this.difficulty,
    domainName: domainName ?? this.domainName,
    readDone: readDone ?? this.readDone,
    readDoneAt: readDoneAt.present ? readDoneAt.value : this.readDoneAt,
    progressFraction: progressFraction ?? this.progressFraction,
    createdAt: createdAt ?? this.createdAt,
  );
  BookChapter copyWithCompanion(BookChaptersCompanion data) {
    return BookChapter(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      idx: data.idx.present ? data.idx.value : this.idx,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      charCount: data.charCount.present ? data.charCount.value : this.charCount,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      domainName: data.domainName.present
          ? data.domainName.value
          : this.domainName,
      readDone: data.readDone.present ? data.readDone.value : this.readDone,
      readDoneAt: data.readDoneAt.present
          ? data.readDoneAt.value
          : this.readDoneAt,
      progressFraction: data.progressFraction.present
          ? data.progressFraction.value
          : this.progressFraction,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookChapter(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('idx: $idx, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('charCount: $charCount, ')
          ..write('difficulty: $difficulty, ')
          ..write('domainName: $domainName, ')
          ..write('readDone: $readDone, ')
          ..write('readDoneAt: $readDoneAt, ')
          ..write('progressFraction: $progressFraction, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    idx,
    title,
    body,
    charCount,
    difficulty,
    domainName,
    readDone,
    readDoneAt,
    progressFraction,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookChapter &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.idx == this.idx &&
          other.title == this.title &&
          other.body == this.body &&
          other.charCount == this.charCount &&
          other.difficulty == this.difficulty &&
          other.domainName == this.domainName &&
          other.readDone == this.readDone &&
          other.readDoneAt == this.readDoneAt &&
          other.progressFraction == this.progressFraction &&
          other.createdAt == this.createdAt);
}

class BookChaptersCompanion extends UpdateCompanion<BookChapter> {
  final Value<int> id;
  final Value<int> bookId;
  final Value<int> idx;
  final Value<String> title;
  final Value<String> body;
  final Value<int> charCount;
  final Value<int> difficulty;
  final Value<String> domainName;
  final Value<bool> readDone;
  final Value<DateTime?> readDoneAt;
  final Value<double> progressFraction;
  final Value<DateTime> createdAt;
  const BookChaptersCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.idx = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.charCount = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.domainName = const Value.absent(),
    this.readDone = const Value.absent(),
    this.readDoneAt = const Value.absent(),
    this.progressFraction = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BookChaptersCompanion.insert({
    this.id = const Value.absent(),
    required int bookId,
    required int idx,
    required String title,
    this.body = const Value.absent(),
    this.charCount = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.domainName = const Value.absent(),
    this.readDone = const Value.absent(),
    this.readDoneAt = const Value.absent(),
    this.progressFraction = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : bookId = Value(bookId),
       idx = Value(idx),
       title = Value(title);
  static Insertable<BookChapter> custom({
    Expression<int>? id,
    Expression<int>? bookId,
    Expression<int>? idx,
    Expression<String>? title,
    Expression<String>? body,
    Expression<int>? charCount,
    Expression<int>? difficulty,
    Expression<String>? domainName,
    Expression<bool>? readDone,
    Expression<DateTime>? readDoneAt,
    Expression<double>? progressFraction,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (idx != null) 'idx': idx,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (charCount != null) 'char_count': charCount,
      if (difficulty != null) 'difficulty': difficulty,
      if (domainName != null) 'domain_name': domainName,
      if (readDone != null) 'read_done': readDone,
      if (readDoneAt != null) 'read_done_at': readDoneAt,
      if (progressFraction != null) 'progress_fraction': progressFraction,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BookChaptersCompanion copyWith({
    Value<int>? id,
    Value<int>? bookId,
    Value<int>? idx,
    Value<String>? title,
    Value<String>? body,
    Value<int>? charCount,
    Value<int>? difficulty,
    Value<String>? domainName,
    Value<bool>? readDone,
    Value<DateTime?>? readDoneAt,
    Value<double>? progressFraction,
    Value<DateTime>? createdAt,
  }) {
    return BookChaptersCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      idx: idx ?? this.idx,
      title: title ?? this.title,
      body: body ?? this.body,
      charCount: charCount ?? this.charCount,
      difficulty: difficulty ?? this.difficulty,
      domainName: domainName ?? this.domainName,
      readDone: readDone ?? this.readDone,
      readDoneAt: readDoneAt ?? this.readDoneAt,
      progressFraction: progressFraction ?? this.progressFraction,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (idx.present) {
      map['idx'] = Variable<int>(idx.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (charCount.present) {
      map['char_count'] = Variable<int>(charCount.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<int>(difficulty.value);
    }
    if (domainName.present) {
      map['domain_name'] = Variable<String>(domainName.value);
    }
    if (readDone.present) {
      map['read_done'] = Variable<bool>(readDone.value);
    }
    if (readDoneAt.present) {
      map['read_done_at'] = Variable<DateTime>(readDoneAt.value);
    }
    if (progressFraction.present) {
      map['progress_fraction'] = Variable<double>(progressFraction.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookChaptersCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('idx: $idx, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('charCount: $charCount, ')
          ..write('difficulty: $difficulty, ')
          ..write('domainName: $domainName, ')
          ..write('readDone: $readDone, ')
          ..write('readDoneAt: $readDoneAt, ')
          ..write('progressFraction: $progressFraction, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $GrowthArtifactsTable extends GrowthArtifacts
    with TableInfo<$GrowthArtifactsTable, GrowthArtifact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GrowthArtifactsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('check_card'),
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
  static const VerificationMeta _contentJsonMeta = const VerificationMeta(
    'contentJson',
  );
  @override
  late final GeneratedColumn<String> contentJson = GeneratedColumn<String>(
    'content_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _domainNameMeta = const VerificationMeta(
    'domainName',
  );
  @override
  late final GeneratedColumn<String> domainName = GeneratedColumn<String>(
    'domain_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _evidenceRefsMeta = const VerificationMeta(
    'evidenceRefs',
  );
  @override
  late final GeneratedColumn<String> evidenceRefs = GeneratedColumn<String>(
    'evidence_refs',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    title,
    contentJson,
    domainName,
    evidenceRefs,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'growth_artifacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<GrowthArtifact> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('content_json')) {
      context.handle(
        _contentJsonMeta,
        contentJson.isAcceptableOrUnknown(
          data['content_json']!,
          _contentJsonMeta,
        ),
      );
    }
    if (data.containsKey('domain_name')) {
      context.handle(
        _domainNameMeta,
        domainName.isAcceptableOrUnknown(data['domain_name']!, _domainNameMeta),
      );
    }
    if (data.containsKey('evidence_refs')) {
      context.handle(
        _evidenceRefsMeta,
        evidenceRefs.isAcceptableOrUnknown(
          data['evidence_refs']!,
          _evidenceRefsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GrowthArtifact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrowthArtifact(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      contentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_json'],
      )!,
      domainName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}domain_name'],
      )!,
      evidenceRefs: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_refs'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GrowthArtifactsTable createAlias(String alias) {
    return $GrowthArtifactsTable(attachedDatabase, alias);
  }
}

class GrowthArtifact extends DataClass implements Insertable<GrowthArtifact> {
  final int id;
  final String kind;
  final String title;
  final String contentJson;
  final String domainName;
  final String evidenceRefs;
  final DateTime createdAt;
  const GrowthArtifact({
    required this.id,
    required this.kind,
    required this.title,
    required this.contentJson,
    required this.domainName,
    required this.evidenceRefs,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['content_json'] = Variable<String>(contentJson);
    map['domain_name'] = Variable<String>(domainName);
    map['evidence_refs'] = Variable<String>(evidenceRefs);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GrowthArtifactsCompanion toCompanion(bool nullToAbsent) {
    return GrowthArtifactsCompanion(
      id: Value(id),
      kind: Value(kind),
      title: Value(title),
      contentJson: Value(contentJson),
      domainName: Value(domainName),
      evidenceRefs: Value(evidenceRefs),
      createdAt: Value(createdAt),
    );
  }

  factory GrowthArtifact.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrowthArtifact(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      contentJson: serializer.fromJson<String>(json['contentJson']),
      domainName: serializer.fromJson<String>(json['domainName']),
      evidenceRefs: serializer.fromJson<String>(json['evidenceRefs']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'contentJson': serializer.toJson<String>(contentJson),
      'domainName': serializer.toJson<String>(domainName),
      'evidenceRefs': serializer.toJson<String>(evidenceRefs),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GrowthArtifact copyWith({
    int? id,
    String? kind,
    String? title,
    String? contentJson,
    String? domainName,
    String? evidenceRefs,
    DateTime? createdAt,
  }) => GrowthArtifact(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    contentJson: contentJson ?? this.contentJson,
    domainName: domainName ?? this.domainName,
    evidenceRefs: evidenceRefs ?? this.evidenceRefs,
    createdAt: createdAt ?? this.createdAt,
  );
  GrowthArtifact copyWithCompanion(GrowthArtifactsCompanion data) {
    return GrowthArtifact(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      contentJson: data.contentJson.present
          ? data.contentJson.value
          : this.contentJson,
      domainName: data.domainName.present
          ? data.domainName.value
          : this.domainName,
      evidenceRefs: data.evidenceRefs.present
          ? data.evidenceRefs.value
          : this.evidenceRefs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrowthArtifact(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('contentJson: $contentJson, ')
          ..write('domainName: $domainName, ')
          ..write('evidenceRefs: $evidenceRefs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    title,
    contentJson,
    domainName,
    evidenceRefs,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrowthArtifact &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.contentJson == this.contentJson &&
          other.domainName == this.domainName &&
          other.evidenceRefs == this.evidenceRefs &&
          other.createdAt == this.createdAt);
}

class GrowthArtifactsCompanion extends UpdateCompanion<GrowthArtifact> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> contentJson;
  final Value<String> domainName;
  final Value<String> evidenceRefs;
  final Value<DateTime> createdAt;
  const GrowthArtifactsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.contentJson = const Value.absent(),
    this.domainName = const Value.absent(),
    this.evidenceRefs = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  GrowthArtifactsCompanion.insert({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    required String title,
    this.contentJson = const Value.absent(),
    this.domainName = const Value.absent(),
    this.evidenceRefs = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : title = Value(title);
  static Insertable<GrowthArtifact> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? contentJson,
    Expression<String>? domainName,
    Expression<String>? evidenceRefs,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (contentJson != null) 'content_json': contentJson,
      if (domainName != null) 'domain_name': domainName,
      if (evidenceRefs != null) 'evidence_refs': evidenceRefs,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  GrowthArtifactsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? contentJson,
    Value<String>? domainName,
    Value<String>? evidenceRefs,
    Value<DateTime>? createdAt,
  }) {
    return GrowthArtifactsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      contentJson: contentJson ?? this.contentJson,
      domainName: domainName ?? this.domainName,
      evidenceRefs: evidenceRefs ?? this.evidenceRefs,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (contentJson.present) {
      map['content_json'] = Variable<String>(contentJson.value);
    }
    if (domainName.present) {
      map['domain_name'] = Variable<String>(domainName.value);
    }
    if (evidenceRefs.present) {
      map['evidence_refs'] = Variable<String>(evidenceRefs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GrowthArtifactsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('contentJson: $contentJson, ')
          ..write('domainName: $domainName, ')
          ..write('evidenceRefs: $evidenceRefs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ReviewItemsTable extends ReviewItems
    with TableInfo<$ReviewItemsTable, ReviewItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('check'),
  );
  static const VerificationMeta _sourceStepIdMeta = const VerificationMeta(
    'sourceStepId',
  );
  @override
  late final GeneratedColumn<int> sourceStepId = GeneratedColumn<int>(
    'source_step_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathIdMeta = const VerificationMeta('pathId');
  @override
  late final GeneratedColumn<int> pathId = GeneratedColumn<int>(
    'path_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _domainNameMeta = const VerificationMeta(
    'domainName',
  );
  @override
  late final GeneratedColumn<String> domainName = GeneratedColumn<String>(
    'domain_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<DateTime> dueAt = GeneratedColumn<DateTime>(
    'due_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _streakMeta = const VerificationMeta('streak');
  @override
  late final GeneratedColumn<int> streak = GeneratedColumn<int>(
    'streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _masteredMeta = const VerificationMeta(
    'mastered',
  );
  @override
  late final GeneratedColumn<bool> mastered = GeneratedColumn<bool>(
    'mastered',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("mastered" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastAnsweredAtMeta = const VerificationMeta(
    'lastAnsweredAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAnsweredAt =
      GeneratedColumn<DateTime>(
        'last_answered_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    sourceStepId,
    pathId,
    title,
    body,
    answer,
    optionsJson,
    explanation,
    domainName,
    dueAt,
    streak,
    mastered,
    lastAnsweredAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('source_step_id')) {
      context.handle(
        _sourceStepIdMeta,
        sourceStepId.isAcceptableOrUnknown(
          data['source_step_id']!,
          _sourceStepIdMeta,
        ),
      );
    }
    if (data.containsKey('path_id')) {
      context.handle(
        _pathIdMeta,
        pathId.isAcceptableOrUnknown(data['path_id']!, _pathIdMeta),
      );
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
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('domain_name')) {
      context.handle(
        _domainNameMeta,
        domainName.isAcceptableOrUnknown(data['domain_name']!, _domainNameMeta),
      );
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    }
    if (data.containsKey('streak')) {
      context.handle(
        _streakMeta,
        streak.isAcceptableOrUnknown(data['streak']!, _streakMeta),
      );
    }
    if (data.containsKey('mastered')) {
      context.handle(
        _masteredMeta,
        mastered.isAcceptableOrUnknown(data['mastered']!, _masteredMeta),
      );
    }
    if (data.containsKey('last_answered_at')) {
      context.handle(
        _lastAnsweredAtMeta,
        lastAnsweredAt.isAcceptableOrUnknown(
          data['last_answered_at']!,
          _lastAnsweredAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      sourceStepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_step_id'],
      ),
      pathId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}path_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      ),
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      ),
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      domainName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}domain_name'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_at'],
      )!,
      streak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}streak'],
      )!,
      mastered: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}mastered'],
      )!,
      lastAnsweredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_answered_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ReviewItemsTable createAlias(String alias) {
    return $ReviewItemsTable(attachedDatabase, alias);
  }
}

class ReviewItem extends DataClass implements Insertable<ReviewItem> {
  final int id;
  final String kind;
  final int? sourceStepId;
  final int? pathId;
  final String title;
  final String body;
  final String? answer;
  final String? optionsJson;
  final String? explanation;
  final String domainName;
  final DateTime dueAt;
  final int streak;
  final bool mastered;
  final DateTime? lastAnsweredAt;
  final DateTime createdAt;
  const ReviewItem({
    required this.id,
    required this.kind,
    this.sourceStepId,
    this.pathId,
    required this.title,
    required this.body,
    this.answer,
    this.optionsJson,
    this.explanation,
    required this.domainName,
    required this.dueAt,
    required this.streak,
    required this.mastered,
    this.lastAnsweredAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || sourceStepId != null) {
      map['source_step_id'] = Variable<int>(sourceStepId);
    }
    if (!nullToAbsent || pathId != null) {
      map['path_id'] = Variable<int>(pathId);
    }
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || answer != null) {
      map['answer'] = Variable<String>(answer);
    }
    if (!nullToAbsent || optionsJson != null) {
      map['options_json'] = Variable<String>(optionsJson);
    }
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    map['domain_name'] = Variable<String>(domainName);
    map['due_at'] = Variable<DateTime>(dueAt);
    map['streak'] = Variable<int>(streak);
    map['mastered'] = Variable<bool>(mastered);
    if (!nullToAbsent || lastAnsweredAt != null) {
      map['last_answered_at'] = Variable<DateTime>(lastAnsweredAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ReviewItemsCompanion toCompanion(bool nullToAbsent) {
    return ReviewItemsCompanion(
      id: Value(id),
      kind: Value(kind),
      sourceStepId: sourceStepId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceStepId),
      pathId: pathId == null && nullToAbsent
          ? const Value.absent()
          : Value(pathId),
      title: Value(title),
      body: Value(body),
      answer: answer == null && nullToAbsent
          ? const Value.absent()
          : Value(answer),
      optionsJson: optionsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(optionsJson),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      domainName: Value(domainName),
      dueAt: Value(dueAt),
      streak: Value(streak),
      mastered: Value(mastered),
      lastAnsweredAt: lastAnsweredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAnsweredAt),
      createdAt: Value(createdAt),
    );
  }

  factory ReviewItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewItem(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      sourceStepId: serializer.fromJson<int?>(json['sourceStepId']),
      pathId: serializer.fromJson<int?>(json['pathId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      answer: serializer.fromJson<String?>(json['answer']),
      optionsJson: serializer.fromJson<String?>(json['optionsJson']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      domainName: serializer.fromJson<String>(json['domainName']),
      dueAt: serializer.fromJson<DateTime>(json['dueAt']),
      streak: serializer.fromJson<int>(json['streak']),
      mastered: serializer.fromJson<bool>(json['mastered']),
      lastAnsweredAt: serializer.fromJson<DateTime?>(json['lastAnsweredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'sourceStepId': serializer.toJson<int?>(sourceStepId),
      'pathId': serializer.toJson<int?>(pathId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'answer': serializer.toJson<String?>(answer),
      'optionsJson': serializer.toJson<String?>(optionsJson),
      'explanation': serializer.toJson<String?>(explanation),
      'domainName': serializer.toJson<String>(domainName),
      'dueAt': serializer.toJson<DateTime>(dueAt),
      'streak': serializer.toJson<int>(streak),
      'mastered': serializer.toJson<bool>(mastered),
      'lastAnsweredAt': serializer.toJson<DateTime?>(lastAnsweredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ReviewItem copyWith({
    int? id,
    String? kind,
    Value<int?> sourceStepId = const Value.absent(),
    Value<int?> pathId = const Value.absent(),
    String? title,
    String? body,
    Value<String?> answer = const Value.absent(),
    Value<String?> optionsJson = const Value.absent(),
    Value<String?> explanation = const Value.absent(),
    String? domainName,
    DateTime? dueAt,
    int? streak,
    bool? mastered,
    Value<DateTime?> lastAnsweredAt = const Value.absent(),
    DateTime? createdAt,
  }) => ReviewItem(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    sourceStepId: sourceStepId.present ? sourceStepId.value : this.sourceStepId,
    pathId: pathId.present ? pathId.value : this.pathId,
    title: title ?? this.title,
    body: body ?? this.body,
    answer: answer.present ? answer.value : this.answer,
    optionsJson: optionsJson.present ? optionsJson.value : this.optionsJson,
    explanation: explanation.present ? explanation.value : this.explanation,
    domainName: domainName ?? this.domainName,
    dueAt: dueAt ?? this.dueAt,
    streak: streak ?? this.streak,
    mastered: mastered ?? this.mastered,
    lastAnsweredAt: lastAnsweredAt.present
        ? lastAnsweredAt.value
        : this.lastAnsweredAt,
    createdAt: createdAt ?? this.createdAt,
  );
  ReviewItem copyWithCompanion(ReviewItemsCompanion data) {
    return ReviewItem(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      sourceStepId: data.sourceStepId.present
          ? data.sourceStepId.value
          : this.sourceStepId,
      pathId: data.pathId.present ? data.pathId.value : this.pathId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      answer: data.answer.present ? data.answer.value : this.answer,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      domainName: data.domainName.present
          ? data.domainName.value
          : this.domainName,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      streak: data.streak.present ? data.streak.value : this.streak,
      mastered: data.mastered.present ? data.mastered.value : this.mastered,
      lastAnsweredAt: data.lastAnsweredAt.present
          ? data.lastAnsweredAt.value
          : this.lastAnsweredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItem(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('sourceStepId: $sourceStepId, ')
          ..write('pathId: $pathId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('answer: $answer, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('explanation: $explanation, ')
          ..write('domainName: $domainName, ')
          ..write('dueAt: $dueAt, ')
          ..write('streak: $streak, ')
          ..write('mastered: $mastered, ')
          ..write('lastAnsweredAt: $lastAnsweredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    sourceStepId,
    pathId,
    title,
    body,
    answer,
    optionsJson,
    explanation,
    domainName,
    dueAt,
    streak,
    mastered,
    lastAnsweredAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewItem &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.sourceStepId == this.sourceStepId &&
          other.pathId == this.pathId &&
          other.title == this.title &&
          other.body == this.body &&
          other.answer == this.answer &&
          other.optionsJson == this.optionsJson &&
          other.explanation == this.explanation &&
          other.domainName == this.domainName &&
          other.dueAt == this.dueAt &&
          other.streak == this.streak &&
          other.mastered == this.mastered &&
          other.lastAnsweredAt == this.lastAnsweredAt &&
          other.createdAt == this.createdAt);
}

class ReviewItemsCompanion extends UpdateCompanion<ReviewItem> {
  final Value<int> id;
  final Value<String> kind;
  final Value<int?> sourceStepId;
  final Value<int?> pathId;
  final Value<String> title;
  final Value<String> body;
  final Value<String?> answer;
  final Value<String?> optionsJson;
  final Value<String?> explanation;
  final Value<String> domainName;
  final Value<DateTime> dueAt;
  final Value<int> streak;
  final Value<bool> mastered;
  final Value<DateTime?> lastAnsweredAt;
  final Value<DateTime> createdAt;
  const ReviewItemsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.sourceStepId = const Value.absent(),
    this.pathId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.answer = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.explanation = const Value.absent(),
    this.domainName = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.streak = const Value.absent(),
    this.mastered = const Value.absent(),
    this.lastAnsweredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ReviewItemsCompanion.insert({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.sourceStepId = const Value.absent(),
    this.pathId = const Value.absent(),
    required String title,
    this.body = const Value.absent(),
    this.answer = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.explanation = const Value.absent(),
    this.domainName = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.streak = const Value.absent(),
    this.mastered = const Value.absent(),
    this.lastAnsweredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : title = Value(title);
  static Insertable<ReviewItem> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<int>? sourceStepId,
    Expression<int>? pathId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? answer,
    Expression<String>? optionsJson,
    Expression<String>? explanation,
    Expression<String>? domainName,
    Expression<DateTime>? dueAt,
    Expression<int>? streak,
    Expression<bool>? mastered,
    Expression<DateTime>? lastAnsweredAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (sourceStepId != null) 'source_step_id': sourceStepId,
      if (pathId != null) 'path_id': pathId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (answer != null) 'answer': answer,
      if (optionsJson != null) 'options_json': optionsJson,
      if (explanation != null) 'explanation': explanation,
      if (domainName != null) 'domain_name': domainName,
      if (dueAt != null) 'due_at': dueAt,
      if (streak != null) 'streak': streak,
      if (mastered != null) 'mastered': mastered,
      if (lastAnsweredAt != null) 'last_answered_at': lastAnsweredAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ReviewItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<int?>? sourceStepId,
    Value<int?>? pathId,
    Value<String>? title,
    Value<String>? body,
    Value<String?>? answer,
    Value<String?>? optionsJson,
    Value<String?>? explanation,
    Value<String>? domainName,
    Value<DateTime>? dueAt,
    Value<int>? streak,
    Value<bool>? mastered,
    Value<DateTime?>? lastAnsweredAt,
    Value<DateTime>? createdAt,
  }) {
    return ReviewItemsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      sourceStepId: sourceStepId ?? this.sourceStepId,
      pathId: pathId ?? this.pathId,
      title: title ?? this.title,
      body: body ?? this.body,
      answer: answer ?? this.answer,
      optionsJson: optionsJson ?? this.optionsJson,
      explanation: explanation ?? this.explanation,
      domainName: domainName ?? this.domainName,
      dueAt: dueAt ?? this.dueAt,
      streak: streak ?? this.streak,
      mastered: mastered ?? this.mastered,
      lastAnsweredAt: lastAnsweredAt ?? this.lastAnsweredAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sourceStepId.present) {
      map['source_step_id'] = Variable<int>(sourceStepId.value);
    }
    if (pathId.present) {
      map['path_id'] = Variable<int>(pathId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (domainName.present) {
      map['domain_name'] = Variable<String>(domainName.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(dueAt.value);
    }
    if (streak.present) {
      map['streak'] = Variable<int>(streak.value);
    }
    if (mastered.present) {
      map['mastered'] = Variable<bool>(mastered.value);
    }
    if (lastAnsweredAt.present) {
      map['last_answered_at'] = Variable<DateTime>(lastAnsweredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItemsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('sourceStepId: $sourceStepId, ')
          ..write('pathId: $pathId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('answer: $answer, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('explanation: $explanation, ')
          ..write('domainName: $domainName, ')
          ..write('dueAt: $dueAt, ')
          ..write('streak: $streak, ')
          ..write('mastered: $mastered, ')
          ..write('lastAnsweredAt: $lastAnsweredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final $ArticlesTable articles = $ArticlesTable(this);
  late final $DomainsTable domains = $DomainsTable(this);
  late final $WaterLevelLogsTable waterLevelLogs = $WaterLevelLogsTable(this);
  late final $UserNotesTable userNotes = $UserNotesTable(this);
  late final $DailyPicksTable dailyPicks = $DailyPicksTable(this);
  late final $AiTasksTable aiTasks = $AiTasksTable(this);
  late final $CooldownItemsTable cooldownItems = $CooldownItemsTable(this);
  late final $ProviderConfigsTable providerConfigs = $ProviderConfigsTable(
    this,
  );
  late final $AiArtifactsTable aiArtifacts = $AiArtifactsTable(this);
  late final $AnalyticsLocalTable analyticsLocal = $AnalyticsLocalTable(this);
  late final $AppStatesTable appStates = $AppStatesTable(this);
  late final $ArticleEmbeddingsTable articleEmbeddings =
      $ArticleEmbeddingsTable(this);
  late final $LearningPathsTable learningPaths = $LearningPathsTable(this);
  late final $PathStepsTable pathSteps = $PathStepsTable(this);
  late final $PathProgressTable pathProgress = $PathProgressTable(this);
  late final $BooksTable books = $BooksTable(this);
  late final $BookChaptersTable bookChapters = $BookChaptersTable(this);
  late final $GrowthArtifactsTable growthArtifacts = $GrowthArtifactsTable(
    this,
  );
  late final $ReviewItemsTable reviewItems = $ReviewItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userProfiles,
    subscriptions,
    articles,
    domains,
    waterLevelLogs,
    userNotes,
    dailyPicks,
    aiTasks,
    cooldownItems,
    providerConfigs,
    aiArtifacts,
    analyticsLocal,
    appStates,
    articleEmbeddings,
    learningPaths,
    pathSteps,
    pathProgress,
    books,
    bookChapters,
    growthArtifacts,
    reviewItems,
  ];
}

typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> stage,
      Value<String> goal,
      Value<String> dislikes,
      Value<String> depthPref,
      Value<String> knownDomains,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> stage,
      Value<String> goal,
      Value<String> dislikes,
      Value<String> depthPref,
      Value<String> knownDomains,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$UserProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableFilterComposer({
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

  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dislikes => $composableBuilder(
    column: $table.dislikes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get depthPref => $composableBuilder(
    column: $table.depthPref,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get knownDomains => $composableBuilder(
    column: $table.knownDomains,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableOrderingComposer({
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

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dislikes => $composableBuilder(
    column: $table.dislikes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get depthPref => $composableBuilder(
    column: $table.depthPref,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get knownDomains => $composableBuilder(
    column: $table.knownDomains,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => column);

  GeneratedColumn<String> get dislikes =>
      $composableBuilder(column: $table.dislikes, builder: (column) => column);

  GeneratedColumn<String> get depthPref =>
      $composableBuilder(column: $table.depthPref, builder: (column) => column);

  GeneratedColumn<String> get knownDomains => $composableBuilder(
    column: $table.knownDomains,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfilesTable,
          UserProfile,
          $$UserProfilesTableFilterComposer,
          $$UserProfilesTableOrderingComposer,
          $$UserProfilesTableAnnotationComposer,
          $$UserProfilesTableCreateCompanionBuilder,
          $$UserProfilesTableUpdateCompanionBuilder,
          (
            UserProfile,
            BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
          ),
          UserProfile,
          PrefetchHooks Function()
        > {
  $$UserProfilesTableTableManager(_$AppDatabase db, $UserProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<String> dislikes = const Value.absent(),
                Value<String> depthPref = const Value.absent(),
                Value<String> knownDomains = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfilesCompanion(
                id: id,
                stage: stage,
                goal: goal,
                dislikes: dislikes,
                depthPref: depthPref,
                knownDomains: knownDomains,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<String> dislikes = const Value.absent(),
                Value<String> depthPref = const Value.absent(),
                Value<String> knownDomains = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfilesCompanion.insert(
                id: id,
                stage: stage,
                goal: goal,
                dislikes: dislikes,
                depthPref: depthPref,
                knownDomains: knownDomains,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfilesTable, UserProfile>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserProfilesTable,
                    UserProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfilesTable,
      UserProfile,
      $$UserProfilesTableFilterComposer,
      $$UserProfilesTableOrderingComposer,
      $$UserProfilesTableAnnotationComposer,
      $$UserProfilesTableCreateCompanionBuilder,
      $$UserProfilesTableUpdateCompanionBuilder,
      (
        UserProfile,
        BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
      ),
      UserProfile,
      PrefetchHooks Function()
    >;
typedef $$SubscriptionsTableCreateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      required String url,
      Value<String> title,
      Value<String> type,
      Value<String> groupName,
      Value<bool> enabled,
      Value<DateTime?> lastFetchAt,
      Value<String?> etag,
      Value<String?> lastModified,
      Value<int> errorCount,
      Value<String?> lastError,
      Value<DateTime> createdAt,
    });
typedef $$SubscriptionsTableUpdateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      Value<String> url,
      Value<String> title,
      Value<String> type,
      Value<String> groupName,
      Value<bool> enabled,
      Value<DateTime?> lastFetchAt,
      Value<String?> etag,
      Value<String?> lastModified,
      Value<int> errorCount,
      Value<String?> lastError,
      Value<DateTime> createdAt,
    });

class $$SubscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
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

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastFetchAt => $composableBuilder(
    column: $table.lastFetchAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SubscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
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

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastFetchAt => $composableBuilder(
    column: $table.lastFetchAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SubscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get groupName =>
      $composableBuilder(column: $table.groupName, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<DateTime> get lastFetchAt => $composableBuilder(
    column: $table.lastFetchAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => column,
  );

  GeneratedColumn<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          Subscription,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (
            Subscription,
            BaseReferences<_$AppDatabase, $SubscriptionsTable, Subscription>,
          ),
          Subscription,
          PrefetchHooks Function()
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> groupName = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime?> lastFetchAt = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> lastModified = const Value.absent(),
                Value<int> errorCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SubscriptionsCompanion(
                id: id,
                url: url,
                title: title,
                type: type,
                groupName: groupName,
                enabled: enabled,
                lastFetchAt: lastFetchAt,
                etag: etag,
                lastModified: lastModified,
                errorCount: errorCount,
                lastError: lastError,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String url,
                Value<String> title = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> groupName = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime?> lastFetchAt = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> lastModified = const Value.absent(),
                Value<int> errorCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SubscriptionsCompanion.insert(
                id: id,
                url: url,
                title: title,
                type: type,
                groupName: groupName,
                enabled: enabled,
                lastFetchAt: lastFetchAt,
                etag: etag,
                lastModified: lastModified,
                errorCount: errorCount,
                lastError: lastError,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, Subscription>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SubscriptionsTable,
                    Subscription
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      Subscription,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (
        Subscription,
        BaseReferences<_$AppDatabase, $SubscriptionsTable, Subscription>,
      ),
      Subscription,
      PrefetchHooks Function()
    >;
typedef $$ArticlesTableCreateCompanionBuilder = ArticlesCompanion Function({
  Value<int> id,
  required int subscriptionId,
  required String externalId,
  required String title,
  required String url,
  Value<String?> author,
  Value<DateTime?> publishedAt,
  Value<DateTime> fetchedAt,
  Value<String?> contentHtmlCache,
  Value<String?> plainTextCache,
  Value<String?> summary,
  Value<String> topics,
  Value<String?> depthTag,
  Value<String> status,
  Value<double?> aiScore,
  Value<String?> reasonText,
  Value<DateTime?> readAt,
  Value<int> skipCount,
  Value<DateTime?> favoritedAt,
  Value<DateTime> createdAt,
});
typedef $$ArticlesTableUpdateCompanionBuilder = ArticlesCompanion Function({
  Value<int> id,
  Value<int> subscriptionId,
  Value<String> externalId,
  Value<String> title,
  Value<String> url,
  Value<String?> author,
  Value<DateTime?> publishedAt,
  Value<DateTime> fetchedAt,
  Value<String?> contentHtmlCache,
  Value<String?> plainTextCache,
  Value<String?> summary,
  Value<String> topics,
  Value<String?> depthTag,
  Value<String> status,
  Value<double?> aiScore,
  Value<String?> reasonText,
  Value<DateTime?> readAt,
  Value<int> skipCount,
  Value<DateTime?> favoritedAt,
  Value<DateTime> createdAt,
});

class $$ArticlesTableFilterComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableFilterComposer({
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

  ColumnFilters<int> get subscriptionId => $composableBuilder(
    column: $table.subscriptionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHtmlCache => $composableBuilder(
    column: $table.contentHtmlCache,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get plainTextCache => $composableBuilder(
    column: $table.plainTextCache,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get topics => $composableBuilder(
    column: $table.topics,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get depthTag => $composableBuilder(
    column: $table.depthTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get aiScore => $composableBuilder(
    column: $table.aiScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get skipCount => $composableBuilder(
    column: $table.skipCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get favoritedAt => $composableBuilder(
    column: $table.favoritedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ArticlesTableOrderingComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableOrderingComposer({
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

  ColumnOrderings<int> get subscriptionId => $composableBuilder(
    column: $table.subscriptionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHtmlCache => $composableBuilder(
    column: $table.contentHtmlCache,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plainTextCache => $composableBuilder(
    column: $table.plainTextCache,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get topics => $composableBuilder(
    column: $table.topics,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get depthTag => $composableBuilder(
    column: $table.depthTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get aiScore => $composableBuilder(
    column: $table.aiScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get skipCount => $composableBuilder(
    column: $table.skipCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get favoritedAt => $composableBuilder(
    column: $table.favoritedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ArticlesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArticlesTable> {
  $$ArticlesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get subscriptionId => $composableBuilder(
    column: $table.subscriptionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<String> get contentHtmlCache => $composableBuilder(
    column: $table.contentHtmlCache,
    builder: (column) => column,
  );

  GeneratedColumn<String> get plainTextCache => $composableBuilder(
    column: $table.plainTextCache,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get topics =>
      $composableBuilder(column: $table.topics, builder: (column) => column);

  GeneratedColumn<String> get depthTag =>
      $composableBuilder(column: $table.depthTag, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get aiScore =>
      $composableBuilder(column: $table.aiScore, builder: (column) => column);

  GeneratedColumn<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<int> get skipCount =>
      $composableBuilder(column: $table.skipCount, builder: (column) => column);

  GeneratedColumn<DateTime> get favoritedAt => $composableBuilder(
    column: $table.favoritedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ArticlesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ArticlesTable,
          Article,
          $$ArticlesTableFilterComposer,
          $$ArticlesTableOrderingComposer,
          $$ArticlesTableAnnotationComposer,
          $$ArticlesTableCreateCompanionBuilder,
          $$ArticlesTableUpdateCompanionBuilder,
          (Article, BaseReferences<_$AppDatabase, $ArticlesTable, Article>),
          Article,
          PrefetchHooks Function()
        > {
  $$ArticlesTableTableManager(_$AppDatabase db, $ArticlesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArticlesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArticlesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArticlesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> subscriptionId = const Value.absent(),
                Value<String> externalId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<String?> contentHtmlCache = const Value.absent(),
                Value<String?> plainTextCache = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<String> topics = const Value.absent(),
                Value<String?> depthTag = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double?> aiScore = const Value.absent(),
                Value<String?> reasonText = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
                Value<int> skipCount = const Value.absent(),
                Value<DateTime?> favoritedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ArticlesCompanion(
                id: id,
                subscriptionId: subscriptionId,
                externalId: externalId,
                title: title,
                url: url,
                author: author,
                publishedAt: publishedAt,
                fetchedAt: fetchedAt,
                contentHtmlCache: contentHtmlCache,
                plainTextCache: plainTextCache,
                summary: summary,
                topics: topics,
                depthTag: depthTag,
                status: status,
                aiScore: aiScore,
                reasonText: reasonText,
                readAt: readAt,
                skipCount: skipCount,
                favoritedAt: favoritedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int subscriptionId,
                required String externalId,
                required String title,
                required String url,
                Value<String?> author = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<String?> contentHtmlCache = const Value.absent(),
                Value<String?> plainTextCache = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<String> topics = const Value.absent(),
                Value<String?> depthTag = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double?> aiScore = const Value.absent(),
                Value<String?> reasonText = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
                Value<int> skipCount = const Value.absent(),
                Value<DateTime?> favoritedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ArticlesCompanion.insert(
                id: id,
                subscriptionId: subscriptionId,
                externalId: externalId,
                title: title,
                url: url,
                author: author,
                publishedAt: publishedAt,
                fetchedAt: fetchedAt,
                contentHtmlCache: contentHtmlCache,
                plainTextCache: plainTextCache,
                summary: summary,
                topics: topics,
                depthTag: depthTag,
                status: status,
                aiScore: aiScore,
                reasonText: reasonText,
                readAt: readAt,
                skipCount: skipCount,
                favoritedAt: favoritedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArticlesTable, Article>(table),
                  BaseReferences<_$AppDatabase, $ArticlesTable, Article>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ArticlesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ArticlesTable,
      Article,
      $$ArticlesTableFilterComposer,
      $$ArticlesTableOrderingComposer,
      $$ArticlesTableAnnotationComposer,
      $$ArticlesTableCreateCompanionBuilder,
      $$ArticlesTableUpdateCompanionBuilder,
      (Article, BaseReferences<_$AppDatabase, $ArticlesTable, Article>),
      Article,
      PrefetchHooks Function()
    >;
typedef $$DomainsTableCreateCompanionBuilder = DomainsCompanion Function({
  Value<int> id,
  required String name,
  Value<int?> parentId,
  Value<String> source,
  Value<int> waterLevel,
  Value<DateTime> levelUpdatedAt,
  Value<DateTime> createdAt,
});
typedef $$DomainsTableUpdateCompanionBuilder = DomainsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<int?> parentId,
  Value<String> source,
  Value<int> waterLevel,
  Value<DateTime> levelUpdatedAt,
  Value<DateTime> createdAt,
});

class $$DomainsTableFilterComposer
    extends Composer<_$AppDatabase, $DomainsTable> {
  $$DomainsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterLevel => $composableBuilder(
    column: $table.waterLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get levelUpdatedAt => $composableBuilder(
    column: $table.levelUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DomainsTableOrderingComposer
    extends Composer<_$AppDatabase, $DomainsTable> {
  $$DomainsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterLevel => $composableBuilder(
    column: $table.waterLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get levelUpdatedAt => $composableBuilder(
    column: $table.levelUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DomainsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DomainsTable> {
  $$DomainsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get waterLevel => $composableBuilder(
    column: $table.waterLevel,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get levelUpdatedAt => $composableBuilder(
    column: $table.levelUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DomainsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DomainsTable,
          Domain,
          $$DomainsTableFilterComposer,
          $$DomainsTableOrderingComposer,
          $$DomainsTableAnnotationComposer,
          $$DomainsTableCreateCompanionBuilder,
          $$DomainsTableUpdateCompanionBuilder,
          (Domain, BaseReferences<_$AppDatabase, $DomainsTable, Domain>),
          Domain,
          PrefetchHooks Function()
        > {
  $$DomainsTableTableManager(_$AppDatabase db, $DomainsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DomainsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DomainsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DomainsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> waterLevel = const Value.absent(),
                Value<DateTime> levelUpdatedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DomainsCompanion(
                id: id,
                name: name,
                parentId: parentId,
                source: source,
                waterLevel: waterLevel,
                levelUpdatedAt: levelUpdatedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<int?> parentId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> waterLevel = const Value.absent(),
                Value<DateTime> levelUpdatedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DomainsCompanion.insert(
                id: id,
                name: name,
                parentId: parentId,
                source: source,
                waterLevel: waterLevel,
                levelUpdatedAt: levelUpdatedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DomainsTable, Domain>(table),
                  BaseReferences<_$AppDatabase, $DomainsTable, Domain>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DomainsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DomainsTable,
      Domain,
      $$DomainsTableFilterComposer,
      $$DomainsTableOrderingComposer,
      $$DomainsTableAnnotationComposer,
      $$DomainsTableCreateCompanionBuilder,
      $$DomainsTableUpdateCompanionBuilder,
      (Domain, BaseReferences<_$AppDatabase, $DomainsTable, Domain>),
      Domain,
      PrefetchHooks Function()
    >;
typedef $$WaterLevelLogsTableCreateCompanionBuilder =
    WaterLevelLogsCompanion Function({
      Value<int> id,
      required int domainId,
      required int oldLevel,
      required int newLevel,
      required String triggerType,
      Value<String> evidenceRefs,
      Value<DateTime> createdAt,
    });
typedef $$WaterLevelLogsTableUpdateCompanionBuilder =
    WaterLevelLogsCompanion Function({
      Value<int> id,
      Value<int> domainId,
      Value<int> oldLevel,
      Value<int> newLevel,
      Value<String> triggerType,
      Value<String> evidenceRefs,
      Value<DateTime> createdAt,
    });

class $$WaterLevelLogsTableFilterComposer
    extends Composer<_$AppDatabase, $WaterLevelLogsTable> {
  $$WaterLevelLogsTableFilterComposer({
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

  ColumnFilters<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get oldLevel => $composableBuilder(
    column: $table.oldLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get newLevel => $composableBuilder(
    column: $table.newLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerType => $composableBuilder(
    column: $table.triggerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WaterLevelLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $WaterLevelLogsTable> {
  $$WaterLevelLogsTableOrderingComposer({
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

  ColumnOrderings<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get oldLevel => $composableBuilder(
    column: $table.oldLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get newLevel => $composableBuilder(
    column: $table.newLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerType => $composableBuilder(
    column: $table.triggerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WaterLevelLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WaterLevelLogsTable> {
  $$WaterLevelLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get domainId =>
      $composableBuilder(column: $table.domainId, builder: (column) => column);

  GeneratedColumn<int> get oldLevel =>
      $composableBuilder(column: $table.oldLevel, builder: (column) => column);

  GeneratedColumn<int> get newLevel =>
      $composableBuilder(column: $table.newLevel, builder: (column) => column);

  GeneratedColumn<String> get triggerType => $composableBuilder(
    column: $table.triggerType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$WaterLevelLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WaterLevelLogsTable,
          WaterLevelLog,
          $$WaterLevelLogsTableFilterComposer,
          $$WaterLevelLogsTableOrderingComposer,
          $$WaterLevelLogsTableAnnotationComposer,
          $$WaterLevelLogsTableCreateCompanionBuilder,
          $$WaterLevelLogsTableUpdateCompanionBuilder,
          (
            WaterLevelLog,
            BaseReferences<_$AppDatabase, $WaterLevelLogsTable, WaterLevelLog>,
          ),
          WaterLevelLog,
          PrefetchHooks Function()
        > {
  $$WaterLevelLogsTableTableManager(
    _$AppDatabase db,
    $WaterLevelLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WaterLevelLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WaterLevelLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WaterLevelLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> domainId = const Value.absent(),
                Value<int> oldLevel = const Value.absent(),
                Value<int> newLevel = const Value.absent(),
                Value<String> triggerType = const Value.absent(),
                Value<String> evidenceRefs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WaterLevelLogsCompanion(
                id: id,
                domainId: domainId,
                oldLevel: oldLevel,
                newLevel: newLevel,
                triggerType: triggerType,
                evidenceRefs: evidenceRefs,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int domainId,
                required int oldLevel,
                required int newLevel,
                required String triggerType,
                Value<String> evidenceRefs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WaterLevelLogsCompanion.insert(
                id: id,
                domainId: domainId,
                oldLevel: oldLevel,
                newLevel: newLevel,
                triggerType: triggerType,
                evidenceRefs: evidenceRefs,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WaterLevelLogsTable, WaterLevelLog>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $WaterLevelLogsTable,
                    WaterLevelLog
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WaterLevelLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WaterLevelLogsTable,
      WaterLevelLog,
      $$WaterLevelLogsTableFilterComposer,
      $$WaterLevelLogsTableOrderingComposer,
      $$WaterLevelLogsTableAnnotationComposer,
      $$WaterLevelLogsTableCreateCompanionBuilder,
      $$WaterLevelLogsTableUpdateCompanionBuilder,
      (
        WaterLevelLog,
        BaseReferences<_$AppDatabase, $WaterLevelLogsTable, WaterLevelLog>,
      ),
      WaterLevelLog,
      PrefetchHooks Function()
    >;
typedef $$UserNotesTableCreateCompanionBuilder = UserNotesCompanion Function({
  Value<int> id,
  required int articleId,
  Value<String> quoteText,
  Value<int> offsetStart,
  Value<int> offsetEnd,
  Value<String?> selfRating,
  Value<String> noteText,
  Value<DateTime> createdAt,
  Value<int> surfacedCount,
});
typedef $$UserNotesTableUpdateCompanionBuilder = UserNotesCompanion Function({
  Value<int> id,
  Value<int> articleId,
  Value<String> quoteText,
  Value<int> offsetStart,
  Value<int> offsetEnd,
  Value<String?> selfRating,
  Value<String> noteText,
  Value<DateTime> createdAt,
  Value<int> surfacedCount,
});

class $$UserNotesTableFilterComposer
    extends Composer<_$AppDatabase, $UserNotesTable> {
  $$UserNotesTableFilterComposer({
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

  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteText => $composableBuilder(
    column: $table.quoteText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetStart => $composableBuilder(
    column: $table.offsetStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetEnd => $composableBuilder(
    column: $table.offsetEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selfRating => $composableBuilder(
    column: $table.selfRating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surfacedCount => $composableBuilder(
    column: $table.surfacedCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserNotesTable> {
  $$UserNotesTableOrderingComposer({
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

  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteText => $composableBuilder(
    column: $table.quoteText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetStart => $composableBuilder(
    column: $table.offsetStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetEnd => $composableBuilder(
    column: $table.offsetEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selfRating => $composableBuilder(
    column: $table.selfRating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surfacedCount => $composableBuilder(
    column: $table.surfacedCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserNotesTable> {
  $$UserNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<String> get quoteText =>
      $composableBuilder(column: $table.quoteText, builder: (column) => column);

  GeneratedColumn<int> get offsetStart => $composableBuilder(
    column: $table.offsetStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get offsetEnd =>
      $composableBuilder(column: $table.offsetEnd, builder: (column) => column);

  GeneratedColumn<String> get selfRating => $composableBuilder(
    column: $table.selfRating,
    builder: (column) => column,
  );

  GeneratedColumn<String> get noteText =>
      $composableBuilder(column: $table.noteText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get surfacedCount => $composableBuilder(
    column: $table.surfacedCount,
    builder: (column) => column,
  );
}

class $$UserNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserNotesTable,
          UserNote,
          $$UserNotesTableFilterComposer,
          $$UserNotesTableOrderingComposer,
          $$UserNotesTableAnnotationComposer,
          $$UserNotesTableCreateCompanionBuilder,
          $$UserNotesTableUpdateCompanionBuilder,
          (UserNote, BaseReferences<_$AppDatabase, $UserNotesTable, UserNote>),
          UserNote,
          PrefetchHooks Function()
        > {
  $$UserNotesTableTableManager(_$AppDatabase db, $UserNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> articleId = const Value.absent(),
                Value<String> quoteText = const Value.absent(),
                Value<int> offsetStart = const Value.absent(),
                Value<int> offsetEnd = const Value.absent(),
                Value<String?> selfRating = const Value.absent(),
                Value<String> noteText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> surfacedCount = const Value.absent(),
              }) => UserNotesCompanion(
                id: id,
                articleId: articleId,
                quoteText: quoteText,
                offsetStart: offsetStart,
                offsetEnd: offsetEnd,
                selfRating: selfRating,
                noteText: noteText,
                createdAt: createdAt,
                surfacedCount: surfacedCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int articleId,
                Value<String> quoteText = const Value.absent(),
                Value<int> offsetStart = const Value.absent(),
                Value<int> offsetEnd = const Value.absent(),
                Value<String?> selfRating = const Value.absent(),
                Value<String> noteText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> surfacedCount = const Value.absent(),
              }) => UserNotesCompanion.insert(
                id: id,
                articleId: articleId,
                quoteText: quoteText,
                offsetStart: offsetStart,
                offsetEnd: offsetEnd,
                selfRating: selfRating,
                noteText: noteText,
                createdAt: createdAt,
                surfacedCount: surfacedCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserNotesTable, UserNote>(table),
                  BaseReferences<_$AppDatabase, $UserNotesTable, UserNote>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserNotesTable,
      UserNote,
      $$UserNotesTableFilterComposer,
      $$UserNotesTableOrderingComposer,
      $$UserNotesTableAnnotationComposer,
      $$UserNotesTableCreateCompanionBuilder,
      $$UserNotesTableUpdateCompanionBuilder,
      (UserNote, BaseReferences<_$AppDatabase, $UserNotesTable, UserNote>),
      UserNote,
      PrefetchHooks Function()
    >;
typedef $$DailyPicksTableCreateCompanionBuilder = DailyPicksCompanion Function({
  Value<int> id,
  required String date,
  required int articleId,
  required int position,
  required String reasonText,
  required String waterMark,
  Value<String> status,
  Value<DateTime> createdAt,
});
typedef $$DailyPicksTableUpdateCompanionBuilder = DailyPicksCompanion Function({
  Value<int> id,
  Value<String> date,
  Value<int> articleId,
  Value<int> position,
  Value<String> reasonText,
  Value<String> waterMark,
  Value<String> status,
  Value<DateTime> createdAt,
});

class $$DailyPicksTableFilterComposer
    extends Composer<_$AppDatabase, $DailyPicksTable> {
  $$DailyPicksTableFilterComposer({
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

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get waterMark => $composableBuilder(
    column: $table.waterMark,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyPicksTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyPicksTable> {
  $$DailyPicksTableOrderingComposer({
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

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get waterMark => $composableBuilder(
    column: $table.waterMark,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyPicksTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyPicksTable> {
  $$DailyPicksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get reasonText => $composableBuilder(
    column: $table.reasonText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get waterMark =>
      $composableBuilder(column: $table.waterMark, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DailyPicksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyPicksTable,
          DailyPick,
          $$DailyPicksTableFilterComposer,
          $$DailyPicksTableOrderingComposer,
          $$DailyPicksTableAnnotationComposer,
          $$DailyPicksTableCreateCompanionBuilder,
          $$DailyPicksTableUpdateCompanionBuilder,
          (
            DailyPick,
            BaseReferences<_$AppDatabase, $DailyPicksTable, DailyPick>,
          ),
          DailyPick,
          PrefetchHooks Function()
        > {
  $$DailyPicksTableTableManager(_$AppDatabase db, $DailyPicksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyPicksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyPicksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyPicksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<int> articleId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> reasonText = const Value.absent(),
                Value<String> waterMark = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DailyPicksCompanion(
                id: id,
                date: date,
                articleId: articleId,
                position: position,
                reasonText: reasonText,
                waterMark: waterMark,
                status: status,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String date,
                required int articleId,
                required int position,
                required String reasonText,
                required String waterMark,
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DailyPicksCompanion.insert(
                id: id,
                date: date,
                articleId: articleId,
                position: position,
                reasonText: reasonText,
                waterMark: waterMark,
                status: status,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyPicksTable, DailyPick>(table),
                  BaseReferences<_$AppDatabase, $DailyPicksTable, DailyPick>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyPicksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyPicksTable,
      DailyPick,
      $$DailyPicksTableFilterComposer,
      $$DailyPicksTableOrderingComposer,
      $$DailyPicksTableAnnotationComposer,
      $$DailyPicksTableCreateCompanionBuilder,
      $$DailyPicksTableUpdateCompanionBuilder,
      (DailyPick, BaseReferences<_$AppDatabase, $DailyPicksTable, DailyPick>),
      DailyPick,
      PrefetchHooks Function()
    >;
typedef $$AiTasksTableCreateCompanionBuilder = AiTasksCompanion Function({
  Value<int> id,
  required String type,
  required String payloadRef,
  Value<int?> providerConfigId,
  Value<String> state,
  Value<int> retries,
  Value<String?> errorCode,
  Value<int> tokensIn,
  Value<int> tokensOut,
  Value<DateTime?> nextRetryAt,
  Value<DateTime> createdAt,
  Value<DateTime?> doneAt,
});
typedef $$AiTasksTableUpdateCompanionBuilder = AiTasksCompanion Function({
  Value<int> id,
  Value<String> type,
  Value<String> payloadRef,
  Value<int?> providerConfigId,
  Value<String> state,
  Value<int> retries,
  Value<String?> errorCode,
  Value<int> tokensIn,
  Value<int> tokensOut,
  Value<DateTime?> nextRetryAt,
  Value<DateTime> createdAt,
  Value<DateTime?> doneAt,
});

class $$AiTasksTableFilterComposer
    extends Composer<_$AppDatabase, $AiTasksTable> {
  $$AiTasksTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadRef => $composableBuilder(
    column: $table.payloadRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get providerConfigId => $composableBuilder(
    column: $table.providerConfigId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retries => $composableBuilder(
    column: $table.retries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tokensIn => $composableBuilder(
    column: $table.tokensIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tokensOut => $composableBuilder(
    column: $table.tokensOut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AiTasksTableOrderingComposer
    extends Composer<_$AppDatabase, $AiTasksTable> {
  $$AiTasksTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadRef => $composableBuilder(
    column: $table.payloadRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get providerConfigId => $composableBuilder(
    column: $table.providerConfigId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retries => $composableBuilder(
    column: $table.retries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tokensIn => $composableBuilder(
    column: $table.tokensIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tokensOut => $composableBuilder(
    column: $table.tokensOut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiTasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $AiTasksTable> {
  $$AiTasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get payloadRef => $composableBuilder(
    column: $table.payloadRef,
    builder: (column) => column,
  );

  GeneratedColumn<int> get providerConfigId => $composableBuilder(
    column: $table.providerConfigId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get retries =>
      $composableBuilder(column: $table.retries, builder: (column) => column);

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  GeneratedColumn<int> get tokensIn =>
      $composableBuilder(column: $table.tokensIn, builder: (column) => column);

  GeneratedColumn<int> get tokensOut =>
      $composableBuilder(column: $table.tokensOut, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get doneAt =>
      $composableBuilder(column: $table.doneAt, builder: (column) => column);
}

class $$AiTasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AiTasksTable,
          AiTask,
          $$AiTasksTableFilterComposer,
          $$AiTasksTableOrderingComposer,
          $$AiTasksTableAnnotationComposer,
          $$AiTasksTableCreateCompanionBuilder,
          $$AiTasksTableUpdateCompanionBuilder,
          (AiTask, BaseReferences<_$AppDatabase, $AiTasksTable, AiTask>),
          AiTask,
          PrefetchHooks Function()
        > {
  $$AiTasksTableTableManager(_$AppDatabase db, $AiTasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiTasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiTasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiTasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> payloadRef = const Value.absent(),
                Value<int?> providerConfigId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> retries = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<int> tokensIn = const Value.absent(),
                Value<int> tokensOut = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> doneAt = const Value.absent(),
              }) => AiTasksCompanion(
                id: id,
                type: type,
                payloadRef: payloadRef,
                providerConfigId: providerConfigId,
                state: state,
                retries: retries,
                errorCode: errorCode,
                tokensIn: tokensIn,
                tokensOut: tokensOut,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
                doneAt: doneAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String type,
                required String payloadRef,
                Value<int?> providerConfigId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> retries = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<int> tokensIn = const Value.absent(),
                Value<int> tokensOut = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> doneAt = const Value.absent(),
              }) => AiTasksCompanion.insert(
                id: id,
                type: type,
                payloadRef: payloadRef,
                providerConfigId: providerConfigId,
                state: state,
                retries: retries,
                errorCode: errorCode,
                tokensIn: tokensIn,
                tokensOut: tokensOut,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
                doneAt: doneAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AiTasksTable, AiTask>(table),
                  BaseReferences<_$AppDatabase, $AiTasksTable, AiTask>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AiTasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AiTasksTable,
      AiTask,
      $$AiTasksTableFilterComposer,
      $$AiTasksTableOrderingComposer,
      $$AiTasksTableAnnotationComposer,
      $$AiTasksTableCreateCompanionBuilder,
      $$AiTasksTableUpdateCompanionBuilder,
      (AiTask, BaseReferences<_$AppDatabase, $AiTasksTable, AiTask>),
      AiTask,
      PrefetchHooks Function()
    >;
typedef $$CooldownItemsTableCreateCompanionBuilder =
    CooldownItemsCompanion Function({
      Value<int> id,
      required int articleId,
      required String zone,
      required DateTime expireAt,
      Value<bool> activated,
      Value<String> reason,
      Value<int?> domainId,
      Value<int> levelAtEntry,
      Value<DateTime?> activatedAt,
      Value<DateTime> createdAt,
    });
typedef $$CooldownItemsTableUpdateCompanionBuilder =
    CooldownItemsCompanion Function({
      Value<int> id,
      Value<int> articleId,
      Value<String> zone,
      Value<DateTime> expireAt,
      Value<bool> activated,
      Value<String> reason,
      Value<int?> domainId,
      Value<int> levelAtEntry,
      Value<DateTime?> activatedAt,
      Value<DateTime> createdAt,
    });

class $$CooldownItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CooldownItemsTable> {
  $$CooldownItemsTableFilterComposer({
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

  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expireAt => $composableBuilder(
    column: $table.expireAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activated => $composableBuilder(
    column: $table.activated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get levelAtEntry => $composableBuilder(
    column: $table.levelAtEntry,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get activatedAt => $composableBuilder(
    column: $table.activatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CooldownItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CooldownItemsTable> {
  $$CooldownItemsTableOrderingComposer({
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

  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expireAt => $composableBuilder(
    column: $table.expireAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activated => $composableBuilder(
    column: $table.activated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get levelAtEntry => $composableBuilder(
    column: $table.levelAtEntry,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get activatedAt => $composableBuilder(
    column: $table.activatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CooldownItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CooldownItemsTable> {
  $$CooldownItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<String> get zone =>
      $composableBuilder(column: $table.zone, builder: (column) => column);

  GeneratedColumn<DateTime> get expireAt =>
      $composableBuilder(column: $table.expireAt, builder: (column) => column);

  GeneratedColumn<bool> get activated =>
      $composableBuilder(column: $table.activated, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get domainId =>
      $composableBuilder(column: $table.domainId, builder: (column) => column);

  GeneratedColumn<int> get levelAtEntry => $composableBuilder(
    column: $table.levelAtEntry,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get activatedAt => $composableBuilder(
    column: $table.activatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CooldownItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CooldownItemsTable,
          CooldownItem,
          $$CooldownItemsTableFilterComposer,
          $$CooldownItemsTableOrderingComposer,
          $$CooldownItemsTableAnnotationComposer,
          $$CooldownItemsTableCreateCompanionBuilder,
          $$CooldownItemsTableUpdateCompanionBuilder,
          (
            CooldownItem,
            BaseReferences<_$AppDatabase, $CooldownItemsTable, CooldownItem>,
          ),
          CooldownItem,
          PrefetchHooks Function()
        > {
  $$CooldownItemsTableTableManager(_$AppDatabase db, $CooldownItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CooldownItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CooldownItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CooldownItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> articleId = const Value.absent(),
                Value<String> zone = const Value.absent(),
                Value<DateTime> expireAt = const Value.absent(),
                Value<bool> activated = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<int?> domainId = const Value.absent(),
                Value<int> levelAtEntry = const Value.absent(),
                Value<DateTime?> activatedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CooldownItemsCompanion(
                id: id,
                articleId: articleId,
                zone: zone,
                expireAt: expireAt,
                activated: activated,
                reason: reason,
                domainId: domainId,
                levelAtEntry: levelAtEntry,
                activatedAt: activatedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int articleId,
                required String zone,
                required DateTime expireAt,
                Value<bool> activated = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<int?> domainId = const Value.absent(),
                Value<int> levelAtEntry = const Value.absent(),
                Value<DateTime?> activatedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CooldownItemsCompanion.insert(
                id: id,
                articleId: articleId,
                zone: zone,
                expireAt: expireAt,
                activated: activated,
                reason: reason,
                domainId: domainId,
                levelAtEntry: levelAtEntry,
                activatedAt: activatedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CooldownItemsTable, CooldownItem>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CooldownItemsTable,
                    CooldownItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CooldownItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CooldownItemsTable,
      CooldownItem,
      $$CooldownItemsTableFilterComposer,
      $$CooldownItemsTableOrderingComposer,
      $$CooldownItemsTableAnnotationComposer,
      $$CooldownItemsTableCreateCompanionBuilder,
      $$CooldownItemsTableUpdateCompanionBuilder,
      (
        CooldownItem,
        BaseReferences<_$AppDatabase, $CooldownItemsTable, CooldownItem>,
      ),
      CooldownItem,
      PrefetchHooks Function()
    >;
typedef $$ProviderConfigsTableCreateCompanionBuilder =
    ProviderConfigsCompanion Function({
      Value<int> id,
      required String baseUrl,
      Value<String> apiKeyCipher,
      required String model,
      Value<double> temperature,
      Value<int> timeoutMs,
      Value<bool> enabled,
      Value<DateTime?> lastTestAt,
      Value<String?> lastTestResult,
      Value<DateTime> createdAt,
    });
typedef $$ProviderConfigsTableUpdateCompanionBuilder =
    ProviderConfigsCompanion Function({
      Value<int> id,
      Value<String> baseUrl,
      Value<String> apiKeyCipher,
      Value<String> model,
      Value<double> temperature,
      Value<int> timeoutMs,
      Value<bool> enabled,
      Value<DateTime?> lastTestAt,
      Value<String?> lastTestResult,
      Value<DateTime> createdAt,
    });

class $$ProviderConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $ProviderConfigsTable> {
  $$ProviderConfigsTableFilterComposer({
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

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiKeyCipher => $composableBuilder(
    column: $table.apiKeyCipher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeoutMs => $composableBuilder(
    column: $table.timeoutMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastTestAt => $composableBuilder(
    column: $table.lastTestAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastTestResult => $composableBuilder(
    column: $table.lastTestResult,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProviderConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProviderConfigsTable> {
  $$ProviderConfigsTableOrderingComposer({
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

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiKeyCipher => $composableBuilder(
    column: $table.apiKeyCipher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeoutMs => $composableBuilder(
    column: $table.timeoutMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastTestAt => $composableBuilder(
    column: $table.lastTestAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastTestResult => $composableBuilder(
    column: $table.lastTestResult,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProviderConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProviderConfigsTable> {
  $$ProviderConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get apiKeyCipher => $composableBuilder(
    column: $table.apiKeyCipher,
    builder: (column) => column,
  );

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeoutMs =>
      $composableBuilder(column: $table.timeoutMs, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<DateTime> get lastTestAt => $composableBuilder(
    column: $table.lastTestAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastTestResult => $composableBuilder(
    column: $table.lastTestResult,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ProviderConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProviderConfigsTable,
          ProviderConfig,
          $$ProviderConfigsTableFilterComposer,
          $$ProviderConfigsTableOrderingComposer,
          $$ProviderConfigsTableAnnotationComposer,
          $$ProviderConfigsTableCreateCompanionBuilder,
          $$ProviderConfigsTableUpdateCompanionBuilder,
          (
            ProviderConfig,
            BaseReferences<
              _$AppDatabase,
              $ProviderConfigsTable,
              ProviderConfig
            >,
          ),
          ProviderConfig,
          PrefetchHooks Function()
        > {
  $$ProviderConfigsTableTableManager(
    _$AppDatabase db,
    $ProviderConfigsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProviderConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProviderConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProviderConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<String> apiKeyCipher = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<double> temperature = const Value.absent(),
                Value<int> timeoutMs = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime?> lastTestAt = const Value.absent(),
                Value<String?> lastTestResult = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ProviderConfigsCompanion(
                id: id,
                baseUrl: baseUrl,
                apiKeyCipher: apiKeyCipher,
                model: model,
                temperature: temperature,
                timeoutMs: timeoutMs,
                enabled: enabled,
                lastTestAt: lastTestAt,
                lastTestResult: lastTestResult,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String baseUrl,
                Value<String> apiKeyCipher = const Value.absent(),
                required String model,
                Value<double> temperature = const Value.absent(),
                Value<int> timeoutMs = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime?> lastTestAt = const Value.absent(),
                Value<String?> lastTestResult = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ProviderConfigsCompanion.insert(
                id: id,
                baseUrl: baseUrl,
                apiKeyCipher: apiKeyCipher,
                model: model,
                temperature: temperature,
                timeoutMs: timeoutMs,
                enabled: enabled,
                lastTestAt: lastTestAt,
                lastTestResult: lastTestResult,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProviderConfigsTable, ProviderConfig>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ProviderConfigsTable,
                    ProviderConfig
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProviderConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProviderConfigsTable,
      ProviderConfig,
      $$ProviderConfigsTableFilterComposer,
      $$ProviderConfigsTableOrderingComposer,
      $$ProviderConfigsTableAnnotationComposer,
      $$ProviderConfigsTableCreateCompanionBuilder,
      $$ProviderConfigsTableUpdateCompanionBuilder,
      (
        ProviderConfig,
        BaseReferences<_$AppDatabase, $ProviderConfigsTable, ProviderConfig>,
      ),
      ProviderConfig,
      PrefetchHooks Function()
    >;
typedef $$AiArtifactsTableCreateCompanionBuilder =
    AiArtifactsCompanion Function({
      Value<int> id,
      required String kind,
      required String entityKey,
      required String contentJson,
      Value<String?> model,
      Value<DateTime> createdAt,
    });
typedef $$AiArtifactsTableUpdateCompanionBuilder =
    AiArtifactsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> entityKey,
      Value<String> contentJson,
      Value<String?> model,
      Value<DateTime> createdAt,
    });

class $$AiArtifactsTableFilterComposer
    extends Composer<_$AppDatabase, $AiArtifactsTable> {
  $$AiArtifactsTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityKey => $composableBuilder(
    column: $table.entityKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AiArtifactsTableOrderingComposer
    extends Composer<_$AppDatabase, $AiArtifactsTable> {
  $$AiArtifactsTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityKey => $composableBuilder(
    column: $table.entityKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiArtifactsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AiArtifactsTable> {
  $$AiArtifactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get entityKey =>
      $composableBuilder(column: $table.entityKey, builder: (column) => column);

  GeneratedColumn<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$AiArtifactsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AiArtifactsTable,
          AiArtifact,
          $$AiArtifactsTableFilterComposer,
          $$AiArtifactsTableOrderingComposer,
          $$AiArtifactsTableAnnotationComposer,
          $$AiArtifactsTableCreateCompanionBuilder,
          $$AiArtifactsTableUpdateCompanionBuilder,
          (
            AiArtifact,
            BaseReferences<_$AppDatabase, $AiArtifactsTable, AiArtifact>,
          ),
          AiArtifact,
          PrefetchHooks Function()
        > {
  $$AiArtifactsTableTableManager(_$AppDatabase db, $AiArtifactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiArtifactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiArtifactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiArtifactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> entityKey = const Value.absent(),
                Value<String> contentJson = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => AiArtifactsCompanion(
                id: id,
                kind: kind,
                entityKey: entityKey,
                contentJson: contentJson,
                model: model,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String entityKey,
                required String contentJson,
                Value<String?> model = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => AiArtifactsCompanion.insert(
                id: id,
                kind: kind,
                entityKey: entityKey,
                contentJson: contentJson,
                model: model,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AiArtifactsTable, AiArtifact>(table),
                  BaseReferences<_$AppDatabase, $AiArtifactsTable, AiArtifact>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AiArtifactsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AiArtifactsTable,
      AiArtifact,
      $$AiArtifactsTableFilterComposer,
      $$AiArtifactsTableOrderingComposer,
      $$AiArtifactsTableAnnotationComposer,
      $$AiArtifactsTableCreateCompanionBuilder,
      $$AiArtifactsTableUpdateCompanionBuilder,
      (
        AiArtifact,
        BaseReferences<_$AppDatabase, $AiArtifactsTable, AiArtifact>,
      ),
      AiArtifact,
      PrefetchHooks Function()
    >;
typedef $$AnalyticsLocalTableCreateCompanionBuilder =
    AnalyticsLocalCompanion Function({
      Value<int> id,
      required String event,
      Value<String?> payload,
      Value<DateTime> createdAt,
    });
typedef $$AnalyticsLocalTableUpdateCompanionBuilder =
    AnalyticsLocalCompanion Function({
      Value<int> id,
      Value<String> event,
      Value<String?> payload,
      Value<DateTime> createdAt,
    });

class $$AnalyticsLocalTableFilterComposer
    extends Composer<_$AppDatabase, $AnalyticsLocalTable> {
  $$AnalyticsLocalTableFilterComposer({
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

  ColumnFilters<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnalyticsLocalTableOrderingComposer
    extends Composer<_$AppDatabase, $AnalyticsLocalTable> {
  $$AnalyticsLocalTableOrderingComposer({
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

  ColumnOrderings<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnalyticsLocalTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnalyticsLocalTable> {
  $$AnalyticsLocalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get event =>
      $composableBuilder(column: $table.event, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$AnalyticsLocalTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnalyticsLocalTable,
          AnalyticsRecord,
          $$AnalyticsLocalTableFilterComposer,
          $$AnalyticsLocalTableOrderingComposer,
          $$AnalyticsLocalTableAnnotationComposer,
          $$AnalyticsLocalTableCreateCompanionBuilder,
          $$AnalyticsLocalTableUpdateCompanionBuilder,
          (
            AnalyticsRecord,
            BaseReferences<
              _$AppDatabase,
              $AnalyticsLocalTable,
              AnalyticsRecord
            >,
          ),
          AnalyticsRecord,
          PrefetchHooks Function()
        > {
  $$AnalyticsLocalTableTableManager(
    _$AppDatabase db,
    $AnalyticsLocalTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnalyticsLocalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnalyticsLocalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnalyticsLocalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> event = const Value.absent(),
                Value<String?> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => AnalyticsLocalCompanion(
                id: id,
                event: event,
                payload: payload,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String event,
                Value<String?> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => AnalyticsLocalCompanion.insert(
                id: id,
                event: event,
                payload: payload,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnalyticsLocalTable, AnalyticsRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AnalyticsLocalTable,
                    AnalyticsRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnalyticsLocalTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnalyticsLocalTable,
      AnalyticsRecord,
      $$AnalyticsLocalTableFilterComposer,
      $$AnalyticsLocalTableOrderingComposer,
      $$AnalyticsLocalTableAnnotationComposer,
      $$AnalyticsLocalTableCreateCompanionBuilder,
      $$AnalyticsLocalTableUpdateCompanionBuilder,
      (
        AnalyticsRecord,
        BaseReferences<_$AppDatabase, $AnalyticsLocalTable, AnalyticsRecord>,
      ),
      AnalyticsRecord,
      PrefetchHooks Function()
    >;
typedef $$AppStatesTableCreateCompanionBuilder = AppStatesCompanion Function({
  required String key,
  required String value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$AppStatesTableUpdateCompanionBuilder = AppStatesCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AppStatesTableFilterComposer
    extends Composer<_$AppDatabase, $AppStatesTable> {
  $$AppStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $AppStatesTable> {
  $$AppStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppStatesTable> {
  $$AppStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppStatesTable,
          AppStateRow,
          $$AppStatesTableFilterComposer,
          $$AppStatesTableOrderingComposer,
          $$AppStatesTableAnnotationComposer,
          $$AppStatesTableCreateCompanionBuilder,
          $$AppStatesTableUpdateCompanionBuilder,
          (
            AppStateRow,
            BaseReferences<_$AppDatabase, $AppStatesTable, AppStateRow>,
          ),
          AppStateRow,
          PrefetchHooks Function()
        > {
  $$AppStatesTableTableManager(_$AppDatabase db, $AppStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppStatesCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppStatesCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppStatesTable, AppStateRow>(table),
                  BaseReferences<_$AppDatabase, $AppStatesTable, AppStateRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppStatesTable,
      AppStateRow,
      $$AppStatesTableFilterComposer,
      $$AppStatesTableOrderingComposer,
      $$AppStatesTableAnnotationComposer,
      $$AppStatesTableCreateCompanionBuilder,
      $$AppStatesTableUpdateCompanionBuilder,
      (
        AppStateRow,
        BaseReferences<_$AppDatabase, $AppStatesTable, AppStateRow>,
      ),
      AppStateRow,
      PrefetchHooks Function()
    >;
typedef $$ArticleEmbeddingsTableCreateCompanionBuilder =
    ArticleEmbeddingsCompanion Function({
      Value<int> articleId,
      required Uint8List vector,
      Value<String> model,
      Value<int> dim,
      Value<DateTime> updatedAt,
    });
typedef $$ArticleEmbeddingsTableUpdateCompanionBuilder =
    ArticleEmbeddingsCompanion Function({
      Value<int> articleId,
      Value<Uint8List> vector,
      Value<String> model,
      Value<int> dim,
      Value<DateTime> updatedAt,
    });

class $$ArticleEmbeddingsTableFilterComposer
    extends Composer<_$AppDatabase, $ArticleEmbeddingsTable> {
  $$ArticleEmbeddingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dim => $composableBuilder(
    column: $table.dim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ArticleEmbeddingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ArticleEmbeddingsTable> {
  $$ArticleEmbeddingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dim => $composableBuilder(
    column: $table.dim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ArticleEmbeddingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArticleEmbeddingsTable> {
  $$ArticleEmbeddingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<Uint8List> get vector =>
      $composableBuilder(column: $table.vector, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<int> get dim =>
      $composableBuilder(column: $table.dim, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ArticleEmbeddingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ArticleEmbeddingsTable,
          ArticleEmbedding,
          $$ArticleEmbeddingsTableFilterComposer,
          $$ArticleEmbeddingsTableOrderingComposer,
          $$ArticleEmbeddingsTableAnnotationComposer,
          $$ArticleEmbeddingsTableCreateCompanionBuilder,
          $$ArticleEmbeddingsTableUpdateCompanionBuilder,
          (
            ArticleEmbedding,
            BaseReferences<
              _$AppDatabase,
              $ArticleEmbeddingsTable,
              ArticleEmbedding
            >,
          ),
          ArticleEmbedding,
          PrefetchHooks Function()
        > {
  $$ArticleEmbeddingsTableTableManager(
    _$AppDatabase db,
    $ArticleEmbeddingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArticleEmbeddingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArticleEmbeddingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArticleEmbeddingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> articleId = const Value.absent(),
                Value<Uint8List> vector = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<int> dim = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ArticleEmbeddingsCompanion(
                articleId: articleId,
                vector: vector,
                model: model,
                dim: dim,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> articleId = const Value.absent(),
                required Uint8List vector,
                Value<String> model = const Value.absent(),
                Value<int> dim = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ArticleEmbeddingsCompanion.insert(
                articleId: articleId,
                vector: vector,
                model: model,
                dim: dim,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArticleEmbeddingsTable, ArticleEmbedding>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ArticleEmbeddingsTable,
                    ArticleEmbedding
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ArticleEmbeddingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ArticleEmbeddingsTable,
      ArticleEmbedding,
      $$ArticleEmbeddingsTableFilterComposer,
      $$ArticleEmbeddingsTableOrderingComposer,
      $$ArticleEmbeddingsTableAnnotationComposer,
      $$ArticleEmbeddingsTableCreateCompanionBuilder,
      $$ArticleEmbeddingsTableUpdateCompanionBuilder,
      (
        ArticleEmbedding,
        BaseReferences<
          _$AppDatabase,
          $ArticleEmbeddingsTable,
          ArticleEmbedding
        >,
      ),
      ArticleEmbedding,
      PrefetchHooks Function()
    >;
typedef $$LearningPathsTableCreateCompanionBuilder =
    LearningPathsCompanion Function({
      Value<int> id,
      Value<String> goal,
      Value<String> title,
      Value<String?> focusDomain,
      Value<int> days,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$LearningPathsTableUpdateCompanionBuilder =
    LearningPathsCompanion Function({
      Value<int> id,
      Value<String> goal,
      Value<String> title,
      Value<String?> focusDomain,
      Value<int> days,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$LearningPathsTableFilterComposer
    extends Composer<_$AppDatabase, $LearningPathsTable> {
  $$LearningPathsTableFilterComposer({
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

  ColumnFilters<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get focusDomain => $composableBuilder(
    column: $table.focusDomain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get days => $composableBuilder(
    column: $table.days,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LearningPathsTableOrderingComposer
    extends Composer<_$AppDatabase, $LearningPathsTable> {
  $$LearningPathsTableOrderingComposer({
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

  ColumnOrderings<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get focusDomain => $composableBuilder(
    column: $table.focusDomain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get days => $composableBuilder(
    column: $table.days,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LearningPathsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LearningPathsTable> {
  $$LearningPathsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get focusDomain => $composableBuilder(
    column: $table.focusDomain,
    builder: (column) => column,
  );

  GeneratedColumn<int> get days =>
      $composableBuilder(column: $table.days, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LearningPathsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LearningPathsTable,
          LearningPath,
          $$LearningPathsTableFilterComposer,
          $$LearningPathsTableOrderingComposer,
          $$LearningPathsTableAnnotationComposer,
          $$LearningPathsTableCreateCompanionBuilder,
          $$LearningPathsTableUpdateCompanionBuilder,
          (
            LearningPath,
            BaseReferences<_$AppDatabase, $LearningPathsTable, LearningPath>,
          ),
          LearningPath,
          PrefetchHooks Function()
        > {
  $$LearningPathsTableTableManager(_$AppDatabase db, $LearningPathsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LearningPathsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LearningPathsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LearningPathsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> focusDomain = const Value.absent(),
                Value<int> days = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LearningPathsCompanion(
                id: id,
                goal: goal,
                title: title,
                focusDomain: focusDomain,
                days: days,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> focusDomain = const Value.absent(),
                Value<int> days = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LearningPathsCompanion.insert(
                id: id,
                goal: goal,
                title: title,
                focusDomain: focusDomain,
                days: days,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LearningPathsTable, LearningPath>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LearningPathsTable,
                    LearningPath
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LearningPathsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LearningPathsTable,
      LearningPath,
      $$LearningPathsTableFilterComposer,
      $$LearningPathsTableOrderingComposer,
      $$LearningPathsTableAnnotationComposer,
      $$LearningPathsTableCreateCompanionBuilder,
      $$LearningPathsTableUpdateCompanionBuilder,
      (
        LearningPath,
        BaseReferences<_$AppDatabase, $LearningPathsTable, LearningPath>,
      ),
      LearningPath,
      PrefetchHooks Function()
    >;
typedef $$PathStepsTableCreateCompanionBuilder = PathStepsCompanion Function({
  Value<int> id,
  required int pathId,
  required int dayIndex,
  required int position,
  required String kind,
  Value<int?> articleId,
  Value<String?> offlineItemId,
  required String title,
  Value<String> domain,
  Value<String> waterZone,
  Value<String> body,
  Value<bool> done,
  Value<DateTime?> doneAt,
  Value<bool> evidenceWritten,
  Value<DateTime> createdAt,
  Value<String?> optionsJson,
  Value<String?> answer,
  Value<String?> explanation,
  Value<int?> chapterRef,
});
typedef $$PathStepsTableUpdateCompanionBuilder = PathStepsCompanion Function({
  Value<int> id,
  Value<int> pathId,
  Value<int> dayIndex,
  Value<int> position,
  Value<String> kind,
  Value<int?> articleId,
  Value<String?> offlineItemId,
  Value<String> title,
  Value<String> domain,
  Value<String> waterZone,
  Value<String> body,
  Value<bool> done,
  Value<DateTime?> doneAt,
  Value<bool> evidenceWritten,
  Value<DateTime> createdAt,
  Value<String?> optionsJson,
  Value<String?> answer,
  Value<String?> explanation,
  Value<int?> chapterRef,
});

class $$PathStepsTableFilterComposer
    extends Composer<_$AppDatabase, $PathStepsTable> {
  $$PathStepsTableFilterComposer({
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

  ColumnFilters<int> get pathId => $composableBuilder(
    column: $table.pathId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayIndex => $composableBuilder(
    column: $table.dayIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineItemId => $composableBuilder(
    column: $table.offlineItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get domain => $composableBuilder(
    column: $table.domain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get waterZone => $composableBuilder(
    column: $table.waterZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get evidenceWritten => $composableBuilder(
    column: $table.evidenceWritten,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapterRef => $composableBuilder(
    column: $table.chapterRef,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PathStepsTableOrderingComposer
    extends Composer<_$AppDatabase, $PathStepsTable> {
  $$PathStepsTableOrderingComposer({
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

  ColumnOrderings<int> get pathId => $composableBuilder(
    column: $table.pathId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayIndex => $composableBuilder(
    column: $table.dayIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineItemId => $composableBuilder(
    column: $table.offlineItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get domain => $composableBuilder(
    column: $table.domain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get waterZone => $composableBuilder(
    column: $table.waterZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get evidenceWritten => $composableBuilder(
    column: $table.evidenceWritten,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapterRef => $composableBuilder(
    column: $table.chapterRef,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PathStepsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PathStepsTable> {
  $$PathStepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pathId =>
      $composableBuilder(column: $table.pathId, builder: (column) => column);

  GeneratedColumn<int> get dayIndex =>
      $composableBuilder(column: $table.dayIndex, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<String> get offlineItemId => $composableBuilder(
    column: $table.offlineItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get domain =>
      $composableBuilder(column: $table.domain, builder: (column) => column);

  GeneratedColumn<String> get waterZone =>
      $composableBuilder(column: $table.waterZone, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<DateTime> get doneAt =>
      $composableBuilder(column: $table.doneAt, builder: (column) => column);

  GeneratedColumn<bool> get evidenceWritten => $composableBuilder(
    column: $table.evidenceWritten,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chapterRef => $composableBuilder(
    column: $table.chapterRef,
    builder: (column) => column,
  );
}

class $$PathStepsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PathStepsTable,
          PathStep,
          $$PathStepsTableFilterComposer,
          $$PathStepsTableOrderingComposer,
          $$PathStepsTableAnnotationComposer,
          $$PathStepsTableCreateCompanionBuilder,
          $$PathStepsTableUpdateCompanionBuilder,
          (PathStep, BaseReferences<_$AppDatabase, $PathStepsTable, PathStep>),
          PathStep,
          PrefetchHooks Function()
        > {
  $$PathStepsTableTableManager(_$AppDatabase db, $PathStepsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PathStepsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PathStepsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PathStepsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> pathId = const Value.absent(),
                Value<int> dayIndex = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> articleId = const Value.absent(),
                Value<String?> offlineItemId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> domain = const Value.absent(),
                Value<String> waterZone = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<DateTime?> doneAt = const Value.absent(),
                Value<bool> evidenceWritten = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> optionsJson = const Value.absent(),
                Value<String?> answer = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<int?> chapterRef = const Value.absent(),
              }) => PathStepsCompanion(
                id: id,
                pathId: pathId,
                dayIndex: dayIndex,
                position: position,
                kind: kind,
                articleId: articleId,
                offlineItemId: offlineItemId,
                title: title,
                domain: domain,
                waterZone: waterZone,
                body: body,
                done: done,
                doneAt: doneAt,
                evidenceWritten: evidenceWritten,
                createdAt: createdAt,
                optionsJson: optionsJson,
                answer: answer,
                explanation: explanation,
                chapterRef: chapterRef,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int pathId,
                required int dayIndex,
                required int position,
                required String kind,
                Value<int?> articleId = const Value.absent(),
                Value<String?> offlineItemId = const Value.absent(),
                required String title,
                Value<String> domain = const Value.absent(),
                Value<String> waterZone = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<DateTime?> doneAt = const Value.absent(),
                Value<bool> evidenceWritten = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> optionsJson = const Value.absent(),
                Value<String?> answer = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<int?> chapterRef = const Value.absent(),
              }) => PathStepsCompanion.insert(
                id: id,
                pathId: pathId,
                dayIndex: dayIndex,
                position: position,
                kind: kind,
                articleId: articleId,
                offlineItemId: offlineItemId,
                title: title,
                domain: domain,
                waterZone: waterZone,
                body: body,
                done: done,
                doneAt: doneAt,
                evidenceWritten: evidenceWritten,
                createdAt: createdAt,
                optionsJson: optionsJson,
                answer: answer,
                explanation: explanation,
                chapterRef: chapterRef,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PathStepsTable, PathStep>(table),
                  BaseReferences<_$AppDatabase, $PathStepsTable, PathStep>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PathStepsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PathStepsTable,
      PathStep,
      $$PathStepsTableFilterComposer,
      $$PathStepsTableOrderingComposer,
      $$PathStepsTableAnnotationComposer,
      $$PathStepsTableCreateCompanionBuilder,
      $$PathStepsTableUpdateCompanionBuilder,
      (PathStep, BaseReferences<_$AppDatabase, $PathStepsTable, PathStep>),
      PathStep,
      PrefetchHooks Function()
    >;
typedef $$PathProgressTableCreateCompanionBuilder =
    PathProgressCompanion Function({
      Value<int> id,
      required int pathId,
      required int stepId,
      required int dayIndex,
      required String kind,
      Value<int?> domainId,
      Value<int?> articleId,
      Value<int> waterOld,
      Value<int> waterNew,
      Value<DateTime> completedAt,
      Value<String?> answerText,
      Value<bool?> answerCorrect,
      Value<String?> feedback,
    });
typedef $$PathProgressTableUpdateCompanionBuilder =
    PathProgressCompanion Function({
      Value<int> id,
      Value<int> pathId,
      Value<int> stepId,
      Value<int> dayIndex,
      Value<String> kind,
      Value<int?> domainId,
      Value<int?> articleId,
      Value<int> waterOld,
      Value<int> waterNew,
      Value<DateTime> completedAt,
      Value<String?> answerText,
      Value<bool?> answerCorrect,
      Value<String?> feedback,
    });

class $$PathProgressTableFilterComposer
    extends Composer<_$AppDatabase, $PathProgressTable> {
  $$PathProgressTableFilterComposer({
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

  ColumnFilters<int> get pathId => $composableBuilder(
    column: $table.pathId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stepId => $composableBuilder(
    column: $table.stepId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayIndex => $composableBuilder(
    column: $table.dayIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterOld => $composableBuilder(
    column: $table.waterOld,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterNew => $composableBuilder(
    column: $table.waterNew,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerText => $composableBuilder(
    column: $table.answerText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get answerCorrect => $composableBuilder(
    column: $table.answerCorrect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedback => $composableBuilder(
    column: $table.feedback,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PathProgressTableOrderingComposer
    extends Composer<_$AppDatabase, $PathProgressTable> {
  $$PathProgressTableOrderingComposer({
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

  ColumnOrderings<int> get pathId => $composableBuilder(
    column: $table.pathId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stepId => $composableBuilder(
    column: $table.stepId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayIndex => $composableBuilder(
    column: $table.dayIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get domainId => $composableBuilder(
    column: $table.domainId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get articleId => $composableBuilder(
    column: $table.articleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterOld => $composableBuilder(
    column: $table.waterOld,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterNew => $composableBuilder(
    column: $table.waterNew,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerText => $composableBuilder(
    column: $table.answerText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get answerCorrect => $composableBuilder(
    column: $table.answerCorrect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedback => $composableBuilder(
    column: $table.feedback,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PathProgressTableAnnotationComposer
    extends Composer<_$AppDatabase, $PathProgressTable> {
  $$PathProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pathId =>
      $composableBuilder(column: $table.pathId, builder: (column) => column);

  GeneratedColumn<int> get stepId =>
      $composableBuilder(column: $table.stepId, builder: (column) => column);

  GeneratedColumn<int> get dayIndex =>
      $composableBuilder(column: $table.dayIndex, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get domainId =>
      $composableBuilder(column: $table.domainId, builder: (column) => column);

  GeneratedColumn<int> get articleId =>
      $composableBuilder(column: $table.articleId, builder: (column) => column);

  GeneratedColumn<int> get waterOld =>
      $composableBuilder(column: $table.waterOld, builder: (column) => column);

  GeneratedColumn<int> get waterNew =>
      $composableBuilder(column: $table.waterNew, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get answerText => $composableBuilder(
    column: $table.answerText,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get answerCorrect => $composableBuilder(
    column: $table.answerCorrect,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedback =>
      $composableBuilder(column: $table.feedback, builder: (column) => column);
}

class $$PathProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PathProgressTable,
          PathProgressRow,
          $$PathProgressTableFilterComposer,
          $$PathProgressTableOrderingComposer,
          $$PathProgressTableAnnotationComposer,
          $$PathProgressTableCreateCompanionBuilder,
          $$PathProgressTableUpdateCompanionBuilder,
          (
            PathProgressRow,
            BaseReferences<_$AppDatabase, $PathProgressTable, PathProgressRow>,
          ),
          PathProgressRow,
          PrefetchHooks Function()
        > {
  $$PathProgressTableTableManager(_$AppDatabase db, $PathProgressTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PathProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PathProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PathProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> pathId = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> dayIndex = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> domainId = const Value.absent(),
                Value<int?> articleId = const Value.absent(),
                Value<int> waterOld = const Value.absent(),
                Value<int> waterNew = const Value.absent(),
                Value<DateTime> completedAt = const Value.absent(),
                Value<String?> answerText = const Value.absent(),
                Value<bool?> answerCorrect = const Value.absent(),
                Value<String?> feedback = const Value.absent(),
              }) => PathProgressCompanion(
                id: id,
                pathId: pathId,
                stepId: stepId,
                dayIndex: dayIndex,
                kind: kind,
                domainId: domainId,
                articleId: articleId,
                waterOld: waterOld,
                waterNew: waterNew,
                completedAt: completedAt,
                answerText: answerText,
                answerCorrect: answerCorrect,
                feedback: feedback,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int pathId,
                required int stepId,
                required int dayIndex,
                required String kind,
                Value<int?> domainId = const Value.absent(),
                Value<int?> articleId = const Value.absent(),
                Value<int> waterOld = const Value.absent(),
                Value<int> waterNew = const Value.absent(),
                Value<DateTime> completedAt = const Value.absent(),
                Value<String?> answerText = const Value.absent(),
                Value<bool?> answerCorrect = const Value.absent(),
                Value<String?> feedback = const Value.absent(),
              }) => PathProgressCompanion.insert(
                id: id,
                pathId: pathId,
                stepId: stepId,
                dayIndex: dayIndex,
                kind: kind,
                domainId: domainId,
                articleId: articleId,
                waterOld: waterOld,
                waterNew: waterNew,
                completedAt: completedAt,
                answerText: answerText,
                answerCorrect: answerCorrect,
                feedback: feedback,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PathProgressTable, PathProgressRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PathProgressTable,
                    PathProgressRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PathProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PathProgressTable,
      PathProgressRow,
      $$PathProgressTableFilterComposer,
      $$PathProgressTableOrderingComposer,
      $$PathProgressTableAnnotationComposer,
      $$PathProgressTableCreateCompanionBuilder,
      $$PathProgressTableUpdateCompanionBuilder,
      (
        PathProgressRow,
        BaseReferences<_$AppDatabase, $PathProgressTable, PathProgressRow>,
      ),
      PathProgressRow,
      PrefetchHooks Function()
    >;
typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  required String title,
  Value<String> author,
  Value<String> format,
  Value<String> fileName,
  Value<int> totalChars,
  Value<int?> currentChapterId,
  Value<double> progressFraction,
  Value<bool> needsFile,
  Value<DateTime> importedAt,
  Value<DateTime> updatedAt,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String> author,
  Value<String> format,
  Value<String> fileName,
  Value<int> totalChars,
  Value<int?> currentChapterId,
  Value<double> progressFraction,
  Value<bool> needsFile,
  Value<DateTime> importedAt,
  Value<DateTime> updatedAt,
});

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalChars => $composableBuilder(
    column: $table.totalChars,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentChapterId => $composableBuilder(
    column: $table.currentChapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsFile => $composableBuilder(
    column: $table.needsFile,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalChars => $composableBuilder(
    column: $table.totalChars,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentChapterId => $composableBuilder(
    column: $table.currentChapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsFile => $composableBuilder(
    column: $table.needsFile,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<int> get totalChars => $composableBuilder(
    column: $table.totalChars,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentChapterId => $composableBuilder(
    column: $table.currentChapterId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get needsFile =>
      $composableBuilder(column: $table.needsFile, builder: (column) => column);

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BooksTable,
          Book,
          $$BooksTableFilterComposer,
          $$BooksTableOrderingComposer,
          $$BooksTableAnnotationComposer,
          $$BooksTableCreateCompanionBuilder,
          $$BooksTableUpdateCompanionBuilder,
          (Book, BaseReferences<_$AppDatabase, $BooksTable, Book>),
          Book,
          PrefetchHooks Function()
        > {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> totalChars = const Value.absent(),
                Value<int?> currentChapterId = const Value.absent(),
                Value<double> progressFraction = const Value.absent(),
                Value<bool> needsFile = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => BooksCompanion(
                id: id,
                title: title,
                author: author,
                format: format,
                fileName: fileName,
                totalChars: totalChars,
                currentChapterId: currentChapterId,
                progressFraction: progressFraction,
                needsFile: needsFile,
                importedAt: importedAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String> author = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> totalChars = const Value.absent(),
                Value<int?> currentChapterId = const Value.absent(),
                Value<double> progressFraction = const Value.absent(),
                Value<bool> needsFile = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => BooksCompanion.insert(
                id: id,
                title: title,
                author: author,
                format: format,
                fileName: fileName,
                totalChars: totalChars,
                currentChapterId: currentChapterId,
                progressFraction: progressFraction,
                needsFile: needsFile,
                importedAt: importedAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BooksTable, Book>(table),
                  BaseReferences<_$AppDatabase, $BooksTable, Book>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BooksTable,
      Book,
      $$BooksTableFilterComposer,
      $$BooksTableOrderingComposer,
      $$BooksTableAnnotationComposer,
      $$BooksTableCreateCompanionBuilder,
      $$BooksTableUpdateCompanionBuilder,
      (Book, BaseReferences<_$AppDatabase, $BooksTable, Book>),
      Book,
      PrefetchHooks Function()
    >;
typedef $$BookChaptersTableCreateCompanionBuilder =
    BookChaptersCompanion Function({
      Value<int> id,
      required int bookId,
      required int idx,
      required String title,
      Value<String> body,
      Value<int> charCount,
      Value<int> difficulty,
      Value<String> domainName,
      Value<bool> readDone,
      Value<DateTime?> readDoneAt,
      Value<double> progressFraction,
      Value<DateTime> createdAt,
    });
typedef $$BookChaptersTableUpdateCompanionBuilder =
    BookChaptersCompanion Function({
      Value<int> id,
      Value<int> bookId,
      Value<int> idx,
      Value<String> title,
      Value<String> body,
      Value<int> charCount,
      Value<int> difficulty,
      Value<String> domainName,
      Value<bool> readDone,
      Value<DateTime?> readDoneAt,
      Value<double> progressFraction,
      Value<DateTime> createdAt,
    });

class $$BookChaptersTableFilterComposer
    extends Composer<_$AppDatabase, $BookChaptersTable> {
  $$BookChaptersTableFilterComposer({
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

  ColumnFilters<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idx => $composableBuilder(
    column: $table.idx,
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

  ColumnFilters<int> get charCount => $composableBuilder(
    column: $table.charCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get readDone => $composableBuilder(
    column: $table.readDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readDoneAt => $composableBuilder(
    column: $table.readDoneAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookChaptersTableOrderingComposer
    extends Composer<_$AppDatabase, $BookChaptersTable> {
  $$BookChaptersTableOrderingComposer({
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

  ColumnOrderings<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idx => $composableBuilder(
    column: $table.idx,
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

  ColumnOrderings<int> get charCount => $composableBuilder(
    column: $table.charCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get readDone => $composableBuilder(
    column: $table.readDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readDoneAt => $composableBuilder(
    column: $table.readDoneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookChaptersTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookChaptersTable> {
  $$BookChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<int> get idx =>
      $composableBuilder(column: $table.idx, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get charCount =>
      $composableBuilder(column: $table.charCount, builder: (column) => column);

  GeneratedColumn<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get readDone =>
      $composableBuilder(column: $table.readDone, builder: (column) => column);

  GeneratedColumn<DateTime> get readDoneAt => $composableBuilder(
    column: $table.readDoneAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get progressFraction => $composableBuilder(
    column: $table.progressFraction,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BookChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookChaptersTable,
          BookChapter,
          $$BookChaptersTableFilterComposer,
          $$BookChaptersTableOrderingComposer,
          $$BookChaptersTableAnnotationComposer,
          $$BookChaptersTableCreateCompanionBuilder,
          $$BookChaptersTableUpdateCompanionBuilder,
          (
            BookChapter,
            BaseReferences<_$AppDatabase, $BookChaptersTable, BookChapter>,
          ),
          BookChapter,
          PrefetchHooks Function()
        > {
  $$BookChaptersTableTableManager(_$AppDatabase db, $BookChaptersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<int> idx = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> charCount = const Value.absent(),
                Value<int> difficulty = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<bool> readDone = const Value.absent(),
                Value<DateTime?> readDoneAt = const Value.absent(),
                Value<double> progressFraction = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookChaptersCompanion(
                id: id,
                bookId: bookId,
                idx: idx,
                title: title,
                body: body,
                charCount: charCount,
                difficulty: difficulty,
                domainName: domainName,
                readDone: readDone,
                readDoneAt: readDoneAt,
                progressFraction: progressFraction,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookId,
                required int idx,
                required String title,
                Value<String> body = const Value.absent(),
                Value<int> charCount = const Value.absent(),
                Value<int> difficulty = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<bool> readDone = const Value.absent(),
                Value<DateTime?> readDoneAt = const Value.absent(),
                Value<double> progressFraction = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookChaptersCompanion.insert(
                id: id,
                bookId: bookId,
                idx: idx,
                title: title,
                body: body,
                charCount: charCount,
                difficulty: difficulty,
                domainName: domainName,
                readDone: readDone,
                readDoneAt: readDoneAt,
                progressFraction: progressFraction,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BookChaptersTable, BookChapter>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BookChaptersTable,
                    BookChapter
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookChaptersTable,
      BookChapter,
      $$BookChaptersTableFilterComposer,
      $$BookChaptersTableOrderingComposer,
      $$BookChaptersTableAnnotationComposer,
      $$BookChaptersTableCreateCompanionBuilder,
      $$BookChaptersTableUpdateCompanionBuilder,
      (
        BookChapter,
        BaseReferences<_$AppDatabase, $BookChaptersTable, BookChapter>,
      ),
      BookChapter,
      PrefetchHooks Function()
    >;
typedef $$GrowthArtifactsTableCreateCompanionBuilder =
    GrowthArtifactsCompanion Function({
      Value<int> id,
      Value<String> kind,
      required String title,
      Value<String> contentJson,
      Value<String> domainName,
      Value<String> evidenceRefs,
      Value<DateTime> createdAt,
    });
typedef $$GrowthArtifactsTableUpdateCompanionBuilder =
    GrowthArtifactsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> title,
      Value<String> contentJson,
      Value<String> domainName,
      Value<String> evidenceRefs,
      Value<DateTime> createdAt,
    });

class $$GrowthArtifactsTableFilterComposer
    extends Composer<_$AppDatabase, $GrowthArtifactsTable> {
  $$GrowthArtifactsTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GrowthArtifactsTableOrderingComposer
    extends Composer<_$AppDatabase, $GrowthArtifactsTable> {
  $$GrowthArtifactsTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GrowthArtifactsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GrowthArtifactsTable> {
  $$GrowthArtifactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get contentJson => $composableBuilder(
    column: $table.contentJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get evidenceRefs => $composableBuilder(
    column: $table.evidenceRefs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$GrowthArtifactsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GrowthArtifactsTable,
          GrowthArtifact,
          $$GrowthArtifactsTableFilterComposer,
          $$GrowthArtifactsTableOrderingComposer,
          $$GrowthArtifactsTableAnnotationComposer,
          $$GrowthArtifactsTableCreateCompanionBuilder,
          $$GrowthArtifactsTableUpdateCompanionBuilder,
          (
            GrowthArtifact,
            BaseReferences<
              _$AppDatabase,
              $GrowthArtifactsTable,
              GrowthArtifact
            >,
          ),
          GrowthArtifact,
          PrefetchHooks Function()
        > {
  $$GrowthArtifactsTableTableManager(
    _$AppDatabase db,
    $GrowthArtifactsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GrowthArtifactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GrowthArtifactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GrowthArtifactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> contentJson = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<String> evidenceRefs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => GrowthArtifactsCompanion(
                id: id,
                kind: kind,
                title: title,
                contentJson: contentJson,
                domainName: domainName,
                evidenceRefs: evidenceRefs,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                required String title,
                Value<String> contentJson = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<String> evidenceRefs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => GrowthArtifactsCompanion.insert(
                id: id,
                kind: kind,
                title: title,
                contentJson: contentJson,
                domainName: domainName,
                evidenceRefs: evidenceRefs,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GrowthArtifactsTable, GrowthArtifact>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $GrowthArtifactsTable,
                    GrowthArtifact
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GrowthArtifactsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GrowthArtifactsTable,
      GrowthArtifact,
      $$GrowthArtifactsTableFilterComposer,
      $$GrowthArtifactsTableOrderingComposer,
      $$GrowthArtifactsTableAnnotationComposer,
      $$GrowthArtifactsTableCreateCompanionBuilder,
      $$GrowthArtifactsTableUpdateCompanionBuilder,
      (
        GrowthArtifact,
        BaseReferences<_$AppDatabase, $GrowthArtifactsTable, GrowthArtifact>,
      ),
      GrowthArtifact,
      PrefetchHooks Function()
    >;
typedef $$ReviewItemsTableCreateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<int?> sourceStepId,
      Value<int?> pathId,
      required String title,
      Value<String> body,
      Value<String?> answer,
      Value<String?> optionsJson,
      Value<String?> explanation,
      Value<String> domainName,
      Value<DateTime> dueAt,
      Value<int> streak,
      Value<bool> mastered,
      Value<DateTime?> lastAnsweredAt,
      Value<DateTime> createdAt,
    });
typedef $$ReviewItemsTableUpdateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<int?> sourceStepId,
      Value<int?> pathId,
      Value<String> title,
      Value<String> body,
      Value<String?> answer,
      Value<String?> optionsJson,
      Value<String?> explanation,
      Value<String> domainName,
      Value<DateTime> dueAt,
      Value<int> streak,
      Value<bool> mastered,
      Value<DateTime?> lastAnsweredAt,
      Value<DateTime> createdAt,
    });

class $$ReviewItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceStepId => $composableBuilder(
    column: $table.sourceStepId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pathId => $composableBuilder(
    column: $table.pathId,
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

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get streak => $composableBuilder(
    column: $table.streak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mastered => $composableBuilder(
    column: $table.mastered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAnsweredAt => $composableBuilder(
    column: $table.lastAnsweredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceStepId => $composableBuilder(
    column: $table.sourceStepId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pathId => $composableBuilder(
    column: $table.pathId,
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

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get streak => $composableBuilder(
    column: $table.streak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mastered => $composableBuilder(
    column: $table.mastered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAnsweredAt => $composableBuilder(
    column: $table.lastAnsweredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get sourceStepId => $composableBuilder(
    column: $table.sourceStepId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pathId =>
      $composableBuilder(column: $table.pathId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get domainName => $composableBuilder(
    column: $table.domainName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<int> get streak =>
      $composableBuilder(column: $table.streak, builder: (column) => column);

  GeneratedColumn<bool> get mastered =>
      $composableBuilder(column: $table.mastered, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAnsweredAt => $composableBuilder(
    column: $table.lastAnsweredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ReviewItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewItemsTable,
          ReviewItem,
          $$ReviewItemsTableFilterComposer,
          $$ReviewItemsTableOrderingComposer,
          $$ReviewItemsTableAnnotationComposer,
          $$ReviewItemsTableCreateCompanionBuilder,
          $$ReviewItemsTableUpdateCompanionBuilder,
          (
            ReviewItem,
            BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>,
          ),
          ReviewItem,
          PrefetchHooks Function()
        > {
  $$ReviewItemsTableTableManager(_$AppDatabase db, $ReviewItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> sourceStepId = const Value.absent(),
                Value<int?> pathId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> answer = const Value.absent(),
                Value<String?> optionsJson = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<DateTime> dueAt = const Value.absent(),
                Value<int> streak = const Value.absent(),
                Value<bool> mastered = const Value.absent(),
                Value<DateTime?> lastAnsweredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ReviewItemsCompanion(
                id: id,
                kind: kind,
                sourceStepId: sourceStepId,
                pathId: pathId,
                title: title,
                body: body,
                answer: answer,
                optionsJson: optionsJson,
                explanation: explanation,
                domainName: domainName,
                dueAt: dueAt,
                streak: streak,
                mastered: mastered,
                lastAnsweredAt: lastAnsweredAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> sourceStepId = const Value.absent(),
                Value<int?> pathId = const Value.absent(),
                required String title,
                Value<String> body = const Value.absent(),
                Value<String?> answer = const Value.absent(),
                Value<String?> optionsJson = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> domainName = const Value.absent(),
                Value<DateTime> dueAt = const Value.absent(),
                Value<int> streak = const Value.absent(),
                Value<bool> mastered = const Value.absent(),
                Value<DateTime?> lastAnsweredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ReviewItemsCompanion.insert(
                id: id,
                kind: kind,
                sourceStepId: sourceStepId,
                pathId: pathId,
                title: title,
                body: body,
                answer: answer,
                optionsJson: optionsJson,
                explanation: explanation,
                domainName: domainName,
                dueAt: dueAt,
                streak: streak,
                mastered: mastered,
                lastAnsweredAt: lastAnsweredAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewItemsTable, ReviewItem>(table),
                  BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewItemsTable,
      ReviewItem,
      $$ReviewItemsTableFilterComposer,
      $$ReviewItemsTableOrderingComposer,
      $$ReviewItemsTableAnnotationComposer,
      $$ReviewItemsTableCreateCompanionBuilder,
      $$ReviewItemsTableUpdateCompanionBuilder,
      (
        ReviewItem,
        BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>,
      ),
      ReviewItem,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
  $$ArticlesTableTableManager get articles =>
      $$ArticlesTableTableManager(_db, _db.articles);
  $$DomainsTableTableManager get domains =>
      $$DomainsTableTableManager(_db, _db.domains);
  $$WaterLevelLogsTableTableManager get waterLevelLogs =>
      $$WaterLevelLogsTableTableManager(_db, _db.waterLevelLogs);
  $$UserNotesTableTableManager get userNotes =>
      $$UserNotesTableTableManager(_db, _db.userNotes);
  $$DailyPicksTableTableManager get dailyPicks =>
      $$DailyPicksTableTableManager(_db, _db.dailyPicks);
  $$AiTasksTableTableManager get aiTasks =>
      $$AiTasksTableTableManager(_db, _db.aiTasks);
  $$CooldownItemsTableTableManager get cooldownItems =>
      $$CooldownItemsTableTableManager(_db, _db.cooldownItems);
  $$ProviderConfigsTableTableManager get providerConfigs =>
      $$ProviderConfigsTableTableManager(_db, _db.providerConfigs);
  $$AiArtifactsTableTableManager get aiArtifacts =>
      $$AiArtifactsTableTableManager(_db, _db.aiArtifacts);
  $$AnalyticsLocalTableTableManager get analyticsLocal =>
      $$AnalyticsLocalTableTableManager(_db, _db.analyticsLocal);
  $$AppStatesTableTableManager get appStates =>
      $$AppStatesTableTableManager(_db, _db.appStates);
  $$ArticleEmbeddingsTableTableManager get articleEmbeddings =>
      $$ArticleEmbeddingsTableTableManager(_db, _db.articleEmbeddings);
  $$LearningPathsTableTableManager get learningPaths =>
      $$LearningPathsTableTableManager(_db, _db.learningPaths);
  $$PathStepsTableTableManager get pathSteps =>
      $$PathStepsTableTableManager(_db, _db.pathSteps);
  $$PathProgressTableTableManager get pathProgress =>
      $$PathProgressTableTableManager(_db, _db.pathProgress);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$BookChaptersTableTableManager get bookChapters =>
      $$BookChaptersTableTableManager(_db, _db.bookChapters);
  $$GrowthArtifactsTableTableManager get growthArtifacts =>
      $$GrowthArtifactsTableTableManager(_db, _db.growthArtifacts);
  $$ReviewItemsTableTableManager get reviewItems =>
      $$ReviewItemsTableTableManager(_db, _db.reviewItems);
}
