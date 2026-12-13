// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedProviderSummaryEntriesTable extends CachedProviderSummaryEntries
    with
        TableInfo<
          $CachedProviderSummaryEntriesTable,
          CachedProviderSummaryEntry
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedProviderSummaryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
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
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoRefMeta = const VerificationMeta(
    'photoRef',
  );
  @override
  late final GeneratedColumn<String> photoRef = GeneratedColumn<String>(
    'photo_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _governorateIdMeta = const VerificationMeta(
    'governorateId',
  );
  @override
  late final GeneratedColumn<String> governorateId = GeneratedColumn<String>(
    'governorate_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startingPricePiastresMeta =
      const VerificationMeta('startingPricePiastres');
  @override
  late final GeneratedColumn<int> startingPricePiastres = GeneratedColumn<int>(
    'starting_price_piastres',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewCountMeta = const VerificationMeta(
    'reviewCount',
  );
  @override
  late final GeneratedColumn<int> reviewCount = GeneratedColumn<int>(
    'review_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    providerId,
    displayName,
    photoRef,
    categoryId,
    governorateId,
    startingPricePiastres,
    rating,
    reviewCount,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_provider_summaries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedProviderSummaryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('photo_ref')) {
      context.handle(
        _photoRefMeta,
        photoRef.isAcceptableOrUnknown(data['photo_ref']!, _photoRefMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('governorate_id')) {
      context.handle(
        _governorateIdMeta,
        governorateId.isAcceptableOrUnknown(
          data['governorate_id']!,
          _governorateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_governorateIdMeta);
    }
    if (data.containsKey('starting_price_piastres')) {
      context.handle(
        _startingPricePiastresMeta,
        startingPricePiastres.isAcceptableOrUnknown(
          data['starting_price_piastres']!,
          _startingPricePiastresMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startingPricePiastresMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('review_count')) {
      context.handle(
        _reviewCountMeta,
        reviewCount.isAcceptableOrUnknown(
          data['review_count']!,
          _reviewCountMeta,
        ),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, providerId};
  @override
  CachedProviderSummaryEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedProviderSummaryEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      photoRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_ref'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      governorateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}governorate_id'],
      )!,
      startingPricePiastres: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starting_price_piastres'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      reviewCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}review_count'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      )!,
    );
  }

  @override
  $CachedProviderSummaryEntriesTable createAlias(String alias) {
    return $CachedProviderSummaryEntriesTable(attachedDatabase, alias);
  }
}

class CachedProviderSummaryEntry extends DataClass
    implements Insertable<CachedProviderSummaryEntry> {
  final String ownerUid;
  final String providerId;
  final String displayName;
  final String? photoRef;
  final String categoryId;
  final String governorateId;
  final int startingPricePiastres;
  final double? rating;
  final int reviewCount;
  final DateTime serverUpdatedAt;
  const CachedProviderSummaryEntry({
    required this.ownerUid,
    required this.providerId,
    required this.displayName,
    this.photoRef,
    required this.categoryId,
    required this.governorateId,
    required this.startingPricePiastres,
    this.rating,
    required this.reviewCount,
    required this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['provider_id'] = Variable<String>(providerId);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || photoRef != null) {
      map['photo_ref'] = Variable<String>(photoRef);
    }
    map['category_id'] = Variable<String>(categoryId);
    map['governorate_id'] = Variable<String>(governorateId);
    map['starting_price_piastres'] = Variable<int>(startingPricePiastres);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    map['review_count'] = Variable<int>(reviewCount);
    map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    return map;
  }

  CachedProviderSummaryEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedProviderSummaryEntriesCompanion(
      ownerUid: Value(ownerUid),
      providerId: Value(providerId),
      displayName: Value(displayName),
      photoRef: photoRef == null && nullToAbsent
          ? const Value.absent()
          : Value(photoRef),
      categoryId: Value(categoryId),
      governorateId: Value(governorateId),
      startingPricePiastres: Value(startingPricePiastres),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      reviewCount: Value(reviewCount),
      serverUpdatedAt: Value(serverUpdatedAt),
    );
  }

  factory CachedProviderSummaryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedProviderSummaryEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      providerId: serializer.fromJson<String>(json['providerId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      photoRef: serializer.fromJson<String?>(json['photoRef']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      governorateId: serializer.fromJson<String>(json['governorateId']),
      startingPricePiastres: serializer.fromJson<int>(
        json['startingPricePiastres'],
      ),
      rating: serializer.fromJson<double?>(json['rating']),
      reviewCount: serializer.fromJson<int>(json['reviewCount']),
      serverUpdatedAt: serializer.fromJson<DateTime>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'providerId': serializer.toJson<String>(providerId),
      'displayName': serializer.toJson<String>(displayName),
      'photoRef': serializer.toJson<String?>(photoRef),
      'categoryId': serializer.toJson<String>(categoryId),
      'governorateId': serializer.toJson<String>(governorateId),
      'startingPricePiastres': serializer.toJson<int>(startingPricePiastres),
      'rating': serializer.toJson<double?>(rating),
      'reviewCount': serializer.toJson<int>(reviewCount),
      'serverUpdatedAt': serializer.toJson<DateTime>(serverUpdatedAt),
    };
  }

  CachedProviderSummaryEntry copyWith({
    String? ownerUid,
    String? providerId,
    String? displayName,
    Value<String?> photoRef = const Value.absent(),
    String? categoryId,
    String? governorateId,
    int? startingPricePiastres,
    Value<double?> rating = const Value.absent(),
    int? reviewCount,
    DateTime? serverUpdatedAt,
  }) => CachedProviderSummaryEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    providerId: providerId ?? this.providerId,
    displayName: displayName ?? this.displayName,
    photoRef: photoRef.present ? photoRef.value : this.photoRef,
    categoryId: categoryId ?? this.categoryId,
    governorateId: governorateId ?? this.governorateId,
    startingPricePiastres: startingPricePiastres ?? this.startingPricePiastres,
    rating: rating.present ? rating.value : this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
  CachedProviderSummaryEntry copyWithCompanion(
    CachedProviderSummaryEntriesCompanion data,
  ) {
    return CachedProviderSummaryEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      photoRef: data.photoRef.present ? data.photoRef.value : this.photoRef,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      governorateId: data.governorateId.present
          ? data.governorateId.value
          : this.governorateId,
      startingPricePiastres: data.startingPricePiastres.present
          ? data.startingPricePiastres.value
          : this.startingPricePiastres,
      rating: data.rating.present ? data.rating.value : this.rating,
      reviewCount: data.reviewCount.present
          ? data.reviewCount.value
          : this.reviewCount,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderSummaryEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('providerId: $providerId, ')
          ..write('displayName: $displayName, ')
          ..write('photoRef: $photoRef, ')
          ..write('categoryId: $categoryId, ')
          ..write('governorateId: $governorateId, ')
          ..write('startingPricePiastres: $startingPricePiastres, ')
          ..write('rating: $rating, ')
          ..write('reviewCount: $reviewCount, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    providerId,
    displayName,
    photoRef,
    categoryId,
    governorateId,
    startingPricePiastres,
    rating,
    reviewCount,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedProviderSummaryEntry &&
          other.ownerUid == this.ownerUid &&
          other.providerId == this.providerId &&
          other.displayName == this.displayName &&
          other.photoRef == this.photoRef &&
          other.categoryId == this.categoryId &&
          other.governorateId == this.governorateId &&
          other.startingPricePiastres == this.startingPricePiastres &&
          other.rating == this.rating &&
          other.reviewCount == this.reviewCount &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class CachedProviderSummaryEntriesCompanion
    extends UpdateCompanion<CachedProviderSummaryEntry> {
  final Value<String> ownerUid;
  final Value<String> providerId;
  final Value<String> displayName;
  final Value<String?> photoRef;
  final Value<String> categoryId;
  final Value<String> governorateId;
  final Value<int> startingPricePiastres;
  final Value<double?> rating;
  final Value<int> reviewCount;
  final Value<DateTime> serverUpdatedAt;
  final Value<int> rowid;
  const CachedProviderSummaryEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.providerId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.photoRef = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.governorateId = const Value.absent(),
    this.startingPricePiastres = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewCount = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedProviderSummaryEntriesCompanion.insert({
    required String ownerUid,
    required String providerId,
    required String displayName,
    this.photoRef = const Value.absent(),
    required String categoryId,
    required String governorateId,
    required int startingPricePiastres,
    this.rating = const Value.absent(),
    this.reviewCount = const Value.absent(),
    required DateTime serverUpdatedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       providerId = Value(providerId),
       displayName = Value(displayName),
       categoryId = Value(categoryId),
       governorateId = Value(governorateId),
       startingPricePiastres = Value(startingPricePiastres),
       serverUpdatedAt = Value(serverUpdatedAt);
  static Insertable<CachedProviderSummaryEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? providerId,
    Expression<String>? displayName,
    Expression<String>? photoRef,
    Expression<String>? categoryId,
    Expression<String>? governorateId,
    Expression<int>? startingPricePiastres,
    Expression<double>? rating,
    Expression<int>? reviewCount,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (providerId != null) 'provider_id': providerId,
      if (displayName != null) 'display_name': displayName,
      if (photoRef != null) 'photo_ref': photoRef,
      if (categoryId != null) 'category_id': categoryId,
      if (governorateId != null) 'governorate_id': governorateId,
      if (startingPricePiastres != null)
        'starting_price_piastres': startingPricePiastres,
      if (rating != null) 'rating': rating,
      if (reviewCount != null) 'review_count': reviewCount,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedProviderSummaryEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? providerId,
    Value<String>? displayName,
    Value<String?>? photoRef,
    Value<String>? categoryId,
    Value<String>? governorateId,
    Value<int>? startingPricePiastres,
    Value<double?>? rating,
    Value<int>? reviewCount,
    Value<DateTime>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return CachedProviderSummaryEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      providerId: providerId ?? this.providerId,
      displayName: displayName ?? this.displayName,
      photoRef: photoRef ?? this.photoRef,
      categoryId: categoryId ?? this.categoryId,
      governorateId: governorateId ?? this.governorateId,
      startingPricePiastres:
          startingPricePiastres ?? this.startingPricePiastres,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<String>(providerId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (photoRef.present) {
      map['photo_ref'] = Variable<String>(photoRef.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (governorateId.present) {
      map['governorate_id'] = Variable<String>(governorateId.value);
    }
    if (startingPricePiastres.present) {
      map['starting_price_piastres'] = Variable<int>(
        startingPricePiastres.value,
      );
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (reviewCount.present) {
      map['review_count'] = Variable<int>(reviewCount.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderSummaryEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('providerId: $providerId, ')
          ..write('displayName: $displayName, ')
          ..write('photoRef: $photoRef, ')
          ..write('categoryId: $categoryId, ')
          ..write('governorateId: $governorateId, ')
          ..write('startingPricePiastres: $startingPricePiastres, ')
          ..write('rating: $rating, ')
          ..write('reviewCount: $reviewCount, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedSearchPageEntriesTable extends CachedSearchPageEntries
    with TableInfo<$CachedSearchPageEntriesTable, CachedSearchPageEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedSearchPageEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _pageCursorMeta = const VerificationMeta(
    'pageCursor',
  );
  @override
  late final GeneratedColumn<String> pageCursor = GeneratedColumn<String>(
    'page_cursor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _orderedProviderIdsJsonMeta =
      const VerificationMeta('orderedProviderIdsJson');
  @override
  late final GeneratedColumn<String> orderedProviderIdsJson =
      GeneratedColumn<String>(
        'ordered_provider_ids_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    queryKey,
    pageCursor,
    orderedProviderIdsJson,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_search_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedSearchPageEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('query_key')) {
      context.handle(
        _queryKeyMeta,
        queryKey.isAcceptableOrUnknown(data['query_key']!, _queryKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_queryKeyMeta);
    }
    if (data.containsKey('page_cursor')) {
      context.handle(
        _pageCursorMeta,
        pageCursor.isAcceptableOrUnknown(data['page_cursor']!, _pageCursorMeta),
      );
    }
    if (data.containsKey('ordered_provider_ids_json')) {
      context.handle(
        _orderedProviderIdsJsonMeta,
        orderedProviderIdsJson.isAcceptableOrUnknown(
          data['ordered_provider_ids_json']!,
          _orderedProviderIdsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderedProviderIdsJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, queryKey, pageCursor};
  @override
  CachedSearchPageEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedSearchPageEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      queryKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query_key'],
      )!,
      pageCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_cursor'],
      )!,
      orderedProviderIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ordered_provider_ids_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $CachedSearchPageEntriesTable createAlias(String alias) {
    return $CachedSearchPageEntriesTable(attachedDatabase, alias);
  }
}

class CachedSearchPageEntry extends DataClass
    implements Insertable<CachedSearchPageEntry> {
  final String ownerUid;
  final String queryKey;

  /// Empty string represents the first page; API cursors are opaque strings.
  final String pageCursor;
  final String orderedProviderIdsJson;
  final DateTime fetchedAt;
  const CachedSearchPageEntry({
    required this.ownerUid,
    required this.queryKey,
    required this.pageCursor,
    required this.orderedProviderIdsJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['query_key'] = Variable<String>(queryKey);
    map['page_cursor'] = Variable<String>(pageCursor);
    map['ordered_provider_ids_json'] = Variable<String>(orderedProviderIdsJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  CachedSearchPageEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedSearchPageEntriesCompanion(
      ownerUid: Value(ownerUid),
      queryKey: Value(queryKey),
      pageCursor: Value(pageCursor),
      orderedProviderIdsJson: Value(orderedProviderIdsJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory CachedSearchPageEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedSearchPageEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      queryKey: serializer.fromJson<String>(json['queryKey']),
      pageCursor: serializer.fromJson<String>(json['pageCursor']),
      orderedProviderIdsJson: serializer.fromJson<String>(
        json['orderedProviderIdsJson'],
      ),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'queryKey': serializer.toJson<String>(queryKey),
      'pageCursor': serializer.toJson<String>(pageCursor),
      'orderedProviderIdsJson': serializer.toJson<String>(
        orderedProviderIdsJson,
      ),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  CachedSearchPageEntry copyWith({
    String? ownerUid,
    String? queryKey,
    String? pageCursor,
    String? orderedProviderIdsJson,
    DateTime? fetchedAt,
  }) => CachedSearchPageEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    queryKey: queryKey ?? this.queryKey,
    pageCursor: pageCursor ?? this.pageCursor,
    orderedProviderIdsJson:
        orderedProviderIdsJson ?? this.orderedProviderIdsJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  CachedSearchPageEntry copyWithCompanion(
    CachedSearchPageEntriesCompanion data,
  ) {
    return CachedSearchPageEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      queryKey: data.queryKey.present ? data.queryKey.value : this.queryKey,
      pageCursor: data.pageCursor.present
          ? data.pageCursor.value
          : this.pageCursor,
      orderedProviderIdsJson: data.orderedProviderIdsJson.present
          ? data.orderedProviderIdsJson.value
          : this.orderedProviderIdsJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedSearchPageEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('queryKey: $queryKey, ')
          ..write('pageCursor: $pageCursor, ')
          ..write('orderedProviderIdsJson: $orderedProviderIdsJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    queryKey,
    pageCursor,
    orderedProviderIdsJson,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedSearchPageEntry &&
          other.ownerUid == this.ownerUid &&
          other.queryKey == this.queryKey &&
          other.pageCursor == this.pageCursor &&
          other.orderedProviderIdsJson == this.orderedProviderIdsJson &&
          other.fetchedAt == this.fetchedAt);
}

class CachedSearchPageEntriesCompanion
    extends UpdateCompanion<CachedSearchPageEntry> {
  final Value<String> ownerUid;
  final Value<String> queryKey;
  final Value<String> pageCursor;
  final Value<String> orderedProviderIdsJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const CachedSearchPageEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.queryKey = const Value.absent(),
    this.pageCursor = const Value.absent(),
    this.orderedProviderIdsJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedSearchPageEntriesCompanion.insert({
    required String ownerUid,
    required String queryKey,
    this.pageCursor = const Value.absent(),
    required String orderedProviderIdsJson,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       queryKey = Value(queryKey),
       orderedProviderIdsJson = Value(orderedProviderIdsJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<CachedSearchPageEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? queryKey,
    Expression<String>? pageCursor,
    Expression<String>? orderedProviderIdsJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (queryKey != null) 'query_key': queryKey,
      if (pageCursor != null) 'page_cursor': pageCursor,
      if (orderedProviderIdsJson != null)
        'ordered_provider_ids_json': orderedProviderIdsJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedSearchPageEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? queryKey,
    Value<String>? pageCursor,
    Value<String>? orderedProviderIdsJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return CachedSearchPageEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      queryKey: queryKey ?? this.queryKey,
      pageCursor: pageCursor ?? this.pageCursor,
      orderedProviderIdsJson:
          orderedProviderIdsJson ?? this.orderedProviderIdsJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (queryKey.present) {
      map['query_key'] = Variable<String>(queryKey.value);
    }
    if (pageCursor.present) {
      map['page_cursor'] = Variable<String>(pageCursor.value);
    }
    if (orderedProviderIdsJson.present) {
      map['ordered_provider_ids_json'] = Variable<String>(
        orderedProviderIdsJson.value,
      );
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedSearchPageEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('queryKey: $queryKey, ')
          ..write('pageCursor: $pageCursor, ')
          ..write('orderedProviderIdsJson: $orderedProviderIdsJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedProviderDetailEntriesTable extends CachedProviderDetailEntries
    with
        TableInfo<
          $CachedProviderDetailEntriesTable,
          CachedProviderDetailEntry
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedProviderDetailEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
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
  static const VerificationMeta _profileFieldsJsonMeta = const VerificationMeta(
    'profileFieldsJson',
  );
  @override
  late final GeneratedColumn<String> profileFieldsJson =
      GeneratedColumn<String>(
        'profile_fields_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serviceSnapshotJsonMeta =
      const VerificationMeta('serviceSnapshotJson');
  @override
  late final GeneratedColumn<String> serviceSnapshotJson =
      GeneratedColumn<String>(
        'service_snapshot_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _coverageSummaryJsonMeta =
      const VerificationMeta('coverageSummaryJson');
  @override
  late final GeneratedColumn<String> coverageSummaryJson =
      GeneratedColumn<String>(
        'coverage_summary_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _scheduleSummaryJsonMeta =
      const VerificationMeta('scheduleSummaryJson');
  @override
  late final GeneratedColumn<String> scheduleSummaryJson =
      GeneratedColumn<String>(
        'schedule_summary_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    providerId,
    profileFieldsJson,
    serviceSnapshotJson,
    coverageSummaryJson,
    scheduleSummaryJson,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_provider_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedProviderDetailEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('profile_fields_json')) {
      context.handle(
        _profileFieldsJsonMeta,
        profileFieldsJson.isAcceptableOrUnknown(
          data['profile_fields_json']!,
          _profileFieldsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_profileFieldsJsonMeta);
    }
    if (data.containsKey('service_snapshot_json')) {
      context.handle(
        _serviceSnapshotJsonMeta,
        serviceSnapshotJson.isAcceptableOrUnknown(
          data['service_snapshot_json']!,
          _serviceSnapshotJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serviceSnapshotJsonMeta);
    }
    if (data.containsKey('coverage_summary_json')) {
      context.handle(
        _coverageSummaryJsonMeta,
        coverageSummaryJson.isAcceptableOrUnknown(
          data['coverage_summary_json']!,
          _coverageSummaryJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_coverageSummaryJsonMeta);
    }
    if (data.containsKey('schedule_summary_json')) {
      context.handle(
        _scheduleSummaryJsonMeta,
        scheduleSummaryJson.isAcceptableOrUnknown(
          data['schedule_summary_json']!,
          _scheduleSummaryJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleSummaryJsonMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, providerId};
  @override
  CachedProviderDetailEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedProviderDetailEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_id'],
      )!,
      profileFieldsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_fields_json'],
      )!,
      serviceSnapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service_snapshot_json'],
      )!,
      coverageSummaryJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coverage_summary_json'],
      )!,
      scheduleSummaryJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_summary_json'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      )!,
    );
  }

  @override
  $CachedProviderDetailEntriesTable createAlias(String alias) {
    return $CachedProviderDetailEntriesTable(attachedDatabase, alias);
  }
}

class CachedProviderDetailEntry extends DataClass
    implements Insertable<CachedProviderDetailEntry> {
  final String ownerUid;
  final String providerId;
  final String profileFieldsJson;
  final String serviceSnapshotJson;
  final String coverageSummaryJson;
  final String scheduleSummaryJson;
  final DateTime serverUpdatedAt;
  const CachedProviderDetailEntry({
    required this.ownerUid,
    required this.providerId,
    required this.profileFieldsJson,
    required this.serviceSnapshotJson,
    required this.coverageSummaryJson,
    required this.scheduleSummaryJson,
    required this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['provider_id'] = Variable<String>(providerId);
    map['profile_fields_json'] = Variable<String>(profileFieldsJson);
    map['service_snapshot_json'] = Variable<String>(serviceSnapshotJson);
    map['coverage_summary_json'] = Variable<String>(coverageSummaryJson);
    map['schedule_summary_json'] = Variable<String>(scheduleSummaryJson);
    map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    return map;
  }

  CachedProviderDetailEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedProviderDetailEntriesCompanion(
      ownerUid: Value(ownerUid),
      providerId: Value(providerId),
      profileFieldsJson: Value(profileFieldsJson),
      serviceSnapshotJson: Value(serviceSnapshotJson),
      coverageSummaryJson: Value(coverageSummaryJson),
      scheduleSummaryJson: Value(scheduleSummaryJson),
      serverUpdatedAt: Value(serverUpdatedAt),
    );
  }

  factory CachedProviderDetailEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedProviderDetailEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      providerId: serializer.fromJson<String>(json['providerId']),
      profileFieldsJson: serializer.fromJson<String>(json['profileFieldsJson']),
      serviceSnapshotJson: serializer.fromJson<String>(
        json['serviceSnapshotJson'],
      ),
      coverageSummaryJson: serializer.fromJson<String>(
        json['coverageSummaryJson'],
      ),
      scheduleSummaryJson: serializer.fromJson<String>(
        json['scheduleSummaryJson'],
      ),
      serverUpdatedAt: serializer.fromJson<DateTime>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'providerId': serializer.toJson<String>(providerId),
      'profileFieldsJson': serializer.toJson<String>(profileFieldsJson),
      'serviceSnapshotJson': serializer.toJson<String>(serviceSnapshotJson),
      'coverageSummaryJson': serializer.toJson<String>(coverageSummaryJson),
      'scheduleSummaryJson': serializer.toJson<String>(scheduleSummaryJson),
      'serverUpdatedAt': serializer.toJson<DateTime>(serverUpdatedAt),
    };
  }

  CachedProviderDetailEntry copyWith({
    String? ownerUid,
    String? providerId,
    String? profileFieldsJson,
    String? serviceSnapshotJson,
    String? coverageSummaryJson,
    String? scheduleSummaryJson,
    DateTime? serverUpdatedAt,
  }) => CachedProviderDetailEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    providerId: providerId ?? this.providerId,
    profileFieldsJson: profileFieldsJson ?? this.profileFieldsJson,
    serviceSnapshotJson: serviceSnapshotJson ?? this.serviceSnapshotJson,
    coverageSummaryJson: coverageSummaryJson ?? this.coverageSummaryJson,
    scheduleSummaryJson: scheduleSummaryJson ?? this.scheduleSummaryJson,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
  CachedProviderDetailEntry copyWithCompanion(
    CachedProviderDetailEntriesCompanion data,
  ) {
    return CachedProviderDetailEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      profileFieldsJson: data.profileFieldsJson.present
          ? data.profileFieldsJson.value
          : this.profileFieldsJson,
      serviceSnapshotJson: data.serviceSnapshotJson.present
          ? data.serviceSnapshotJson.value
          : this.serviceSnapshotJson,
      coverageSummaryJson: data.coverageSummaryJson.present
          ? data.coverageSummaryJson.value
          : this.coverageSummaryJson,
      scheduleSummaryJson: data.scheduleSummaryJson.present
          ? data.scheduleSummaryJson.value
          : this.scheduleSummaryJson,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderDetailEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('providerId: $providerId, ')
          ..write('profileFieldsJson: $profileFieldsJson, ')
          ..write('serviceSnapshotJson: $serviceSnapshotJson, ')
          ..write('coverageSummaryJson: $coverageSummaryJson, ')
          ..write('scheduleSummaryJson: $scheduleSummaryJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    providerId,
    profileFieldsJson,
    serviceSnapshotJson,
    coverageSummaryJson,
    scheduleSummaryJson,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedProviderDetailEntry &&
          other.ownerUid == this.ownerUid &&
          other.providerId == this.providerId &&
          other.profileFieldsJson == this.profileFieldsJson &&
          other.serviceSnapshotJson == this.serviceSnapshotJson &&
          other.coverageSummaryJson == this.coverageSummaryJson &&
          other.scheduleSummaryJson == this.scheduleSummaryJson &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class CachedProviderDetailEntriesCompanion
    extends UpdateCompanion<CachedProviderDetailEntry> {
  final Value<String> ownerUid;
  final Value<String> providerId;
  final Value<String> profileFieldsJson;
  final Value<String> serviceSnapshotJson;
  final Value<String> coverageSummaryJson;
  final Value<String> scheduleSummaryJson;
  final Value<DateTime> serverUpdatedAt;
  final Value<int> rowid;
  const CachedProviderDetailEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.providerId = const Value.absent(),
    this.profileFieldsJson = const Value.absent(),
    this.serviceSnapshotJson = const Value.absent(),
    this.coverageSummaryJson = const Value.absent(),
    this.scheduleSummaryJson = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedProviderDetailEntriesCompanion.insert({
    required String ownerUid,
    required String providerId,
    required String profileFieldsJson,
    required String serviceSnapshotJson,
    required String coverageSummaryJson,
    required String scheduleSummaryJson,
    required DateTime serverUpdatedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       providerId = Value(providerId),
       profileFieldsJson = Value(profileFieldsJson),
       serviceSnapshotJson = Value(serviceSnapshotJson),
       coverageSummaryJson = Value(coverageSummaryJson),
       scheduleSummaryJson = Value(scheduleSummaryJson),
       serverUpdatedAt = Value(serverUpdatedAt);
  static Insertable<CachedProviderDetailEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? providerId,
    Expression<String>? profileFieldsJson,
    Expression<String>? serviceSnapshotJson,
    Expression<String>? coverageSummaryJson,
    Expression<String>? scheduleSummaryJson,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (providerId != null) 'provider_id': providerId,
      if (profileFieldsJson != null) 'profile_fields_json': profileFieldsJson,
      if (serviceSnapshotJson != null)
        'service_snapshot_json': serviceSnapshotJson,
      if (coverageSummaryJson != null)
        'coverage_summary_json': coverageSummaryJson,
      if (scheduleSummaryJson != null)
        'schedule_summary_json': scheduleSummaryJson,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedProviderDetailEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? providerId,
    Value<String>? profileFieldsJson,
    Value<String>? serviceSnapshotJson,
    Value<String>? coverageSummaryJson,
    Value<String>? scheduleSummaryJson,
    Value<DateTime>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return CachedProviderDetailEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      providerId: providerId ?? this.providerId,
      profileFieldsJson: profileFieldsJson ?? this.profileFieldsJson,
      serviceSnapshotJson: serviceSnapshotJson ?? this.serviceSnapshotJson,
      coverageSummaryJson: coverageSummaryJson ?? this.coverageSummaryJson,
      scheduleSummaryJson: scheduleSummaryJson ?? this.scheduleSummaryJson,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<String>(providerId.value);
    }
    if (profileFieldsJson.present) {
      map['profile_fields_json'] = Variable<String>(profileFieldsJson.value);
    }
    if (serviceSnapshotJson.present) {
      map['service_snapshot_json'] = Variable<String>(
        serviceSnapshotJson.value,
      );
    }
    if (coverageSummaryJson.present) {
      map['coverage_summary_json'] = Variable<String>(
        coverageSummaryJson.value,
      );
    }
    if (scheduleSummaryJson.present) {
      map['schedule_summary_json'] = Variable<String>(
        scheduleSummaryJson.value,
      );
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderDetailEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('providerId: $providerId, ')
          ..write('profileFieldsJson: $profileFieldsJson, ')
          ..write('serviceSnapshotJson: $serviceSnapshotJson, ')
          ..write('coverageSummaryJson: $coverageSummaryJson, ')
          ..write('scheduleSummaryJson: $scheduleSummaryJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedProviderReviewEntriesTable extends CachedProviderReviewEntries
    with
        TableInfo<
          $CachedProviderReviewEntriesTable,
          CachedProviderReviewEntry
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedProviderReviewEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replyMeta = const VerificationMeta('reply');
  @override
  late final GeneratedColumn<String> reply = GeneratedColumn<String>(
    'reply',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    reviewId,
    providerId,
    rating,
    comment,
    reply,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_provider_reviews';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedProviderReviewEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('review_id')) {
      context.handle(
        _reviewIdMeta,
        reviewId.isAcceptableOrUnknown(data['review_id']!, _reviewIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reviewIdMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    } else if (isInserting) {
      context.missing(_commentMeta);
    }
    if (data.containsKey('reply')) {
      context.handle(
        _replyMeta,
        reply.isAcceptableOrUnknown(data['reply']!, _replyMeta),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, reviewId};
  @override
  CachedProviderReviewEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedProviderReviewEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      reviewId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_id'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_id'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      )!,
      reply: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply'],
      ),
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      )!,
    );
  }

  @override
  $CachedProviderReviewEntriesTable createAlias(String alias) {
    return $CachedProviderReviewEntriesTable(attachedDatabase, alias);
  }
}

class CachedProviderReviewEntry extends DataClass
    implements Insertable<CachedProviderReviewEntry> {
  final String ownerUid;
  final String reviewId;
  final String providerId;
  final double rating;
  final String comment;
  final String? reply;
  final DateTime serverUpdatedAt;
  const CachedProviderReviewEntry({
    required this.ownerUid,
    required this.reviewId,
    required this.providerId,
    required this.rating,
    required this.comment,
    this.reply,
    required this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['review_id'] = Variable<String>(reviewId);
    map['provider_id'] = Variable<String>(providerId);
    map['rating'] = Variable<double>(rating);
    map['comment'] = Variable<String>(comment);
    if (!nullToAbsent || reply != null) {
      map['reply'] = Variable<String>(reply);
    }
    map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    return map;
  }

  CachedProviderReviewEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedProviderReviewEntriesCompanion(
      ownerUid: Value(ownerUid),
      reviewId: Value(reviewId),
      providerId: Value(providerId),
      rating: Value(rating),
      comment: Value(comment),
      reply: reply == null && nullToAbsent
          ? const Value.absent()
          : Value(reply),
      serverUpdatedAt: Value(serverUpdatedAt),
    );
  }

  factory CachedProviderReviewEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedProviderReviewEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      reviewId: serializer.fromJson<String>(json['reviewId']),
      providerId: serializer.fromJson<String>(json['providerId']),
      rating: serializer.fromJson<double>(json['rating']),
      comment: serializer.fromJson<String>(json['comment']),
      reply: serializer.fromJson<String?>(json['reply']),
      serverUpdatedAt: serializer.fromJson<DateTime>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'reviewId': serializer.toJson<String>(reviewId),
      'providerId': serializer.toJson<String>(providerId),
      'rating': serializer.toJson<double>(rating),
      'comment': serializer.toJson<String>(comment),
      'reply': serializer.toJson<String?>(reply),
      'serverUpdatedAt': serializer.toJson<DateTime>(serverUpdatedAt),
    };
  }

  CachedProviderReviewEntry copyWith({
    String? ownerUid,
    String? reviewId,
    String? providerId,
    double? rating,
    String? comment,
    Value<String?> reply = const Value.absent(),
    DateTime? serverUpdatedAt,
  }) => CachedProviderReviewEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    reviewId: reviewId ?? this.reviewId,
    providerId: providerId ?? this.providerId,
    rating: rating ?? this.rating,
    comment: comment ?? this.comment,
    reply: reply.present ? reply.value : this.reply,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
  CachedProviderReviewEntry copyWithCompanion(
    CachedProviderReviewEntriesCompanion data,
  ) {
    return CachedProviderReviewEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      reviewId: data.reviewId.present ? data.reviewId.value : this.reviewId,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      rating: data.rating.present ? data.rating.value : this.rating,
      comment: data.comment.present ? data.comment.value : this.comment,
      reply: data.reply.present ? data.reply.value : this.reply,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderReviewEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('reviewId: $reviewId, ')
          ..write('providerId: $providerId, ')
          ..write('rating: $rating, ')
          ..write('comment: $comment, ')
          ..write('reply: $reply, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    reviewId,
    providerId,
    rating,
    comment,
    reply,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedProviderReviewEntry &&
          other.ownerUid == this.ownerUid &&
          other.reviewId == this.reviewId &&
          other.providerId == this.providerId &&
          other.rating == this.rating &&
          other.comment == this.comment &&
          other.reply == this.reply &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class CachedProviderReviewEntriesCompanion
    extends UpdateCompanion<CachedProviderReviewEntry> {
  final Value<String> ownerUid;
  final Value<String> reviewId;
  final Value<String> providerId;
  final Value<double> rating;
  final Value<String> comment;
  final Value<String?> reply;
  final Value<DateTime> serverUpdatedAt;
  final Value<int> rowid;
  const CachedProviderReviewEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.reviewId = const Value.absent(),
    this.providerId = const Value.absent(),
    this.rating = const Value.absent(),
    this.comment = const Value.absent(),
    this.reply = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedProviderReviewEntriesCompanion.insert({
    required String ownerUid,
    required String reviewId,
    required String providerId,
    required double rating,
    required String comment,
    this.reply = const Value.absent(),
    required DateTime serverUpdatedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       reviewId = Value(reviewId),
       providerId = Value(providerId),
       rating = Value(rating),
       comment = Value(comment),
       serverUpdatedAt = Value(serverUpdatedAt);
  static Insertable<CachedProviderReviewEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? reviewId,
    Expression<String>? providerId,
    Expression<double>? rating,
    Expression<String>? comment,
    Expression<String>? reply,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (reviewId != null) 'review_id': reviewId,
      if (providerId != null) 'provider_id': providerId,
      if (rating != null) 'rating': rating,
      if (comment != null) 'comment': comment,
      if (reply != null) 'reply': reply,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedProviderReviewEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? reviewId,
    Value<String>? providerId,
    Value<double>? rating,
    Value<String>? comment,
    Value<String?>? reply,
    Value<DateTime>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return CachedProviderReviewEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      reviewId: reviewId ?? this.reviewId,
      providerId: providerId ?? this.providerId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      reply: reply ?? this.reply,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (reviewId.present) {
      map['review_id'] = Variable<String>(reviewId.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<String>(providerId.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (reply.present) {
      map['reply'] = Variable<String>(reply.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedProviderReviewEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('reviewId: $reviewId, ')
          ..write('providerId: $providerId, ')
          ..write('rating: $rating, ')
          ..write('comment: $comment, ')
          ..write('reply: $reply, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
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
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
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
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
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
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _otherPartySummaryJsonMeta =
      const VerificationMeta('otherPartySummaryJson');
  @override
  late final GeneratedColumn<String> otherPartySummaryJson =
      GeneratedColumn<String>(
        'other_party_summary_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _appointmentJsonMeta = const VerificationMeta(
    'appointmentJson',
  );
  @override
  late final GeneratedColumn<String> appointmentJson = GeneratedColumn<String>(
    'appointment_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressSnapshotJsonMeta =
      const VerificationMeta('addressSnapshotJson');
  @override
  late final GeneratedColumn<String> addressSnapshotJson =
      GeneratedColumn<String>(
        'address_snapshot_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    bookingId,
    role,
    statusSnapshot,
    version,
    otherPartySummaryJson,
    appointmentJson,
    addressSnapshotJson,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_bookings';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookingSnapshotEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('booking_id')) {
      context.handle(
        _bookingIdMeta,
        bookingId.isAcceptableOrUnknown(data['booking_id']!, _bookingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookingIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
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
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('other_party_summary_json')) {
      context.handle(
        _otherPartySummaryJsonMeta,
        otherPartySummaryJson.isAcceptableOrUnknown(
          data['other_party_summary_json']!,
          _otherPartySummaryJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_otherPartySummaryJsonMeta);
    }
    if (data.containsKey('appointment_json')) {
      context.handle(
        _appointmentJsonMeta,
        appointmentJson.isAcceptableOrUnknown(
          data['appointment_json']!,
          _appointmentJsonMeta,
        ),
      );
    }
    if (data.containsKey('address_snapshot_json')) {
      context.handle(
        _addressSnapshotJsonMeta,
        addressSnapshotJson.isAcceptableOrUnknown(
          data['address_snapshot_json']!,
          _addressSnapshotJsonMeta,
        ),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, bookingId};
  @override
  BookingSnapshotEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookingSnapshotEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      bookingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}booking_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      statusSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_snapshot'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      otherPartySummaryJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_party_summary_json'],
      )!,
      appointmentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appointment_json'],
      ),
      addressSnapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_snapshot_json'],
      ),
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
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
  final String ownerUid;
  final String bookingId;
  final String role;
  final String statusSnapshot;
  final int version;
  final String otherPartySummaryJson;
  final String? appointmentJson;
  final String? addressSnapshotJson;
  final DateTime serverUpdatedAt;
  const BookingSnapshotEntry({
    required this.ownerUid,
    required this.bookingId,
    required this.role,
    required this.statusSnapshot,
    required this.version,
    required this.otherPartySummaryJson,
    this.appointmentJson,
    this.addressSnapshotJson,
    required this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['booking_id'] = Variable<String>(bookingId);
    map['role'] = Variable<String>(role);
    map['status_snapshot'] = Variable<String>(statusSnapshot);
    map['version'] = Variable<int>(version);
    map['other_party_summary_json'] = Variable<String>(otherPartySummaryJson);
    if (!nullToAbsent || appointmentJson != null) {
      map['appointment_json'] = Variable<String>(appointmentJson);
    }
    if (!nullToAbsent || addressSnapshotJson != null) {
      map['address_snapshot_json'] = Variable<String>(addressSnapshotJson);
    }
    map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    return map;
  }

  BookingSnapshotEntriesCompanion toCompanion(bool nullToAbsent) {
    return BookingSnapshotEntriesCompanion(
      ownerUid: Value(ownerUid),
      bookingId: Value(bookingId),
      role: Value(role),
      statusSnapshot: Value(statusSnapshot),
      version: Value(version),
      otherPartySummaryJson: Value(otherPartySummaryJson),
      appointmentJson: appointmentJson == null && nullToAbsent
          ? const Value.absent()
          : Value(appointmentJson),
      addressSnapshotJson: addressSnapshotJson == null && nullToAbsent
          ? const Value.absent()
          : Value(addressSnapshotJson),
      serverUpdatedAt: Value(serverUpdatedAt),
    );
  }

  factory BookingSnapshotEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookingSnapshotEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      bookingId: serializer.fromJson<String>(json['bookingId']),
      role: serializer.fromJson<String>(json['role']),
      statusSnapshot: serializer.fromJson<String>(json['statusSnapshot']),
      version: serializer.fromJson<int>(json['version']),
      otherPartySummaryJson: serializer.fromJson<String>(
        json['otherPartySummaryJson'],
      ),
      appointmentJson: serializer.fromJson<String?>(json['appointmentJson']),
      addressSnapshotJson: serializer.fromJson<String?>(
        json['addressSnapshotJson'],
      ),
      serverUpdatedAt: serializer.fromJson<DateTime>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'bookingId': serializer.toJson<String>(bookingId),
      'role': serializer.toJson<String>(role),
      'statusSnapshot': serializer.toJson<String>(statusSnapshot),
      'version': serializer.toJson<int>(version),
      'otherPartySummaryJson': serializer.toJson<String>(otherPartySummaryJson),
      'appointmentJson': serializer.toJson<String?>(appointmentJson),
      'addressSnapshotJson': serializer.toJson<String?>(addressSnapshotJson),
      'serverUpdatedAt': serializer.toJson<DateTime>(serverUpdatedAt),
    };
  }

  BookingSnapshotEntry copyWith({
    String? ownerUid,
    String? bookingId,
    String? role,
    String? statusSnapshot,
    int? version,
    String? otherPartySummaryJson,
    Value<String?> appointmentJson = const Value.absent(),
    Value<String?> addressSnapshotJson = const Value.absent(),
    DateTime? serverUpdatedAt,
  }) => BookingSnapshotEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    bookingId: bookingId ?? this.bookingId,
    role: role ?? this.role,
    statusSnapshot: statusSnapshot ?? this.statusSnapshot,
    version: version ?? this.version,
    otherPartySummaryJson: otherPartySummaryJson ?? this.otherPartySummaryJson,
    appointmentJson: appointmentJson.present
        ? appointmentJson.value
        : this.appointmentJson,
    addressSnapshotJson: addressSnapshotJson.present
        ? addressSnapshotJson.value
        : this.addressSnapshotJson,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
  BookingSnapshotEntry copyWithCompanion(BookingSnapshotEntriesCompanion data) {
    return BookingSnapshotEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      bookingId: data.bookingId.present ? data.bookingId.value : this.bookingId,
      role: data.role.present ? data.role.value : this.role,
      statusSnapshot: data.statusSnapshot.present
          ? data.statusSnapshot.value
          : this.statusSnapshot,
      version: data.version.present ? data.version.value : this.version,
      otherPartySummaryJson: data.otherPartySummaryJson.present
          ? data.otherPartySummaryJson.value
          : this.otherPartySummaryJson,
      appointmentJson: data.appointmentJson.present
          ? data.appointmentJson.value
          : this.appointmentJson,
      addressSnapshotJson: data.addressSnapshotJson.present
          ? data.addressSnapshotJson.value
          : this.addressSnapshotJson,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookingSnapshotEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('bookingId: $bookingId, ')
          ..write('role: $role, ')
          ..write('statusSnapshot: $statusSnapshot, ')
          ..write('version: $version, ')
          ..write('otherPartySummaryJson: $otherPartySummaryJson, ')
          ..write('appointmentJson: $appointmentJson, ')
          ..write('addressSnapshotJson: $addressSnapshotJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    bookingId,
    role,
    statusSnapshot,
    version,
    otherPartySummaryJson,
    appointmentJson,
    addressSnapshotJson,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookingSnapshotEntry &&
          other.ownerUid == this.ownerUid &&
          other.bookingId == this.bookingId &&
          other.role == this.role &&
          other.statusSnapshot == this.statusSnapshot &&
          other.version == this.version &&
          other.otherPartySummaryJson == this.otherPartySummaryJson &&
          other.appointmentJson == this.appointmentJson &&
          other.addressSnapshotJson == this.addressSnapshotJson &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class BookingSnapshotEntriesCompanion
    extends UpdateCompanion<BookingSnapshotEntry> {
  final Value<String> ownerUid;
  final Value<String> bookingId;
  final Value<String> role;
  final Value<String> statusSnapshot;
  final Value<int> version;
  final Value<String> otherPartySummaryJson;
  final Value<String?> appointmentJson;
  final Value<String?> addressSnapshotJson;
  final Value<DateTime> serverUpdatedAt;
  final Value<int> rowid;
  const BookingSnapshotEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.bookingId = const Value.absent(),
    this.role = const Value.absent(),
    this.statusSnapshot = const Value.absent(),
    this.version = const Value.absent(),
    this.otherPartySummaryJson = const Value.absent(),
    this.appointmentJson = const Value.absent(),
    this.addressSnapshotJson = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookingSnapshotEntriesCompanion.insert({
    required String ownerUid,
    required String bookingId,
    required String role,
    required String statusSnapshot,
    required int version,
    required String otherPartySummaryJson,
    this.appointmentJson = const Value.absent(),
    this.addressSnapshotJson = const Value.absent(),
    required DateTime serverUpdatedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       bookingId = Value(bookingId),
       role = Value(role),
       statusSnapshot = Value(statusSnapshot),
       version = Value(version),
       otherPartySummaryJson = Value(otherPartySummaryJson),
       serverUpdatedAt = Value(serverUpdatedAt);
  static Insertable<BookingSnapshotEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? bookingId,
    Expression<String>? role,
    Expression<String>? statusSnapshot,
    Expression<int>? version,
    Expression<String>? otherPartySummaryJson,
    Expression<String>? appointmentJson,
    Expression<String>? addressSnapshotJson,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (bookingId != null) 'booking_id': bookingId,
      if (role != null) 'role': role,
      if (statusSnapshot != null) 'status_snapshot': statusSnapshot,
      if (version != null) 'version': version,
      if (otherPartySummaryJson != null)
        'other_party_summary_json': otherPartySummaryJson,
      if (appointmentJson != null) 'appointment_json': appointmentJson,
      if (addressSnapshotJson != null)
        'address_snapshot_json': addressSnapshotJson,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookingSnapshotEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? bookingId,
    Value<String>? role,
    Value<String>? statusSnapshot,
    Value<int>? version,
    Value<String>? otherPartySummaryJson,
    Value<String?>? appointmentJson,
    Value<String?>? addressSnapshotJson,
    Value<DateTime>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return BookingSnapshotEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      bookingId: bookingId ?? this.bookingId,
      role: role ?? this.role,
      statusSnapshot: statusSnapshot ?? this.statusSnapshot,
      version: version ?? this.version,
      otherPartySummaryJson:
          otherPartySummaryJson ?? this.otherPartySummaryJson,
      appointmentJson: appointmentJson ?? this.appointmentJson,
      addressSnapshotJson: addressSnapshotJson ?? this.addressSnapshotJson,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (bookingId.present) {
      map['booking_id'] = Variable<String>(bookingId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (statusSnapshot.present) {
      map['status_snapshot'] = Variable<String>(statusSnapshot.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (otherPartySummaryJson.present) {
      map['other_party_summary_json'] = Variable<String>(
        otherPartySummaryJson.value,
      );
    }
    if (appointmentJson.present) {
      map['appointment_json'] = Variable<String>(appointmentJson.value);
    }
    if (addressSnapshotJson.present) {
      map['address_snapshot_json'] = Variable<String>(
        addressSnapshotJson.value,
      );
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookingSnapshotEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('bookingId: $bookingId, ')
          ..write('role: $role, ')
          ..write('statusSnapshot: $statusSnapshot, ')
          ..write('version: $version, ')
          ..write('otherPartySummaryJson: $otherPartySummaryJson, ')
          ..write('appointmentJson: $appointmentJson, ')
          ..write('addressSnapshotJson: $addressSnapshotJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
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
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fixedRoleMeta = const VerificationMeta(
    'fixedRole',
  );
  @override
  late final GeneratedColumn<String> fixedRole = GeneratedColumn<String>(
    'fixed_role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayFieldsJsonMeta = const VerificationMeta(
    'displayFieldsJson',
  );
  @override
  late final GeneratedColumn<String> displayFieldsJson =
      GeneratedColumn<String>(
        'display_fields_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _profilePayloadJsonMeta =
      const VerificationMeta('profilePayloadJson');
  @override
  late final GeneratedColumn<String> profilePayloadJson =
      GeneratedColumn<String>(
        'profile_payload_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    fixedRole,
    displayFieldsJson,
    profilePayloadJson,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_account_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountProfileCacheEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('fixed_role')) {
      context.handle(
        _fixedRoleMeta,
        fixedRole.isAcceptableOrUnknown(data['fixed_role']!, _fixedRoleMeta),
      );
    } else if (isInserting) {
      context.missing(_fixedRoleMeta);
    }
    if (data.containsKey('display_fields_json')) {
      context.handle(
        _displayFieldsJsonMeta,
        displayFieldsJson.isAcceptableOrUnknown(
          data['display_fields_json']!,
          _displayFieldsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayFieldsJsonMeta);
    }
    if (data.containsKey('profile_payload_json')) {
      context.handle(
        _profilePayloadJsonMeta,
        profilePayloadJson.isAcceptableOrUnknown(
          data['profile_payload_json']!,
          _profilePayloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_profilePayloadJsonMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid};
  @override
  AccountProfileCacheEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountProfileCacheEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      fixedRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fixed_role'],
      )!,
      displayFieldsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_fields_json'],
      )!,
      profilePayloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_payload_json'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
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
  final String ownerUid;
  final String fixedRole;
  final String displayFieldsJson;
  final String profilePayloadJson;
  final DateTime serverUpdatedAt;
  const AccountProfileCacheEntry({
    required this.ownerUid,
    required this.fixedRole,
    required this.displayFieldsJson,
    required this.profilePayloadJson,
    required this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['fixed_role'] = Variable<String>(fixedRole);
    map['display_fields_json'] = Variable<String>(displayFieldsJson);
    map['profile_payload_json'] = Variable<String>(profilePayloadJson);
    map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    return map;
  }

  AccountProfileCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return AccountProfileCacheEntriesCompanion(
      ownerUid: Value(ownerUid),
      fixedRole: Value(fixedRole),
      displayFieldsJson: Value(displayFieldsJson),
      profilePayloadJson: Value(profilePayloadJson),
      serverUpdatedAt: Value(serverUpdatedAt),
    );
  }

  factory AccountProfileCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountProfileCacheEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      fixedRole: serializer.fromJson<String>(json['fixedRole']),
      displayFieldsJson: serializer.fromJson<String>(json['displayFieldsJson']),
      profilePayloadJson: serializer.fromJson<String>(
        json['profilePayloadJson'],
      ),
      serverUpdatedAt: serializer.fromJson<DateTime>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'fixedRole': serializer.toJson<String>(fixedRole),
      'displayFieldsJson': serializer.toJson<String>(displayFieldsJson),
      'profilePayloadJson': serializer.toJson<String>(profilePayloadJson),
      'serverUpdatedAt': serializer.toJson<DateTime>(serverUpdatedAt),
    };
  }

  AccountProfileCacheEntry copyWith({
    String? ownerUid,
    String? fixedRole,
    String? displayFieldsJson,
    String? profilePayloadJson,
    DateTime? serverUpdatedAt,
  }) => AccountProfileCacheEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    fixedRole: fixedRole ?? this.fixedRole,
    displayFieldsJson: displayFieldsJson ?? this.displayFieldsJson,
    profilePayloadJson: profilePayloadJson ?? this.profilePayloadJson,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
  AccountProfileCacheEntry copyWithCompanion(
    AccountProfileCacheEntriesCompanion data,
  ) {
    return AccountProfileCacheEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      fixedRole: data.fixedRole.present ? data.fixedRole.value : this.fixedRole,
      displayFieldsJson: data.displayFieldsJson.present
          ? data.displayFieldsJson.value
          : this.displayFieldsJson,
      profilePayloadJson: data.profilePayloadJson.present
          ? data.profilePayloadJson.value
          : this.profilePayloadJson,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountProfileCacheEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('fixedRole: $fixedRole, ')
          ..write('displayFieldsJson: $displayFieldsJson, ')
          ..write('profilePayloadJson: $profilePayloadJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    fixedRole,
    displayFieldsJson,
    profilePayloadJson,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountProfileCacheEntry &&
          other.ownerUid == this.ownerUid &&
          other.fixedRole == this.fixedRole &&
          other.displayFieldsJson == this.displayFieldsJson &&
          other.profilePayloadJson == this.profilePayloadJson &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class AccountProfileCacheEntriesCompanion
    extends UpdateCompanion<AccountProfileCacheEntry> {
  final Value<String> ownerUid;
  final Value<String> fixedRole;
  final Value<String> displayFieldsJson;
  final Value<String> profilePayloadJson;
  final Value<DateTime> serverUpdatedAt;
  final Value<int> rowid;
  const AccountProfileCacheEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.fixedRole = const Value.absent(),
    this.displayFieldsJson = const Value.absent(),
    this.profilePayloadJson = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountProfileCacheEntriesCompanion.insert({
    required String ownerUid,
    required String fixedRole,
    required String displayFieldsJson,
    required String profilePayloadJson,
    required DateTime serverUpdatedAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       fixedRole = Value(fixedRole),
       displayFieldsJson = Value(displayFieldsJson),
       profilePayloadJson = Value(profilePayloadJson),
       serverUpdatedAt = Value(serverUpdatedAt);
  static Insertable<AccountProfileCacheEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? fixedRole,
    Expression<String>? displayFieldsJson,
    Expression<String>? profilePayloadJson,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (fixedRole != null) 'fixed_role': fixedRole,
      if (displayFieldsJson != null) 'display_fields_json': displayFieldsJson,
      if (profilePayloadJson != null)
        'profile_payload_json': profilePayloadJson,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountProfileCacheEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? fixedRole,
    Value<String>? displayFieldsJson,
    Value<String>? profilePayloadJson,
    Value<DateTime>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return AccountProfileCacheEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      fixedRole: fixedRole ?? this.fixedRole,
      displayFieldsJson: displayFieldsJson ?? this.displayFieldsJson,
      profilePayloadJson: profilePayloadJson ?? this.profilePayloadJson,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (fixedRole.present) {
      map['fixed_role'] = Variable<String>(fixedRole.value);
    }
    if (displayFieldsJson.present) {
      map['display_fields_json'] = Variable<String>(displayFieldsJson.value);
    }
    if (profilePayloadJson.present) {
      map['profile_payload_json'] = Variable<String>(profilePayloadJson.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountProfileCacheEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('fixedRole: $fixedRole, ')
          ..write('displayFieldsJson: $displayFieldsJson, ')
          ..write('profilePayloadJson: $profilePayloadJson, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CacheMetadataEntriesTable extends CacheMetadataEntries
    with TableInfo<$CacheMetadataEntriesTable, CacheMetadataEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheMetadataEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _dataTypeMeta = const VerificationMeta(
    'dataType',
  );
  @override
  late final GeneratedColumn<String> dataType = GeneratedColumn<String>(
    'data_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _serverVersionMeta = const VerificationMeta(
    'serverVersion',
  );
  @override
  late final GeneratedColumn<String> serverVersion = GeneratedColumn<String>(
    'server_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastAttemptAtMeta = const VerificationMeta(
    'lastAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAttemptAt =
      GeneratedColumn<DateTime>(
        'last_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    cacheKey,
    dataType,
    fetchedAt,
    expiresAt,
    serverVersion,
    lastAttemptAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<CacheMetadataEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('data_type')) {
      context.handle(
        _dataTypeMeta,
        dataType.isAcceptableOrUnknown(data['data_type']!, _dataTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_dataTypeMeta);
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
    if (data.containsKey('server_version')) {
      context.handle(
        _serverVersionMeta,
        serverVersion.isAcceptableOrUnknown(
          data['server_version']!,
          _serverVersionMeta,
        ),
      );
    }
    if (data.containsKey('last_attempt_at')) {
      context.handle(
        _lastAttemptAtMeta,
        lastAttemptAt.isAcceptableOrUnknown(
          data['last_attempt_at']!,
          _lastAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, cacheKey};
  @override
  CacheMetadataEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheMetadataEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      dataType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data_type'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      serverVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_version'],
      ),
      lastAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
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
  final String ownerUid;
  final String cacheKey;
  final String dataType;
  final DateTime fetchedAt;
  final DateTime? expiresAt;
  final String? serverVersion;
  final DateTime? lastAttemptAt;
  final String? lastError;
  const CacheMetadataEntry({
    required this.ownerUid,
    required this.cacheKey,
    required this.dataType,
    required this.fetchedAt,
    this.expiresAt,
    this.serverVersion,
    this.lastAttemptAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['cache_key'] = Variable<String>(cacheKey);
    map['data_type'] = Variable<String>(dataType);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    if (!nullToAbsent || serverVersion != null) {
      map['server_version'] = Variable<String>(serverVersion);
    }
    if (!nullToAbsent || lastAttemptAt != null) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  CacheMetadataEntriesCompanion toCompanion(bool nullToAbsent) {
    return CacheMetadataEntriesCompanion(
      ownerUid: Value(ownerUid),
      cacheKey: Value(cacheKey),
      dataType: Value(dataType),
      fetchedAt: Value(fetchedAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      serverVersion: serverVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(serverVersion),
      lastAttemptAt: lastAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory CacheMetadataEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheMetadataEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      dataType: serializer.fromJson<String>(json['dataType']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      serverVersion: serializer.fromJson<String?>(json['serverVersion']),
      lastAttemptAt: serializer.fromJson<DateTime?>(json['lastAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'cacheKey': serializer.toJson<String>(cacheKey),
      'dataType': serializer.toJson<String>(dataType),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'serverVersion': serializer.toJson<String?>(serverVersion),
      'lastAttemptAt': serializer.toJson<DateTime?>(lastAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  CacheMetadataEntry copyWith({
    String? ownerUid,
    String? cacheKey,
    String? dataType,
    DateTime? fetchedAt,
    Value<DateTime?> expiresAt = const Value.absent(),
    Value<String?> serverVersion = const Value.absent(),
    Value<DateTime?> lastAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => CacheMetadataEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    cacheKey: cacheKey ?? this.cacheKey,
    dataType: dataType ?? this.dataType,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    serverVersion: serverVersion.present
        ? serverVersion.value
        : this.serverVersion,
    lastAttemptAt: lastAttemptAt.present
        ? lastAttemptAt.value
        : this.lastAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  CacheMetadataEntry copyWithCompanion(CacheMetadataEntriesCompanion data) {
    return CacheMetadataEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      dataType: data.dataType.present ? data.dataType.value : this.dataType,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      serverVersion: data.serverVersion.present
          ? data.serverVersion.value
          : this.serverVersion,
      lastAttemptAt: data.lastAttemptAt.present
          ? data.lastAttemptAt.value
          : this.lastAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheMetadataEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('dataType: $dataType, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('serverVersion: $serverVersion, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    cacheKey,
    dataType,
    fetchedAt,
    expiresAt,
    serverVersion,
    lastAttemptAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheMetadataEntry &&
          other.ownerUid == this.ownerUid &&
          other.cacheKey == this.cacheKey &&
          other.dataType == this.dataType &&
          other.fetchedAt == this.fetchedAt &&
          other.expiresAt == this.expiresAt &&
          other.serverVersion == this.serverVersion &&
          other.lastAttemptAt == this.lastAttemptAt &&
          other.lastError == this.lastError);
}

class CacheMetadataEntriesCompanion
    extends UpdateCompanion<CacheMetadataEntry> {
  final Value<String> ownerUid;
  final Value<String> cacheKey;
  final Value<String> dataType;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> expiresAt;
  final Value<String?> serverVersion;
  final Value<DateTime?> lastAttemptAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const CacheMetadataEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.cacheKey = const Value.absent(),
    this.dataType = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.serverVersion = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CacheMetadataEntriesCompanion.insert({
    required String ownerUid,
    required String cacheKey,
    required String dataType,
    required DateTime fetchedAt,
    this.expiresAt = const Value.absent(),
    this.serverVersion = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       cacheKey = Value(cacheKey),
       dataType = Value(dataType),
       fetchedAt = Value(fetchedAt);
  static Insertable<CacheMetadataEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? cacheKey,
    Expression<String>? dataType,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? expiresAt,
    Expression<String>? serverVersion,
    Expression<DateTime>? lastAttemptAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (cacheKey != null) 'cache_key': cacheKey,
      if (dataType != null) 'data_type': dataType,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (serverVersion != null) 'server_version': serverVersion,
      if (lastAttemptAt != null) 'last_attempt_at': lastAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CacheMetadataEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? cacheKey,
    Value<String>? dataType,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? expiresAt,
    Value<String?>? serverVersion,
    Value<DateTime?>? lastAttemptAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return CacheMetadataEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      cacheKey: cacheKey ?? this.cacheKey,
      dataType: dataType ?? this.dataType,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      serverVersion: serverVersion ?? this.serverVersion,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (dataType.present) {
      map['data_type'] = Variable<String>(dataType.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (serverVersion.present) {
      map['server_version'] = Variable<String>(serverVersion.value);
    }
    if (lastAttemptAt.present) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheMetadataEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('dataType: $dataType, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('serverVersion: $serverVersion, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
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
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _featureTypeMeta = const VerificationMeta(
    'featureType',
  );
  @override
  late final GeneratedColumn<String> featureType = GeneratedColumn<String>(
    'feature_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  @override
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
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
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _baseBookingVersionMeta =
      const VerificationMeta('baseBookingVersion');
  @override
  late final GeneratedColumn<int> baseBookingVersion = GeneratedColumn<int>(
    'base_booking_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseSnapshotAtMeta = const VerificationMeta(
    'baseSnapshotAt',
  );
  @override
  late final GeneratedColumn<DateTime> baseSnapshotAt =
      GeneratedColumn<DateTime>(
        'base_snapshot_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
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
    defaultValue: const Constant('Draft'),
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
  @override
  List<GeneratedColumn> get $columns => [
    draftId,
    ownerUid,
    featureType,
    operationType,
    targetId,
    payloadJson,
    baseBookingVersion,
    baseSnapshotAt,
    state,
    createdAt,
    updatedAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('feature_type')) {
      context.handle(
        _featureTypeMeta,
        featureType.isAcceptableOrUnknown(
          data['feature_type']!,
          _featureTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_featureTypeMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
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
    if (data.containsKey('base_booking_version')) {
      context.handle(
        _baseBookingVersionMeta,
        baseBookingVersion.isAcceptableOrUnknown(
          data['base_booking_version']!,
          _baseBookingVersionMeta,
        ),
      );
    }
    if (data.containsKey('base_snapshot_at')) {
      context.handle(
        _baseSnapshotAtMeta,
        baseSnapshotAt.isAcceptableOrUnknown(
          data['base_snapshot_at']!,
          _baseSnapshotAtMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, draftId};
  @override
  DraftEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftEntry(
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      featureType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature_type'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      baseBookingVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_booking_version'],
      ),
      baseSnapshotAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}base_snapshot_at'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $DraftEntriesTable createAlias(String alias) {
    return $DraftEntriesTable(attachedDatabase, alias);
  }
}

class DraftEntry extends DataClass implements Insertable<DraftEntry> {
  final String draftId;
  final String ownerUid;
  final String featureType;
  final String operationType;
  final String? targetId;
  final String payloadJson;
  final int? baseBookingVersion;
  final DateTime? baseSnapshotAt;
  final String state;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastError;
  const DraftEntry({
    required this.draftId,
    required this.ownerUid,
    required this.featureType,
    required this.operationType,
    this.targetId,
    required this.payloadJson,
    this.baseBookingVersion,
    this.baseSnapshotAt,
    required this.state,
    required this.createdAt,
    required this.updatedAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['draft_id'] = Variable<String>(draftId);
    map['owner_uid'] = Variable<String>(ownerUid);
    map['feature_type'] = Variable<String>(featureType);
    map['operation_type'] = Variable<String>(operationType);
    if (!nullToAbsent || targetId != null) {
      map['target_id'] = Variable<String>(targetId);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    if (!nullToAbsent || baseBookingVersion != null) {
      map['base_booking_version'] = Variable<int>(baseBookingVersion);
    }
    if (!nullToAbsent || baseSnapshotAt != null) {
      map['base_snapshot_at'] = Variable<DateTime>(baseSnapshotAt);
    }
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  DraftEntriesCompanion toCompanion(bool nullToAbsent) {
    return DraftEntriesCompanion(
      draftId: Value(draftId),
      ownerUid: Value(ownerUid),
      featureType: Value(featureType),
      operationType: Value(operationType),
      targetId: targetId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetId),
      payloadJson: Value(payloadJson),
      baseBookingVersion: baseBookingVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(baseBookingVersion),
      baseSnapshotAt: baseSnapshotAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baseSnapshotAt),
      state: Value(state),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory DraftEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftEntry(
      draftId: serializer.fromJson<String>(json['draftId']),
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      featureType: serializer.fromJson<String>(json['featureType']),
      operationType: serializer.fromJson<String>(json['operationType']),
      targetId: serializer.fromJson<String?>(json['targetId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      baseBookingVersion: serializer.fromJson<int?>(json['baseBookingVersion']),
      baseSnapshotAt: serializer.fromJson<DateTime?>(json['baseSnapshotAt']),
      state: serializer.fromJson<String>(json['state']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'draftId': serializer.toJson<String>(draftId),
      'ownerUid': serializer.toJson<String>(ownerUid),
      'featureType': serializer.toJson<String>(featureType),
      'operationType': serializer.toJson<String>(operationType),
      'targetId': serializer.toJson<String?>(targetId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'baseBookingVersion': serializer.toJson<int?>(baseBookingVersion),
      'baseSnapshotAt': serializer.toJson<DateTime?>(baseSnapshotAt),
      'state': serializer.toJson<String>(state),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  DraftEntry copyWith({
    String? draftId,
    String? ownerUid,
    String? featureType,
    String? operationType,
    Value<String?> targetId = const Value.absent(),
    String? payloadJson,
    Value<int?> baseBookingVersion = const Value.absent(),
    Value<DateTime?> baseSnapshotAt = const Value.absent(),
    String? state,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> lastError = const Value.absent(),
  }) => DraftEntry(
    draftId: draftId ?? this.draftId,
    ownerUid: ownerUid ?? this.ownerUid,
    featureType: featureType ?? this.featureType,
    operationType: operationType ?? this.operationType,
    targetId: targetId.present ? targetId.value : this.targetId,
    payloadJson: payloadJson ?? this.payloadJson,
    baseBookingVersion: baseBookingVersion.present
        ? baseBookingVersion.value
        : this.baseBookingVersion,
    baseSnapshotAt: baseSnapshotAt.present
        ? baseSnapshotAt.value
        : this.baseSnapshotAt,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  DraftEntry copyWithCompanion(DraftEntriesCompanion data) {
    return DraftEntry(
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      featureType: data.featureType.present
          ? data.featureType.value
          : this.featureType,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      baseBookingVersion: data.baseBookingVersion.present
          ? data.baseBookingVersion.value
          : this.baseBookingVersion,
      baseSnapshotAt: data.baseSnapshotAt.present
          ? data.baseSnapshotAt.value
          : this.baseSnapshotAt,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftEntry(')
          ..write('draftId: $draftId, ')
          ..write('ownerUid: $ownerUid, ')
          ..write('featureType: $featureType, ')
          ..write('operationType: $operationType, ')
          ..write('targetId: $targetId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('baseBookingVersion: $baseBookingVersion, ')
          ..write('baseSnapshotAt: $baseSnapshotAt, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    draftId,
    ownerUid,
    featureType,
    operationType,
    targetId,
    payloadJson,
    baseBookingVersion,
    baseSnapshotAt,
    state,
    createdAt,
    updatedAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftEntry &&
          other.draftId == this.draftId &&
          other.ownerUid == this.ownerUid &&
          other.featureType == this.featureType &&
          other.operationType == this.operationType &&
          other.targetId == this.targetId &&
          other.payloadJson == this.payloadJson &&
          other.baseBookingVersion == this.baseBookingVersion &&
          other.baseSnapshotAt == this.baseSnapshotAt &&
          other.state == this.state &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastError == this.lastError);
}

class DraftEntriesCompanion extends UpdateCompanion<DraftEntry> {
  final Value<String> draftId;
  final Value<String> ownerUid;
  final Value<String> featureType;
  final Value<String> operationType;
  final Value<String?> targetId;
  final Value<String> payloadJson;
  final Value<int?> baseBookingVersion;
  final Value<DateTime?> baseSnapshotAt;
  final Value<String> state;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const DraftEntriesCompanion({
    this.draftId = const Value.absent(),
    this.ownerUid = const Value.absent(),
    this.featureType = const Value.absent(),
    this.operationType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.baseBookingVersion = const Value.absent(),
    this.baseSnapshotAt = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftEntriesCompanion.insert({
    required String draftId,
    required String ownerUid,
    required String featureType,
    required String operationType,
    this.targetId = const Value.absent(),
    required String payloadJson,
    this.baseBookingVersion = const Value.absent(),
    this.baseSnapshotAt = const Value.absent(),
    this.state = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : draftId = Value(draftId),
       ownerUid = Value(ownerUid),
       featureType = Value(featureType),
       operationType = Value(operationType),
       payloadJson = Value(payloadJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DraftEntry> custom({
    Expression<String>? draftId,
    Expression<String>? ownerUid,
    Expression<String>? featureType,
    Expression<String>? operationType,
    Expression<String>? targetId,
    Expression<String>? payloadJson,
    Expression<int>? baseBookingVersion,
    Expression<DateTime>? baseSnapshotAt,
    Expression<String>? state,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (draftId != null) 'draft_id': draftId,
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (featureType != null) 'feature_type': featureType,
      if (operationType != null) 'operation_type': operationType,
      if (targetId != null) 'target_id': targetId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (baseBookingVersion != null)
        'base_booking_version': baseBookingVersion,
      if (baseSnapshotAt != null) 'base_snapshot_at': baseSnapshotAt,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftEntriesCompanion copyWith({
    Value<String>? draftId,
    Value<String>? ownerUid,
    Value<String>? featureType,
    Value<String>? operationType,
    Value<String?>? targetId,
    Value<String>? payloadJson,
    Value<int?>? baseBookingVersion,
    Value<DateTime?>? baseSnapshotAt,
    Value<String>? state,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return DraftEntriesCompanion(
      draftId: draftId ?? this.draftId,
      ownerUid: ownerUid ?? this.ownerUid,
      featureType: featureType ?? this.featureType,
      operationType: operationType ?? this.operationType,
      targetId: targetId ?? this.targetId,
      payloadJson: payloadJson ?? this.payloadJson,
      baseBookingVersion: baseBookingVersion ?? this.baseBookingVersion,
      baseSnapshotAt: baseSnapshotAt ?? this.baseSnapshotAt,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (featureType.present) {
      map['feature_type'] = Variable<String>(featureType.value);
    }
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (baseBookingVersion.present) {
      map['base_booking_version'] = Variable<int>(baseBookingVersion.value);
    }
    if (baseSnapshotAt.present) {
      map['base_snapshot_at'] = Variable<DateTime>(baseSnapshotAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftEntriesCompanion(')
          ..write('draftId: $draftId, ')
          ..write('ownerUid: $ownerUid, ')
          ..write('featureType: $featureType, ')
          ..write('operationType: $operationType, ')
          ..write('targetId: $targetId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('baseBookingVersion: $baseBookingVersion, ')
          ..write('baseSnapshotAt: $baseSnapshotAt, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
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
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _encryptedFileNameMeta = const VerificationMeta(
    'encryptedFileName',
  );
  @override
  late final GeneratedColumn<String> encryptedFileName =
      GeneratedColumn<String>(
        'encrypted_file_name',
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
  static const VerificationMeta _byteSizeMeta = const VerificationMeta(
    'byteSize',
  );
  @override
  late final GeneratedColumn<int> byteSize = GeneratedColumn<int>(
    'byte_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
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
    ownerUid,
    mediaId,
    draftId,
    encryptedFileName,
    mimeType,
    byteSize,
    checksum,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft_media';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftMediaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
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
    if (data.containsKey('encrypted_file_name')) {
      context.handle(
        _encryptedFileNameMeta,
        encryptedFileName.isAcceptableOrUnknown(
          data['encrypted_file_name']!,
          _encryptedFileNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptedFileNameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('byte_size')) {
      context.handle(
        _byteSizeMeta,
        byteSize.isAcceptableOrUnknown(data['byte_size']!, _byteSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_byteSizeMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    } else if (isInserting) {
      context.missing(_checksumMeta);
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
  Set<GeneratedColumn> get $primaryKey => {ownerUid, mediaId};
  @override
  DraftMediaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftMediaEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      encryptedFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encrypted_file_name'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      byteSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_size'],
      )!,
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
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
  final String ownerUid;
  final String mediaId;
  final String draftId;

  /// Opaque filename relative to the app-private encrypted draft-media folder.
  final String encryptedFileName;
  final String mimeType;
  final int byteSize;
  final String checksum;
  final DateTime createdAt;
  const DraftMediaEntry({
    required this.ownerUid,
    required this.mediaId,
    required this.draftId,
    required this.encryptedFileName,
    required this.mimeType,
    required this.byteSize,
    required this.checksum,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['media_id'] = Variable<String>(mediaId);
    map['draft_id'] = Variable<String>(draftId);
    map['encrypted_file_name'] = Variable<String>(encryptedFileName);
    map['mime_type'] = Variable<String>(mimeType);
    map['byte_size'] = Variable<int>(byteSize);
    map['checksum'] = Variable<String>(checksum);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DraftMediaEntriesCompanion toCompanion(bool nullToAbsent) {
    return DraftMediaEntriesCompanion(
      ownerUid: Value(ownerUid),
      mediaId: Value(mediaId),
      draftId: Value(draftId),
      encryptedFileName: Value(encryptedFileName),
      mimeType: Value(mimeType),
      byteSize: Value(byteSize),
      checksum: Value(checksum),
      createdAt: Value(createdAt),
    );
  }

  factory DraftMediaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftMediaEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      draftId: serializer.fromJson<String>(json['draftId']),
      encryptedFileName: serializer.fromJson<String>(json['encryptedFileName']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      byteSize: serializer.fromJson<int>(json['byteSize']),
      checksum: serializer.fromJson<String>(json['checksum']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'mediaId': serializer.toJson<String>(mediaId),
      'draftId': serializer.toJson<String>(draftId),
      'encryptedFileName': serializer.toJson<String>(encryptedFileName),
      'mimeType': serializer.toJson<String>(mimeType),
      'byteSize': serializer.toJson<int>(byteSize),
      'checksum': serializer.toJson<String>(checksum),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DraftMediaEntry copyWith({
    String? ownerUid,
    String? mediaId,
    String? draftId,
    String? encryptedFileName,
    String? mimeType,
    int? byteSize,
    String? checksum,
    DateTime? createdAt,
  }) => DraftMediaEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    mediaId: mediaId ?? this.mediaId,
    draftId: draftId ?? this.draftId,
    encryptedFileName: encryptedFileName ?? this.encryptedFileName,
    mimeType: mimeType ?? this.mimeType,
    byteSize: byteSize ?? this.byteSize,
    checksum: checksum ?? this.checksum,
    createdAt: createdAt ?? this.createdAt,
  );
  DraftMediaEntry copyWithCompanion(DraftMediaEntriesCompanion data) {
    return DraftMediaEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      encryptedFileName: data.encryptedFileName.present
          ? data.encryptedFileName.value
          : this.encryptedFileName,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      byteSize: data.byteSize.present ? data.byteSize.value : this.byteSize,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftMediaEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('mediaId: $mediaId, ')
          ..write('draftId: $draftId, ')
          ..write('encryptedFileName: $encryptedFileName, ')
          ..write('mimeType: $mimeType, ')
          ..write('byteSize: $byteSize, ')
          ..write('checksum: $checksum, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    mediaId,
    draftId,
    encryptedFileName,
    mimeType,
    byteSize,
    checksum,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftMediaEntry &&
          other.ownerUid == this.ownerUid &&
          other.mediaId == this.mediaId &&
          other.draftId == this.draftId &&
          other.encryptedFileName == this.encryptedFileName &&
          other.mimeType == this.mimeType &&
          other.byteSize == this.byteSize &&
          other.checksum == this.checksum &&
          other.createdAt == this.createdAt);
}

class DraftMediaEntriesCompanion extends UpdateCompanion<DraftMediaEntry> {
  final Value<String> ownerUid;
  final Value<String> mediaId;
  final Value<String> draftId;
  final Value<String> encryptedFileName;
  final Value<String> mimeType;
  final Value<int> byteSize;
  final Value<String> checksum;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DraftMediaEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.draftId = const Value.absent(),
    this.encryptedFileName = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.byteSize = const Value.absent(),
    this.checksum = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftMediaEntriesCompanion.insert({
    required String ownerUid,
    required String mediaId,
    required String draftId,
    required String encryptedFileName,
    required String mimeType,
    required int byteSize,
    required String checksum,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       mediaId = Value(mediaId),
       draftId = Value(draftId),
       encryptedFileName = Value(encryptedFileName),
       mimeType = Value(mimeType),
       byteSize = Value(byteSize),
       checksum = Value(checksum),
       createdAt = Value(createdAt);
  static Insertable<DraftMediaEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? mediaId,
    Expression<String>? draftId,
    Expression<String>? encryptedFileName,
    Expression<String>? mimeType,
    Expression<int>? byteSize,
    Expression<String>? checksum,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (mediaId != null) 'media_id': mediaId,
      if (draftId != null) 'draft_id': draftId,
      if (encryptedFileName != null) 'encrypted_file_name': encryptedFileName,
      if (mimeType != null) 'mime_type': mimeType,
      if (byteSize != null) 'byte_size': byteSize,
      if (checksum != null) 'checksum': checksum,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftMediaEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? mediaId,
    Value<String>? draftId,
    Value<String>? encryptedFileName,
    Value<String>? mimeType,
    Value<int>? byteSize,
    Value<String>? checksum,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DraftMediaEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      mediaId: mediaId ?? this.mediaId,
      draftId: draftId ?? this.draftId,
      encryptedFileName: encryptedFileName ?? this.encryptedFileName,
      mimeType: mimeType ?? this.mimeType,
      byteSize: byteSize ?? this.byteSize,
      checksum: checksum ?? this.checksum,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (encryptedFileName.present) {
      map['encrypted_file_name'] = Variable<String>(encryptedFileName.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (byteSize.present) {
      map['byte_size'] = Variable<int>(byteSize.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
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
    return (StringBuffer('DraftMediaEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('mediaId: $mediaId, ')
          ..write('draftId: $draftId, ')
          ..write('encryptedFileName: $encryptedFileName, ')
          ..write('mimeType: $mimeType, ')
          ..write('byteSize: $byteSize, ')
          ..write('checksum: $checksum, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataEntriesTable extends SyncMetadataEntries
    with TableInfo<$SyncMetadataEntriesTable, SyncMetadataEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeKeyMeta = const VerificationMeta(
    'scopeKey',
  );
  @override
  late final GeneratedColumn<String> scopeKey = GeneratedColumn<String>(
    'scope_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSuccessfulSyncAtMeta =
      const VerificationMeta('lastSuccessfulSyncAt');
  @override
  late final GeneratedColumn<DateTime> lastSuccessfulSyncAt =
      GeneratedColumn<DateTime>(
        'last_successful_sync_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastAttemptAtMeta = const VerificationMeta(
    'lastAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAttemptAt =
      GeneratedColumn<DateTime>(
        'last_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerUid,
    scopeKey,
    lastSuccessfulSyncAt,
    lastAttemptAt,
    lastErrorCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMetadataEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('scope_key')) {
      context.handle(
        _scopeKeyMeta,
        scopeKey.isAcceptableOrUnknown(data['scope_key']!, _scopeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeKeyMeta);
    }
    if (data.containsKey('last_successful_sync_at')) {
      context.handle(
        _lastSuccessfulSyncAtMeta,
        lastSuccessfulSyncAt.isAcceptableOrUnknown(
          data['last_successful_sync_at']!,
          _lastSuccessfulSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_attempt_at')) {
      context.handle(
        _lastAttemptAtMeta,
        lastAttemptAt.isAcceptableOrUnknown(
          data['last_attempt_at']!,
          _lastAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerUid, scopeKey};
  @override
  SyncMetadataEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataEntry(
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      scopeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_key'],
      )!,
      lastSuccessfulSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_successful_sync_at'],
      ),
      lastAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_attempt_at'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
    );
  }

  @override
  $SyncMetadataEntriesTable createAlias(String alias) {
    return $SyncMetadataEntriesTable(attachedDatabase, alias);
  }
}

class SyncMetadataEntry extends DataClass
    implements Insertable<SyncMetadataEntry> {
  final String ownerUid;
  final String scopeKey;
  final DateTime? lastSuccessfulSyncAt;
  final DateTime? lastAttemptAt;
  final String? lastErrorCode;
  const SyncMetadataEntry({
    required this.ownerUid,
    required this.scopeKey,
    this.lastSuccessfulSyncAt,
    this.lastAttemptAt,
    this.lastErrorCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_uid'] = Variable<String>(ownerUid);
    map['scope_key'] = Variable<String>(scopeKey);
    if (!nullToAbsent || lastSuccessfulSyncAt != null) {
      map['last_successful_sync_at'] = Variable<DateTime>(lastSuccessfulSyncAt);
    }
    if (!nullToAbsent || lastAttemptAt != null) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    return map;
  }

  SyncMetadataEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataEntriesCompanion(
      ownerUid: Value(ownerUid),
      scopeKey: Value(scopeKey),
      lastSuccessfulSyncAt: lastSuccessfulSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessfulSyncAt),
      lastAttemptAt: lastAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAt),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
    );
  }

  factory SyncMetadataEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataEntry(
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      scopeKey: serializer.fromJson<String>(json['scopeKey']),
      lastSuccessfulSyncAt: serializer.fromJson<DateTime?>(
        json['lastSuccessfulSyncAt'],
      ),
      lastAttemptAt: serializer.fromJson<DateTime?>(json['lastAttemptAt']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerUid': serializer.toJson<String>(ownerUid),
      'scopeKey': serializer.toJson<String>(scopeKey),
      'lastSuccessfulSyncAt': serializer.toJson<DateTime?>(
        lastSuccessfulSyncAt,
      ),
      'lastAttemptAt': serializer.toJson<DateTime?>(lastAttemptAt),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
    };
  }

  SyncMetadataEntry copyWith({
    String? ownerUid,
    String? scopeKey,
    Value<DateTime?> lastSuccessfulSyncAt = const Value.absent(),
    Value<DateTime?> lastAttemptAt = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
  }) => SyncMetadataEntry(
    ownerUid: ownerUid ?? this.ownerUid,
    scopeKey: scopeKey ?? this.scopeKey,
    lastSuccessfulSyncAt: lastSuccessfulSyncAt.present
        ? lastSuccessfulSyncAt.value
        : this.lastSuccessfulSyncAt,
    lastAttemptAt: lastAttemptAt.present
        ? lastAttemptAt.value
        : this.lastAttemptAt,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
  );
  SyncMetadataEntry copyWithCompanion(SyncMetadataEntriesCompanion data) {
    return SyncMetadataEntry(
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      scopeKey: data.scopeKey.present ? data.scopeKey.value : this.scopeKey,
      lastSuccessfulSyncAt: data.lastSuccessfulSyncAt.present
          ? data.lastSuccessfulSyncAt.value
          : this.lastSuccessfulSyncAt,
      lastAttemptAt: data.lastAttemptAt.present
          ? data.lastAttemptAt.value
          : this.lastAttemptAt,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataEntry(')
          ..write('ownerUid: $ownerUid, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('lastSuccessfulSyncAt: $lastSuccessfulSyncAt, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastErrorCode: $lastErrorCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerUid,
    scopeKey,
    lastSuccessfulSyncAt,
    lastAttemptAt,
    lastErrorCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetadataEntry &&
          other.ownerUid == this.ownerUid &&
          other.scopeKey == this.scopeKey &&
          other.lastSuccessfulSyncAt == this.lastSuccessfulSyncAt &&
          other.lastAttemptAt == this.lastAttemptAt &&
          other.lastErrorCode == this.lastErrorCode);
}

class SyncMetadataEntriesCompanion extends UpdateCompanion<SyncMetadataEntry> {
  final Value<String> ownerUid;
  final Value<String> scopeKey;
  final Value<DateTime?> lastSuccessfulSyncAt;
  final Value<DateTime?> lastAttemptAt;
  final Value<String?> lastErrorCode;
  final Value<int> rowid;
  const SyncMetadataEntriesCompanion({
    this.ownerUid = const Value.absent(),
    this.scopeKey = const Value.absent(),
    this.lastSuccessfulSyncAt = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataEntriesCompanion.insert({
    required String ownerUid,
    required String scopeKey,
    this.lastSuccessfulSyncAt = const Value.absent(),
    this.lastAttemptAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerUid = Value(ownerUid),
       scopeKey = Value(scopeKey);
  static Insertable<SyncMetadataEntry> custom({
    Expression<String>? ownerUid,
    Expression<String>? scopeKey,
    Expression<DateTime>? lastSuccessfulSyncAt,
    Expression<DateTime>? lastAttemptAt,
    Expression<String>? lastErrorCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (scopeKey != null) 'scope_key': scopeKey,
      if (lastSuccessfulSyncAt != null)
        'last_successful_sync_at': lastSuccessfulSyncAt,
      if (lastAttemptAt != null) 'last_attempt_at': lastAttemptAt,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetadataEntriesCompanion copyWith({
    Value<String>? ownerUid,
    Value<String>? scopeKey,
    Value<DateTime?>? lastSuccessfulSyncAt,
    Value<DateTime?>? lastAttemptAt,
    Value<String?>? lastErrorCode,
    Value<int>? rowid,
  }) {
    return SyncMetadataEntriesCompanion(
      ownerUid: ownerUid ?? this.ownerUid,
      scopeKey: scopeKey ?? this.scopeKey,
      lastSuccessfulSyncAt: lastSuccessfulSyncAt ?? this.lastSuccessfulSyncAt,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (scopeKey.present) {
      map['scope_key'] = Variable<String>(scopeKey.value);
    }
    if (lastSuccessfulSyncAt.present) {
      map['last_successful_sync_at'] = Variable<DateTime>(
        lastSuccessfulSyncAt.value,
      );
    }
    if (lastAttemptAt.present) {
      map['last_attempt_at'] = Variable<DateTime>(lastAttemptAt.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataEntriesCompanion(')
          ..write('ownerUid: $ownerUid, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('lastSuccessfulSyncAt: $lastSuccessfulSyncAt, ')
          ..write('lastAttemptAt: $lastAttemptAt, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedProviderSummaryEntriesTable cachedProviderSummaryEntries =
      $CachedProviderSummaryEntriesTable(this);
  late final $CachedSearchPageEntriesTable cachedSearchPageEntries =
      $CachedSearchPageEntriesTable(this);
  late final $CachedProviderDetailEntriesTable cachedProviderDetailEntries =
      $CachedProviderDetailEntriesTable(this);
  late final $CachedProviderReviewEntriesTable cachedProviderReviewEntries =
      $CachedProviderReviewEntriesTable(this);
  late final $BookingSnapshotEntriesTable bookingSnapshotEntries =
      $BookingSnapshotEntriesTable(this);
  late final $AccountProfileCacheEntriesTable accountProfileCacheEntries =
      $AccountProfileCacheEntriesTable(this);
  late final $CacheMetadataEntriesTable cacheMetadataEntries =
      $CacheMetadataEntriesTable(this);
  late final $DraftEntriesTable draftEntries = $DraftEntriesTable(this);
  late final $DraftMediaEntriesTable draftMediaEntries =
      $DraftMediaEntriesTable(this);
  late final $SyncMetadataEntriesTable syncMetadataEntries =
      $SyncMetadataEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedProviderSummaryEntries,
    cachedSearchPageEntries,
    cachedProviderDetailEntries,
    cachedProviderReviewEntries,
    bookingSnapshotEntries,
    accountProfileCacheEntries,
    cacheMetadataEntries,
    draftEntries,
    draftMediaEntries,
    syncMetadataEntries,
  ];
}

typedef $$CachedProviderSummaryEntriesTableCreateCompanionBuilder =
    CachedProviderSummaryEntriesCompanion Function({
      required String ownerUid,
      required String providerId,
      required String displayName,
      Value<String?> photoRef,
      required String categoryId,
      required String governorateId,
      required int startingPricePiastres,
      Value<double?> rating,
      Value<int> reviewCount,
      required DateTime serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$CachedProviderSummaryEntriesTableUpdateCompanionBuilder =
    CachedProviderSummaryEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> providerId,
      Value<String> displayName,
      Value<String?> photoRef,
      Value<String> categoryId,
      Value<String> governorateId,
      Value<int> startingPricePiastres,
      Value<double?> rating,
      Value<int> reviewCount,
      Value<DateTime> serverUpdatedAt,
      Value<int> rowid,
    });

class $$CachedProviderSummaryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedProviderSummaryEntriesTable> {
  $$CachedProviderSummaryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoRef => $composableBuilder(
    column: $table.photoRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get governorateId => $composableBuilder(
    column: $table.governorateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startingPricePiastres => $composableBuilder(
    column: $table.startingPricePiastres,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedProviderSummaryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedProviderSummaryEntriesTable> {
  $$CachedProviderSummaryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoRef => $composableBuilder(
    column: $table.photoRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get governorateId => $composableBuilder(
    column: $table.governorateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startingPricePiastres => $composableBuilder(
    column: $table.startingPricePiastres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedProviderSummaryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedProviderSummaryEntriesTable> {
  $$CachedProviderSummaryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoRef =>
      $composableBuilder(column: $table.photoRef, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get governorateId => $composableBuilder(
    column: $table.governorateId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startingPricePiastres => $composableBuilder(
    column: $table.startingPricePiastres,
    builder: (column) => column,
  );

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<int> get reviewCount => $composableBuilder(
    column: $table.reviewCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
}

class $$CachedProviderSummaryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedProviderSummaryEntriesTable,
          CachedProviderSummaryEntry,
          $$CachedProviderSummaryEntriesTableFilterComposer,
          $$CachedProviderSummaryEntriesTableOrderingComposer,
          $$CachedProviderSummaryEntriesTableAnnotationComposer,
          $$CachedProviderSummaryEntriesTableCreateCompanionBuilder,
          $$CachedProviderSummaryEntriesTableUpdateCompanionBuilder,
          (
            CachedProviderSummaryEntry,
            BaseReferences<
              _$AppDatabase,
              $CachedProviderSummaryEntriesTable,
              CachedProviderSummaryEntry
            >,
          ),
          CachedProviderSummaryEntry,
          PrefetchHooks Function()
        > {
  $$CachedProviderSummaryEntriesTableTableManager(
    _$AppDatabase db,
    $CachedProviderSummaryEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedProviderSummaryEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedProviderSummaryEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedProviderSummaryEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerUid = const Value.absent(),
                Value<String> providerId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> photoRef = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> governorateId = const Value.absent(),
                Value<int> startingPricePiastres = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<int> reviewCount = const Value.absent(),
                Value<DateTime> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderSummaryEntriesCompanion(
                ownerUid: ownerUid,
                providerId: providerId,
                displayName: displayName,
                photoRef: photoRef,
                categoryId: categoryId,
                governorateId: governorateId,
                startingPricePiastres: startingPricePiastres,
                rating: rating,
                reviewCount: reviewCount,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String providerId,
                required String displayName,
                Value<String?> photoRef = const Value.absent(),
                required String categoryId,
                required String governorateId,
                required int startingPricePiastres,
                Value<double?> rating = const Value.absent(),
                Value<int> reviewCount = const Value.absent(),
                required DateTime serverUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderSummaryEntriesCompanion.insert(
                ownerUid: ownerUid,
                providerId: providerId,
                displayName: displayName,
                photoRef: photoRef,
                categoryId: categoryId,
                governorateId: governorateId,
                startingPricePiastres: startingPricePiastres,
                rating: rating,
                reviewCount: reviewCount,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedProviderSummaryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedProviderSummaryEntriesTable,
      CachedProviderSummaryEntry,
      $$CachedProviderSummaryEntriesTableFilterComposer,
      $$CachedProviderSummaryEntriesTableOrderingComposer,
      $$CachedProviderSummaryEntriesTableAnnotationComposer,
      $$CachedProviderSummaryEntriesTableCreateCompanionBuilder,
      $$CachedProviderSummaryEntriesTableUpdateCompanionBuilder,
      (
        CachedProviderSummaryEntry,
        BaseReferences<
          _$AppDatabase,
          $CachedProviderSummaryEntriesTable,
          CachedProviderSummaryEntry
        >,
      ),
      CachedProviderSummaryEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedSearchPageEntriesTableCreateCompanionBuilder =
    CachedSearchPageEntriesCompanion Function({
      required String ownerUid,
      required String queryKey,
      Value<String> pageCursor,
      required String orderedProviderIdsJson,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$CachedSearchPageEntriesTableUpdateCompanionBuilder =
    CachedSearchPageEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> queryKey,
      Value<String> pageCursor,
      Value<String> orderedProviderIdsJson,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$CachedSearchPageEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedSearchPageEntriesTable> {
  $$CachedSearchPageEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get queryKey => $composableBuilder(
    column: $table.queryKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageCursor => $composableBuilder(
    column: $table.pageCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderedProviderIdsJson => $composableBuilder(
    column: $table.orderedProviderIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedSearchPageEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedSearchPageEntriesTable> {
  $$CachedSearchPageEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get queryKey => $composableBuilder(
    column: $table.queryKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageCursor => $composableBuilder(
    column: $table.pageCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderedProviderIdsJson => $composableBuilder(
    column: $table.orderedProviderIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedSearchPageEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedSearchPageEntriesTable> {
  $$CachedSearchPageEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get queryKey =>
      $composableBuilder(column: $table.queryKey, builder: (column) => column);

  GeneratedColumn<String> get pageCursor => $composableBuilder(
    column: $table.pageCursor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orderedProviderIdsJson => $composableBuilder(
    column: $table.orderedProviderIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$CachedSearchPageEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedSearchPageEntriesTable,
          CachedSearchPageEntry,
          $$CachedSearchPageEntriesTableFilterComposer,
          $$CachedSearchPageEntriesTableOrderingComposer,
          $$CachedSearchPageEntriesTableAnnotationComposer,
          $$CachedSearchPageEntriesTableCreateCompanionBuilder,
          $$CachedSearchPageEntriesTableUpdateCompanionBuilder,
          (
            CachedSearchPageEntry,
            BaseReferences<
              _$AppDatabase,
              $CachedSearchPageEntriesTable,
              CachedSearchPageEntry
            >,
          ),
          CachedSearchPageEntry,
          PrefetchHooks Function()
        > {
  $$CachedSearchPageEntriesTableTableManager(
    _$AppDatabase db,
    $CachedSearchPageEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedSearchPageEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedSearchPageEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedSearchPageEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerUid = const Value.absent(),
                Value<String> queryKey = const Value.absent(),
                Value<String> pageCursor = const Value.absent(),
                Value<String> orderedProviderIdsJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedSearchPageEntriesCompanion(
                ownerUid: ownerUid,
                queryKey: queryKey,
                pageCursor: pageCursor,
                orderedProviderIdsJson: orderedProviderIdsJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String queryKey,
                Value<String> pageCursor = const Value.absent(),
                required String orderedProviderIdsJson,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedSearchPageEntriesCompanion.insert(
                ownerUid: ownerUid,
                queryKey: queryKey,
                pageCursor: pageCursor,
                orderedProviderIdsJson: orderedProviderIdsJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedSearchPageEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedSearchPageEntriesTable,
      CachedSearchPageEntry,
      $$CachedSearchPageEntriesTableFilterComposer,
      $$CachedSearchPageEntriesTableOrderingComposer,
      $$CachedSearchPageEntriesTableAnnotationComposer,
      $$CachedSearchPageEntriesTableCreateCompanionBuilder,
      $$CachedSearchPageEntriesTableUpdateCompanionBuilder,
      (
        CachedSearchPageEntry,
        BaseReferences<
          _$AppDatabase,
          $CachedSearchPageEntriesTable,
          CachedSearchPageEntry
        >,
      ),
      CachedSearchPageEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedProviderDetailEntriesTableCreateCompanionBuilder =
    CachedProviderDetailEntriesCompanion Function({
      required String ownerUid,
      required String providerId,
      required String profileFieldsJson,
      required String serviceSnapshotJson,
      required String coverageSummaryJson,
      required String scheduleSummaryJson,
      required DateTime serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$CachedProviderDetailEntriesTableUpdateCompanionBuilder =
    CachedProviderDetailEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> providerId,
      Value<String> profileFieldsJson,
      Value<String> serviceSnapshotJson,
      Value<String> coverageSummaryJson,
      Value<String> scheduleSummaryJson,
      Value<DateTime> serverUpdatedAt,
      Value<int> rowid,
    });

class $$CachedProviderDetailEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedProviderDetailEntriesTable> {
  $$CachedProviderDetailEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get profileFieldsJson => $composableBuilder(
    column: $table.profileFieldsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serviceSnapshotJson => $composableBuilder(
    column: $table.serviceSnapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverageSummaryJson => $composableBuilder(
    column: $table.coverageSummaryJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleSummaryJson => $composableBuilder(
    column: $table.scheduleSummaryJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedProviderDetailEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedProviderDetailEntriesTable> {
  $$CachedProviderDetailEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get profileFieldsJson => $composableBuilder(
    column: $table.profileFieldsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serviceSnapshotJson => $composableBuilder(
    column: $table.serviceSnapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverageSummaryJson => $composableBuilder(
    column: $table.coverageSummaryJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleSummaryJson => $composableBuilder(
    column: $table.scheduleSummaryJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedProviderDetailEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedProviderDetailEntriesTable> {
  $$CachedProviderDetailEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get profileFieldsJson => $composableBuilder(
    column: $table.profileFieldsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serviceSnapshotJson => $composableBuilder(
    column: $table.serviceSnapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverageSummaryJson => $composableBuilder(
    column: $table.coverageSummaryJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduleSummaryJson => $composableBuilder(
    column: $table.scheduleSummaryJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
}

class $$CachedProviderDetailEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedProviderDetailEntriesTable,
          CachedProviderDetailEntry,
          $$CachedProviderDetailEntriesTableFilterComposer,
          $$CachedProviderDetailEntriesTableOrderingComposer,
          $$CachedProviderDetailEntriesTableAnnotationComposer,
          $$CachedProviderDetailEntriesTableCreateCompanionBuilder,
          $$CachedProviderDetailEntriesTableUpdateCompanionBuilder,
          (
            CachedProviderDetailEntry,
            BaseReferences<
              _$AppDatabase,
              $CachedProviderDetailEntriesTable,
              CachedProviderDetailEntry
            >,
          ),
          CachedProviderDetailEntry,
          PrefetchHooks Function()
        > {
  $$CachedProviderDetailEntriesTableTableManager(
    _$AppDatabase db,
    $CachedProviderDetailEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedProviderDetailEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedProviderDetailEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedProviderDetailEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerUid = const Value.absent(),
                Value<String> providerId = const Value.absent(),
                Value<String> profileFieldsJson = const Value.absent(),
                Value<String> serviceSnapshotJson = const Value.absent(),
                Value<String> coverageSummaryJson = const Value.absent(),
                Value<String> scheduleSummaryJson = const Value.absent(),
                Value<DateTime> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderDetailEntriesCompanion(
                ownerUid: ownerUid,
                providerId: providerId,
                profileFieldsJson: profileFieldsJson,
                serviceSnapshotJson: serviceSnapshotJson,
                coverageSummaryJson: coverageSummaryJson,
                scheduleSummaryJson: scheduleSummaryJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String providerId,
                required String profileFieldsJson,
                required String serviceSnapshotJson,
                required String coverageSummaryJson,
                required String scheduleSummaryJson,
                required DateTime serverUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderDetailEntriesCompanion.insert(
                ownerUid: ownerUid,
                providerId: providerId,
                profileFieldsJson: profileFieldsJson,
                serviceSnapshotJson: serviceSnapshotJson,
                coverageSummaryJson: coverageSummaryJson,
                scheduleSummaryJson: scheduleSummaryJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedProviderDetailEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedProviderDetailEntriesTable,
      CachedProviderDetailEntry,
      $$CachedProviderDetailEntriesTableFilterComposer,
      $$CachedProviderDetailEntriesTableOrderingComposer,
      $$CachedProviderDetailEntriesTableAnnotationComposer,
      $$CachedProviderDetailEntriesTableCreateCompanionBuilder,
      $$CachedProviderDetailEntriesTableUpdateCompanionBuilder,
      (
        CachedProviderDetailEntry,
        BaseReferences<
          _$AppDatabase,
          $CachedProviderDetailEntriesTable,
          CachedProviderDetailEntry
        >,
      ),
      CachedProviderDetailEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedProviderReviewEntriesTableCreateCompanionBuilder =
    CachedProviderReviewEntriesCompanion Function({
      required String ownerUid,
      required String reviewId,
      required String providerId,
      required double rating,
      required String comment,
      Value<String?> reply,
      required DateTime serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$CachedProviderReviewEntriesTableUpdateCompanionBuilder =
    CachedProviderReviewEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> reviewId,
      Value<String> providerId,
      Value<double> rating,
      Value<String> comment,
      Value<String?> reply,
      Value<DateTime> serverUpdatedAt,
      Value<int> rowid,
    });

class $$CachedProviderReviewEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedProviderReviewEntriesTable> {
  $$CachedProviderReviewEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewId => $composableBuilder(
    column: $table.reviewId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedProviderReviewEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedProviderReviewEntriesTable> {
  $$CachedProviderReviewEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewId => $composableBuilder(
    column: $table.reviewId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedProviderReviewEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedProviderReviewEntriesTable> {
  $$CachedProviderReviewEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get reviewId =>
      $composableBuilder(column: $table.reviewId, builder: (column) => column);

  GeneratedColumn<String> get providerId => $composableBuilder(
    column: $table.providerId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<String> get reply =>
      $composableBuilder(column: $table.reply, builder: (column) => column);

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
}

class $$CachedProviderReviewEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedProviderReviewEntriesTable,
          CachedProviderReviewEntry,
          $$CachedProviderReviewEntriesTableFilterComposer,
          $$CachedProviderReviewEntriesTableOrderingComposer,
          $$CachedProviderReviewEntriesTableAnnotationComposer,
          $$CachedProviderReviewEntriesTableCreateCompanionBuilder,
          $$CachedProviderReviewEntriesTableUpdateCompanionBuilder,
          (
            CachedProviderReviewEntry,
            BaseReferences<
              _$AppDatabase,
              $CachedProviderReviewEntriesTable,
              CachedProviderReviewEntry
            >,
          ),
          CachedProviderReviewEntry,
          PrefetchHooks Function()
        > {
  $$CachedProviderReviewEntriesTableTableManager(
    _$AppDatabase db,
    $CachedProviderReviewEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedProviderReviewEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedProviderReviewEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedProviderReviewEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerUid = const Value.absent(),
                Value<String> reviewId = const Value.absent(),
                Value<String> providerId = const Value.absent(),
                Value<double> rating = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<String?> reply = const Value.absent(),
                Value<DateTime> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderReviewEntriesCompanion(
                ownerUid: ownerUid,
                reviewId: reviewId,
                providerId: providerId,
                rating: rating,
                comment: comment,
                reply: reply,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String reviewId,
                required String providerId,
                required double rating,
                required String comment,
                Value<String?> reply = const Value.absent(),
                required DateTime serverUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedProviderReviewEntriesCompanion.insert(
                ownerUid: ownerUid,
                reviewId: reviewId,
                providerId: providerId,
                rating: rating,
                comment: comment,
                reply: reply,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedProviderReviewEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedProviderReviewEntriesTable,
      CachedProviderReviewEntry,
      $$CachedProviderReviewEntriesTableFilterComposer,
      $$CachedProviderReviewEntriesTableOrderingComposer,
      $$CachedProviderReviewEntriesTableAnnotationComposer,
      $$CachedProviderReviewEntriesTableCreateCompanionBuilder,
      $$CachedProviderReviewEntriesTableUpdateCompanionBuilder,
      (
        CachedProviderReviewEntry,
        BaseReferences<
          _$AppDatabase,
          $CachedProviderReviewEntriesTable,
          CachedProviderReviewEntry
        >,
      ),
      CachedProviderReviewEntry,
      PrefetchHooks Function()
    >;
typedef $$BookingSnapshotEntriesTableCreateCompanionBuilder =
    BookingSnapshotEntriesCompanion Function({
      required String ownerUid,
      required String bookingId,
      required String role,
      required String statusSnapshot,
      required int version,
      required String otherPartySummaryJson,
      Value<String?> appointmentJson,
      Value<String?> addressSnapshotJson,
      required DateTime serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$BookingSnapshotEntriesTableUpdateCompanionBuilder =
    BookingSnapshotEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> bookingId,
      Value<String> role,
      Value<String> statusSnapshot,
      Value<int> version,
      Value<String> otherPartySummaryJson,
      Value<String?> appointmentJson,
      Value<String?> addressSnapshotJson,
      Value<DateTime> serverUpdatedAt,
      Value<int> rowid,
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
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookingId => $composableBuilder(
    column: $table.bookingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherPartySummaryJson => $composableBuilder(
    column: $table.otherPartySummaryJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appointmentJson => $composableBuilder(
    column: $table.appointmentJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get addressSnapshotJson => $composableBuilder(
    column: $table.addressSnapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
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
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookingId => $composableBuilder(
    column: $table.bookingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherPartySummaryJson => $composableBuilder(
    column: $table.otherPartySummaryJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appointmentJson => $composableBuilder(
    column: $table.appointmentJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get addressSnapshotJson => $composableBuilder(
    column: $table.addressSnapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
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
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get bookingId =>
      $composableBuilder(column: $table.bookingId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get statusSnapshot => $composableBuilder(
    column: $table.statusSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get otherPartySummaryJson => $composableBuilder(
    column: $table.otherPartySummaryJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appointmentJson => $composableBuilder(
    column: $table.appointmentJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get addressSnapshotJson => $composableBuilder(
    column: $table.addressSnapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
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
                Value<String> ownerUid = const Value.absent(),
                Value<String> bookingId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> statusSnapshot = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> otherPartySummaryJson = const Value.absent(),
                Value<String?> appointmentJson = const Value.absent(),
                Value<String?> addressSnapshotJson = const Value.absent(),
                Value<DateTime> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookingSnapshotEntriesCompanion(
                ownerUid: ownerUid,
                bookingId: bookingId,
                role: role,
                statusSnapshot: statusSnapshot,
                version: version,
                otherPartySummaryJson: otherPartySummaryJson,
                appointmentJson: appointmentJson,
                addressSnapshotJson: addressSnapshotJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String bookingId,
                required String role,
                required String statusSnapshot,
                required int version,
                required String otherPartySummaryJson,
                Value<String?> appointmentJson = const Value.absent(),
                Value<String?> addressSnapshotJson = const Value.absent(),
                required DateTime serverUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BookingSnapshotEntriesCompanion.insert(
                ownerUid: ownerUid,
                bookingId: bookingId,
                role: role,
                statusSnapshot: statusSnapshot,
                version: version,
                otherPartySummaryJson: otherPartySummaryJson,
                appointmentJson: appointmentJson,
                addressSnapshotJson: addressSnapshotJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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
      required String ownerUid,
      required String fixedRole,
      required String displayFieldsJson,
      required String profilePayloadJson,
      required DateTime serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$AccountProfileCacheEntriesTableUpdateCompanionBuilder =
    AccountProfileCacheEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> fixedRole,
      Value<String> displayFieldsJson,
      Value<String> profilePayloadJson,
      Value<DateTime> serverUpdatedAt,
      Value<int> rowid,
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
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fixedRole => $composableBuilder(
    column: $table.fixedRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayFieldsJson => $composableBuilder(
    column: $table.displayFieldsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get profilePayloadJson => $composableBuilder(
    column: $table.profilePayloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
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
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fixedRole => $composableBuilder(
    column: $table.fixedRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayFieldsJson => $composableBuilder(
    column: $table.displayFieldsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get profilePayloadJson => $composableBuilder(
    column: $table.profilePayloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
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
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get fixedRole =>
      $composableBuilder(column: $table.fixedRole, builder: (column) => column);

  GeneratedColumn<String> get displayFieldsJson => $composableBuilder(
    column: $table.displayFieldsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get profilePayloadJson => $composableBuilder(
    column: $table.profilePayloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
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
                Value<String> ownerUid = const Value.absent(),
                Value<String> fixedRole = const Value.absent(),
                Value<String> displayFieldsJson = const Value.absent(),
                Value<String> profilePayloadJson = const Value.absent(),
                Value<DateTime> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountProfileCacheEntriesCompanion(
                ownerUid: ownerUid,
                fixedRole: fixedRole,
                displayFieldsJson: displayFieldsJson,
                profilePayloadJson: profilePayloadJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String fixedRole,
                required String displayFieldsJson,
                required String profilePayloadJson,
                required DateTime serverUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AccountProfileCacheEntriesCompanion.insert(
                ownerUid: ownerUid,
                fixedRole: fixedRole,
                displayFieldsJson: displayFieldsJson,
                profilePayloadJson: profilePayloadJson,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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
typedef $$CacheMetadataEntriesTableCreateCompanionBuilder =
    CacheMetadataEntriesCompanion Function({
      required String ownerUid,
      required String cacheKey,
      required String dataType,
      required DateTime fetchedAt,
      Value<DateTime?> expiresAt,
      Value<String?> serverVersion,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$CacheMetadataEntriesTableUpdateCompanionBuilder =
    CacheMetadataEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> cacheKey,
      Value<String> dataType,
      Value<DateTime> fetchedAt,
      Value<DateTime?> expiresAt,
      Value<String?> serverVersion,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastError,
      Value<int> rowid,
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
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dataType => $composableBuilder(
    column: $table.dataType,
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

  ColumnFilters<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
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
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dataType => $composableBuilder(
    column: $table.dataType,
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

  ColumnOrderings<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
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
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get dataType =>
      $composableBuilder(column: $table.dataType, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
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
                Value<String> ownerUid = const Value.absent(),
                Value<String> cacheKey = const Value.absent(),
                Value<String> dataType = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> serverVersion = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheMetadataEntriesCompanion(
                ownerUid: ownerUid,
                cacheKey: cacheKey,
                dataType: dataType,
                fetchedAt: fetchedAt,
                expiresAt: expiresAt,
                serverVersion: serverVersion,
                lastAttemptAt: lastAttemptAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String cacheKey,
                required String dataType,
                required DateTime fetchedAt,
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> serverVersion = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheMetadataEntriesCompanion.insert(
                ownerUid: ownerUid,
                cacheKey: cacheKey,
                dataType: dataType,
                fetchedAt: fetchedAt,
                expiresAt: expiresAt,
                serverVersion: serverVersion,
                lastAttemptAt: lastAttemptAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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
typedef $$DraftEntriesTableCreateCompanionBuilder =
    DraftEntriesCompanion Function({
      required String draftId,
      required String ownerUid,
      required String featureType,
      required String operationType,
      Value<String?> targetId,
      required String payloadJson,
      Value<int?> baseBookingVersion,
      Value<DateTime?> baseSnapshotAt,
      Value<String> state,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$DraftEntriesTableUpdateCompanionBuilder =
    DraftEntriesCompanion Function({
      Value<String> draftId,
      Value<String> ownerUid,
      Value<String> featureType,
      Value<String> operationType,
      Value<String?> targetId,
      Value<String> payloadJson,
      Value<int?> baseBookingVersion,
      Value<DateTime?> baseSnapshotAt,
      Value<String> state,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> lastError,
      Value<int> rowid,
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
  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get featureType => $composableBuilder(
    column: $table.featureType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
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

  ColumnFilters<int> get baseBookingVersion => $composableBuilder(
    column: $table.baseBookingVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get baseSnapshotAt => $composableBuilder(
    column: $table.baseSnapshotAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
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

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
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
  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get featureType => $composableBuilder(
    column: $table.featureType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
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

  ColumnOrderings<int> get baseBookingVersion => $composableBuilder(
    column: $table.baseBookingVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get baseSnapshotAt => $composableBuilder(
    column: $table.baseSnapshotAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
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

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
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
  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get featureType => $composableBuilder(
    column: $table.featureType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseBookingVersion => $composableBuilder(
    column: $table.baseBookingVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get baseSnapshotAt => $composableBuilder(
    column: $table.baseSnapshotAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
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
                Value<String> draftId = const Value.absent(),
                Value<String> ownerUid = const Value.absent(),
                Value<String> featureType = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int?> baseBookingVersion = const Value.absent(),
                Value<DateTime?> baseSnapshotAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftEntriesCompanion(
                draftId: draftId,
                ownerUid: ownerUid,
                featureType: featureType,
                operationType: operationType,
                targetId: targetId,
                payloadJson: payloadJson,
                baseBookingVersion: baseBookingVersion,
                baseSnapshotAt: baseSnapshotAt,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String draftId,
                required String ownerUid,
                required String featureType,
                required String operationType,
                Value<String?> targetId = const Value.absent(),
                required String payloadJson,
                Value<int?> baseBookingVersion = const Value.absent(),
                Value<DateTime?> baseSnapshotAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftEntriesCompanion.insert(
                draftId: draftId,
                ownerUid: ownerUid,
                featureType: featureType,
                operationType: operationType,
                targetId: targetId,
                payloadJson: payloadJson,
                baseBookingVersion: baseBookingVersion,
                baseSnapshotAt: baseSnapshotAt,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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
      required String ownerUid,
      required String mediaId,
      required String draftId,
      required String encryptedFileName,
      required String mimeType,
      required int byteSize,
      required String checksum,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$DraftMediaEntriesTableUpdateCompanionBuilder =
    DraftMediaEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> mediaId,
      Value<String> draftId,
      Value<String> encryptedFileName,
      Value<String> mimeType,
      Value<int> byteSize,
      Value<String> checksum,
      Value<DateTime> createdAt,
      Value<int> rowid,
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
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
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

  ColumnFilters<String> get encryptedFileName => $composableBuilder(
    column: $table.encryptedFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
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
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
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

  ColumnOrderings<String> get encryptedFileName => $composableBuilder(
    column: $table.encryptedFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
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
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get encryptedFileName => $composableBuilder(
    column: $table.encryptedFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get byteSize =>
      $composableBuilder(column: $table.byteSize, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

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
                Value<String> ownerUid = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<String> encryptedFileName = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int> byteSize = const Value.absent(),
                Value<String> checksum = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftMediaEntriesCompanion(
                ownerUid: ownerUid,
                mediaId: mediaId,
                draftId: draftId,
                encryptedFileName: encryptedFileName,
                mimeType: mimeType,
                byteSize: byteSize,
                checksum: checksum,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String mediaId,
                required String draftId,
                required String encryptedFileName,
                required String mimeType,
                required int byteSize,
                required String checksum,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DraftMediaEntriesCompanion.insert(
                ownerUid: ownerUid,
                mediaId: mediaId,
                draftId: draftId,
                encryptedFileName: encryptedFileName,
                mimeType: mimeType,
                byteSize: byteSize,
                checksum: checksum,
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
typedef $$SyncMetadataEntriesTableCreateCompanionBuilder =
    SyncMetadataEntriesCompanion Function({
      required String ownerUid,
      required String scopeKey,
      Value<DateTime?> lastSuccessfulSyncAt,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });
typedef $$SyncMetadataEntriesTableUpdateCompanionBuilder =
    SyncMetadataEntriesCompanion Function({
      Value<String> ownerUid,
      Value<String> scopeKey,
      Value<DateTime?> lastSuccessfulSyncAt,
      Value<DateTime?> lastAttemptAt,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });

class $$SyncMetadataEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetadataEntriesTable> {
  $$SyncMetadataEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSuccessfulSyncAt => $composableBuilder(
    column: $table.lastSuccessfulSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetadataEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetadataEntriesTable> {
  $$SyncMetadataEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSuccessfulSyncAt => $composableBuilder(
    column: $table.lastSuccessfulSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetadataEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetadataEntriesTable> {
  $$SyncMetadataEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get scopeKey =>
      $composableBuilder(column: $table.scopeKey, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSuccessfulSyncAt => $composableBuilder(
    column: $table.lastSuccessfulSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastAttemptAt => $composableBuilder(
    column: $table.lastAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );
}

class $$SyncMetadataEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetadataEntriesTable,
          SyncMetadataEntry,
          $$SyncMetadataEntriesTableFilterComposer,
          $$SyncMetadataEntriesTableOrderingComposer,
          $$SyncMetadataEntriesTableAnnotationComposer,
          $$SyncMetadataEntriesTableCreateCompanionBuilder,
          $$SyncMetadataEntriesTableUpdateCompanionBuilder,
          (
            SyncMetadataEntry,
            BaseReferences<
              _$AppDatabase,
              $SyncMetadataEntriesTable,
              SyncMetadataEntry
            >,
          ),
          SyncMetadataEntry,
          PrefetchHooks Function()
        > {
  $$SyncMetadataEntriesTableTableManager(
    _$AppDatabase db,
    $SyncMetadataEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetadataEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetadataEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SyncMetadataEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerUid = const Value.absent(),
                Value<String> scopeKey = const Value.absent(),
                Value<DateTime?> lastSuccessfulSyncAt = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataEntriesCompanion(
                ownerUid: ownerUid,
                scopeKey: scopeKey,
                lastSuccessfulSyncAt: lastSuccessfulSyncAt,
                lastAttemptAt: lastAttemptAt,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerUid,
                required String scopeKey,
                Value<DateTime?> lastSuccessfulSyncAt = const Value.absent(),
                Value<DateTime?> lastAttemptAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataEntriesCompanion.insert(
                ownerUid: ownerUid,
                scopeKey: scopeKey,
                lastSuccessfulSyncAt: lastSuccessfulSyncAt,
                lastAttemptAt: lastAttemptAt,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetadataEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetadataEntriesTable,
      SyncMetadataEntry,
      $$SyncMetadataEntriesTableFilterComposer,
      $$SyncMetadataEntriesTableOrderingComposer,
      $$SyncMetadataEntriesTableAnnotationComposer,
      $$SyncMetadataEntriesTableCreateCompanionBuilder,
      $$SyncMetadataEntriesTableUpdateCompanionBuilder,
      (
        SyncMetadataEntry,
        BaseReferences<
          _$AppDatabase,
          $SyncMetadataEntriesTable,
          SyncMetadataEntry
        >,
      ),
      SyncMetadataEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedProviderSummaryEntriesTableTableManager
  get cachedProviderSummaryEntries =>
      $$CachedProviderSummaryEntriesTableTableManager(
        _db,
        _db.cachedProviderSummaryEntries,
      );
  $$CachedSearchPageEntriesTableTableManager get cachedSearchPageEntries =>
      $$CachedSearchPageEntriesTableTableManager(
        _db,
        _db.cachedSearchPageEntries,
      );
  $$CachedProviderDetailEntriesTableTableManager
  get cachedProviderDetailEntries =>
      $$CachedProviderDetailEntriesTableTableManager(
        _db,
        _db.cachedProviderDetailEntries,
      );
  $$CachedProviderReviewEntriesTableTableManager
  get cachedProviderReviewEntries =>
      $$CachedProviderReviewEntriesTableTableManager(
        _db,
        _db.cachedProviderReviewEntries,
      );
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
  $$CacheMetadataEntriesTableTableManager get cacheMetadataEntries =>
      $$CacheMetadataEntriesTableTableManager(_db, _db.cacheMetadataEntries);
  $$DraftEntriesTableTableManager get draftEntries =>
      $$DraftEntriesTableTableManager(_db, _db.draftEntries);
  $$DraftMediaEntriesTableTableManager get draftMediaEntries =>
      $$DraftMediaEntriesTableTableManager(_db, _db.draftMediaEntries);
  $$SyncMetadataEntriesTableTableManager get syncMetadataEntries =>
      $$SyncMetadataEntriesTableTableManager(_db, _db.syncMetadataEntries);
}
