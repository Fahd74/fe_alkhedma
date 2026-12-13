// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CacheMetadataEntriesTable extends CacheMetadataEntries
    with TableInfo<$CacheMetadataEntriesTable, CacheMetadataEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheMetadataEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cacheKey,
    accountId,
    fetchedAt,
    expiresAt,
    etag,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_metadata_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CacheMetadataEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('etag')) {
      context.handle(
        _etagMeta,
        etag.isAcceptableOrUnknown(data['etag']!, _etagMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {cacheKey, accountId},
  ];
  @override
  CacheMetadataEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheMetadataEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      etag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etag'],
      ),
    );
  }

  @override
  $CacheMetadataEntriesTable createAlias(String alias) {
    return $CacheMetadataEntriesTable(attachedDatabase, alias);
  }
}

class CacheMetadataEntry extends DataClass
    implements Insertable<CacheMetadataEntry> {
  final int id;
  final String cacheKey;
  final String? accountId;
  final DateTime fetchedAt;
  final DateTime? expiresAt;
  final String? etag;
  const CacheMetadataEntry({
    required this.id,
    required this.cacheKey,
    this.accountId,
    required this.fetchedAt,
    this.expiresAt,
    this.etag,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['cache_key'] = Variable<String>(cacheKey);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    return map;
  }

  CacheMetadataEntriesCompanion toCompanion(bool nullToAbsent) {
    return CacheMetadataEntriesCompanion(
      id: Value(id),
      cacheKey: Value(cacheKey),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      fetchedAt: Value(fetchedAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
    );
  }

  factory CacheMetadataEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheMetadataEntry(
      id: serializer.fromJson<int>(json['id']),
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      etag: serializer.fromJson<String?>(json['etag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cacheKey': serializer.toJson<String>(cacheKey),
      'accountId': serializer.toJson<String?>(accountId),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'etag': serializer.toJson<String?>(etag),
    };
  }

  CacheMetadataEntry copyWith({
    int? id,
    String? cacheKey,
    Value<String?> accountId = const Value.absent(),
    DateTime? fetchedAt,
    Value<DateTime?> expiresAt = const Value.absent(),
    Value<String?> etag = const Value.absent(),
  }) => CacheMetadataEntry(
    id: id ?? this.id,
    cacheKey: cacheKey ?? this.cacheKey,
    accountId: accountId.present ? accountId.value : this.accountId,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    etag: etag.present ? etag.value : this.etag,
  );
  CacheMetadataEntry copyWithCompanion(CacheMetadataEntriesCompanion data) {
    return CacheMetadataEntry(
      id: data.id.present ? data.id.value : this.id,
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      etag: data.etag.present ? data.etag.value : this.etag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheMetadataEntry(')
          ..write('id: $id, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('accountId: $accountId, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('etag: $etag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, cacheKey, accountId, fetchedAt, expiresAt, etag);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheMetadataEntry &&
          other.id == this.id &&
          other.cacheKey == this.cacheKey &&
          other.accountId == this.accountId &&
          other.fetchedAt == this.fetchedAt &&
          other.expiresAt == this.expiresAt &&
          other.etag == this.etag);
}

class CacheMetadataEntriesCompanion
    extends UpdateCompanion<CacheMetadataEntry> {
  final Value<int> id;
  final Value<String> cacheKey;
  final Value<String?> accountId;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> expiresAt;
  final Value<String?> etag;
  const CacheMetadataEntriesCompanion({
    this.id = const Value.absent(),
    this.cacheKey = const Value.absent(),
    this.accountId = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.etag = const Value.absent(),
  });
  CacheMetadataEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String cacheKey,
    this.accountId = const Value.absent(),
    required DateTime fetchedAt,
    this.expiresAt = const Value.absent(),
    this.etag = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       fetchedAt = Value(fetchedAt);
  static Insertable<CacheMetadataEntry> custom({
    Expression<int>? id,
    Expression<String>? cacheKey,
    Expression<String>? accountId,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? expiresAt,
    Expression<String>? etag,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cacheKey != null) 'cache_key': cacheKey,
      if (accountId != null) 'account_id': accountId,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (etag != null) 'etag': etag,
    });
  }

  CacheMetadataEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? cacheKey,
    Value<String?>? accountId,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? expiresAt,
    Value<String?>? etag,
  }) {
    return CacheMetadataEntriesCompanion(
      id: id ?? this.id,
      cacheKey: cacheKey ?? this.cacheKey,
      accountId: accountId ?? this.accountId,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      etag: etag ?? this.etag,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheMetadataEntriesCompanion(')
          ..write('id: $id, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('accountId: $accountId, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('etag: $etag')
          ..write(')'))
        .toString();
  }
}

class $ProviderSearchCacheEntriesTable extends ProviderSearchCacheEntries
    with TableInfo<$ProviderSearchCacheEntriesTable, ProviderSearchCacheEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProviderSearchCacheEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _queryKeyMeta = const VerificationMeta(
    'queryKey',
  );
  @override
  late final GeneratedColumn<String> queryKey = GeneratedColumn<String>(
    'query_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerIdMeta = const VerificationMeta(
    'providerId',
  );
  @override
  late final GeneratedColumn<String> providerId = GeneratedColumn<String>(
    'provider_id',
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
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    queryKey,
    providerId,
    payloadJson,
    sortOrder,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'provider_search_cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProviderSearchCacheEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('query_key')) {
      context.handle(
        _queryKeyMeta,
        queryKey.isAcceptableOrUnknown(data['query_key']!, _queryKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_queryKeyMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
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
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProviderSearchCacheEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProviderSearchCacheEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      queryKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query_key'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $ProviderSearchCacheEntriesTable createAlias(String alias) {
    return $ProviderSearchCacheEntriesTable(attachedDatabase, alias);
  }
}

class ProviderSearchCacheEntry extends DataClass
    implements Insertable<ProviderSearchCacheEntry> {
  final int id;
  final String queryKey;
  final String providerId;
  final String payloadJson;
  final int sortOrder;
  final DateTime cachedAt;
  const ProviderSearchCacheEntry({
    required this.id,
    required this.queryKey,
    required this.providerId,
    required this.payloadJson,
    required this.sortOrder,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['query_key'] = Variable<String>(queryKey);
    map['provider_id'] = Variable<String>(providerId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['sort_order'] = Variable<int>(sortOrder);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  ProviderSearchCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return ProviderSearchCacheEntriesCompanion(
      id: Value(id),
      queryKey: Value(queryKey),
      providerId: Value(providerId),
      payloadJson: Value(payloadJson),
      sortOrder: Value(sortOrder),
      cachedAt: Value(cachedAt),
    );
  }

  factory ProviderSearchCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProviderSearchCacheEntry(
      id: serializer.fromJson<int>(json['id']),
      queryKey: serializer.fromJson<String>(json['queryKey']),
      providerId: serializer.fromJson<String>(json['providerId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'queryKey': serializer.toJson<String>(queryKey),
      'providerId': serializer.toJson<String>(providerId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  ProviderSearchCacheEntry copyWith({
    int? id,
    String? queryKey,
    String? providerId,
    String? payloadJson,
    int? sortOrder,
    DateTime? cachedAt,
  }) => ProviderSearchCacheEntry(
    id: id ?? this.id,
    queryKey: queryKey ?? this.queryKey,
    providerId: providerId ?? this.providerId,
    payloadJson: payloadJson ?? this.payloadJson,
    sortOrder: sortOrder ?? this.sortOrder,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  ProviderSearchCacheEntry copyWithCompanion(
    ProviderSearchCacheEntriesCompanion data,
  ) {
    return ProviderSearchCacheEntry(
      id: data.id.present ? data.id.value : this.id,
      queryKey: data.queryKey.present ? data.queryKey.value : this.queryKey,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProviderSearchCacheEntry(')
          ..write('id: $id, ')
          ..write('queryKey: $queryKey, ')
          ..write('providerId: $providerId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, queryKey, providerId, payloadJson, sortOrder, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProviderSearchCacheEntry &&
          other.id == this.id &&
          other.queryKey == this.queryKey &&
          other.providerId == this.providerId &&
          other.payloadJson == this.payloadJson &&
          other.sortOrder == this.sortOrder &&
          other.cachedAt == this.cachedAt);
}

class ProviderSearchCacheEntriesCompanion
    extends UpdateCompanion<ProviderSearchCacheEntry> {
  final Value<int> id;
  final Value<String> queryKey;
  final Value<String> providerId;
  final Value<String> payloadJson;
  final Value<int> sortOrder;
  final Value<DateTime> cachedAt;
  const ProviderSearchCacheEntriesCompanion({
    this.id = const Value.absent(),
    this.queryKey = const Value.absent(),
    this.providerId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.cachedAt = const Value.absent(),
  });
  ProviderSearchCacheEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String queryKey,
    required String providerId,
    required String payloadJson,
    this.sortOrder = const Value.absent(),
    required DateTime cachedAt,
  }) : queryKey = Value(queryKey),
       providerId = Value(providerId),
       payloadJson = Value(payloadJson),
       cachedAt = Value(cachedAt);
  static Insertable<ProviderSearchCacheEntry> custom({
    Expression<int>? id,
    Expression<String>? queryKey,
    Expression<String>? providerId,
    Expression<String>? payloadJson,
    Expression<int>? sortOrder,
    Expression<DateTime>? cachedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (queryKey != null) 'query_key': queryKey,
      if (providerId != null) 'provider_id': providerId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (cachedAt != null) 'cached_at': cachedAt,
    });
  }

  ProviderSearchCacheEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? queryKey,
    Value<String>? providerId,
    Value<String>? payloadJson,
    Value<int>? sortOrder,
    Value<DateTime>? cachedAt,
  }) {
    return ProviderSearchCacheEntriesCompanion(
      id: id ?? this.id,
      queryKey: queryKey ?? this.queryKey,
      providerId: providerId ?? this.providerId,
      payloadJson: payloadJson ?? this.payloadJson,
      sortOrder: sortOrder ?? this.sortOrder,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (queryKey.present) {
      map['query_key'] = Variable<String>(queryKey.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<String>(providerId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProviderSearchCacheEntriesCompanion(')
          ..write('id: $id, ')
          ..write('queryKey: $queryKey, ')
          ..write('providerId: $providerId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }
}

class $ReviewCacheEntriesTable extends ReviewCacheEntries
    with TableInfo<$ReviewCacheEntriesTable, ReviewCacheEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewCacheEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _reviewIdMeta = const VerificationMeta(
    'reviewId',
  );
  @override
  late final GeneratedColumn<String> reviewId = GeneratedColumn<String>(
    'review_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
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
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reviewId,
    targetId,
    payloadJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewCacheEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('review_id')) {
      context.handle(
        _reviewIdMeta,
        reviewId.isAcceptableOrUnknown(data['review_id']!, _reviewIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reviewIdMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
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
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {reviewId},
  ];
  @override
  ReviewCacheEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewCacheEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reviewId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_id'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $ReviewCacheEntriesTable createAlias(String alias) {
    return $ReviewCacheEntriesTable(attachedDatabase, alias);
  }
}

class ReviewCacheEntry extends DataClass
    implements Insertable<ReviewCacheEntry> {
  final int id;
  final String reviewId;
  final String targetId;
  final String payloadJson;
  final DateTime cachedAt;
  const ReviewCacheEntry({
    required this.id,
    required this.reviewId,
    required this.targetId,
    required this.payloadJson,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['review_id'] = Variable<String>(reviewId);
    map['target_id'] = Variable<String>(targetId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  ReviewCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return ReviewCacheEntriesCompanion(
      id: Value(id),
      reviewId: Value(reviewId),
      targetId: Value(targetId),
      payloadJson: Value(payloadJson),
      cachedAt: Value(cachedAt),
    );
  }

  factory ReviewCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewCacheEntry(
      id: serializer.fromJson<int>(json['id']),
      reviewId: serializer.fromJson<String>(json['reviewId']),
      targetId: serializer.fromJson<String>(json['targetId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reviewId': serializer.toJson<String>(reviewId),
      'targetId': serializer.toJson<String>(targetId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  ReviewCacheEntry copyWith({
    int? id,
    String? reviewId,
    String? targetId,
    String? payloadJson,
    DateTime? cachedAt,
  }) => ReviewCacheEntry(
    id: id ?? this.id,
    reviewId: reviewId ?? this.reviewId,
    targetId: targetId ?? this.targetId,
    payloadJson: payloadJson ?? this.payloadJson,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  ReviewCacheEntry copyWithCompanion(ReviewCacheEntriesCompanion data) {
    return ReviewCacheEntry(
      id: data.id.present ? data.id.value : this.id,
      reviewId: data.reviewId.present ? data.reviewId.value : this.reviewId,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewCacheEntry(')
          ..write('id: $id, ')
          ..write('reviewId: $reviewId, ')
          ..write('targetId: $targetId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, reviewId, targetId, payloadJson, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewCacheEntry &&
          other.id == this.id &&
          other.reviewId == this.reviewId &&
          other.targetId == this.targetId &&
          other.payloadJson == this.payloadJson &&
          other.cachedAt == this.cachedAt);
}

class ReviewCacheEntriesCompanion extends UpdateCompanion<ReviewCacheEntry> {
  final Value<int> id;
  final Value<String> reviewId;
  final Value<String> targetId;
  final Value<String> payloadJson;
  final Value<DateTime> cachedAt;
  const ReviewCacheEntriesCompanion({
    this.id = const Value.absent(),
    this.reviewId = const Value.absent(),
    this.targetId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
  });
  ReviewCacheEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String reviewId,
    required String targetId,
    required String payloadJson,
    required DateTime cachedAt,
  }) : reviewId = Value(reviewId),
       targetId = Value(targetId),
       payloadJson = Value(payloadJson),
       cachedAt = Value(cachedAt);
  static Insertable<ReviewCacheEntry> custom({
    Expression<int>? id,
    Expression<String>? reviewId,
    Expression<String>? targetId,
    Expression<String>? payloadJson,
    Expression<DateTime>? cachedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reviewId != null) 'review_id': reviewId,
      if (targetId != null) 'target_id': targetId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (cachedAt != null) 'cached_at': cachedAt,
    });
  }

  ReviewCacheEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? reviewId,
    Value<String>? targetId,
    Value<String>? payloadJson,
    Value<DateTime>? cachedAt,
  }) {
    return ReviewCacheEntriesCompanion(
      id: id ?? this.id,
      reviewId: reviewId ?? this.reviewId,
      targetId: targetId ?? this.targetId,
      payloadJson: payloadJson ?? this.payloadJson,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reviewId.present) {
      map['review_id'] = Variable<String>(reviewId.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewCacheEntriesCompanion(')
          ..write('id: $id, ')
          ..write('reviewId: $reviewId, ')
          ..write('targetId: $targetId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }
}

class $BookingSnapshotEntriesTable extends BookingSnapshotEntries
    with TableInfo<$BookingSnapshotEntriesTable, BookingSnapshotEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookingSnapshotEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookingIdMeta = const VerificationMeta(
    'bookingId',
  );
  @override
  late final GeneratedColumn<String> bookingId = GeneratedColumn<String>(
    'booking_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusSnapshotMeta = const VerificationMeta(
    'statusSnapshot',
  );
  @override
  late final GeneratedColumn<String> statusSnapshot = GeneratedColumn<String>(
    'status_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedVersionMeta = const VerificationMeta(
    'expectedVersion',
  );
  @override
  late final GeneratedColumn<int> expectedVersion = GeneratedColumn<int>(
    'expected_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    bookingId,
    statusSnapshot,
    expectedVersion,
    payloadJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'booking_snapshot_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookingSnapshotEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('booking_id')) {
      context.handle(
        _bookingIdMeta,
        bookingId.isAcceptableOrUnknown(data['booking_id']!, _bookingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookingIdMeta);
    }
    if (data.containsKey('status_snapshot')) {
      context.handle(
        _statusSnapshotMeta,
        statusSnapshot.isAcceptableOrUnknown(
          data['status_snapshot']!,
          _statusSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_statusSnapshotMeta);
    }
    if (data.containsKey('expected_version')) {
      context.handle(
        _expectedVersionMeta,
        expectedVersion.isAcceptableOrUnknown(
          data['expected_version']!,
          _expectedVersionMeta,
        ),
      );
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
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId, bookingId},
  ];
  @override
  BookingSnapshotEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookingSnapshotEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      bookingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}booking_id'],
      )!,
      statusSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_snapshot'],
      )!,
      expectedVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_version'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $BookingSnapshotEntriesTable createAlias(String alias) {
    return $BookingSnapshotEntriesTable(attachedDatabase, alias);
  }
}

class BookingSnapshotEntry extends DataClass
    implements Insertable<BookingSnapshotEntry> {
  final int id;
  final String accountId;
  final String bookingId;
  final String statusSnapshot;
  final int expectedVersion;
  final String payloadJson;
  final DateTime cachedAt;
  const BookingSnapshotEntry({
    required this.id,
    required this.accountId,
    required this.bookingId,
    required this.statusSnapshot,
    required this.expectedVersion,
    required this.payloadJson,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<String>(accountId);
    map['booking_id'] = Variable<String>(bookingId);
    map['status_snapshot'] = Variable<String>(statusSnapshot);
    map['expected_version'] = Variable<int>(expectedVersion);
    map['payload_json'] = Variable<String>(payloadJson);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  BookingSnapshotEntriesCompanion toCompanion(bool nullToAbsent) {
    return BookingSnapshotEntriesCompanion(
      id: Value(id),
      accountId: Value(accountId),
      bookingId: Value(bookingId),
      statusSnapshot: Value(statusSnapshot),
      expectedVersion: Value(expectedVersion),
      payloadJson: Value(payloadJson),
      cachedAt: Value(cachedAt),
    );
  }

  factory BookingSnapshotEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookingSnapshotEntry(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      bookingId: serializer.fromJson<String>(json['bookingId']),
      statusSnapshot: serializer.fromJson<String>(json['statusSnapshot']),
      expectedVersion: serializer.fromJson<int>(json['expectedVersion']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<String>(accountId),
      'bookingId': serializer.toJson<String>(bookingId),
      'statusSnapshot': serializer.toJson<String>(statusSnapshot),
      'expectedVersion': serializer.toJson<int>(expectedVersion),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  BookingSnapshotEntry copyWith({
    int? id,
    String? accountId,
    String? bookingId,
    String? statusSnapshot,
    int? expectedVersion,
    String? payloadJson,
    DateTime? cachedAt,
  }) => BookingSnapshotEntry(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    bookingId: bookingId ?? this.bookingId,
    statusSnapshot: statusSnapshot ?? this.statusSnapshot,
    expectedVersion: expectedVersion ?? this.expectedVersion,
    payloadJson: payloadJson ?? this.payloadJson,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  BookingSnapshotEntry copyWithCompanion(BookingSnapshotEntriesCompanion data) {
    return BookingSnapshotEntry(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      bookingId: data.bookingId.present ? data.bookingId.value : this.bookingId,
      statusSnapshot: data.statusSnapshot.present
          ? data.statusSnapshot.value
          : this.statusSnapshot,
      expectedVersion: data.expectedVersion.present
          ? data.expectedVersion.value
          : this.expectedVersion,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookingSnapshotEntry(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('bookingId: $bookingId, ')
          ..write('statusSnapshot: $statusSnapshot, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    bookingId,
    statusSnapshot,
    expectedVersion,
    payloadJson,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookingSnapshotEntry &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.bookingId == this.bookingId &&
          other.statusSnapshot == this.statusSnapshot &&
          other.expectedVersion == this.expectedVersion &&
          other.payloadJson == this.payloadJson &&
          other.cachedAt == this.cachedAt);
}

class BookingSnapshotEntriesCompanion
    extends UpdateCompanion<BookingSnapshotEntry> {
  final Value<int> id;
  final Value<String> accountId;
  final Value<String> bookingId;
  final Value<String> statusSnapshot;
  final Value<int> expectedVersion;
  final Value<String> payloadJson;
  final Value<DateTime> cachedAt;
  const BookingSnapshotEntriesCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.bookingId = const Value.absent(),
    this.statusSnapshot = const Value.absent(),
    this.expectedVersion = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
  });
  BookingSnapshotEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String accountId,
    required String bookingId,
    required String statusSnapshot,
    this.expectedVersion = const Value.absent(),
    required String payloadJson,
    required DateTime cachedAt,
  }) : accountId = Value(accountId),
       bookingId = Value(bookingId),
       statusSnapshot = Value(statusSnapshot),
       payloadJson = Value(payloadJson),
       cachedAt = Value(cachedAt);
  static Insertable<BookingSnapshotEntry> custom({
    Expression<int>? id,
    Expression<String>? accountId,
    Expression<String>? bookingId,
    Expression<String>? statusSnapshot,
    Expression<int>? expectedVersion,
    Expression<String>? payloadJson,
    Expression<DateTime>? cachedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (bookingId != null) 'booking_id': bookingId,
      if (statusSnapshot != null) 'status_snapshot': statusSnapshot,
      if (expectedVersion != null) 'expected_version': expectedVersion,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (cachedAt != null) 'cached_at': cachedAt,
    });
  }

  BookingSnapshotEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? accountId,
    Value<String>? bookingId,
    Value<String>? statusSnapshot,
    Value<int>? expectedVersion,
    Value<String>? payloadJson,
    Value<DateTime>? cachedAt,
  }) {
    return BookingSnapshotEntriesCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      bookingId: bookingId ?? this.bookingId,
      statusSnapshot: statusSnapshot ?? this.statusSnapshot,
      expectedVersion: expectedVersion ?? this.expectedVersion,
      payloadJson: payloadJson ?? this.payloadJson,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (bookingId.present) {
      map['booking_id'] = Variable<String>(bookingId.value);
    }
    if (statusSnapshot.present) {
      map['status_snapshot'] = Variable<String>(statusSnapshot.value);
    }
    if (expectedVersion.present) {
      map['expected_version'] = Variable<int>(expectedVersion.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookingSnapshotEntriesCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('bookingId: $bookingId, ')
          ..write('statusSnapshot: $statusSnapshot, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }
}

class $AccountProfileCacheEntriesTable extends AccountProfileCacheEntries
    with TableInfo<$AccountProfileCacheEntriesTable, AccountProfileCacheEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountProfileCacheEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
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
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    role,
    payloadJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_profile_cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountProfileCacheEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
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
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId},
  ];
  @override
  AccountProfileCacheEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountProfileCacheEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $AccountProfileCacheEntriesTable createAlias(String alias) {
    return $AccountProfileCacheEntriesTable(attachedDatabase, alias);
  }
}

class AccountProfileCacheEntry extends DataClass
    implements Insertable<AccountProfileCacheEntry> {
  final int id;
  final String accountId;
  final String role;
  final String payloadJson;
  final DateTime cachedAt;
  const AccountProfileCacheEntry({
    required this.id,
    required this.accountId,
    required this.role,
    required this.payloadJson,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<String>(accountId);
    map['role'] = Variable<String>(role);
    map['payload_json'] = Variable<String>(payloadJson);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  AccountProfileCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return AccountProfileCacheEntriesCompanion(
      id: Value(id),
      accountId: Value(accountId),
      role: Value(role),
      payloadJson: Value(payloadJson),
      cachedAt: Value(cachedAt),
    );
  }

  factory AccountProfileCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountProfileCacheEntry(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      role: serializer.fromJson<String>(json['role']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<String>(accountId),
      'role': serializer.toJson<String>(role),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  AccountProfileCacheEntry copyWith({
    int? id,
    String? accountId,
    String? role,
    String? payloadJson,
    DateTime? cachedAt,
  }) => AccountProfileCacheEntry(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    role: role ?? this.role,
    payloadJson: payloadJson ?? this.payloadJson,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  AccountProfileCacheEntry copyWithCompanion(
    AccountProfileCacheEntriesCompanion data,
  ) {
    return AccountProfileCacheEntry(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      role: data.role.present ? data.role.value : this.role,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountProfileCacheEntry(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, accountId, role, payloadJson, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountProfileCacheEntry &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.role == this.role &&
          other.payloadJson == this.payloadJson &&
          other.cachedAt == this.cachedAt);
}

class AccountProfileCacheEntriesCompanion
    extends UpdateCompanion<AccountProfileCacheEntry> {
  final Value<int> id;
  final Value<String> accountId;
  final Value<String> role;
  final Value<String> payloadJson;
  final Value<DateTime> cachedAt;
  const AccountProfileCacheEntriesCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.role = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
  });
  AccountProfileCacheEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String accountId,
    required String role,
    required String payloadJson,
    required DateTime cachedAt,
  }) : accountId = Value(accountId),
       role = Value(role),
       payloadJson = Value(payloadJson),
       cachedAt = Value(cachedAt);
  static Insertable<AccountProfileCacheEntry> custom({
    Expression<int>? id,
    Expression<String>? accountId,
    Expression<String>? role,
    Expression<String>? payloadJson,
    Expression<DateTime>? cachedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (role != null) 'role': role,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (cachedAt != null) 'cached_at': cachedAt,
    });
  }

  AccountProfileCacheEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? accountId,
    Value<String>? role,
    Value<String>? payloadJson,
    Value<DateTime>? cachedAt,
  }) {
    return AccountProfileCacheEntriesCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      role: role ?? this.role,
      payloadJson: payloadJson ?? this.payloadJson,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountProfileCacheEntriesCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }
}

class $DraftEntriesTable extends DraftEntries
    with TableInfo<$DraftEntriesTable, DraftEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftTypeMeta = const VerificationMeta(
    'draftType',
  );
  @override
  late final GeneratedColumn<String> draftType = GeneratedColumn<String>(
    'draft_type',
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
  static const VerificationMeta _isDirtyMeta = const VerificationMeta(
    'isDirty',
  );
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
    'is_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dirty" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    draftId,
    accountId,
    draftType,
    payloadJson,
    isDirty,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('draft_type')) {
      context.handle(
        _draftTypeMeta,
        draftType.isAcceptableOrUnknown(data['draft_type']!, _draftTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_draftTypeMeta);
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
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId, draftId},
  ];
  @override
  DraftEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      draftType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DraftEntriesTable createAlias(String alias) {
    return $DraftEntriesTable(attachedDatabase, alias);
  }
}

class DraftEntry extends DataClass implements Insertable<DraftEntry> {
  final int id;
  final String draftId;
  final String accountId;
  final String draftType;
  final String payloadJson;
  final bool isDirty;
  final DateTime updatedAt;
  const DraftEntry({
    required this.id,
    required this.draftId,
    required this.accountId,
    required this.draftType,
    required this.payloadJson,
    required this.isDirty,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['draft_id'] = Variable<String>(draftId);
    map['account_id'] = Variable<String>(accountId);
    map['draft_type'] = Variable<String>(draftType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['is_dirty'] = Variable<bool>(isDirty);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DraftEntriesCompanion toCompanion(bool nullToAbsent) {
    return DraftEntriesCompanion(
      id: Value(id),
      draftId: Value(draftId),
      accountId: Value(accountId),
      draftType: Value(draftType),
      payloadJson: Value(payloadJson),
      isDirty: Value(isDirty),
      updatedAt: Value(updatedAt),
    );
  }

  factory DraftEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftEntry(
      id: serializer.fromJson<int>(json['id']),
      draftId: serializer.fromJson<String>(json['draftId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      draftType: serializer.fromJson<String>(json['draftType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'draftId': serializer.toJson<String>(draftId),
      'accountId': serializer.toJson<String>(accountId),
      'draftType': serializer.toJson<String>(draftType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'isDirty': serializer.toJson<bool>(isDirty),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DraftEntry copyWith({
    int? id,
    String? draftId,
    String? accountId,
    String? draftType,
    String? payloadJson,
    bool? isDirty,
    DateTime? updatedAt,
  }) => DraftEntry(
    id: id ?? this.id,
    draftId: draftId ?? this.draftId,
    accountId: accountId ?? this.accountId,
    draftType: draftType ?? this.draftType,
    payloadJson: payloadJson ?? this.payloadJson,
    isDirty: isDirty ?? this.isDirty,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DraftEntry copyWithCompanion(DraftEntriesCompanion data) {
    return DraftEntry(
      id: data.id.present ? data.id.value : this.id,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      draftType: data.draftType.present ? data.draftType.value : this.draftType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftEntry(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('accountId: $accountId, ')
          ..write('draftType: $draftType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('isDirty: $isDirty, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    draftId,
    accountId,
    draftType,
    payloadJson,
    isDirty,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftEntry &&
          other.id == this.id &&
          other.draftId == this.draftId &&
          other.accountId == this.accountId &&
          other.draftType == this.draftType &&
          other.payloadJson == this.payloadJson &&
          other.isDirty == this.isDirty &&
          other.updatedAt == this.updatedAt);
}

class DraftEntriesCompanion extends UpdateCompanion<DraftEntry> {
  final Value<int> id;
  final Value<String> draftId;
  final Value<String> accountId;
  final Value<String> draftType;
  final Value<String> payloadJson;
  final Value<bool> isDirty;
  final Value<DateTime> updatedAt;
  const DraftEntriesCompanion({
    this.id = const Value.absent(),
    this.draftId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.draftType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DraftEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String draftId,
    required String accountId,
    required String draftType,
    required String payloadJson,
    this.isDirty = const Value.absent(),
    required DateTime updatedAt,
  }) : draftId = Value(draftId),
       accountId = Value(accountId),
       draftType = Value(draftType),
       payloadJson = Value(payloadJson),
       updatedAt = Value(updatedAt);
  static Insertable<DraftEntry> custom({
    Expression<int>? id,
    Expression<String>? draftId,
    Expression<String>? accountId,
    Expression<String>? draftType,
    Expression<String>? payloadJson,
    Expression<bool>? isDirty,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (draftId != null) 'draft_id': draftId,
      if (accountId != null) 'account_id': accountId,
      if (draftType != null) 'draft_type': draftType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (isDirty != null) 'is_dirty': isDirty,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DraftEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? draftId,
    Value<String>? accountId,
    Value<String>? draftType,
    Value<String>? payloadJson,
    Value<bool>? isDirty,
    Value<DateTime>? updatedAt,
  }) {
    return DraftEntriesCompanion(
      id: id ?? this.id,
      draftId: draftId ?? this.draftId,
      accountId: accountId ?? this.accountId,
      draftType: draftType ?? this.draftType,
      payloadJson: payloadJson ?? this.payloadJson,
      isDirty: isDirty ?? this.isDirty,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (draftType.present) {
      map['draft_type'] = Variable<String>(draftType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftEntriesCompanion(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('accountId: $accountId, ')
          ..write('draftType: $draftType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('isDirty: $isDirty, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DraftMediaEntriesTable extends DraftMediaEntries
    with TableInfo<$DraftMediaEntriesTable, DraftMediaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftMediaEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _encryptedFilePathMeta = const VerificationMeta(
    'encryptedFilePath',
  );
  @override
  late final GeneratedColumn<String> encryptedFilePath =
      GeneratedColumn<String>(
        'encrypted_file_path',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
    id,
    mediaId,
    draftId,
    accountId,
    encryptedFilePath,
    mimeType,
    sizeBytes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft_media_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftMediaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('encrypted_file_path')) {
      context.handle(
        _encryptedFilePathMeta,
        encryptedFilePath.isAcceptableOrUnknown(
          data['encrypted_file_path']!,
          _encryptedFilePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptedFilePathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId, mediaId},
  ];
  @override
  DraftMediaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftMediaEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      encryptedFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encrypted_file_path'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DraftMediaEntriesTable createAlias(String alias) {
    return $DraftMediaEntriesTable(attachedDatabase, alias);
  }
}

class DraftMediaEntry extends DataClass implements Insertable<DraftMediaEntry> {
  final int id;
  final String mediaId;
  final String draftId;
  final String accountId;
  final String encryptedFilePath;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;
  const DraftMediaEntry({
    required this.id,
    required this.mediaId,
    required this.draftId,
    required this.accountId,
    required this.encryptedFilePath,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_id'] = Variable<String>(mediaId);
    map['draft_id'] = Variable<String>(draftId);
    map['account_id'] = Variable<String>(accountId);
    map['encrypted_file_path'] = Variable<String>(encryptedFilePath);
    map['mime_type'] = Variable<String>(mimeType);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DraftMediaEntriesCompanion toCompanion(bool nullToAbsent) {
    return DraftMediaEntriesCompanion(
      id: Value(id),
      mediaId: Value(mediaId),
      draftId: Value(draftId),
      accountId: Value(accountId),
      encryptedFilePath: Value(encryptedFilePath),
      mimeType: Value(mimeType),
      sizeBytes: Value(sizeBytes),
      createdAt: Value(createdAt),
    );
  }

  factory DraftMediaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftMediaEntry(
      id: serializer.fromJson<int>(json['id']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      draftId: serializer.fromJson<String>(json['draftId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      encryptedFilePath: serializer.fromJson<String>(json['encryptedFilePath']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaId': serializer.toJson<String>(mediaId),
      'draftId': serializer.toJson<String>(draftId),
      'accountId': serializer.toJson<String>(accountId),
      'encryptedFilePath': serializer.toJson<String>(encryptedFilePath),
      'mimeType': serializer.toJson<String>(mimeType),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DraftMediaEntry copyWith({
    int? id,
    String? mediaId,
    String? draftId,
    String? accountId,
    String? encryptedFilePath,
    String? mimeType,
    int? sizeBytes,
    DateTime? createdAt,
  }) => DraftMediaEntry(
    id: id ?? this.id,
    mediaId: mediaId ?? this.mediaId,
    draftId: draftId ?? this.draftId,
    accountId: accountId ?? this.accountId,
    encryptedFilePath: encryptedFilePath ?? this.encryptedFilePath,
    mimeType: mimeType ?? this.mimeType,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    createdAt: createdAt ?? this.createdAt,
  );
  DraftMediaEntry copyWithCompanion(DraftMediaEntriesCompanion data) {
    return DraftMediaEntry(
      id: data.id.present ? data.id.value : this.id,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      encryptedFilePath: data.encryptedFilePath.present
          ? data.encryptedFilePath.value
          : this.encryptedFilePath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftMediaEntry(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('draftId: $draftId, ')
          ..write('accountId: $accountId, ')
          ..write('encryptedFilePath: $encryptedFilePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaId,
    draftId,
    accountId,
    encryptedFilePath,
    mimeType,
    sizeBytes,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftMediaEntry &&
          other.id == this.id &&
          other.mediaId == this.mediaId &&
          other.draftId == this.draftId &&
          other.accountId == this.accountId &&
          other.encryptedFilePath == this.encryptedFilePath &&
          other.mimeType == this.mimeType &&
          other.sizeBytes == this.sizeBytes &&
          other.createdAt == this.createdAt);
}

class DraftMediaEntriesCompanion extends UpdateCompanion<DraftMediaEntry> {
  final Value<int> id;
  final Value<String> mediaId;
  final Value<String> draftId;
  final Value<String> accountId;
  final Value<String> encryptedFilePath;
  final Value<String> mimeType;
  final Value<int> sizeBytes;
  final Value<DateTime> createdAt;
  const DraftMediaEntriesCompanion({
    this.id = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.draftId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.encryptedFilePath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DraftMediaEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String mediaId,
    required String draftId,
    required String accountId,
    required String encryptedFilePath,
    required String mimeType,
    required int sizeBytes,
    required DateTime createdAt,
  }) : mediaId = Value(mediaId),
       draftId = Value(draftId),
       accountId = Value(accountId),
       encryptedFilePath = Value(encryptedFilePath),
       mimeType = Value(mimeType),
       sizeBytes = Value(sizeBytes),
       createdAt = Value(createdAt);
  static Insertable<DraftMediaEntry> custom({
    Expression<int>? id,
    Expression<String>? mediaId,
    Expression<String>? draftId,
    Expression<String>? accountId,
    Expression<String>? encryptedFilePath,
    Expression<String>? mimeType,
    Expression<int>? sizeBytes,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaId != null) 'media_id': mediaId,
      if (draftId != null) 'draft_id': draftId,
      if (accountId != null) 'account_id': accountId,
      if (encryptedFilePath != null) 'encrypted_file_path': encryptedFilePath,
      if (mimeType != null) 'mime_type': mimeType,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DraftMediaEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaId,
    Value<String>? draftId,
    Value<String>? accountId,
    Value<String>? encryptedFilePath,
    Value<String>? mimeType,
    Value<int>? sizeBytes,
    Value<DateTime>? createdAt,
  }) {
    return DraftMediaEntriesCompanion(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      draftId: draftId ?? this.draftId,
      accountId: accountId ?? this.accountId,
      encryptedFilePath: encryptedFilePath ?? this.encryptedFilePath,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (encryptedFilePath.present) {
      map['encrypted_file_path'] = Variable<String>(encryptedFilePath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftMediaEntriesCompanion(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('draftId: $draftId, ')
          ..write('accountId: $accountId, ')
          ..write('encryptedFilePath: $encryptedFilePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CacheMetadataEntriesTable cacheMetadataEntries =
      $CacheMetadataEntriesTable(this);
  late final $ProviderSearchCacheEntriesTable providerSearchCacheEntries =
      $ProviderSearchCacheEntriesTable(this);
  late final $ReviewCacheEntriesTable reviewCacheEntries =
      $ReviewCacheEntriesTable(this);
  late final $BookingSnapshotEntriesTable bookingSnapshotEntries =
      $BookingSnapshotEntriesTable(this);
  late final $AccountProfileCacheEntriesTable accountProfileCacheEntries =
      $AccountProfileCacheEntriesTable(this);
  late final $DraftEntriesTable draftEntries = $DraftEntriesTable(this);
  late final $DraftMediaEntriesTable draftMediaEntries =
      $DraftMediaEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cacheMetadataEntries,
    providerSearchCacheEntries,
    reviewCacheEntries,
    bookingSnapshotEntries,
    accountProfileCacheEntries,
    draftEntries,
    draftMediaEntries,
  ];
}

typedef $$CacheMetadataEntriesTableCreateCompanionBuilder =
    CacheMetadataEntriesCompanion Function({
      Value<int> id,
      required String cacheKey,
      Value<String?> accountId,
      required DateTime fetchedAt,
      Value<DateTime?> expiresAt,
      Value<String?> etag,
    });
typedef $$CacheMetadataEntriesTableUpdateCompanionBuilder =
    CacheMetadataEntriesCompanion Function({
      Value<int> id,
      Value<String> cacheKey,
      Value<String?> accountId,
      Value<DateTime> fetchedAt,
      Value<DateTime?> expiresAt,
      Value<String?> etag,
    });

class $$CacheMetadataEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CacheMetadataEntriesTable> {
  $$CacheMetadataEntriesTableFilterComposer({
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

  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CacheMetadataEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CacheMetadataEntriesTable> {
  $$CacheMetadataEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CacheMetadataEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CacheMetadataEntriesTable> {
  $$CacheMetadataEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);
}

class $$CacheMetadataEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CacheMetadataEntriesTable,
          CacheMetadataEntry,
          $$CacheMetadataEntriesTableFilterComposer,
          $$CacheMetadataEntriesTableOrderingComposer,
          $$CacheMetadataEntriesTableAnnotationComposer,
          $$CacheMetadataEntriesTableCreateCompanionBuilder,
          $$CacheMetadataEntriesTableUpdateCompanionBuilder,
          (
            CacheMetadataEntry,
            BaseReferences<
              _$AppDatabase,
              $CacheMetadataEntriesTable,
              CacheMetadataEntry
            >,
          ),
          CacheMetadataEntry,
          PrefetchHooks Function()
        > {
  $$CacheMetadataEntriesTableTableManager(
    _$AppDatabase db,
    $CacheMetadataEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheMetadataEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheMetadataEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CacheMetadataEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> cacheKey = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> etag = const Value.absent(),
              }) => CacheMetadataEntriesCompanion(
                id: id,
                cacheKey: cacheKey,
                accountId: accountId,
                fetchedAt: fetchedAt,
                expiresAt: expiresAt,
                etag: etag,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String cacheKey,
                Value<String?> accountId = const Value.absent(),
                required DateTime fetchedAt,
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> etag = const Value.absent(),
              }) => CacheMetadataEntriesCompanion.insert(
                id: id,
                cacheKey: cacheKey,
                accountId: accountId,
                fetchedAt: fetchedAt,
                expiresAt: expiresAt,
                etag: etag,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CacheMetadataEntriesTable, CacheMetadataEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CacheMetadataEntriesTable,
                    CacheMetadataEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CacheMetadataEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CacheMetadataEntriesTable,
      CacheMetadataEntry,
      $$CacheMetadataEntriesTableFilterComposer,
      $$CacheMetadataEntriesTableOrderingComposer,
      $$CacheMetadataEntriesTableAnnotationComposer,
      $$CacheMetadataEntriesTableCreateCompanionBuilder,
      $$CacheMetadataEntriesTableUpdateCompanionBuilder,
      (
        CacheMetadataEntry,
        BaseReferences<
          _$AppDatabase,
          $CacheMetadataEntriesTable,
          CacheMetadataEntry
        >,
      ),
      CacheMetadataEntry,
      PrefetchHooks Function()
    >;
typedef $$ProviderSearchCacheEntriesTableCreateCompanionBuilder =
    ProviderSearchCacheEntriesCompanion Function({
      Value<int> id,
      required String queryKey,
      required String providerId,
      required String payloadJson,
      Value<int> sortOrder,
      required DateTime cachedAt,
    });
typedef $$ProviderSearchCacheEntriesTableUpdateCompanionBuilder =
    ProviderSearchCacheEntriesCompanion Function({
      Value<int> id,
      Value<String> queryKey,
      Value<String> providerId,
      Value<String> payloadJson,
      Value<int> sortOrder,
      Value<DateTime> cachedAt,
    });

class $$ProviderSearchCacheEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $ProviderSearchCacheEntriesTable> {
  $$ProviderSearchCacheEntriesTableFilterComposer({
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

  ColumnFilters<String> get queryKey => $composableBuilder(
    column: $table.queryKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProviderSearchCacheEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProviderSearchCacheEntriesTable> {
  $$ProviderSearchCacheEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get queryKey => $composableBuilder(
    column: $table.queryKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProviderSearchCacheEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProviderSearchCacheEntriesTable> {
  $$ProviderSearchCacheEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get queryKey =>
      $composableBuilder(column: $table.queryKey, builder: (column) => column);

  GeneratedColumn<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$ProviderSearchCacheEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProviderSearchCacheEntriesTable,
          ProviderSearchCacheEntry,
          $$ProviderSearchCacheEntriesTableFilterComposer,
          $$ProviderSearchCacheEntriesTableOrderingComposer,
          $$ProviderSearchCacheEntriesTableAnnotationComposer,
          $$ProviderSearchCacheEntriesTableCreateCompanionBuilder,
          $$ProviderSearchCacheEntriesTableUpdateCompanionBuilder,
          (
            ProviderSearchCacheEntry,
            BaseReferences<
              _$AppDatabase,
              $ProviderSearchCacheEntriesTable,
              ProviderSearchCacheEntry
            >,
          ),
          ProviderSearchCacheEntry,
          PrefetchHooks Function()
        > {
  $$ProviderSearchCacheEntriesTableTableManager(
    _$AppDatabase db,
    $ProviderSearchCacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProviderSearchCacheEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ProviderSearchCacheEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProviderSearchCacheEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> queryKey = const Value.absent(),
                Value<String> providerId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
              }) => ProviderSearchCacheEntriesCompanion(
                id: id,
                queryKey: queryKey,
                providerId: providerId,
                payloadJson: payloadJson,
                sortOrder: sortOrder,
                cachedAt: cachedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String queryKey,
                required String providerId,
                required String payloadJson,
                Value<int> sortOrder = const Value.absent(),
                required DateTime cachedAt,
              }) => ProviderSearchCacheEntriesCompanion.insert(
                id: id,
                queryKey: queryKey,
                providerId: providerId,
                payloadJson: payloadJson,
                sortOrder: sortOrder,
                cachedAt: cachedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ProviderSearchCacheEntriesTable,
                    ProviderSearchCacheEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ProviderSearchCacheEntriesTable,
                    ProviderSearchCacheEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProviderSearchCacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProviderSearchCacheEntriesTable,
      ProviderSearchCacheEntry,
      $$ProviderSearchCacheEntriesTableFilterComposer,
      $$ProviderSearchCacheEntriesTableOrderingComposer,
      $$ProviderSearchCacheEntriesTableAnnotationComposer,
      $$ProviderSearchCacheEntriesTableCreateCompanionBuilder,
      $$ProviderSearchCacheEntriesTableUpdateCompanionBuilder,
      (
        ProviderSearchCacheEntry,
        BaseReferences<
          _$AppDatabase,
          $ProviderSearchCacheEntriesTable,
          ProviderSearchCacheEntry
        >,
      ),
      ProviderSearchCacheEntry,
      PrefetchHooks Function()
    >;
typedef $$ReviewCacheEntriesTableCreateCompanionBuilder =
    ReviewCacheEntriesCompanion Function({
      Value<int> id,
      required String reviewId,
      required String targetId,
      required String payloadJson,
      required DateTime cachedAt,
    });
typedef $$ReviewCacheEntriesTableUpdateCompanionBuilder =
    ReviewCacheEntriesCompanion Function({
      Value<int> id,
      Value<String> reviewId,
      Value<String> targetId,
      Value<String> payloadJson,
      Value<DateTime> cachedAt,
    });

class $$ReviewCacheEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewCacheEntriesTable> {
  $$ReviewCacheEntriesTableFilterComposer({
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

  ColumnFilters<String> get reviewId => $composableBuilder(
    column: $table.reviewId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewCacheEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewCacheEntriesTable> {
  $$ReviewCacheEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get reviewId => $composableBuilder(
    column: $table.reviewId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewCacheEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewCacheEntriesTable> {
  $$ReviewCacheEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get reviewId =>
      $composableBuilder(column: $table.reviewId, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$ReviewCacheEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewCacheEntriesTable,
          ReviewCacheEntry,
          $$ReviewCacheEntriesTableFilterComposer,
          $$ReviewCacheEntriesTableOrderingComposer,
          $$ReviewCacheEntriesTableAnnotationComposer,
          $$ReviewCacheEntriesTableCreateCompanionBuilder,
          $$ReviewCacheEntriesTableUpdateCompanionBuilder,
          (
            ReviewCacheEntry,
            BaseReferences<
              _$AppDatabase,
              $ReviewCacheEntriesTable,
              ReviewCacheEntry
            >,
          ),
          ReviewCacheEntry,
          PrefetchHooks Function()
        > {
  $$ReviewCacheEntriesTableTableManager(
    _$AppDatabase db,
    $ReviewCacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewCacheEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewCacheEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewCacheEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> reviewId = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
              }) => ReviewCacheEntriesCompanion(
                id: id,
                reviewId: reviewId,
                targetId: targetId,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String reviewId,
                required String targetId,
                required String payloadJson,
                required DateTime cachedAt,
              }) => ReviewCacheEntriesCompanion.insert(
                id: id,
                reviewId: reviewId,
                targetId: targetId,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewCacheEntriesTable, ReviewCacheEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ReviewCacheEntriesTable,
                    ReviewCacheEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewCacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewCacheEntriesTable,
      ReviewCacheEntry,
      $$ReviewCacheEntriesTableFilterComposer,
      $$ReviewCacheEntriesTableOrderingComposer,
      $$ReviewCacheEntriesTableAnnotationComposer,
      $$ReviewCacheEntriesTableCreateCompanionBuilder,
      $$ReviewCacheEntriesTableUpdateCompanionBuilder,
      (
        ReviewCacheEntry,
        BaseReferences<
          _$AppDatabase,
          $ReviewCacheEntriesTable,
          ReviewCacheEntry
        >,
      ),
      ReviewCacheEntry,
      PrefetchHooks Function()
    >;
typedef $$BookingSnapshotEntriesTableCreateCompanionBuilder =
    BookingSnapshotEntriesCompanion Function({
      Value<int> id,
      required String accountId,
      required String bookingId,
      required String statusSnapshot,
      Value<int> expectedVersion,
      required String payloadJson,
      required DateTime cachedAt,
    });
typedef $$BookingSnapshotEntriesTableUpdateCompanionBuilder =
    BookingSnapshotEntriesCompanion Function({
      Value<int> id,
      Value<String> accountId,
      Value<String> bookingId,
      Value<String> statusSnapshot,
      Value<int> expectedVersion,
      Value<String> payloadJson,
      Value<DateTime> cachedAt,
    });

class $$BookingSnapshotEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $BookingSnapshotEntriesTable> {
  $$BookingSnapshotEntriesTableFilterComposer({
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

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookingId => $composableBuilder(
    column: $table.bookingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookingSnapshotEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $BookingSnapshotEntriesTable> {
  $$BookingSnapshotEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookingId => $composableBuilder(
    column: $table.bookingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookingSnapshotEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookingSnapshotEntriesTable> {
  $$BookingSnapshotEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get bookingId =>
      $composableBuilder(column: $table.bookingId, builder: (column) => column);

  GeneratedColumn<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$BookingSnapshotEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookingSnapshotEntriesTable,
          BookingSnapshotEntry,
          $$BookingSnapshotEntriesTableFilterComposer,
          $$BookingSnapshotEntriesTableOrderingComposer,
          $$BookingSnapshotEntriesTableAnnotationComposer,
          $$BookingSnapshotEntriesTableCreateCompanionBuilder,
          $$BookingSnapshotEntriesTableUpdateCompanionBuilder,
          (
            BookingSnapshotEntry,
            BaseReferences<
              _$AppDatabase,
              $BookingSnapshotEntriesTable,
              BookingSnapshotEntry
            >,
          ),
          BookingSnapshotEntry,
          PrefetchHooks Function()
        > {
  $$BookingSnapshotEntriesTableTableManager(
    _$AppDatabase db,
    $BookingSnapshotEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookingSnapshotEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$BookingSnapshotEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BookingSnapshotEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> bookingId = const Value.absent(),
                Value<String> statusSnapshot = const Value.absent(),
                Value<int> expectedVersion = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
              }) => BookingSnapshotEntriesCompanion(
                id: id,
                accountId: accountId,
                bookingId: bookingId,
                statusSnapshot: statusSnapshot,
                expectedVersion: expectedVersion,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String accountId,
                required String bookingId,
                required String statusSnapshot,
                Value<int> expectedVersion = const Value.absent(),
                required String payloadJson,
                required DateTime cachedAt,
              }) => BookingSnapshotEntriesCompanion.insert(
                id: id,
                accountId: accountId,
                bookingId: bookingId,
                statusSnapshot: statusSnapshot,
                expectedVersion: expectedVersion,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $BookingSnapshotEntriesTable,
                    BookingSnapshotEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BookingSnapshotEntriesTable,
                    BookingSnapshotEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookingSnapshotEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookingSnapshotEntriesTable,
      BookingSnapshotEntry,
      $$BookingSnapshotEntriesTableFilterComposer,
      $$BookingSnapshotEntriesTableOrderingComposer,
      $$BookingSnapshotEntriesTableAnnotationComposer,
      $$BookingSnapshotEntriesTableCreateCompanionBuilder,
      $$BookingSnapshotEntriesTableUpdateCompanionBuilder,
      (
        BookingSnapshotEntry,
        BaseReferences<
          _$AppDatabase,
          $BookingSnapshotEntriesTable,
          BookingSnapshotEntry
        >,
      ),
      BookingSnapshotEntry,
      PrefetchHooks Function()
    >;
typedef $$AccountProfileCacheEntriesTableCreateCompanionBuilder =
    AccountProfileCacheEntriesCompanion Function({
      Value<int> id,
      required String accountId,
      required String role,
      required String payloadJson,
      required DateTime cachedAt,
    });
typedef $$AccountProfileCacheEntriesTableUpdateCompanionBuilder =
    AccountProfileCacheEntriesCompanion Function({
      Value<int> id,
      Value<String> accountId,
      Value<String> role,
      Value<String> payloadJson,
      Value<DateTime> cachedAt,
    });

class $$AccountProfileCacheEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $AccountProfileCacheEntriesTable> {
  $$AccountProfileCacheEntriesTableFilterComposer({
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

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountProfileCacheEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountProfileCacheEntriesTable> {
  $$AccountProfileCacheEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountProfileCacheEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountProfileCacheEntriesTable> {
  $$AccountProfileCacheEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$AccountProfileCacheEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountProfileCacheEntriesTable,
          AccountProfileCacheEntry,
          $$AccountProfileCacheEntriesTableFilterComposer,
          $$AccountProfileCacheEntriesTableOrderingComposer,
          $$AccountProfileCacheEntriesTableAnnotationComposer,
          $$AccountProfileCacheEntriesTableCreateCompanionBuilder,
          $$AccountProfileCacheEntriesTableUpdateCompanionBuilder,
          (
            AccountProfileCacheEntry,
            BaseReferences<
              _$AppDatabase,
              $AccountProfileCacheEntriesTable,
              AccountProfileCacheEntry
            >,
          ),
          AccountProfileCacheEntry,
          PrefetchHooks Function()
        > {
  $$AccountProfileCacheEntriesTableTableManager(
    _$AppDatabase db,
    $AccountProfileCacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountProfileCacheEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$AccountProfileCacheEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$AccountProfileCacheEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
              }) => AccountProfileCacheEntriesCompanion(
                id: id,
                accountId: accountId,
                role: role,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String accountId,
                required String role,
                required String payloadJson,
                required DateTime cachedAt,
              }) => AccountProfileCacheEntriesCompanion.insert(
                id: id,
                accountId: accountId,
                role: role,
                payloadJson: payloadJson,
                cachedAt: cachedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $AccountProfileCacheEntriesTable,
                    AccountProfileCacheEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AccountProfileCacheEntriesTable,
                    AccountProfileCacheEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountProfileCacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountProfileCacheEntriesTable,
      AccountProfileCacheEntry,
      $$AccountProfileCacheEntriesTableFilterComposer,
      $$AccountProfileCacheEntriesTableOrderingComposer,
      $$AccountProfileCacheEntriesTableAnnotationComposer,
      $$AccountProfileCacheEntriesTableCreateCompanionBuilder,
      $$AccountProfileCacheEntriesTableUpdateCompanionBuilder,
      (
        AccountProfileCacheEntry,
        BaseReferences<
          _$AppDatabase,
          $AccountProfileCacheEntriesTable,
          AccountProfileCacheEntry
        >,
      ),
      AccountProfileCacheEntry,
      PrefetchHooks Function()
    >;
typedef $$DraftEntriesTableCreateCompanionBuilder =
    DraftEntriesCompanion Function({
      Value<int> id,
      required String draftId,
      required String accountId,
      required String draftType,
      required String payloadJson,
      Value<bool> isDirty,
      required DateTime updatedAt,
    });
typedef $$DraftEntriesTableUpdateCompanionBuilder =
    DraftEntriesCompanion Function({
      Value<int> id,
      Value<String> draftId,
      Value<String> accountId,
      Value<String> draftType,
      Value<String> payloadJson,
      Value<bool> isDirty,
      Value<DateTime> updatedAt,
    });

class $$DraftEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DraftEntriesTable> {
  $$DraftEntriesTableFilterComposer({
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

  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftType => $composableBuilder(
    column: $table.draftType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DraftEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DraftEntriesTable> {
  $$DraftEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftType => $composableBuilder(
    column: $table.draftType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DraftEntriesTable> {
  $$DraftEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get draftType =>
      $composableBuilder(column: $table.draftType, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DraftEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DraftEntriesTable,
          DraftEntry,
          $$DraftEntriesTableFilterComposer,
          $$DraftEntriesTableOrderingComposer,
          $$DraftEntriesTableAnnotationComposer,
          $$DraftEntriesTableCreateCompanionBuilder,
          $$DraftEntriesTableUpdateCompanionBuilder,
          (
            DraftEntry,
            BaseReferences<_$AppDatabase, $DraftEntriesTable, DraftEntry>,
          ),
          DraftEntry,
          PrefetchHooks Function()
        > {
  $$DraftEntriesTableTableManager(_$AppDatabase db, $DraftEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> draftType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DraftEntriesCompanion(
                id: id,
                draftId: draftId,
                accountId: accountId,
                draftType: draftType,
                payloadJson: payloadJson,
                isDirty: isDirty,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String draftId,
                required String accountId,
                required String draftType,
                required String payloadJson,
                Value<bool> isDirty = const Value.absent(),
                required DateTime updatedAt,
              }) => DraftEntriesCompanion.insert(
                id: id,
                draftId: draftId,
                accountId: accountId,
                draftType: draftType,
                payloadJson: payloadJson,
                isDirty: isDirty,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftEntriesTable, DraftEntry>(table),
                  BaseReferences<_$AppDatabase, $DraftEntriesTable, DraftEntry>(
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

typedef $$DraftEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DraftEntriesTable,
      DraftEntry,
      $$DraftEntriesTableFilterComposer,
      $$DraftEntriesTableOrderingComposer,
      $$DraftEntriesTableAnnotationComposer,
      $$DraftEntriesTableCreateCompanionBuilder,
      $$DraftEntriesTableUpdateCompanionBuilder,
      (
        DraftEntry,
        BaseReferences<_$AppDatabase, $DraftEntriesTable, DraftEntry>,
      ),
      DraftEntry,
      PrefetchHooks Function()
    >;
typedef $$DraftMediaEntriesTableCreateCompanionBuilder =
    DraftMediaEntriesCompanion Function({
      Value<int> id,
      required String mediaId,
      required String draftId,
      required String accountId,
      required String encryptedFilePath,
      required String mimeType,
      required int sizeBytes,
      required DateTime createdAt,
    });
typedef $$DraftMediaEntriesTableUpdateCompanionBuilder =
    DraftMediaEntriesCompanion Function({
      Value<int> id,
      Value<String> mediaId,
      Value<String> draftId,
      Value<String> accountId,
      Value<String> encryptedFilePath,
      Value<String> mimeType,
      Value<int> sizeBytes,
      Value<DateTime> createdAt,
    });

class $$DraftMediaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DraftMediaEntriesTable> {
  $$DraftMediaEntriesTableFilterComposer({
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

  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DraftMediaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DraftMediaEntriesTable> {
  $$DraftMediaEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftMediaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DraftMediaEntriesTable> {
  $$DraftMediaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DraftMediaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DraftMediaEntriesTable,
          DraftMediaEntry,
          $$DraftMediaEntriesTableFilterComposer,
          $$DraftMediaEntriesTableOrderingComposer,
          $$DraftMediaEntriesTableAnnotationComposer,
          $$DraftMediaEntriesTableCreateCompanionBuilder,
          $$DraftMediaEntriesTableUpdateCompanionBuilder,
          (
            DraftMediaEntry,
            BaseReferences<
              _$AppDatabase,
              $DraftMediaEntriesTable,
              DraftMediaEntry
            >,
          ),
          DraftMediaEntry,
          PrefetchHooks Function()
        > {
  $$DraftMediaEntriesTableTableManager(
    _$AppDatabase db,
    $DraftMediaEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftMediaEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftMediaEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftMediaEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> encryptedFilePath = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DraftMediaEntriesCompanion(
                id: id,
                mediaId: mediaId,
                draftId: draftId,
                accountId: accountId,
                encryptedFilePath: encryptedFilePath,
                mimeType: mimeType,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaId,
                required String draftId,
                required String accountId,
                required String encryptedFilePath,
                required String mimeType,
                required int sizeBytes,
                required DateTime createdAt,
              }) => DraftMediaEntriesCompanion.insert(
                id: id,
                mediaId: mediaId,
                draftId: draftId,
                accountId: accountId,
                encryptedFilePath: encryptedFilePath,
                mimeType: mimeType,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftMediaEntriesTable, DraftMediaEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DraftMediaEntriesTable,
                    DraftMediaEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DraftMediaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DraftMediaEntriesTable,
      DraftMediaEntry,
      $$DraftMediaEntriesTableFilterComposer,
      $$DraftMediaEntriesTableOrderingComposer,
      $$DraftMediaEntriesTableAnnotationComposer,
      $$DraftMediaEntriesTableCreateCompanionBuilder,
      $$DraftMediaEntriesTableUpdateCompanionBuilder,
      (
        DraftMediaEntry,
        BaseReferences<_$AppDatabase, $DraftMediaEntriesTable, DraftMediaEntry>,
      ),
      DraftMediaEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CacheMetadataEntriesTableTableManager get cacheMetadataEntries =>
      $$CacheMetadataEntriesTableTableManager(_db, _db.cacheMetadataEntries);
  $$ProviderSearchCacheEntriesTableTableManager
  get providerSearchCacheEntries =>
      $$ProviderSearchCacheEntriesTableTableManager(
        _db,
        _db.providerSearchCacheEntries,
      );
  $$ReviewCacheEntriesTableTableManager get reviewCacheEntries =>
      $$ReviewCacheEntriesTableTableManager(_db, _db.reviewCacheEntries);
  $$BookingSnapshotEntriesTableTableManager get bookingSnapshotEntries =>
      $$BookingSnapshotEntriesTableTableManager(
        _db,
        _db.bookingSnapshotEntries,
      );
  $$AccountProfileCacheEntriesTableTableManager
  get accountProfileCacheEntries =>
      $$AccountProfileCacheEntriesTableTableManager(
        _db,
        _db.accountProfileCacheEntries,
      );
  $$DraftEntriesTableTableManager get draftEntries =>
      $$DraftEntriesTableTableManager(_db, _db.draftEntries);
  $$DraftMediaEntriesTableTableManager get draftMediaEntries =>
      $$DraftMediaEntriesTableTableManager(_db, _db.draftMediaEntries);
}
