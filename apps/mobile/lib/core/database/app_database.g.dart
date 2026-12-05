// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class Payments extends Table with TableInfo<Payments, PaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Payments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  late final GeneratedColumnWithTypeConverter<Decimal, String> amount =
      GeneratedColumn<String>(
        'amount',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<Decimal>(Payments.$converteramount);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'MYR\'',
    defaultValue: const CustomExpression('\'MYR\''),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ownTransferMeta = const VerificationMeta(
    'ownTransfer',
  );
  late final GeneratedColumn<bool> ownTransfer = GeneratedColumn<bool>(
    'ownTransfer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _counterpartyNameMeta = const VerificationMeta(
    'counterpartyName',
  );
  late final GeneratedColumn<String> counterpartyName = GeneratedColumn<String>(
    'counterpartyName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _counterpartyClassMeta = const VerificationMeta(
    'counterpartyClass',
  );
  late final GeneratedColumn<String> counterpartyClass =
      GeneratedColumn<String>(
        'counterpartyClass',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'unknown\'',
        defaultValue: const CustomExpression('\'unknown\''),
      );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'categoryId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  late final GeneratedColumn<int> paidAt = GeneratedColumn<int>(
    'paidAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourcePackageMeta = const VerificationMeta(
    'sourcePackage',
  );
  late final GeneratedColumn<String> sourcePackage = GeneratedColumn<String>(
    'sourcePackage',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _rawNotificationTextMeta =
      const VerificationMeta('rawNotificationText');
  late final GeneratedColumn<String> rawNotificationText =
      GeneratedColumn<String>(
        'rawNotificationText',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _notificationKeyMeta = const VerificationMeta(
    'notificationKey',
  );
  late final GeneratedColumn<String> notificationKey = GeneratedColumn<String>(
    'notificationKey',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dedupKeyMeta = const VerificationMeta(
    'dedupKey',
  );
  late final GeneratedColumn<String> dedupKey = GeneratedColumn<String>(
    'dedupKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _captureFormatMeta = const VerificationMeta(
    'captureFormat',
  );
  late final GeneratedColumn<String> captureFormat = GeneratedColumn<String>(
    'captureFormat',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'known\'',
    defaultValue: const CustomExpression('\'known\''),
  );
  static const VerificationMeta _editedMeta = const VerificationMeta('edited');
  late final GeneratedColumn<bool> edited = GeneratedColumn<bool>(
    'edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _hiddenFromLeaderboardsMeta =
      const VerificationMeta('hiddenFromLeaderboards');
  late final GeneratedColumn<bool> hiddenFromLeaderboards =
      GeneratedColumn<bool>(
        'hiddenFromLeaderboards',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT FALSE',
        defaultValue: const CustomExpression('FALSE'),
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deletedAt',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'syncState',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'dirty\'',
    defaultValue: const CustomExpression('\'dirty\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    amount,
    currency,
    type,
    ownTransfer,
    counterpartyName,
    counterpartyKey,
    counterpartyClass,
    categoryId,
    note,
    paidAt,
    source,
    sourcePackage,
    rawNotificationText,
    notificationKey,
    dedupKey,
    captureFormat,
    edited,
    hiddenFromLeaderboards,
    createdAt,
    updatedAt,
    deletedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('ownTransfer')) {
      context.handle(
        _ownTransferMeta,
        ownTransfer.isAcceptableOrUnknown(
          data['ownTransfer']!,
          _ownTransferMeta,
        ),
      );
    }
    if (data.containsKey('counterpartyName')) {
      context.handle(
        _counterpartyNameMeta,
        counterpartyName.isAcceptableOrUnknown(
          data['counterpartyName']!,
          _counterpartyNameMeta,
        ),
      );
    }
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    }
    if (data.containsKey('counterpartyClass')) {
      context.handle(
        _counterpartyClassMeta,
        counterpartyClass.isAcceptableOrUnknown(
          data['counterpartyClass']!,
          _counterpartyClassMeta,
        ),
      );
    }
    if (data.containsKey('categoryId')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['categoryId']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('paidAt')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paidAt']!, _paidAtMeta),
      );
    } else if (isInserting) {
      context.missing(_paidAtMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('sourcePackage')) {
      context.handle(
        _sourcePackageMeta,
        sourcePackage.isAcceptableOrUnknown(
          data['sourcePackage']!,
          _sourcePackageMeta,
        ),
      );
    }
    if (data.containsKey('rawNotificationText')) {
      context.handle(
        _rawNotificationTextMeta,
        rawNotificationText.isAcceptableOrUnknown(
          data['rawNotificationText']!,
          _rawNotificationTextMeta,
        ),
      );
    }
    if (data.containsKey('notificationKey')) {
      context.handle(
        _notificationKeyMeta,
        notificationKey.isAcceptableOrUnknown(
          data['notificationKey']!,
          _notificationKeyMeta,
        ),
      );
    }
    if (data.containsKey('dedupKey')) {
      context.handle(
        _dedupKeyMeta,
        dedupKey.isAcceptableOrUnknown(data['dedupKey']!, _dedupKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupKeyMeta);
    }
    if (data.containsKey('captureFormat')) {
      context.handle(
        _captureFormatMeta,
        captureFormat.isAcceptableOrUnknown(
          data['captureFormat']!,
          _captureFormatMeta,
        ),
      );
    }
    if (data.containsKey('edited')) {
      context.handle(
        _editedMeta,
        edited.isAcceptableOrUnknown(data['edited']!, _editedMeta),
      );
    }
    if (data.containsKey('hiddenFromLeaderboards')) {
      context.handle(
        _hiddenFromLeaderboardsMeta,
        hiddenFromLeaderboards.isAcceptableOrUnknown(
          data['hiddenFromLeaderboards']!,
          _hiddenFromLeaderboardsMeta,
        ),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deletedAt')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deletedAt']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('syncState')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['syncState']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      amount: Payments.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}amount'],
        )!,
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      ownTransfer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ownTransfer'],
      )!,
      counterpartyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyName'],
      )!,
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      counterpartyClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyClass'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoryId'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paidAt'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      sourcePackage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourcePackage'],
      ),
      rawNotificationText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rawNotificationText'],
      ),
      notificationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notificationKey'],
      ),
      dedupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupKey'],
      )!,
      captureFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}captureFormat'],
      )!,
      edited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}edited'],
      )!,
      hiddenFromLeaderboards: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hiddenFromLeaderboards'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deletedAt'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}syncState'],
      )!,
    );
  }

  @override
  Payments createAlias(String alias) {
    return Payments(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converteramount =
      const MoneyConverter();
  @override
  bool get dontWriteConstraints => true;
}

class PaymentRow extends DataClass implements Insertable<PaymentRow> {
  final String id;
  final Decimal amount;
  final String currency;
  final String type;
  final bool ownTransfer;
  final String counterpartyName;
  final String counterpartyKey;
  final String counterpartyClass;
  final String? categoryId;
  final String? note;
  final int paidAt;
  final String source;
  final String? sourcePackage;
  final String? rawNotificationText;
  final String? notificationKey;
  final String dedupKey;
  final String captureFormat;
  final bool edited;
  final bool hiddenFromLeaderboards;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final String syncState;
  const PaymentRow({
    required this.id,
    required this.amount,
    required this.currency,
    required this.type,
    required this.ownTransfer,
    required this.counterpartyName,
    required this.counterpartyKey,
    required this.counterpartyClass,
    this.categoryId,
    this.note,
    required this.paidAt,
    required this.source,
    this.sourcePackage,
    this.rawNotificationText,
    this.notificationKey,
    required this.dedupKey,
    required this.captureFormat,
    required this.edited,
    required this.hiddenFromLeaderboards,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['amount'] = Variable<String>(Payments.$converteramount.toSql(amount));
    }
    map['currency'] = Variable<String>(currency);
    map['type'] = Variable<String>(type);
    map['ownTransfer'] = Variable<bool>(ownTransfer);
    map['counterpartyName'] = Variable<String>(counterpartyName);
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['counterpartyClass'] = Variable<String>(counterpartyClass);
    if (!nullToAbsent || categoryId != null) {
      map['categoryId'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['paidAt'] = Variable<int>(paidAt);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || sourcePackage != null) {
      map['sourcePackage'] = Variable<String>(sourcePackage);
    }
    if (!nullToAbsent || rawNotificationText != null) {
      map['rawNotificationText'] = Variable<String>(rawNotificationText);
    }
    if (!nullToAbsent || notificationKey != null) {
      map['notificationKey'] = Variable<String>(notificationKey);
    }
    map['dedupKey'] = Variable<String>(dedupKey);
    map['captureFormat'] = Variable<String>(captureFormat);
    map['edited'] = Variable<bool>(edited);
    map['hiddenFromLeaderboards'] = Variable<bool>(hiddenFromLeaderboards);
    map['createdAt'] = Variable<int>(createdAt);
    map['updatedAt'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deletedAt'] = Variable<int>(deletedAt);
    }
    map['syncState'] = Variable<String>(syncState);
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      amount: Value(amount),
      currency: Value(currency),
      type: Value(type),
      ownTransfer: Value(ownTransfer),
      counterpartyName: Value(counterpartyName),
      counterpartyKey: Value(counterpartyKey),
      counterpartyClass: Value(counterpartyClass),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      paidAt: Value(paidAt),
      source: Value(source),
      sourcePackage: sourcePackage == null && nullToAbsent
          ? const Value.absent()
          : Value(sourcePackage),
      rawNotificationText: rawNotificationText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawNotificationText),
      notificationKey: notificationKey == null && nullToAbsent
          ? const Value.absent()
          : Value(notificationKey),
      dedupKey: Value(dedupKey),
      captureFormat: Value(captureFormat),
      edited: Value(edited),
      hiddenFromLeaderboards: Value(hiddenFromLeaderboards),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
    );
  }

  factory PaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentRow(
      id: serializer.fromJson<String>(json['id']),
      amount: serializer.fromJson<Decimal>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      type: serializer.fromJson<String>(json['type']),
      ownTransfer: serializer.fromJson<bool>(json['ownTransfer']),
      counterpartyName: serializer.fromJson<String>(json['counterpartyName']),
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      counterpartyClass: serializer.fromJson<String>(json['counterpartyClass']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      note: serializer.fromJson<String?>(json['note']),
      paidAt: serializer.fromJson<int>(json['paidAt']),
      source: serializer.fromJson<String>(json['source']),
      sourcePackage: serializer.fromJson<String?>(json['sourcePackage']),
      rawNotificationText: serializer.fromJson<String?>(
        json['rawNotificationText'],
      ),
      notificationKey: serializer.fromJson<String?>(json['notificationKey']),
      dedupKey: serializer.fromJson<String>(json['dedupKey']),
      captureFormat: serializer.fromJson<String>(json['captureFormat']),
      edited: serializer.fromJson<bool>(json['edited']),
      hiddenFromLeaderboards: serializer.fromJson<bool>(
        json['hiddenFromLeaderboards'],
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'amount': serializer.toJson<Decimal>(amount),
      'currency': serializer.toJson<String>(currency),
      'type': serializer.toJson<String>(type),
      'ownTransfer': serializer.toJson<bool>(ownTransfer),
      'counterpartyName': serializer.toJson<String>(counterpartyName),
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'counterpartyClass': serializer.toJson<String>(counterpartyClass),
      'categoryId': serializer.toJson<String?>(categoryId),
      'note': serializer.toJson<String?>(note),
      'paidAt': serializer.toJson<int>(paidAt),
      'source': serializer.toJson<String>(source),
      'sourcePackage': serializer.toJson<String?>(sourcePackage),
      'rawNotificationText': serializer.toJson<String?>(rawNotificationText),
      'notificationKey': serializer.toJson<String?>(notificationKey),
      'dedupKey': serializer.toJson<String>(dedupKey),
      'captureFormat': serializer.toJson<String>(captureFormat),
      'edited': serializer.toJson<bool>(edited),
      'hiddenFromLeaderboards': serializer.toJson<bool>(hiddenFromLeaderboards),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  PaymentRow copyWith({
    String? id,
    Decimal? amount,
    String? currency,
    String? type,
    bool? ownTransfer,
    String? counterpartyName,
    String? counterpartyKey,
    String? counterpartyClass,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? paidAt,
    String? source,
    Value<String?> sourcePackage = const Value.absent(),
    Value<String?> rawNotificationText = const Value.absent(),
    Value<String?> notificationKey = const Value.absent(),
    String? dedupKey,
    String? captureFormat,
    bool? edited,
    bool? hiddenFromLeaderboards,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    String? syncState,
  }) => PaymentRow(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    type: type ?? this.type,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    counterpartyName: counterpartyName ?? this.counterpartyName,
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    counterpartyClass: counterpartyClass ?? this.counterpartyClass,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    note: note.present ? note.value : this.note,
    paidAt: paidAt ?? this.paidAt,
    source: source ?? this.source,
    sourcePackage: sourcePackage.present
        ? sourcePackage.value
        : this.sourcePackage,
    rawNotificationText: rawNotificationText.present
        ? rawNotificationText.value
        : this.rawNotificationText,
    notificationKey: notificationKey.present
        ? notificationKey.value
        : this.notificationKey,
    dedupKey: dedupKey ?? this.dedupKey,
    captureFormat: captureFormat ?? this.captureFormat,
    edited: edited ?? this.edited,
    hiddenFromLeaderboards:
        hiddenFromLeaderboards ?? this.hiddenFromLeaderboards,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
  );
  PaymentRow copyWithCompanion(PaymentsCompanion data) {
    return PaymentRow(
      id: data.id.present ? data.id.value : this.id,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      type: data.type.present ? data.type.value : this.type,
      ownTransfer: data.ownTransfer.present
          ? data.ownTransfer.value
          : this.ownTransfer,
      counterpartyName: data.counterpartyName.present
          ? data.counterpartyName.value
          : this.counterpartyName,
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      counterpartyClass: data.counterpartyClass.present
          ? data.counterpartyClass.value
          : this.counterpartyClass,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      note: data.note.present ? data.note.value : this.note,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
      source: data.source.present ? data.source.value : this.source,
      sourcePackage: data.sourcePackage.present
          ? data.sourcePackage.value
          : this.sourcePackage,
      rawNotificationText: data.rawNotificationText.present
          ? data.rawNotificationText.value
          : this.rawNotificationText,
      notificationKey: data.notificationKey.present
          ? data.notificationKey.value
          : this.notificationKey,
      dedupKey: data.dedupKey.present ? data.dedupKey.value : this.dedupKey,
      captureFormat: data.captureFormat.present
          ? data.captureFormat.value
          : this.captureFormat,
      edited: data.edited.present ? data.edited.value : this.edited,
      hiddenFromLeaderboards: data.hiddenFromLeaderboards.present
          ? data.hiddenFromLeaderboards.value
          : this.hiddenFromLeaderboards,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentRow(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('type: $type, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('paidAt: $paidAt, ')
          ..write('source: $source, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('rawNotificationText: $rawNotificationText, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('captureFormat: $captureFormat, ')
          ..write('edited: $edited, ')
          ..write('hiddenFromLeaderboards: $hiddenFromLeaderboards, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    amount,
    currency,
    type,
    ownTransfer,
    counterpartyName,
    counterpartyKey,
    counterpartyClass,
    categoryId,
    note,
    paidAt,
    source,
    sourcePackage,
    rawNotificationText,
    notificationKey,
    dedupKey,
    captureFormat,
    edited,
    hiddenFromLeaderboards,
    createdAt,
    updatedAt,
    deletedAt,
    syncState,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentRow &&
          other.id == this.id &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.type == this.type &&
          other.ownTransfer == this.ownTransfer &&
          other.counterpartyName == this.counterpartyName &&
          other.counterpartyKey == this.counterpartyKey &&
          other.counterpartyClass == this.counterpartyClass &&
          other.categoryId == this.categoryId &&
          other.note == this.note &&
          other.paidAt == this.paidAt &&
          other.source == this.source &&
          other.sourcePackage == this.sourcePackage &&
          other.rawNotificationText == this.rawNotificationText &&
          other.notificationKey == this.notificationKey &&
          other.dedupKey == this.dedupKey &&
          other.captureFormat == this.captureFormat &&
          other.edited == this.edited &&
          other.hiddenFromLeaderboards == this.hiddenFromLeaderboards &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState);
}

class PaymentsCompanion extends UpdateCompanion<PaymentRow> {
  final Value<String> id;
  final Value<Decimal> amount;
  final Value<String> currency;
  final Value<String> type;
  final Value<bool> ownTransfer;
  final Value<String> counterpartyName;
  final Value<String> counterpartyKey;
  final Value<String> counterpartyClass;
  final Value<String?> categoryId;
  final Value<String?> note;
  final Value<int> paidAt;
  final Value<String> source;
  final Value<String?> sourcePackage;
  final Value<String?> rawNotificationText;
  final Value<String?> notificationKey;
  final Value<String> dedupKey;
  final Value<String> captureFormat;
  final Value<bool> edited;
  final Value<bool> hiddenFromLeaderboards;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.type = const Value.absent(),
    this.ownTransfer = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.counterpartyKey = const Value.absent(),
    this.counterpartyClass = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.source = const Value.absent(),
    this.sourcePackage = const Value.absent(),
    this.rawNotificationText = const Value.absent(),
    this.notificationKey = const Value.absent(),
    this.dedupKey = const Value.absent(),
    this.captureFormat = const Value.absent(),
    this.edited = const Value.absent(),
    this.hiddenFromLeaderboards = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentsCompanion.insert({
    required String id,
    required Decimal amount,
    this.currency = const Value.absent(),
    required String type,
    this.ownTransfer = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.counterpartyKey = const Value.absent(),
    this.counterpartyClass = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    required int paidAt,
    required String source,
    this.sourcePackage = const Value.absent(),
    this.rawNotificationText = const Value.absent(),
    this.notificationKey = const Value.absent(),
    required String dedupKey,
    this.captureFormat = const Value.absent(),
    this.edited = const Value.absent(),
    this.hiddenFromLeaderboards = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       amount = Value(amount),
       type = Value(type),
       paidAt = Value(paidAt),
       source = Value(source),
       dedupKey = Value(dedupKey),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PaymentRow> custom({
    Expression<String>? id,
    Expression<String>? amount,
    Expression<String>? currency,
    Expression<String>? type,
    Expression<bool>? ownTransfer,
    Expression<String>? counterpartyName,
    Expression<String>? counterpartyKey,
    Expression<String>? counterpartyClass,
    Expression<String>? categoryId,
    Expression<String>? note,
    Expression<int>? paidAt,
    Expression<String>? source,
    Expression<String>? sourcePackage,
    Expression<String>? rawNotificationText,
    Expression<String>? notificationKey,
    Expression<String>? dedupKey,
    Expression<String>? captureFormat,
    Expression<bool>? edited,
    Expression<bool>? hiddenFromLeaderboards,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (type != null) 'type': type,
      if (ownTransfer != null) 'ownTransfer': ownTransfer,
      if (counterpartyName != null) 'counterpartyName': counterpartyName,
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (counterpartyClass != null) 'counterpartyClass': counterpartyClass,
      if (categoryId != null) 'categoryId': categoryId,
      if (note != null) 'note': note,
      if (paidAt != null) 'paidAt': paidAt,
      if (source != null) 'source': source,
      if (sourcePackage != null) 'sourcePackage': sourcePackage,
      if (rawNotificationText != null)
        'rawNotificationText': rawNotificationText,
      if (notificationKey != null) 'notificationKey': notificationKey,
      if (dedupKey != null) 'dedupKey': dedupKey,
      if (captureFormat != null) 'captureFormat': captureFormat,
      if (edited != null) 'edited': edited,
      if (hiddenFromLeaderboards != null)
        'hiddenFromLeaderboards': hiddenFromLeaderboards,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (deletedAt != null) 'deletedAt': deletedAt,
      if (syncState != null) 'syncState': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentsCompanion copyWith({
    Value<String>? id,
    Value<Decimal>? amount,
    Value<String>? currency,
    Value<String>? type,
    Value<bool>? ownTransfer,
    Value<String>? counterpartyName,
    Value<String>? counterpartyKey,
    Value<String>? counterpartyClass,
    Value<String?>? categoryId,
    Value<String?>? note,
    Value<int>? paidAt,
    Value<String>? source,
    Value<String?>? sourcePackage,
    Value<String?>? rawNotificationText,
    Value<String?>? notificationKey,
    Value<String>? dedupKey,
    Value<String>? captureFormat,
    Value<bool>? edited,
    Value<bool>? hiddenFromLeaderboards,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      ownTransfer: ownTransfer ?? this.ownTransfer,
      counterpartyName: counterpartyName ?? this.counterpartyName,
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      counterpartyClass: counterpartyClass ?? this.counterpartyClass,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      paidAt: paidAt ?? this.paidAt,
      source: source ?? this.source,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      rawNotificationText: rawNotificationText ?? this.rawNotificationText,
      notificationKey: notificationKey ?? this.notificationKey,
      dedupKey: dedupKey ?? this.dedupKey,
      captureFormat: captureFormat ?? this.captureFormat,
      edited: edited ?? this.edited,
      hiddenFromLeaderboards:
          hiddenFromLeaderboards ?? this.hiddenFromLeaderboards,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(
        Payments.$converteramount.toSql(amount.value),
      );
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (ownTransfer.present) {
      map['ownTransfer'] = Variable<bool>(ownTransfer.value);
    }
    if (counterpartyName.present) {
      map['counterpartyName'] = Variable<String>(counterpartyName.value);
    }
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (counterpartyClass.present) {
      map['counterpartyClass'] = Variable<String>(counterpartyClass.value);
    }
    if (categoryId.present) {
      map['categoryId'] = Variable<String>(categoryId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (paidAt.present) {
      map['paidAt'] = Variable<int>(paidAt.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sourcePackage.present) {
      map['sourcePackage'] = Variable<String>(sourcePackage.value);
    }
    if (rawNotificationText.present) {
      map['rawNotificationText'] = Variable<String>(rawNotificationText.value);
    }
    if (notificationKey.present) {
      map['notificationKey'] = Variable<String>(notificationKey.value);
    }
    if (dedupKey.present) {
      map['dedupKey'] = Variable<String>(dedupKey.value);
    }
    if (captureFormat.present) {
      map['captureFormat'] = Variable<String>(captureFormat.value);
    }
    if (edited.present) {
      map['edited'] = Variable<bool>(edited.value);
    }
    if (hiddenFromLeaderboards.present) {
      map['hiddenFromLeaderboards'] = Variable<bool>(
        hiddenFromLeaderboards.value,
      );
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deletedAt'] = Variable<int>(deletedAt.value);
    }
    if (syncState.present) {
      map['syncState'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('type: $type, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('paidAt: $paidAt, ')
          ..write('source: $source, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('rawNotificationText: $rawNotificationText, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('captureFormat: $captureFormat, ')
          ..write('edited: $edited, ')
          ..write('hiddenFromLeaderboards: $hiddenFromLeaderboards, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Categories extends Table with TableInfo<Categories, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Categories(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  late final GeneratedColumn<String> bucket = GeneratedColumn<String>(
    'bucket',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _countsAsIncomeMeta = const VerificationMeta(
    'countsAsIncome',
  );
  late final GeneratedColumn<bool> countsAsIncome = GeneratedColumn<bool>(
    'countsAsIncome',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _canonicalIdMeta = const VerificationMeta(
    'canonicalId',
  );
  late final GeneratedColumn<String> canonicalId = GeneratedColumn<String>(
    'canonicalId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'colorHex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'isDefault',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sortOrder',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deletedAt',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'syncState',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'dirty\'',
    defaultValue: const CustomExpression('\'dirty\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    bucket,
    countsAsIncome,
    canonicalId,
    colorHex,
    isDefault,
    archived,
    sortOrder,
    updatedAt,
    deletedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    }
    if (data.containsKey('countsAsIncome')) {
      context.handle(
        _countsAsIncomeMeta,
        countsAsIncome.isAcceptableOrUnknown(
          data['countsAsIncome']!,
          _countsAsIncomeMeta,
        ),
      );
    }
    if (data.containsKey('canonicalId')) {
      context.handle(
        _canonicalIdMeta,
        canonicalId.isAcceptableOrUnknown(
          data['canonicalId']!,
          _canonicalIdMeta,
        ),
      );
    }
    if (data.containsKey('colorHex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['colorHex']!, _colorHexMeta),
      );
    } else if (isInserting) {
      context.missing(_colorHexMeta);
    }
    if (data.containsKey('isDefault')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['isDefault']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('sortOrder')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sortOrder']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deletedAt')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deletedAt']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('syncState')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['syncState']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bucket'],
      ),
      countsAsIncome: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}countsAsIncome'],
      )!,
      canonicalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}canonicalId'],
      ),
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}colorHex'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}isDefault'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sortOrder'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deletedAt'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}syncState'],
      )!,
    );
  }

  @override
  Categories createAlias(String alias) {
    return Categories(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String name;
  final String type;
  final String? bucket;
  final bool countsAsIncome;
  final String? canonicalId;
  final String colorHex;
  final bool isDefault;
  final bool archived;
  final int sortOrder;
  final int updatedAt;
  final int? deletedAt;
  final String syncState;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.type,
    this.bucket,
    required this.countsAsIncome,
    this.canonicalId,
    required this.colorHex,
    required this.isDefault,
    required this.archived,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || bucket != null) {
      map['bucket'] = Variable<String>(bucket);
    }
    map['countsAsIncome'] = Variable<bool>(countsAsIncome);
    if (!nullToAbsent || canonicalId != null) {
      map['canonicalId'] = Variable<String>(canonicalId);
    }
    map['colorHex'] = Variable<String>(colorHex);
    map['isDefault'] = Variable<bool>(isDefault);
    map['archived'] = Variable<bool>(archived);
    map['sortOrder'] = Variable<int>(sortOrder);
    map['updatedAt'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deletedAt'] = Variable<int>(deletedAt);
    }
    map['syncState'] = Variable<String>(syncState);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      bucket: bucket == null && nullToAbsent
          ? const Value.absent()
          : Value(bucket),
      countsAsIncome: Value(countsAsIncome),
      canonicalId: canonicalId == null && nullToAbsent
          ? const Value.absent()
          : Value(canonicalId),
      colorHex: Value(colorHex),
      isDefault: Value(isDefault),
      archived: Value(archived),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      bucket: serializer.fromJson<String?>(json['bucket']),
      countsAsIncome: serializer.fromJson<bool>(json['countsAsIncome']),
      canonicalId: serializer.fromJson<String?>(json['canonicalId']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      archived: serializer.fromJson<bool>(json['archived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'bucket': serializer.toJson<String?>(bucket),
      'countsAsIncome': serializer.toJson<bool>(countsAsIncome),
      'canonicalId': serializer.toJson<String?>(canonicalId),
      'colorHex': serializer.toJson<String>(colorHex),
      'isDefault': serializer.toJson<bool>(isDefault),
      'archived': serializer.toJson<bool>(archived),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? name,
    String? type,
    Value<String?> bucket = const Value.absent(),
    bool? countsAsIncome,
    Value<String?> canonicalId = const Value.absent(),
    String? colorHex,
    bool? isDefault,
    bool? archived,
    int? sortOrder,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    String? syncState,
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    bucket: bucket.present ? bucket.value : this.bucket,
    countsAsIncome: countsAsIncome ?? this.countsAsIncome,
    canonicalId: canonicalId.present ? canonicalId.value : this.canonicalId,
    colorHex: colorHex ?? this.colorHex,
    isDefault: isDefault ?? this.isDefault,
    archived: archived ?? this.archived,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      countsAsIncome: data.countsAsIncome.present
          ? data.countsAsIncome.value
          : this.countsAsIncome,
      canonicalId: data.canonicalId.present
          ? data.canonicalId.value
          : this.canonicalId,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      archived: data.archived.present ? data.archived.value : this.archived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('bucket: $bucket, ')
          ..write('countsAsIncome: $countsAsIncome, ')
          ..write('canonicalId: $canonicalId, ')
          ..write('colorHex: $colorHex, ')
          ..write('isDefault: $isDefault, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    bucket,
    countsAsIncome,
    canonicalId,
    colorHex,
    isDefault,
    archived,
    sortOrder,
    updatedAt,
    deletedAt,
    syncState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.bucket == this.bucket &&
          other.countsAsIncome == this.countsAsIncome &&
          other.canonicalId == this.canonicalId &&
          other.colorHex == this.colorHex &&
          other.isDefault == this.isDefault &&
          other.archived == this.archived &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String?> bucket;
  final Value<bool> countsAsIncome;
  final Value<String?> canonicalId;
  final Value<String> colorHex;
  final Value<bool> isDefault;
  final Value<bool> archived;
  final Value<int> sortOrder;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.bucket = const Value.absent(),
    this.countsAsIncome = const Value.absent(),
    this.canonicalId = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    required String type,
    this.bucket = const Value.absent(),
    this.countsAsIncome = const Value.absent(),
    this.canonicalId = const Value.absent(),
    required String colorHex,
    this.isDefault = const Value.absent(),
    this.archived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       colorHex = Value(colorHex),
       updatedAt = Value(updatedAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? bucket,
    Expression<bool>? countsAsIncome,
    Expression<String>? canonicalId,
    Expression<String>? colorHex,
    Expression<bool>? isDefault,
    Expression<bool>? archived,
    Expression<int>? sortOrder,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (bucket != null) 'bucket': bucket,
      if (countsAsIncome != null) 'countsAsIncome': countsAsIncome,
      if (canonicalId != null) 'canonicalId': canonicalId,
      if (colorHex != null) 'colorHex': colorHex,
      if (isDefault != null) 'isDefault': isDefault,
      if (archived != null) 'archived': archived,
      if (sortOrder != null) 'sortOrder': sortOrder,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (deletedAt != null) 'deletedAt': deletedAt,
      if (syncState != null) 'syncState': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String?>? bucket,
    Value<bool>? countsAsIncome,
    Value<String?>? canonicalId,
    Value<String>? colorHex,
    Value<bool>? isDefault,
    Value<bool>? archived,
    Value<int>? sortOrder,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      bucket: bucket ?? this.bucket,
      countsAsIncome: countsAsIncome ?? this.countsAsIncome,
      canonicalId: canonicalId ?? this.canonicalId,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (bucket.present) {
      map['bucket'] = Variable<String>(bucket.value);
    }
    if (countsAsIncome.present) {
      map['countsAsIncome'] = Variable<bool>(countsAsIncome.value);
    }
    if (canonicalId.present) {
      map['canonicalId'] = Variable<String>(canonicalId.value);
    }
    if (colorHex.present) {
      map['colorHex'] = Variable<String>(colorHex.value);
    }
    if (isDefault.present) {
      map['isDefault'] = Variable<bool>(isDefault.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (sortOrder.present) {
      map['sortOrder'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deletedAt'] = Variable<int>(deletedAt.value);
    }
    if (syncState.present) {
      map['syncState'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('bucket: $bucket, ')
          ..write('countsAsIncome: $countsAsIncome, ')
          ..write('canonicalId: $canonicalId, ')
          ..write('colorHex: $colorHex, ')
          ..write('isDefault: $isDefault, ')
          ..write('archived: $archived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PendingPayments extends Table
    with TableInfo<PendingPayments, PendingPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PendingPayments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  late final GeneratedColumnWithTypeConverter<Decimal, String> amount =
      GeneratedColumn<String>(
        'amount',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<Decimal>(PendingPayments.$converteramount);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _transactionTypeMeta = const VerificationMeta(
    'transactionType',
  );
  late final GeneratedColumn<String> transactionType = GeneratedColumn<String>(
    'transactionType',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourcePackageMeta = const VerificationMeta(
    'sourcePackage',
  );
  late final GeneratedColumn<String> sourcePackage = GeneratedColumn<String>(
    'sourcePackage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _rawNotificationTextMeta =
      const VerificationMeta('rawNotificationText');
  late final GeneratedColumn<String> rawNotificationText =
      GeneratedColumn<String>(
        'rawNotificationText',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  static const VerificationMeta _notificationPostTimeMeta =
      const VerificationMeta('notificationPostTime');
  late final GeneratedColumn<int> notificationPostTime = GeneratedColumn<int>(
    'notificationPostTime',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _notificationKeyMeta = const VerificationMeta(
    'notificationKey',
  );
  late final GeneratedColumn<String> notificationKey = GeneratedColumn<String>(
    'notificationKey',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dedupKeyMeta = const VerificationMeta(
    'dedupKey',
  );
  late final GeneratedColumn<String> dedupKey = GeneratedColumn<String>(
    'dedupKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'categoryId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _likelyPromotionMeta = const VerificationMeta(
    'likelyPromotion',
  );
  late final GeneratedColumn<bool> likelyPromotion = GeneratedColumn<bool>(
    'likelyPromotion',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _editedMeta = const VerificationMeta('edited');
  late final GeneratedColumn<bool> edited = GeneratedColumn<bool>(
    'edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _directionUnclearMeta = const VerificationMeta(
    'directionUnclear',
  );
  late final GeneratedColumn<bool> directionUnclear = GeneratedColumn<bool>(
    'directionUnclear',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _counterpartyClassMeta = const VerificationMeta(
    'counterpartyClass',
  );
  late final GeneratedColumn<String> counterpartyClass =
      GeneratedColumn<String>(
        'counterpartyClass',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'unknown\'',
        defaultValue: const CustomExpression('\'unknown\''),
      );
  static const VerificationMeta _ownTransferMeta = const VerificationMeta(
    'ownTransfer',
  );
  late final GeneratedColumn<bool> ownTransfer = GeneratedColumn<bool>(
    'ownTransfer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _categoryHintMeta = const VerificationMeta(
    'categoryHint',
  );
  late final GeneratedColumn<String> categoryHint = GeneratedColumn<String>(
    'categoryHint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notificationTitleMeta = const VerificationMeta(
    'notificationTitle',
  );
  late final GeneratedColumn<String> notificationTitle =
      GeneratedColumn<String>(
        'notificationTitle',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _aiStatusMeta = const VerificationMeta(
    'aiStatus',
  );
  late final GeneratedColumn<String> aiStatus = GeneratedColumn<String>(
    'aiStatus',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'skipped\'',
    defaultValue: const CustomExpression('\'skipped\''),
  );
  static const VerificationMeta _aiAttemptsMeta = const VerificationMeta(
    'aiAttempts',
  );
  late final GeneratedColumn<int> aiAttempts = GeneratedColumn<int>(
    'aiAttempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _aiNextAttemptAtMeta = const VerificationMeta(
    'aiNextAttemptAt',
  );
  late final GeneratedColumn<int> aiNextAttemptAt = GeneratedColumn<int>(
    'aiNextAttemptAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _aiIsPaymentMeta = const VerificationMeta(
    'aiIsPayment',
  );
  late final GeneratedColumn<bool> aiIsPayment = GeneratedColumn<bool>(
    'aiIsPayment',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiTypeMeta = const VerificationMeta('aiType');
  late final GeneratedColumn<String> aiType = GeneratedColumn<String>(
    'aiType',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiAmountSenMeta = const VerificationMeta(
    'aiAmountSen',
  );
  late final GeneratedColumn<int> aiAmountSen = GeneratedColumn<int>(
    'aiAmountSen',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiCurrencyMeta = const VerificationMeta(
    'aiCurrency',
  );
  late final GeneratedColumn<String> aiCurrency = GeneratedColumn<String>(
    'aiCurrency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiCounterpartyMeta = const VerificationMeta(
    'aiCounterparty',
  );
  late final GeneratedColumn<String> aiCounterparty = GeneratedColumn<String>(
    'aiCounterparty',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiCounterpartyKindMeta =
      const VerificationMeta('aiCounterpartyKind');
  late final GeneratedColumn<String> aiCounterpartyKind =
      GeneratedColumn<String>(
        'aiCounterpartyKind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _aiCategoryIdMeta = const VerificationMeta(
    'aiCategoryId',
  );
  late final GeneratedColumn<String> aiCategoryId = GeneratedColumn<String>(
    'aiCategoryId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _aiConfidenceMeta = const VerificationMeta(
    'aiConfidence',
  );
  late final GeneratedColumn<double> aiConfidence = GeneratedColumn<double>(
    'aiConfidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'templateId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    amount,
    currency,
    merchant,
    transactionType,
    sourcePackage,
    rawNotificationText,
    notificationPostTime,
    notificationKey,
    dedupKey,
    format,
    categoryId,
    likelyPromotion,
    createdAt,
    edited,
    directionUnclear,
    counterpartyKey,
    counterpartyClass,
    ownTransfer,
    categoryHint,
    note,
    notificationTitle,
    aiStatus,
    aiAttempts,
    aiNextAttemptAt,
    aiIsPayment,
    aiType,
    aiAmountSen,
    aiCurrency,
    aiCounterparty,
    aiCounterpartyKind,
    aiCategoryId,
    aiConfidence,
    channel,
    templateId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('transactionType')) {
      context.handle(
        _transactionTypeMeta,
        transactionType.isAcceptableOrUnknown(
          data['transactionType']!,
          _transactionTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionTypeMeta);
    }
    if (data.containsKey('sourcePackage')) {
      context.handle(
        _sourcePackageMeta,
        sourcePackage.isAcceptableOrUnknown(
          data['sourcePackage']!,
          _sourcePackageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePackageMeta);
    }
    if (data.containsKey('rawNotificationText')) {
      context.handle(
        _rawNotificationTextMeta,
        rawNotificationText.isAcceptableOrUnknown(
          data['rawNotificationText']!,
          _rawNotificationTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rawNotificationTextMeta);
    }
    if (data.containsKey('notificationPostTime')) {
      context.handle(
        _notificationPostTimeMeta,
        notificationPostTime.isAcceptableOrUnknown(
          data['notificationPostTime']!,
          _notificationPostTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationPostTimeMeta);
    }
    if (data.containsKey('notificationKey')) {
      context.handle(
        _notificationKeyMeta,
        notificationKey.isAcceptableOrUnknown(
          data['notificationKey']!,
          _notificationKeyMeta,
        ),
      );
    }
    if (data.containsKey('dedupKey')) {
      context.handle(
        _dedupKeyMeta,
        dedupKey.isAcceptableOrUnknown(data['dedupKey']!, _dedupKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupKeyMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('categoryId')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['categoryId']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('likelyPromotion')) {
      context.handle(
        _likelyPromotionMeta,
        likelyPromotion.isAcceptableOrUnknown(
          data['likelyPromotion']!,
          _likelyPromotionMeta,
        ),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('edited')) {
      context.handle(
        _editedMeta,
        edited.isAcceptableOrUnknown(data['edited']!, _editedMeta),
      );
    }
    if (data.containsKey('directionUnclear')) {
      context.handle(
        _directionUnclearMeta,
        directionUnclear.isAcceptableOrUnknown(
          data['directionUnclear']!,
          _directionUnclearMeta,
        ),
      );
    }
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    }
    if (data.containsKey('counterpartyClass')) {
      context.handle(
        _counterpartyClassMeta,
        counterpartyClass.isAcceptableOrUnknown(
          data['counterpartyClass']!,
          _counterpartyClassMeta,
        ),
      );
    }
    if (data.containsKey('ownTransfer')) {
      context.handle(
        _ownTransferMeta,
        ownTransfer.isAcceptableOrUnknown(
          data['ownTransfer']!,
          _ownTransferMeta,
        ),
      );
    }
    if (data.containsKey('categoryHint')) {
      context.handle(
        _categoryHintMeta,
        categoryHint.isAcceptableOrUnknown(
          data['categoryHint']!,
          _categoryHintMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('notificationTitle')) {
      context.handle(
        _notificationTitleMeta,
        notificationTitle.isAcceptableOrUnknown(
          data['notificationTitle']!,
          _notificationTitleMeta,
        ),
      );
    }
    if (data.containsKey('aiStatus')) {
      context.handle(
        _aiStatusMeta,
        aiStatus.isAcceptableOrUnknown(data['aiStatus']!, _aiStatusMeta),
      );
    }
    if (data.containsKey('aiAttempts')) {
      context.handle(
        _aiAttemptsMeta,
        aiAttempts.isAcceptableOrUnknown(data['aiAttempts']!, _aiAttemptsMeta),
      );
    }
    if (data.containsKey('aiNextAttemptAt')) {
      context.handle(
        _aiNextAttemptAtMeta,
        aiNextAttemptAt.isAcceptableOrUnknown(
          data['aiNextAttemptAt']!,
          _aiNextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('aiIsPayment')) {
      context.handle(
        _aiIsPaymentMeta,
        aiIsPayment.isAcceptableOrUnknown(
          data['aiIsPayment']!,
          _aiIsPaymentMeta,
        ),
      );
    }
    if (data.containsKey('aiType')) {
      context.handle(
        _aiTypeMeta,
        aiType.isAcceptableOrUnknown(data['aiType']!, _aiTypeMeta),
      );
    }
    if (data.containsKey('aiAmountSen')) {
      context.handle(
        _aiAmountSenMeta,
        aiAmountSen.isAcceptableOrUnknown(
          data['aiAmountSen']!,
          _aiAmountSenMeta,
        ),
      );
    }
    if (data.containsKey('aiCurrency')) {
      context.handle(
        _aiCurrencyMeta,
        aiCurrency.isAcceptableOrUnknown(data['aiCurrency']!, _aiCurrencyMeta),
      );
    }
    if (data.containsKey('aiCounterparty')) {
      context.handle(
        _aiCounterpartyMeta,
        aiCounterparty.isAcceptableOrUnknown(
          data['aiCounterparty']!,
          _aiCounterpartyMeta,
        ),
      );
    }
    if (data.containsKey('aiCounterpartyKind')) {
      context.handle(
        _aiCounterpartyKindMeta,
        aiCounterpartyKind.isAcceptableOrUnknown(
          data['aiCounterpartyKind']!,
          _aiCounterpartyKindMeta,
        ),
      );
    }
    if (data.containsKey('aiCategoryId')) {
      context.handle(
        _aiCategoryIdMeta,
        aiCategoryId.isAcceptableOrUnknown(
          data['aiCategoryId']!,
          _aiCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('aiConfidence')) {
      context.handle(
        _aiConfidenceMeta,
        aiConfidence.isAcceptableOrUnknown(
          data['aiConfidence']!,
          _aiConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    }
    if (data.containsKey('templateId')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['templateId']!, _templateIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingPaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      amount: PendingPayments.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}amount'],
        )!,
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      ),
      transactionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transactionType'],
      )!,
      sourcePackage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourcePackage'],
      )!,
      rawNotificationText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rawNotificationText'],
      )!,
      notificationPostTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notificationPostTime'],
      )!,
      notificationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notificationKey'],
      ),
      dedupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupKey'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoryId'],
      ),
      likelyPromotion: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}likelyPromotion'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      edited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}edited'],
      )!,
      directionUnclear: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}directionUnclear'],
      )!,
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      counterpartyClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyClass'],
      )!,
      ownTransfer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ownTransfer'],
      )!,
      categoryHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoryHint'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      notificationTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notificationTitle'],
      ),
      aiStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiStatus'],
      )!,
      aiAttempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}aiAttempts'],
      )!,
      aiNextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}aiNextAttemptAt'],
      )!,
      aiIsPayment: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aiIsPayment'],
      ),
      aiType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiType'],
      ),
      aiAmountSen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}aiAmountSen'],
      ),
      aiCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiCurrency'],
      ),
      aiCounterparty: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiCounterparty'],
      ),
      aiCounterpartyKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiCounterpartyKind'],
      ),
      aiCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aiCategoryId'],
      ),
      aiConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}aiConfidence'],
      ),
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      ),
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}templateId'],
      ),
    );
  }

  @override
  PendingPayments createAlias(String alias) {
    return PendingPayments(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converteramount =
      const MoneyConverter();
  @override
  bool get dontWriteConstraints => true;
}

class PendingPaymentRow extends DataClass
    implements Insertable<PendingPaymentRow> {
  final String id;
  final Decimal amount;
  final String currency;
  final String? merchant;
  final String transactionType;
  final String sourcePackage;
  final String rawNotificationText;
  final int notificationPostTime;
  final String? notificationKey;
  final String dedupKey;
  final String format;
  final String? categoryId;
  final bool likelyPromotion;
  final int createdAt;
  final bool edited;
  final bool directionUnclear;
  final String counterpartyKey;
  final String counterpartyClass;
  final bool ownTransfer;
  final String? categoryHint;
  final String? note;
  final String? notificationTitle;
  final String aiStatus;
  final int aiAttempts;
  final int aiNextAttemptAt;
  final bool? aiIsPayment;
  final String? aiType;
  final int? aiAmountSen;
  final String? aiCurrency;
  final String? aiCounterparty;
  final String? aiCounterpartyKind;
  final String? aiCategoryId;
  final double? aiConfidence;
  final String? channel;
  final String? templateId;
  const PendingPaymentRow({
    required this.id,
    required this.amount,
    required this.currency,
    this.merchant,
    required this.transactionType,
    required this.sourcePackage,
    required this.rawNotificationText,
    required this.notificationPostTime,
    this.notificationKey,
    required this.dedupKey,
    required this.format,
    this.categoryId,
    required this.likelyPromotion,
    required this.createdAt,
    required this.edited,
    required this.directionUnclear,
    required this.counterpartyKey,
    required this.counterpartyClass,
    required this.ownTransfer,
    this.categoryHint,
    this.note,
    this.notificationTitle,
    required this.aiStatus,
    required this.aiAttempts,
    required this.aiNextAttemptAt,
    this.aiIsPayment,
    this.aiType,
    this.aiAmountSen,
    this.aiCurrency,
    this.aiCounterparty,
    this.aiCounterpartyKind,
    this.aiCategoryId,
    this.aiConfidence,
    this.channel,
    this.templateId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['amount'] = Variable<String>(
        PendingPayments.$converteramount.toSql(amount),
      );
    }
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    map['transactionType'] = Variable<String>(transactionType);
    map['sourcePackage'] = Variable<String>(sourcePackage);
    map['rawNotificationText'] = Variable<String>(rawNotificationText);
    map['notificationPostTime'] = Variable<int>(notificationPostTime);
    if (!nullToAbsent || notificationKey != null) {
      map['notificationKey'] = Variable<String>(notificationKey);
    }
    map['dedupKey'] = Variable<String>(dedupKey);
    map['format'] = Variable<String>(format);
    if (!nullToAbsent || categoryId != null) {
      map['categoryId'] = Variable<String>(categoryId);
    }
    map['likelyPromotion'] = Variable<bool>(likelyPromotion);
    map['createdAt'] = Variable<int>(createdAt);
    map['edited'] = Variable<bool>(edited);
    map['directionUnclear'] = Variable<bool>(directionUnclear);
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['counterpartyClass'] = Variable<String>(counterpartyClass);
    map['ownTransfer'] = Variable<bool>(ownTransfer);
    if (!nullToAbsent || categoryHint != null) {
      map['categoryHint'] = Variable<String>(categoryHint);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || notificationTitle != null) {
      map['notificationTitle'] = Variable<String>(notificationTitle);
    }
    map['aiStatus'] = Variable<String>(aiStatus);
    map['aiAttempts'] = Variable<int>(aiAttempts);
    map['aiNextAttemptAt'] = Variable<int>(aiNextAttemptAt);
    if (!nullToAbsent || aiIsPayment != null) {
      map['aiIsPayment'] = Variable<bool>(aiIsPayment);
    }
    if (!nullToAbsent || aiType != null) {
      map['aiType'] = Variable<String>(aiType);
    }
    if (!nullToAbsent || aiAmountSen != null) {
      map['aiAmountSen'] = Variable<int>(aiAmountSen);
    }
    if (!nullToAbsent || aiCurrency != null) {
      map['aiCurrency'] = Variable<String>(aiCurrency);
    }
    if (!nullToAbsent || aiCounterparty != null) {
      map['aiCounterparty'] = Variable<String>(aiCounterparty);
    }
    if (!nullToAbsent || aiCounterpartyKind != null) {
      map['aiCounterpartyKind'] = Variable<String>(aiCounterpartyKind);
    }
    if (!nullToAbsent || aiCategoryId != null) {
      map['aiCategoryId'] = Variable<String>(aiCategoryId);
    }
    if (!nullToAbsent || aiConfidence != null) {
      map['aiConfidence'] = Variable<double>(aiConfidence);
    }
    if (!nullToAbsent || channel != null) {
      map['channel'] = Variable<String>(channel);
    }
    if (!nullToAbsent || templateId != null) {
      map['templateId'] = Variable<String>(templateId);
    }
    return map;
  }

  PendingPaymentsCompanion toCompanion(bool nullToAbsent) {
    return PendingPaymentsCompanion(
      id: Value(id),
      amount: Value(amount),
      currency: Value(currency),
      merchant: merchant == null && nullToAbsent
          ? const Value.absent()
          : Value(merchant),
      transactionType: Value(transactionType),
      sourcePackage: Value(sourcePackage),
      rawNotificationText: Value(rawNotificationText),
      notificationPostTime: Value(notificationPostTime),
      notificationKey: notificationKey == null && nullToAbsent
          ? const Value.absent()
          : Value(notificationKey),
      dedupKey: Value(dedupKey),
      format: Value(format),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      likelyPromotion: Value(likelyPromotion),
      createdAt: Value(createdAt),
      edited: Value(edited),
      directionUnclear: Value(directionUnclear),
      counterpartyKey: Value(counterpartyKey),
      counterpartyClass: Value(counterpartyClass),
      ownTransfer: Value(ownTransfer),
      categoryHint: categoryHint == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryHint),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      notificationTitle: notificationTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(notificationTitle),
      aiStatus: Value(aiStatus),
      aiAttempts: Value(aiAttempts),
      aiNextAttemptAt: Value(aiNextAttemptAt),
      aiIsPayment: aiIsPayment == null && nullToAbsent
          ? const Value.absent()
          : Value(aiIsPayment),
      aiType: aiType == null && nullToAbsent
          ? const Value.absent()
          : Value(aiType),
      aiAmountSen: aiAmountSen == null && nullToAbsent
          ? const Value.absent()
          : Value(aiAmountSen),
      aiCurrency: aiCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(aiCurrency),
      aiCounterparty: aiCounterparty == null && nullToAbsent
          ? const Value.absent()
          : Value(aiCounterparty),
      aiCounterpartyKind: aiCounterpartyKind == null && nullToAbsent
          ? const Value.absent()
          : Value(aiCounterpartyKind),
      aiCategoryId: aiCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(aiCategoryId),
      aiConfidence: aiConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(aiConfidence),
      channel: channel == null && nullToAbsent
          ? const Value.absent()
          : Value(channel),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
    );
  }

  factory PendingPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingPaymentRow(
      id: serializer.fromJson<String>(json['id']),
      amount: serializer.fromJson<Decimal>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      transactionType: serializer.fromJson<String>(json['transactionType']),
      sourcePackage: serializer.fromJson<String>(json['sourcePackage']),
      rawNotificationText: serializer.fromJson<String>(
        json['rawNotificationText'],
      ),
      notificationPostTime: serializer.fromJson<int>(
        json['notificationPostTime'],
      ),
      notificationKey: serializer.fromJson<String?>(json['notificationKey']),
      dedupKey: serializer.fromJson<String>(json['dedupKey']),
      format: serializer.fromJson<String>(json['format']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      likelyPromotion: serializer.fromJson<bool>(json['likelyPromotion']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      edited: serializer.fromJson<bool>(json['edited']),
      directionUnclear: serializer.fromJson<bool>(json['directionUnclear']),
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      counterpartyClass: serializer.fromJson<String>(json['counterpartyClass']),
      ownTransfer: serializer.fromJson<bool>(json['ownTransfer']),
      categoryHint: serializer.fromJson<String?>(json['categoryHint']),
      note: serializer.fromJson<String?>(json['note']),
      notificationTitle: serializer.fromJson<String?>(
        json['notificationTitle'],
      ),
      aiStatus: serializer.fromJson<String>(json['aiStatus']),
      aiAttempts: serializer.fromJson<int>(json['aiAttempts']),
      aiNextAttemptAt: serializer.fromJson<int>(json['aiNextAttemptAt']),
      aiIsPayment: serializer.fromJson<bool?>(json['aiIsPayment']),
      aiType: serializer.fromJson<String?>(json['aiType']),
      aiAmountSen: serializer.fromJson<int?>(json['aiAmountSen']),
      aiCurrency: serializer.fromJson<String?>(json['aiCurrency']),
      aiCounterparty: serializer.fromJson<String?>(json['aiCounterparty']),
      aiCounterpartyKind: serializer.fromJson<String?>(
        json['aiCounterpartyKind'],
      ),
      aiCategoryId: serializer.fromJson<String?>(json['aiCategoryId']),
      aiConfidence: serializer.fromJson<double?>(json['aiConfidence']),
      channel: serializer.fromJson<String?>(json['channel']),
      templateId: serializer.fromJson<String?>(json['templateId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'amount': serializer.toJson<Decimal>(amount),
      'currency': serializer.toJson<String>(currency),
      'merchant': serializer.toJson<String?>(merchant),
      'transactionType': serializer.toJson<String>(transactionType),
      'sourcePackage': serializer.toJson<String>(sourcePackage),
      'rawNotificationText': serializer.toJson<String>(rawNotificationText),
      'notificationPostTime': serializer.toJson<int>(notificationPostTime),
      'notificationKey': serializer.toJson<String?>(notificationKey),
      'dedupKey': serializer.toJson<String>(dedupKey),
      'format': serializer.toJson<String>(format),
      'categoryId': serializer.toJson<String?>(categoryId),
      'likelyPromotion': serializer.toJson<bool>(likelyPromotion),
      'createdAt': serializer.toJson<int>(createdAt),
      'edited': serializer.toJson<bool>(edited),
      'directionUnclear': serializer.toJson<bool>(directionUnclear),
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'counterpartyClass': serializer.toJson<String>(counterpartyClass),
      'ownTransfer': serializer.toJson<bool>(ownTransfer),
      'categoryHint': serializer.toJson<String?>(categoryHint),
      'note': serializer.toJson<String?>(note),
      'notificationTitle': serializer.toJson<String?>(notificationTitle),
      'aiStatus': serializer.toJson<String>(aiStatus),
      'aiAttempts': serializer.toJson<int>(aiAttempts),
      'aiNextAttemptAt': serializer.toJson<int>(aiNextAttemptAt),
      'aiIsPayment': serializer.toJson<bool?>(aiIsPayment),
      'aiType': serializer.toJson<String?>(aiType),
      'aiAmountSen': serializer.toJson<int?>(aiAmountSen),
      'aiCurrency': serializer.toJson<String?>(aiCurrency),
      'aiCounterparty': serializer.toJson<String?>(aiCounterparty),
      'aiCounterpartyKind': serializer.toJson<String?>(aiCounterpartyKind),
      'aiCategoryId': serializer.toJson<String?>(aiCategoryId),
      'aiConfidence': serializer.toJson<double?>(aiConfidence),
      'channel': serializer.toJson<String?>(channel),
      'templateId': serializer.toJson<String?>(templateId),
    };
  }

  PendingPaymentRow copyWith({
    String? id,
    Decimal? amount,
    String? currency,
    Value<String?> merchant = const Value.absent(),
    String? transactionType,
    String? sourcePackage,
    String? rawNotificationText,
    int? notificationPostTime,
    Value<String?> notificationKey = const Value.absent(),
    String? dedupKey,
    String? format,
    Value<String?> categoryId = const Value.absent(),
    bool? likelyPromotion,
    int? createdAt,
    bool? edited,
    bool? directionUnclear,
    String? counterpartyKey,
    String? counterpartyClass,
    bool? ownTransfer,
    Value<String?> categoryHint = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> notificationTitle = const Value.absent(),
    String? aiStatus,
    int? aiAttempts,
    int? aiNextAttemptAt,
    Value<bool?> aiIsPayment = const Value.absent(),
    Value<String?> aiType = const Value.absent(),
    Value<int?> aiAmountSen = const Value.absent(),
    Value<String?> aiCurrency = const Value.absent(),
    Value<String?> aiCounterparty = const Value.absent(),
    Value<String?> aiCounterpartyKind = const Value.absent(),
    Value<String?> aiCategoryId = const Value.absent(),
    Value<double?> aiConfidence = const Value.absent(),
    Value<String?> channel = const Value.absent(),
    Value<String?> templateId = const Value.absent(),
  }) => PendingPaymentRow(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    merchant: merchant.present ? merchant.value : this.merchant,
    transactionType: transactionType ?? this.transactionType,
    sourcePackage: sourcePackage ?? this.sourcePackage,
    rawNotificationText: rawNotificationText ?? this.rawNotificationText,
    notificationPostTime: notificationPostTime ?? this.notificationPostTime,
    notificationKey: notificationKey.present
        ? notificationKey.value
        : this.notificationKey,
    dedupKey: dedupKey ?? this.dedupKey,
    format: format ?? this.format,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    likelyPromotion: likelyPromotion ?? this.likelyPromotion,
    createdAt: createdAt ?? this.createdAt,
    edited: edited ?? this.edited,
    directionUnclear: directionUnclear ?? this.directionUnclear,
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    counterpartyClass: counterpartyClass ?? this.counterpartyClass,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    categoryHint: categoryHint.present ? categoryHint.value : this.categoryHint,
    note: note.present ? note.value : this.note,
    notificationTitle: notificationTitle.present
        ? notificationTitle.value
        : this.notificationTitle,
    aiStatus: aiStatus ?? this.aiStatus,
    aiAttempts: aiAttempts ?? this.aiAttempts,
    aiNextAttemptAt: aiNextAttemptAt ?? this.aiNextAttemptAt,
    aiIsPayment: aiIsPayment.present ? aiIsPayment.value : this.aiIsPayment,
    aiType: aiType.present ? aiType.value : this.aiType,
    aiAmountSen: aiAmountSen.present ? aiAmountSen.value : this.aiAmountSen,
    aiCurrency: aiCurrency.present ? aiCurrency.value : this.aiCurrency,
    aiCounterparty: aiCounterparty.present
        ? aiCounterparty.value
        : this.aiCounterparty,
    aiCounterpartyKind: aiCounterpartyKind.present
        ? aiCounterpartyKind.value
        : this.aiCounterpartyKind,
    aiCategoryId: aiCategoryId.present ? aiCategoryId.value : this.aiCategoryId,
    aiConfidence: aiConfidence.present ? aiConfidence.value : this.aiConfidence,
    channel: channel.present ? channel.value : this.channel,
    templateId: templateId.present ? templateId.value : this.templateId,
  );
  PendingPaymentRow copyWithCompanion(PendingPaymentsCompanion data) {
    return PendingPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      transactionType: data.transactionType.present
          ? data.transactionType.value
          : this.transactionType,
      sourcePackage: data.sourcePackage.present
          ? data.sourcePackage.value
          : this.sourcePackage,
      rawNotificationText: data.rawNotificationText.present
          ? data.rawNotificationText.value
          : this.rawNotificationText,
      notificationPostTime: data.notificationPostTime.present
          ? data.notificationPostTime.value
          : this.notificationPostTime,
      notificationKey: data.notificationKey.present
          ? data.notificationKey.value
          : this.notificationKey,
      dedupKey: data.dedupKey.present ? data.dedupKey.value : this.dedupKey,
      format: data.format.present ? data.format.value : this.format,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      likelyPromotion: data.likelyPromotion.present
          ? data.likelyPromotion.value
          : this.likelyPromotion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      edited: data.edited.present ? data.edited.value : this.edited,
      directionUnclear: data.directionUnclear.present
          ? data.directionUnclear.value
          : this.directionUnclear,
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      counterpartyClass: data.counterpartyClass.present
          ? data.counterpartyClass.value
          : this.counterpartyClass,
      ownTransfer: data.ownTransfer.present
          ? data.ownTransfer.value
          : this.ownTransfer,
      categoryHint: data.categoryHint.present
          ? data.categoryHint.value
          : this.categoryHint,
      note: data.note.present ? data.note.value : this.note,
      notificationTitle: data.notificationTitle.present
          ? data.notificationTitle.value
          : this.notificationTitle,
      aiStatus: data.aiStatus.present ? data.aiStatus.value : this.aiStatus,
      aiAttempts: data.aiAttempts.present
          ? data.aiAttempts.value
          : this.aiAttempts,
      aiNextAttemptAt: data.aiNextAttemptAt.present
          ? data.aiNextAttemptAt.value
          : this.aiNextAttemptAt,
      aiIsPayment: data.aiIsPayment.present
          ? data.aiIsPayment.value
          : this.aiIsPayment,
      aiType: data.aiType.present ? data.aiType.value : this.aiType,
      aiAmountSen: data.aiAmountSen.present
          ? data.aiAmountSen.value
          : this.aiAmountSen,
      aiCurrency: data.aiCurrency.present
          ? data.aiCurrency.value
          : this.aiCurrency,
      aiCounterparty: data.aiCounterparty.present
          ? data.aiCounterparty.value
          : this.aiCounterparty,
      aiCounterpartyKind: data.aiCounterpartyKind.present
          ? data.aiCounterpartyKind.value
          : this.aiCounterpartyKind,
      aiCategoryId: data.aiCategoryId.present
          ? data.aiCategoryId.value
          : this.aiCategoryId,
      aiConfidence: data.aiConfidence.present
          ? data.aiConfidence.value
          : this.aiConfidence,
      channel: data.channel.present ? data.channel.value : this.channel,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingPaymentRow(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('merchant: $merchant, ')
          ..write('transactionType: $transactionType, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('rawNotificationText: $rawNotificationText, ')
          ..write('notificationPostTime: $notificationPostTime, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('format: $format, ')
          ..write('categoryId: $categoryId, ')
          ..write('likelyPromotion: $likelyPromotion, ')
          ..write('createdAt: $createdAt, ')
          ..write('edited: $edited, ')
          ..write('directionUnclear: $directionUnclear, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('categoryHint: $categoryHint, ')
          ..write('note: $note, ')
          ..write('notificationTitle: $notificationTitle, ')
          ..write('aiStatus: $aiStatus, ')
          ..write('aiAttempts: $aiAttempts, ')
          ..write('aiNextAttemptAt: $aiNextAttemptAt, ')
          ..write('aiIsPayment: $aiIsPayment, ')
          ..write('aiType: $aiType, ')
          ..write('aiAmountSen: $aiAmountSen, ')
          ..write('aiCurrency: $aiCurrency, ')
          ..write('aiCounterparty: $aiCounterparty, ')
          ..write('aiCounterpartyKind: $aiCounterpartyKind, ')
          ..write('aiCategoryId: $aiCategoryId, ')
          ..write('aiConfidence: $aiConfidence, ')
          ..write('channel: $channel, ')
          ..write('templateId: $templateId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    amount,
    currency,
    merchant,
    transactionType,
    sourcePackage,
    rawNotificationText,
    notificationPostTime,
    notificationKey,
    dedupKey,
    format,
    categoryId,
    likelyPromotion,
    createdAt,
    edited,
    directionUnclear,
    counterpartyKey,
    counterpartyClass,
    ownTransfer,
    categoryHint,
    note,
    notificationTitle,
    aiStatus,
    aiAttempts,
    aiNextAttemptAt,
    aiIsPayment,
    aiType,
    aiAmountSen,
    aiCurrency,
    aiCounterparty,
    aiCounterpartyKind,
    aiCategoryId,
    aiConfidence,
    channel,
    templateId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingPaymentRow &&
          other.id == this.id &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.merchant == this.merchant &&
          other.transactionType == this.transactionType &&
          other.sourcePackage == this.sourcePackage &&
          other.rawNotificationText == this.rawNotificationText &&
          other.notificationPostTime == this.notificationPostTime &&
          other.notificationKey == this.notificationKey &&
          other.dedupKey == this.dedupKey &&
          other.format == this.format &&
          other.categoryId == this.categoryId &&
          other.likelyPromotion == this.likelyPromotion &&
          other.createdAt == this.createdAt &&
          other.edited == this.edited &&
          other.directionUnclear == this.directionUnclear &&
          other.counterpartyKey == this.counterpartyKey &&
          other.counterpartyClass == this.counterpartyClass &&
          other.ownTransfer == this.ownTransfer &&
          other.categoryHint == this.categoryHint &&
          other.note == this.note &&
          other.notificationTitle == this.notificationTitle &&
          other.aiStatus == this.aiStatus &&
          other.aiAttempts == this.aiAttempts &&
          other.aiNextAttemptAt == this.aiNextAttemptAt &&
          other.aiIsPayment == this.aiIsPayment &&
          other.aiType == this.aiType &&
          other.aiAmountSen == this.aiAmountSen &&
          other.aiCurrency == this.aiCurrency &&
          other.aiCounterparty == this.aiCounterparty &&
          other.aiCounterpartyKind == this.aiCounterpartyKind &&
          other.aiCategoryId == this.aiCategoryId &&
          other.aiConfidence == this.aiConfidence &&
          other.channel == this.channel &&
          other.templateId == this.templateId);
}

class PendingPaymentsCompanion extends UpdateCompanion<PendingPaymentRow> {
  final Value<String> id;
  final Value<Decimal> amount;
  final Value<String> currency;
  final Value<String?> merchant;
  final Value<String> transactionType;
  final Value<String> sourcePackage;
  final Value<String> rawNotificationText;
  final Value<int> notificationPostTime;
  final Value<String?> notificationKey;
  final Value<String> dedupKey;
  final Value<String> format;
  final Value<String?> categoryId;
  final Value<bool> likelyPromotion;
  final Value<int> createdAt;
  final Value<bool> edited;
  final Value<bool> directionUnclear;
  final Value<String> counterpartyKey;
  final Value<String> counterpartyClass;
  final Value<bool> ownTransfer;
  final Value<String?> categoryHint;
  final Value<String?> note;
  final Value<String?> notificationTitle;
  final Value<String> aiStatus;
  final Value<int> aiAttempts;
  final Value<int> aiNextAttemptAt;
  final Value<bool?> aiIsPayment;
  final Value<String?> aiType;
  final Value<int?> aiAmountSen;
  final Value<String?> aiCurrency;
  final Value<String?> aiCounterparty;
  final Value<String?> aiCounterpartyKind;
  final Value<String?> aiCategoryId;
  final Value<double?> aiConfidence;
  final Value<String?> channel;
  final Value<String?> templateId;
  final Value<int> rowid;
  const PendingPaymentsCompanion({
    this.id = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.merchant = const Value.absent(),
    this.transactionType = const Value.absent(),
    this.sourcePackage = const Value.absent(),
    this.rawNotificationText = const Value.absent(),
    this.notificationPostTime = const Value.absent(),
    this.notificationKey = const Value.absent(),
    this.dedupKey = const Value.absent(),
    this.format = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.likelyPromotion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.edited = const Value.absent(),
    this.directionUnclear = const Value.absent(),
    this.counterpartyKey = const Value.absent(),
    this.counterpartyClass = const Value.absent(),
    this.ownTransfer = const Value.absent(),
    this.categoryHint = const Value.absent(),
    this.note = const Value.absent(),
    this.notificationTitle = const Value.absent(),
    this.aiStatus = const Value.absent(),
    this.aiAttempts = const Value.absent(),
    this.aiNextAttemptAt = const Value.absent(),
    this.aiIsPayment = const Value.absent(),
    this.aiType = const Value.absent(),
    this.aiAmountSen = const Value.absent(),
    this.aiCurrency = const Value.absent(),
    this.aiCounterparty = const Value.absent(),
    this.aiCounterpartyKind = const Value.absent(),
    this.aiCategoryId = const Value.absent(),
    this.aiConfidence = const Value.absent(),
    this.channel = const Value.absent(),
    this.templateId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingPaymentsCompanion.insert({
    required String id,
    required Decimal amount,
    required String currency,
    this.merchant = const Value.absent(),
    required String transactionType,
    required String sourcePackage,
    required String rawNotificationText,
    required int notificationPostTime,
    this.notificationKey = const Value.absent(),
    required String dedupKey,
    required String format,
    this.categoryId = const Value.absent(),
    this.likelyPromotion = const Value.absent(),
    required int createdAt,
    this.edited = const Value.absent(),
    this.directionUnclear = const Value.absent(),
    this.counterpartyKey = const Value.absent(),
    this.counterpartyClass = const Value.absent(),
    this.ownTransfer = const Value.absent(),
    this.categoryHint = const Value.absent(),
    this.note = const Value.absent(),
    this.notificationTitle = const Value.absent(),
    this.aiStatus = const Value.absent(),
    this.aiAttempts = const Value.absent(),
    this.aiNextAttemptAt = const Value.absent(),
    this.aiIsPayment = const Value.absent(),
    this.aiType = const Value.absent(),
    this.aiAmountSen = const Value.absent(),
    this.aiCurrency = const Value.absent(),
    this.aiCounterparty = const Value.absent(),
    this.aiCounterpartyKind = const Value.absent(),
    this.aiCategoryId = const Value.absent(),
    this.aiConfidence = const Value.absent(),
    this.channel = const Value.absent(),
    this.templateId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       amount = Value(amount),
       currency = Value(currency),
       transactionType = Value(transactionType),
       sourcePackage = Value(sourcePackage),
       rawNotificationText = Value(rawNotificationText),
       notificationPostTime = Value(notificationPostTime),
       dedupKey = Value(dedupKey),
       format = Value(format),
       createdAt = Value(createdAt);
  static Insertable<PendingPaymentRow> custom({
    Expression<String>? id,
    Expression<String>? amount,
    Expression<String>? currency,
    Expression<String>? merchant,
    Expression<String>? transactionType,
    Expression<String>? sourcePackage,
    Expression<String>? rawNotificationText,
    Expression<int>? notificationPostTime,
    Expression<String>? notificationKey,
    Expression<String>? dedupKey,
    Expression<String>? format,
    Expression<String>? categoryId,
    Expression<bool>? likelyPromotion,
    Expression<int>? createdAt,
    Expression<bool>? edited,
    Expression<bool>? directionUnclear,
    Expression<String>? counterpartyKey,
    Expression<String>? counterpartyClass,
    Expression<bool>? ownTransfer,
    Expression<String>? categoryHint,
    Expression<String>? note,
    Expression<String>? notificationTitle,
    Expression<String>? aiStatus,
    Expression<int>? aiAttempts,
    Expression<int>? aiNextAttemptAt,
    Expression<bool>? aiIsPayment,
    Expression<String>? aiType,
    Expression<int>? aiAmountSen,
    Expression<String>? aiCurrency,
    Expression<String>? aiCounterparty,
    Expression<String>? aiCounterpartyKind,
    Expression<String>? aiCategoryId,
    Expression<double>? aiConfidence,
    Expression<String>? channel,
    Expression<String>? templateId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (merchant != null) 'merchant': merchant,
      if (transactionType != null) 'transactionType': transactionType,
      if (sourcePackage != null) 'sourcePackage': sourcePackage,
      if (rawNotificationText != null)
        'rawNotificationText': rawNotificationText,
      if (notificationPostTime != null)
        'notificationPostTime': notificationPostTime,
      if (notificationKey != null) 'notificationKey': notificationKey,
      if (dedupKey != null) 'dedupKey': dedupKey,
      if (format != null) 'format': format,
      if (categoryId != null) 'categoryId': categoryId,
      if (likelyPromotion != null) 'likelyPromotion': likelyPromotion,
      if (createdAt != null) 'createdAt': createdAt,
      if (edited != null) 'edited': edited,
      if (directionUnclear != null) 'directionUnclear': directionUnclear,
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (counterpartyClass != null) 'counterpartyClass': counterpartyClass,
      if (ownTransfer != null) 'ownTransfer': ownTransfer,
      if (categoryHint != null) 'categoryHint': categoryHint,
      if (note != null) 'note': note,
      if (notificationTitle != null) 'notificationTitle': notificationTitle,
      if (aiStatus != null) 'aiStatus': aiStatus,
      if (aiAttempts != null) 'aiAttempts': aiAttempts,
      if (aiNextAttemptAt != null) 'aiNextAttemptAt': aiNextAttemptAt,
      if (aiIsPayment != null) 'aiIsPayment': aiIsPayment,
      if (aiType != null) 'aiType': aiType,
      if (aiAmountSen != null) 'aiAmountSen': aiAmountSen,
      if (aiCurrency != null) 'aiCurrency': aiCurrency,
      if (aiCounterparty != null) 'aiCounterparty': aiCounterparty,
      if (aiCounterpartyKind != null) 'aiCounterpartyKind': aiCounterpartyKind,
      if (aiCategoryId != null) 'aiCategoryId': aiCategoryId,
      if (aiConfidence != null) 'aiConfidence': aiConfidence,
      if (channel != null) 'channel': channel,
      if (templateId != null) 'templateId': templateId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingPaymentsCompanion copyWith({
    Value<String>? id,
    Value<Decimal>? amount,
    Value<String>? currency,
    Value<String?>? merchant,
    Value<String>? transactionType,
    Value<String>? sourcePackage,
    Value<String>? rawNotificationText,
    Value<int>? notificationPostTime,
    Value<String?>? notificationKey,
    Value<String>? dedupKey,
    Value<String>? format,
    Value<String?>? categoryId,
    Value<bool>? likelyPromotion,
    Value<int>? createdAt,
    Value<bool>? edited,
    Value<bool>? directionUnclear,
    Value<String>? counterpartyKey,
    Value<String>? counterpartyClass,
    Value<bool>? ownTransfer,
    Value<String?>? categoryHint,
    Value<String?>? note,
    Value<String?>? notificationTitle,
    Value<String>? aiStatus,
    Value<int>? aiAttempts,
    Value<int>? aiNextAttemptAt,
    Value<bool?>? aiIsPayment,
    Value<String?>? aiType,
    Value<int?>? aiAmountSen,
    Value<String?>? aiCurrency,
    Value<String?>? aiCounterparty,
    Value<String?>? aiCounterpartyKind,
    Value<String?>? aiCategoryId,
    Value<double?>? aiConfidence,
    Value<String?>? channel,
    Value<String?>? templateId,
    Value<int>? rowid,
  }) {
    return PendingPaymentsCompanion(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      merchant: merchant ?? this.merchant,
      transactionType: transactionType ?? this.transactionType,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      rawNotificationText: rawNotificationText ?? this.rawNotificationText,
      notificationPostTime: notificationPostTime ?? this.notificationPostTime,
      notificationKey: notificationKey ?? this.notificationKey,
      dedupKey: dedupKey ?? this.dedupKey,
      format: format ?? this.format,
      categoryId: categoryId ?? this.categoryId,
      likelyPromotion: likelyPromotion ?? this.likelyPromotion,
      createdAt: createdAt ?? this.createdAt,
      edited: edited ?? this.edited,
      directionUnclear: directionUnclear ?? this.directionUnclear,
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      counterpartyClass: counterpartyClass ?? this.counterpartyClass,
      ownTransfer: ownTransfer ?? this.ownTransfer,
      categoryHint: categoryHint ?? this.categoryHint,
      note: note ?? this.note,
      notificationTitle: notificationTitle ?? this.notificationTitle,
      aiStatus: aiStatus ?? this.aiStatus,
      aiAttempts: aiAttempts ?? this.aiAttempts,
      aiNextAttemptAt: aiNextAttemptAt ?? this.aiNextAttemptAt,
      aiIsPayment: aiIsPayment ?? this.aiIsPayment,
      aiType: aiType ?? this.aiType,
      aiAmountSen: aiAmountSen ?? this.aiAmountSen,
      aiCurrency: aiCurrency ?? this.aiCurrency,
      aiCounterparty: aiCounterparty ?? this.aiCounterparty,
      aiCounterpartyKind: aiCounterpartyKind ?? this.aiCounterpartyKind,
      aiCategoryId: aiCategoryId ?? this.aiCategoryId,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      channel: channel ?? this.channel,
      templateId: templateId ?? this.templateId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(
        PendingPayments.$converteramount.toSql(amount.value),
      );
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (transactionType.present) {
      map['transactionType'] = Variable<String>(transactionType.value);
    }
    if (sourcePackage.present) {
      map['sourcePackage'] = Variable<String>(sourcePackage.value);
    }
    if (rawNotificationText.present) {
      map['rawNotificationText'] = Variable<String>(rawNotificationText.value);
    }
    if (notificationPostTime.present) {
      map['notificationPostTime'] = Variable<int>(notificationPostTime.value);
    }
    if (notificationKey.present) {
      map['notificationKey'] = Variable<String>(notificationKey.value);
    }
    if (dedupKey.present) {
      map['dedupKey'] = Variable<String>(dedupKey.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (categoryId.present) {
      map['categoryId'] = Variable<String>(categoryId.value);
    }
    if (likelyPromotion.present) {
      map['likelyPromotion'] = Variable<bool>(likelyPromotion.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (edited.present) {
      map['edited'] = Variable<bool>(edited.value);
    }
    if (directionUnclear.present) {
      map['directionUnclear'] = Variable<bool>(directionUnclear.value);
    }
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (counterpartyClass.present) {
      map['counterpartyClass'] = Variable<String>(counterpartyClass.value);
    }
    if (ownTransfer.present) {
      map['ownTransfer'] = Variable<bool>(ownTransfer.value);
    }
    if (categoryHint.present) {
      map['categoryHint'] = Variable<String>(categoryHint.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (notificationTitle.present) {
      map['notificationTitle'] = Variable<String>(notificationTitle.value);
    }
    if (aiStatus.present) {
      map['aiStatus'] = Variable<String>(aiStatus.value);
    }
    if (aiAttempts.present) {
      map['aiAttempts'] = Variable<int>(aiAttempts.value);
    }
    if (aiNextAttemptAt.present) {
      map['aiNextAttemptAt'] = Variable<int>(aiNextAttemptAt.value);
    }
    if (aiIsPayment.present) {
      map['aiIsPayment'] = Variable<bool>(aiIsPayment.value);
    }
    if (aiType.present) {
      map['aiType'] = Variable<String>(aiType.value);
    }
    if (aiAmountSen.present) {
      map['aiAmountSen'] = Variable<int>(aiAmountSen.value);
    }
    if (aiCurrency.present) {
      map['aiCurrency'] = Variable<String>(aiCurrency.value);
    }
    if (aiCounterparty.present) {
      map['aiCounterparty'] = Variable<String>(aiCounterparty.value);
    }
    if (aiCounterpartyKind.present) {
      map['aiCounterpartyKind'] = Variable<String>(aiCounterpartyKind.value);
    }
    if (aiCategoryId.present) {
      map['aiCategoryId'] = Variable<String>(aiCategoryId.value);
    }
    if (aiConfidence.present) {
      map['aiConfidence'] = Variable<double>(aiConfidence.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (templateId.present) {
      map['templateId'] = Variable<String>(templateId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('merchant: $merchant, ')
          ..write('transactionType: $transactionType, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('rawNotificationText: $rawNotificationText, ')
          ..write('notificationPostTime: $notificationPostTime, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('format: $format, ')
          ..write('categoryId: $categoryId, ')
          ..write('likelyPromotion: $likelyPromotion, ')
          ..write('createdAt: $createdAt, ')
          ..write('edited: $edited, ')
          ..write('directionUnclear: $directionUnclear, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('categoryHint: $categoryHint, ')
          ..write('note: $note, ')
          ..write('notificationTitle: $notificationTitle, ')
          ..write('aiStatus: $aiStatus, ')
          ..write('aiAttempts: $aiAttempts, ')
          ..write('aiNextAttemptAt: $aiNextAttemptAt, ')
          ..write('aiIsPayment: $aiIsPayment, ')
          ..write('aiType: $aiType, ')
          ..write('aiAmountSen: $aiAmountSen, ')
          ..write('aiCurrency: $aiCurrency, ')
          ..write('aiCounterparty: $aiCounterparty, ')
          ..write('aiCounterpartyKind: $aiCounterpartyKind, ')
          ..write('aiCategoryId: $aiCategoryId, ')
          ..write('aiConfidence: $aiConfidence, ')
          ..write('channel: $channel, ')
          ..write('templateId: $templateId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DroppedNotifications extends Table
    with TableInfo<DroppedNotifications, DroppedNotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DroppedNotifications(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dedupKeyMeta = const VerificationMeta(
    'dedupKey',
  );
  late final GeneratedColumn<String> dedupKey = GeneratedColumn<String>(
    'dedupKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _notificationKeyMeta = const VerificationMeta(
    'notificationKey',
  );
  late final GeneratedColumn<String> notificationKey = GeneratedColumn<String>(
    'notificationKey',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _droppedAtMeta = const VerificationMeta(
    'droppedAt',
  );
  late final GeneratedColumn<int> droppedAt = GeneratedColumn<int>(
    'droppedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [dedupKey, notificationKey, droppedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dropped_notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<DroppedNotificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('dedupKey')) {
      context.handle(
        _dedupKeyMeta,
        dedupKey.isAcceptableOrUnknown(data['dedupKey']!, _dedupKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupKeyMeta);
    }
    if (data.containsKey('notificationKey')) {
      context.handle(
        _notificationKeyMeta,
        notificationKey.isAcceptableOrUnknown(
          data['notificationKey']!,
          _notificationKeyMeta,
        ),
      );
    }
    if (data.containsKey('droppedAt')) {
      context.handle(
        _droppedAtMeta,
        droppedAt.isAcceptableOrUnknown(data['droppedAt']!, _droppedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_droppedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dedupKey};
  @override
  DroppedNotificationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DroppedNotificationRow(
      dedupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupKey'],
      )!,
      notificationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notificationKey'],
      ),
      droppedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}droppedAt'],
      )!,
    );
  }

  @override
  DroppedNotifications createAlias(String alias) {
    return DroppedNotifications(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DroppedNotificationRow extends DataClass
    implements Insertable<DroppedNotificationRow> {
  final String dedupKey;
  final String? notificationKey;
  final int droppedAt;
  const DroppedNotificationRow({
    required this.dedupKey,
    this.notificationKey,
    required this.droppedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['dedupKey'] = Variable<String>(dedupKey);
    if (!nullToAbsent || notificationKey != null) {
      map['notificationKey'] = Variable<String>(notificationKey);
    }
    map['droppedAt'] = Variable<int>(droppedAt);
    return map;
  }

  DroppedNotificationsCompanion toCompanion(bool nullToAbsent) {
    return DroppedNotificationsCompanion(
      dedupKey: Value(dedupKey),
      notificationKey: notificationKey == null && nullToAbsent
          ? const Value.absent()
          : Value(notificationKey),
      droppedAt: Value(droppedAt),
    );
  }

  factory DroppedNotificationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DroppedNotificationRow(
      dedupKey: serializer.fromJson<String>(json['dedupKey']),
      notificationKey: serializer.fromJson<String?>(json['notificationKey']),
      droppedAt: serializer.fromJson<int>(json['droppedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dedupKey': serializer.toJson<String>(dedupKey),
      'notificationKey': serializer.toJson<String?>(notificationKey),
      'droppedAt': serializer.toJson<int>(droppedAt),
    };
  }

  DroppedNotificationRow copyWith({
    String? dedupKey,
    Value<String?> notificationKey = const Value.absent(),
    int? droppedAt,
  }) => DroppedNotificationRow(
    dedupKey: dedupKey ?? this.dedupKey,
    notificationKey: notificationKey.present
        ? notificationKey.value
        : this.notificationKey,
    droppedAt: droppedAt ?? this.droppedAt,
  );
  DroppedNotificationRow copyWithCompanion(DroppedNotificationsCompanion data) {
    return DroppedNotificationRow(
      dedupKey: data.dedupKey.present ? data.dedupKey.value : this.dedupKey,
      notificationKey: data.notificationKey.present
          ? data.notificationKey.value
          : this.notificationKey,
      droppedAt: data.droppedAt.present ? data.droppedAt.value : this.droppedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DroppedNotificationRow(')
          ..write('dedupKey: $dedupKey, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('droppedAt: $droppedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dedupKey, notificationKey, droppedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DroppedNotificationRow &&
          other.dedupKey == this.dedupKey &&
          other.notificationKey == this.notificationKey &&
          other.droppedAt == this.droppedAt);
}

class DroppedNotificationsCompanion
    extends UpdateCompanion<DroppedNotificationRow> {
  final Value<String> dedupKey;
  final Value<String?> notificationKey;
  final Value<int> droppedAt;
  final Value<int> rowid;
  const DroppedNotificationsCompanion({
    this.dedupKey = const Value.absent(),
    this.notificationKey = const Value.absent(),
    this.droppedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DroppedNotificationsCompanion.insert({
    required String dedupKey,
    this.notificationKey = const Value.absent(),
    required int droppedAt,
    this.rowid = const Value.absent(),
  }) : dedupKey = Value(dedupKey),
       droppedAt = Value(droppedAt);
  static Insertable<DroppedNotificationRow> custom({
    Expression<String>? dedupKey,
    Expression<String>? notificationKey,
    Expression<int>? droppedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dedupKey != null) 'dedupKey': dedupKey,
      if (notificationKey != null) 'notificationKey': notificationKey,
      if (droppedAt != null) 'droppedAt': droppedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DroppedNotificationsCompanion copyWith({
    Value<String>? dedupKey,
    Value<String?>? notificationKey,
    Value<int>? droppedAt,
    Value<int>? rowid,
  }) {
    return DroppedNotificationsCompanion(
      dedupKey: dedupKey ?? this.dedupKey,
      notificationKey: notificationKey ?? this.notificationKey,
      droppedAt: droppedAt ?? this.droppedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dedupKey.present) {
      map['dedupKey'] = Variable<String>(dedupKey.value);
    }
    if (notificationKey.present) {
      map['notificationKey'] = Variable<String>(notificationKey.value);
    }
    if (droppedAt.present) {
      map['droppedAt'] = Variable<int>(droppedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DroppedNotificationsCompanion(')
          ..write('dedupKey: $dedupKey, ')
          ..write('notificationKey: $notificationKey, ')
          ..write('droppedAt: $droppedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CaptureTemplates extends Table
    with TableInfo<CaptureTemplates, CaptureTemplateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CaptureTemplates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _isPaymentMeta = const VerificationMeta(
    'isPayment',
  );
  late final GeneratedColumn<bool> isPayment = GeneratedColumn<bool>(
    'isPayment',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _counterpartyKindMeta = const VerificationMeta(
    'counterpartyKind',
  );
  late final GeneratedColumn<String> counterpartyKind = GeneratedColumn<String>(
    'counterpartyKind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'unknown\'',
    defaultValue: const CustomExpression('\'unknown\''),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'categoryId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _amountIndexMeta = const VerificationMeta(
    'amountIndex',
  );
  late final GeneratedColumn<int> amountIndex = GeneratedColumn<int>(
    'amountIndex',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    app,
    title,
    body,
    isPayment,
    type,
    counterpartyKind,
    categoryId,
    amountIndex,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capture_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<CaptureTemplateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    } else if (isInserting) {
      context.missing(_appMeta);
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
    if (data.containsKey('isPayment')) {
      context.handle(
        _isPaymentMeta,
        isPayment.isAcceptableOrUnknown(data['isPayment']!, _isPaymentMeta),
      );
    } else if (isInserting) {
      context.missing(_isPaymentMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('counterpartyKind')) {
      context.handle(
        _counterpartyKindMeta,
        counterpartyKind.isAcceptableOrUnknown(
          data['counterpartyKind']!,
          _counterpartyKindMeta,
        ),
      );
    }
    if (data.containsKey('categoryId')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['categoryId']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('amountIndex')) {
      context.handle(
        _amountIndexMeta,
        amountIndex.isAcceptableOrUnknown(
          data['amountIndex']!,
          _amountIndexMeta,
        ),
      );
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaptureTemplateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaptureTemplateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      isPayment: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}isPayment'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      ),
      counterpartyKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKind'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoryId'],
      ),
      amountIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amountIndex'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
    );
  }

  @override
  CaptureTemplates createAlias(String alias) {
    return CaptureTemplates(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CaptureTemplateRow extends DataClass
    implements Insertable<CaptureTemplateRow> {
  final String id;
  final String app;
  final String title;
  final String body;
  final bool isPayment;
  final String? type;
  final String counterpartyKind;
  final String? categoryId;
  final int? amountIndex;
  final int updatedAt;
  const CaptureTemplateRow({
    required this.id,
    required this.app,
    required this.title,
    required this.body,
    required this.isPayment,
    this.type,
    required this.counterpartyKind,
    this.categoryId,
    this.amountIndex,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['app'] = Variable<String>(app);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['isPayment'] = Variable<bool>(isPayment);
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    map['counterpartyKind'] = Variable<String>(counterpartyKind);
    if (!nullToAbsent || categoryId != null) {
      map['categoryId'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || amountIndex != null) {
      map['amountIndex'] = Variable<int>(amountIndex);
    }
    map['updatedAt'] = Variable<int>(updatedAt);
    return map;
  }

  CaptureTemplatesCompanion toCompanion(bool nullToAbsent) {
    return CaptureTemplatesCompanion(
      id: Value(id),
      app: Value(app),
      title: Value(title),
      body: Value(body),
      isPayment: Value(isPayment),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      counterpartyKind: Value(counterpartyKind),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      amountIndex: amountIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(amountIndex),
      updatedAt: Value(updatedAt),
    );
  }

  factory CaptureTemplateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaptureTemplateRow(
      id: serializer.fromJson<String>(json['id']),
      app: serializer.fromJson<String>(json['app']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      isPayment: serializer.fromJson<bool>(json['isPayment']),
      type: serializer.fromJson<String?>(json['type']),
      counterpartyKind: serializer.fromJson<String>(json['counterpartyKind']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      amountIndex: serializer.fromJson<int?>(json['amountIndex']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'app': serializer.toJson<String>(app),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'isPayment': serializer.toJson<bool>(isPayment),
      'type': serializer.toJson<String?>(type),
      'counterpartyKind': serializer.toJson<String>(counterpartyKind),
      'categoryId': serializer.toJson<String?>(categoryId),
      'amountIndex': serializer.toJson<int?>(amountIndex),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CaptureTemplateRow copyWith({
    String? id,
    String? app,
    String? title,
    String? body,
    bool? isPayment,
    Value<String?> type = const Value.absent(),
    String? counterpartyKind,
    Value<String?> categoryId = const Value.absent(),
    Value<int?> amountIndex = const Value.absent(),
    int? updatedAt,
  }) => CaptureTemplateRow(
    id: id ?? this.id,
    app: app ?? this.app,
    title: title ?? this.title,
    body: body ?? this.body,
    isPayment: isPayment ?? this.isPayment,
    type: type.present ? type.value : this.type,
    counterpartyKind: counterpartyKind ?? this.counterpartyKind,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    amountIndex: amountIndex.present ? amountIndex.value : this.amountIndex,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CaptureTemplateRow copyWithCompanion(CaptureTemplatesCompanion data) {
    return CaptureTemplateRow(
      id: data.id.present ? data.id.value : this.id,
      app: data.app.present ? data.app.value : this.app,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      isPayment: data.isPayment.present ? data.isPayment.value : this.isPayment,
      type: data.type.present ? data.type.value : this.type,
      counterpartyKind: data.counterpartyKind.present
          ? data.counterpartyKind.value
          : this.counterpartyKind,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amountIndex: data.amountIndex.present
          ? data.amountIndex.value
          : this.amountIndex,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaptureTemplateRow(')
          ..write('id: $id, ')
          ..write('app: $app, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('isPayment: $isPayment, ')
          ..write('type: $type, ')
          ..write('counterpartyKind: $counterpartyKind, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountIndex: $amountIndex, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    app,
    title,
    body,
    isPayment,
    type,
    counterpartyKind,
    categoryId,
    amountIndex,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaptureTemplateRow &&
          other.id == this.id &&
          other.app == this.app &&
          other.title == this.title &&
          other.body == this.body &&
          other.isPayment == this.isPayment &&
          other.type == this.type &&
          other.counterpartyKind == this.counterpartyKind &&
          other.categoryId == this.categoryId &&
          other.amountIndex == this.amountIndex &&
          other.updatedAt == this.updatedAt);
}

class CaptureTemplatesCompanion extends UpdateCompanion<CaptureTemplateRow> {
  final Value<String> id;
  final Value<String> app;
  final Value<String> title;
  final Value<String> body;
  final Value<bool> isPayment;
  final Value<String?> type;
  final Value<String> counterpartyKind;
  final Value<String?> categoryId;
  final Value<int?> amountIndex;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CaptureTemplatesCompanion({
    this.id = const Value.absent(),
    this.app = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.isPayment = const Value.absent(),
    this.type = const Value.absent(),
    this.counterpartyKind = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountIndex = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaptureTemplatesCompanion.insert({
    required String id,
    required String app,
    required String title,
    required String body,
    required bool isPayment,
    this.type = const Value.absent(),
    this.counterpartyKind = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountIndex = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       app = Value(app),
       title = Value(title),
       body = Value(body),
       isPayment = Value(isPayment),
       updatedAt = Value(updatedAt);
  static Insertable<CaptureTemplateRow> custom({
    Expression<String>? id,
    Expression<String>? app,
    Expression<String>? title,
    Expression<String>? body,
    Expression<bool>? isPayment,
    Expression<String>? type,
    Expression<String>? counterpartyKind,
    Expression<String>? categoryId,
    Expression<int>? amountIndex,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (app != null) 'app': app,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (isPayment != null) 'isPayment': isPayment,
      if (type != null) 'type': type,
      if (counterpartyKind != null) 'counterpartyKind': counterpartyKind,
      if (categoryId != null) 'categoryId': categoryId,
      if (amountIndex != null) 'amountIndex': amountIndex,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaptureTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? app,
    Value<String>? title,
    Value<String>? body,
    Value<bool>? isPayment,
    Value<String?>? type,
    Value<String>? counterpartyKind,
    Value<String?>? categoryId,
    Value<int?>? amountIndex,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CaptureTemplatesCompanion(
      id: id ?? this.id,
      app: app ?? this.app,
      title: title ?? this.title,
      body: body ?? this.body,
      isPayment: isPayment ?? this.isPayment,
      type: type ?? this.type,
      counterpartyKind: counterpartyKind ?? this.counterpartyKind,
      categoryId: categoryId ?? this.categoryId,
      amountIndex: amountIndex ?? this.amountIndex,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (isPayment.present) {
      map['isPayment'] = Variable<bool>(isPayment.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (counterpartyKind.present) {
      map['counterpartyKind'] = Variable<String>(counterpartyKind.value);
    }
    if (categoryId.present) {
      map['categoryId'] = Variable<String>(categoryId.value);
    }
    if (amountIndex.present) {
      map['amountIndex'] = Variable<int>(amountIndex.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaptureTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('app: $app, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('isPayment: $isPayment, ')
          ..write('type: $type, ')
          ..write('counterpartyKind: $counterpartyKind, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountIndex: $amountIndex, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PromoChannels extends Table
    with TableInfo<PromoChannels, PromoChannelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PromoChannels(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [app, channel];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'promo_channels';
  @override
  VerificationContext validateIntegrity(
    Insertable<PromoChannelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    } else if (isInserting) {
      context.missing(_appMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {app, channel};
  @override
  PromoChannelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PromoChannelRow(
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
    );
  }

  @override
  PromoChannels createAlias(String alias) {
    return PromoChannels(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['PRIMARY KEY(app, channel)'];
  @override
  bool get dontWriteConstraints => true;
}

class PromoChannelRow extends DataClass implements Insertable<PromoChannelRow> {
  final String app;
  final String channel;
  const PromoChannelRow({required this.app, required this.channel});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app'] = Variable<String>(app);
    map['channel'] = Variable<String>(channel);
    return map;
  }

  PromoChannelsCompanion toCompanion(bool nullToAbsent) {
    return PromoChannelsCompanion(app: Value(app), channel: Value(channel));
  }

  factory PromoChannelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PromoChannelRow(
      app: serializer.fromJson<String>(json['app']),
      channel: serializer.fromJson<String>(json['channel']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'app': serializer.toJson<String>(app),
      'channel': serializer.toJson<String>(channel),
    };
  }

  PromoChannelRow copyWith({String? app, String? channel}) =>
      PromoChannelRow(app: app ?? this.app, channel: channel ?? this.channel);
  PromoChannelRow copyWithCompanion(PromoChannelsCompanion data) {
    return PromoChannelRow(
      app: data.app.present ? data.app.value : this.app,
      channel: data.channel.present ? data.channel.value : this.channel,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PromoChannelRow(')
          ..write('app: $app, ')
          ..write('channel: $channel')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(app, channel);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PromoChannelRow &&
          other.app == this.app &&
          other.channel == this.channel);
}

class PromoChannelsCompanion extends UpdateCompanion<PromoChannelRow> {
  final Value<String> app;
  final Value<String> channel;
  final Value<int> rowid;
  const PromoChannelsCompanion({
    this.app = const Value.absent(),
    this.channel = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PromoChannelsCompanion.insert({
    required String app,
    required String channel,
    this.rowid = const Value.absent(),
  }) : app = Value(app),
       channel = Value(channel);
  static Insertable<PromoChannelRow> custom({
    Expression<String>? app,
    Expression<String>? channel,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (app != null) 'app': app,
      if (channel != null) 'channel': channel,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PromoChannelsCompanion copyWith({
    Value<String>? app,
    Value<String>? channel,
    Value<int>? rowid,
  }) {
    return PromoChannelsCompanion(
      app: app ?? this.app,
      channel: channel ?? this.channel,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PromoChannelsCompanion(')
          ..write('app: $app, ')
          ..write('channel: $channel, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TemplateFeedback extends Table
    with TableInfo<TemplateFeedback, TemplateFeedbackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TemplateFeedback(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'templateId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _isPaymentMeta = const VerificationMeta(
    'isPayment',
  );
  late final GeneratedColumn<bool> isPayment = GeneratedColumn<bool>(
    'isPayment',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [templateId, isPayment, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'template_feedback';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateFeedbackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('templateId')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['templateId']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('isPayment')) {
      context.handle(
        _isPaymentMeta,
        isPayment.isAcceptableOrUnknown(data['isPayment']!, _isPaymentMeta),
      );
    } else if (isInserting) {
      context.missing(_isPaymentMeta);
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {templateId};
  @override
  TemplateFeedbackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateFeedbackRow(
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}templateId'],
      )!,
      isPayment: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}isPayment'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
    );
  }

  @override
  TemplateFeedback createAlias(String alias) {
    return TemplateFeedback(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TemplateFeedbackRow extends DataClass
    implements Insertable<TemplateFeedbackRow> {
  final String templateId;
  final bool isPayment;
  final int createdAt;
  const TemplateFeedbackRow({
    required this.templateId,
    required this.isPayment,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['templateId'] = Variable<String>(templateId);
    map['isPayment'] = Variable<bool>(isPayment);
    map['createdAt'] = Variable<int>(createdAt);
    return map;
  }

  TemplateFeedbackCompanion toCompanion(bool nullToAbsent) {
    return TemplateFeedbackCompanion(
      templateId: Value(templateId),
      isPayment: Value(isPayment),
      createdAt: Value(createdAt),
    );
  }

  factory TemplateFeedbackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateFeedbackRow(
      templateId: serializer.fromJson<String>(json['templateId']),
      isPayment: serializer.fromJson<bool>(json['isPayment']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'templateId': serializer.toJson<String>(templateId),
      'isPayment': serializer.toJson<bool>(isPayment),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TemplateFeedbackRow copyWith({
    String? templateId,
    bool? isPayment,
    int? createdAt,
  }) => TemplateFeedbackRow(
    templateId: templateId ?? this.templateId,
    isPayment: isPayment ?? this.isPayment,
    createdAt: createdAt ?? this.createdAt,
  );
  TemplateFeedbackRow copyWithCompanion(TemplateFeedbackCompanion data) {
    return TemplateFeedbackRow(
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      isPayment: data.isPayment.present ? data.isPayment.value : this.isPayment,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateFeedbackRow(')
          ..write('templateId: $templateId, ')
          ..write('isPayment: $isPayment, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(templateId, isPayment, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateFeedbackRow &&
          other.templateId == this.templateId &&
          other.isPayment == this.isPayment &&
          other.createdAt == this.createdAt);
}

class TemplateFeedbackCompanion extends UpdateCompanion<TemplateFeedbackRow> {
  final Value<String> templateId;
  final Value<bool> isPayment;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TemplateFeedbackCompanion({
    this.templateId = const Value.absent(),
    this.isPayment = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplateFeedbackCompanion.insert({
    required String templateId,
    required bool isPayment,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       isPayment = Value(isPayment),
       createdAt = Value(createdAt);
  static Insertable<TemplateFeedbackRow> custom({
    Expression<String>? templateId,
    Expression<bool>? isPayment,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (templateId != null) 'templateId': templateId,
      if (isPayment != null) 'isPayment': isPayment,
      if (createdAt != null) 'createdAt': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplateFeedbackCompanion copyWith({
    Value<String>? templateId,
    Value<bool>? isPayment,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TemplateFeedbackCompanion(
      templateId: templateId ?? this.templateId,
      isPayment: isPayment ?? this.isPayment,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (templateId.present) {
      map['templateId'] = Variable<String>(templateId.value);
    }
    if (isPayment.present) {
      map['isPayment'] = Variable<bool>(isPayment.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplateFeedbackCompanion(')
          ..write('templateId: $templateId, ')
          ..write('isPayment: $isPayment, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncOutbox extends Table with TableInfo<SyncOutbox, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncOutbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entityId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payloadJson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _enqueuedAtMeta = const VerificationMeta(
    'enqueuedAt',
  );
  late final GeneratedColumn<int> enqueuedAt = GeneratedColumn<int>(
    'enqueuedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'lastError',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    entity,
    entityId,
    op,
    payloadJson,
    enqueuedAt,
    attempts,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entityId')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entityId']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('payloadJson')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payloadJson']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('enqueuedAt')) {
      context.handle(
        _enqueuedAtMeta,
        enqueuedAt.isAcceptableOrUnknown(data['enqueuedAt']!, _enqueuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_enqueuedAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('lastError')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['lastError']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {entity, entityId},
  ];
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entityId'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payloadJson'],
      )!,
      enqueuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}enqueuedAt'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lastError'],
      ),
    );
  }

  @override
  SyncOutbox createAlias(String alias) {
    return SyncOutbox(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(entity, entityId)'];
  @override
  bool get dontWriteConstraints => true;
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final int seq;
  final String entity;
  final String entityId;
  final String op;
  final String payloadJson;
  final int enqueuedAt;
  final int attempts;
  final String? lastError;
  const OutboxRow({
    required this.seq,
    required this.entity,
    required this.entityId,
    required this.op,
    required this.payloadJson,
    required this.enqueuedAt,
    required this.attempts,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['entity'] = Variable<String>(entity);
    map['entityId'] = Variable<String>(entityId);
    map['op'] = Variable<String>(op);
    map['payloadJson'] = Variable<String>(payloadJson);
    map['enqueuedAt'] = Variable<int>(enqueuedAt);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['lastError'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      seq: Value(seq),
      entity: Value(entity),
      entityId: Value(entityId),
      op: Value(op),
      payloadJson: Value(payloadJson),
      enqueuedAt: Value(enqueuedAt),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      seq: serializer.fromJson<int>(json['seq']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      op: serializer.fromJson<String>(json['op']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      enqueuedAt: serializer.fromJson<int>(json['enqueuedAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'op': serializer.toJson<String>(op),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'enqueuedAt': serializer.toJson<int>(enqueuedAt),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  OutboxRow copyWith({
    int? seq,
    String? entity,
    String? entityId,
    String? op,
    String? payloadJson,
    int? enqueuedAt,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
  }) => OutboxRow(
    seq: seq ?? this.seq,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    op: op ?? this.op,
    payloadJson: payloadJson ?? this.payloadJson,
    enqueuedAt: enqueuedAt ?? this.enqueuedAt,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OutboxRow copyWithCompanion(SyncOutboxCompanion data) {
    return OutboxRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      op: data.op.present ? data.op.value : this.op,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      enqueuedAt: data.enqueuedAt.present
          ? data.enqueuedAt.value
          : this.enqueuedAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('seq: $seq, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('enqueuedAt: $enqueuedAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    entity,
    entityId,
    op,
    payloadJson,
    enqueuedAt,
    attempts,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.seq == this.seq &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.op == this.op &&
          other.payloadJson == this.payloadJson &&
          other.enqueuedAt == this.enqueuedAt &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError);
}

class SyncOutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> seq;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> op;
  final Value<String> payloadJson;
  final Value<int> enqueuedAt;
  final Value<int> attempts;
  final Value<String?> lastError;
  const SyncOutboxCompanion({
    this.seq = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.op = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.enqueuedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.seq = const Value.absent(),
    required String entity,
    required String entityId,
    required String op,
    required String payloadJson,
    required int enqueuedAt,
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : entity = Value(entity),
       entityId = Value(entityId),
       op = Value(op),
       payloadJson = Value(payloadJson),
       enqueuedAt = Value(enqueuedAt);
  static Insertable<OutboxRow> custom({
    Expression<int>? seq,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? op,
    Expression<String>? payloadJson,
    Expression<int>? enqueuedAt,
    Expression<int>? attempts,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entityId': entityId,
      if (op != null) 'op': op,
      if (payloadJson != null) 'payloadJson': payloadJson,
      if (enqueuedAt != null) 'enqueuedAt': enqueuedAt,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'lastError': lastError,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<int>? seq,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? op,
    Value<String>? payloadJson,
    Value<int>? enqueuedAt,
    Value<int>? attempts,
    Value<String?>? lastError,
  }) {
    return SyncOutboxCompanion(
      seq: seq ?? this.seq,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      op: op ?? this.op,
      payloadJson: payloadJson ?? this.payloadJson,
      enqueuedAt: enqueuedAt ?? this.enqueuedAt,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entityId'] = Variable<String>(entityId.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (payloadJson.present) {
      map['payloadJson'] = Variable<String>(payloadJson.value);
    }
    if (enqueuedAt.present) {
      map['enqueuedAt'] = Variable<int>(enqueuedAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['lastError'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('enqueuedAt: $enqueuedAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class SyncState extends Table with TableInfo<SyncState, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncState(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  SyncState createAlias(String alias) {
    return SyncState(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String key;
  final String value;
  const SyncStateRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(key: Value(key), value: Value(value));
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateRow copyWith({String? key, String? value}) =>
      SyncStateRow(key: key ?? this.key, value: value ?? this.value);
  SyncStateRow copyWithCompanion(SyncStateCompanion data) {
    return SyncStateRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncStateRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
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
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SuggestionCache extends Table
    with TableInfo<SuggestionCache, SuggestionCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SuggestionCache(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _crowdJsonMeta = const VerificationMeta(
    'crowdJson',
  );
  late final GeneratedColumn<String> crowdJson = GeneratedColumn<String>(
    'crowdJson',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  late final GeneratedColumn<int> fetchedAt = GeneratedColumn<int>(
    'fetchedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    counterpartyKey,
    type,
    crowdJson,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suggestion_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuggestionCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_counterpartyKeyMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('crowdJson')) {
      context.handle(
        _crowdJsonMeta,
        crowdJson.isAcceptableOrUnknown(data['crowdJson']!, _crowdJsonMeta),
      );
    }
    if (data.containsKey('fetchedAt')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetchedAt']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {counterpartyKey, type};
  @override
  SuggestionCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuggestionCacheRow(
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      crowdJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crowdJson'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetchedAt'],
      )!,
    );
  }

  @override
  SuggestionCache createAlias(String alias) {
    return SuggestionCache(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(counterpartyKey, type)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class SuggestionCacheRow extends DataClass
    implements Insertable<SuggestionCacheRow> {
  final String counterpartyKey;
  final String type;
  final String? crowdJson;
  final int fetchedAt;
  const SuggestionCacheRow({
    required this.counterpartyKey,
    required this.type,
    this.crowdJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || crowdJson != null) {
      map['crowdJson'] = Variable<String>(crowdJson);
    }
    map['fetchedAt'] = Variable<int>(fetchedAt);
    return map;
  }

  SuggestionCacheCompanion toCompanion(bool nullToAbsent) {
    return SuggestionCacheCompanion(
      counterpartyKey: Value(counterpartyKey),
      type: Value(type),
      crowdJson: crowdJson == null && nullToAbsent
          ? const Value.absent()
          : Value(crowdJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory SuggestionCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuggestionCacheRow(
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      type: serializer.fromJson<String>(json['type']),
      crowdJson: serializer.fromJson<String?>(json['crowdJson']),
      fetchedAt: serializer.fromJson<int>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'type': serializer.toJson<String>(type),
      'crowdJson': serializer.toJson<String?>(crowdJson),
      'fetchedAt': serializer.toJson<int>(fetchedAt),
    };
  }

  SuggestionCacheRow copyWith({
    String? counterpartyKey,
    String? type,
    Value<String?> crowdJson = const Value.absent(),
    int? fetchedAt,
  }) => SuggestionCacheRow(
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    type: type ?? this.type,
    crowdJson: crowdJson.present ? crowdJson.value : this.crowdJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  SuggestionCacheRow copyWithCompanion(SuggestionCacheCompanion data) {
    return SuggestionCacheRow(
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      type: data.type.present ? data.type.value : this.type,
      crowdJson: data.crowdJson.present ? data.crowdJson.value : this.crowdJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionCacheRow(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('type: $type, ')
          ..write('crowdJson: $crowdJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(counterpartyKey, type, crowdJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuggestionCacheRow &&
          other.counterpartyKey == this.counterpartyKey &&
          other.type == this.type &&
          other.crowdJson == this.crowdJson &&
          other.fetchedAt == this.fetchedAt);
}

class SuggestionCacheCompanion extends UpdateCompanion<SuggestionCacheRow> {
  final Value<String> counterpartyKey;
  final Value<String> type;
  final Value<String?> crowdJson;
  final Value<int> fetchedAt;
  final Value<int> rowid;
  const SuggestionCacheCompanion({
    this.counterpartyKey = const Value.absent(),
    this.type = const Value.absent(),
    this.crowdJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuggestionCacheCompanion.insert({
    required String counterpartyKey,
    required String type,
    this.crowdJson = const Value.absent(),
    required int fetchedAt,
    this.rowid = const Value.absent(),
  }) : counterpartyKey = Value(counterpartyKey),
       type = Value(type),
       fetchedAt = Value(fetchedAt);
  static Insertable<SuggestionCacheRow> custom({
    Expression<String>? counterpartyKey,
    Expression<String>? type,
    Expression<String>? crowdJson,
    Expression<int>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (type != null) 'type': type,
      if (crowdJson != null) 'crowdJson': crowdJson,
      if (fetchedAt != null) 'fetchedAt': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuggestionCacheCompanion copyWith({
    Value<String>? counterpartyKey,
    Value<String>? type,
    Value<String?>? crowdJson,
    Value<int>? fetchedAt,
    Value<int>? rowid,
  }) {
    return SuggestionCacheCompanion(
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      type: type ?? this.type,
      crowdJson: crowdJson ?? this.crowdJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (crowdJson.present) {
      map['crowdJson'] = Variable<String>(crowdJson.value);
    }
    if (fetchedAt.present) {
      map['fetchedAt'] = Variable<int>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionCacheCompanion(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('type: $type, ')
          ..write('crowdJson: $crowdJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SuggestionLookupQueue extends Table
    with TableInfo<SuggestionLookupQueue, SuggestionLookupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SuggestionLookupQueue(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _enqueuedAtMeta = const VerificationMeta(
    'enqueuedAt',
  );
  late final GeneratedColumn<int> enqueuedAt = GeneratedColumn<int>(
    'enqueuedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [counterpartyKey, type, enqueuedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suggestion_lookup_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuggestionLookupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_counterpartyKeyMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('enqueuedAt')) {
      context.handle(
        _enqueuedAtMeta,
        enqueuedAt.isAcceptableOrUnknown(data['enqueuedAt']!, _enqueuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_enqueuedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {counterpartyKey, type};
  @override
  SuggestionLookupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuggestionLookupRow(
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      enqueuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}enqueuedAt'],
      )!,
    );
  }

  @override
  SuggestionLookupQueue createAlias(String alias) {
    return SuggestionLookupQueue(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(counterpartyKey, type)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class SuggestionLookupRow extends DataClass
    implements Insertable<SuggestionLookupRow> {
  final String counterpartyKey;
  final String type;
  final int enqueuedAt;
  const SuggestionLookupRow({
    required this.counterpartyKey,
    required this.type,
    required this.enqueuedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['type'] = Variable<String>(type);
    map['enqueuedAt'] = Variable<int>(enqueuedAt);
    return map;
  }

  SuggestionLookupQueueCompanion toCompanion(bool nullToAbsent) {
    return SuggestionLookupQueueCompanion(
      counterpartyKey: Value(counterpartyKey),
      type: Value(type),
      enqueuedAt: Value(enqueuedAt),
    );
  }

  factory SuggestionLookupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuggestionLookupRow(
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      type: serializer.fromJson<String>(json['type']),
      enqueuedAt: serializer.fromJson<int>(json['enqueuedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'type': serializer.toJson<String>(type),
      'enqueuedAt': serializer.toJson<int>(enqueuedAt),
    };
  }

  SuggestionLookupRow copyWith({
    String? counterpartyKey,
    String? type,
    int? enqueuedAt,
  }) => SuggestionLookupRow(
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    type: type ?? this.type,
    enqueuedAt: enqueuedAt ?? this.enqueuedAt,
  );
  SuggestionLookupRow copyWithCompanion(SuggestionLookupQueueCompanion data) {
    return SuggestionLookupRow(
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      type: data.type.present ? data.type.value : this.type,
      enqueuedAt: data.enqueuedAt.present
          ? data.enqueuedAt.value
          : this.enqueuedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionLookupRow(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('type: $type, ')
          ..write('enqueuedAt: $enqueuedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(counterpartyKey, type, enqueuedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuggestionLookupRow &&
          other.counterpartyKey == this.counterpartyKey &&
          other.type == this.type &&
          other.enqueuedAt == this.enqueuedAt);
}

class SuggestionLookupQueueCompanion
    extends UpdateCompanion<SuggestionLookupRow> {
  final Value<String> counterpartyKey;
  final Value<String> type;
  final Value<int> enqueuedAt;
  final Value<int> rowid;
  const SuggestionLookupQueueCompanion({
    this.counterpartyKey = const Value.absent(),
    this.type = const Value.absent(),
    this.enqueuedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuggestionLookupQueueCompanion.insert({
    required String counterpartyKey,
    required String type,
    required int enqueuedAt,
    this.rowid = const Value.absent(),
  }) : counterpartyKey = Value(counterpartyKey),
       type = Value(type),
       enqueuedAt = Value(enqueuedAt);
  static Insertable<SuggestionLookupRow> custom({
    Expression<String>? counterpartyKey,
    Expression<String>? type,
    Expression<int>? enqueuedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (type != null) 'type': type,
      if (enqueuedAt != null) 'enqueuedAt': enqueuedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuggestionLookupQueueCompanion copyWith({
    Value<String>? counterpartyKey,
    Value<String>? type,
    Value<int>? enqueuedAt,
    Value<int>? rowid,
  }) {
    return SuggestionLookupQueueCompanion(
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      type: type ?? this.type,
      enqueuedAt: enqueuedAt ?? this.enqueuedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (enqueuedAt.present) {
      map['enqueuedAt'] = Variable<int>(enqueuedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionLookupQueueCompanion(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('type: $type, ')
          ..write('enqueuedAt: $enqueuedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class MyAccounts extends Table with TableInfo<MyAccounts, MyAccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MyAccounts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deletedAt',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'syncState',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'dirty\'',
    defaultValue: const CustomExpression('\'dirty\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    counterpartyKey,
    label,
    updatedAt,
    deletedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'my_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<MyAccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_counterpartyKeyMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deletedAt')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deletedAt']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('syncState')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['syncState']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MyAccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MyAccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deletedAt'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}syncState'],
      )!,
    );
  }

  @override
  MyAccounts createAlias(String alias) {
    return MyAccounts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class MyAccountRow extends DataClass implements Insertable<MyAccountRow> {
  final String id;
  final String counterpartyKey;
  final String label;
  final int updatedAt;
  final int? deletedAt;
  final String syncState;
  const MyAccountRow({
    required this.id,
    required this.counterpartyKey,
    required this.label,
    required this.updatedAt,
    this.deletedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['label'] = Variable<String>(label);
    map['updatedAt'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deletedAt'] = Variable<int>(deletedAt);
    }
    map['syncState'] = Variable<String>(syncState);
    return map;
  }

  MyAccountsCompanion toCompanion(bool nullToAbsent) {
    return MyAccountsCompanion(
      id: Value(id),
      counterpartyKey: Value(counterpartyKey),
      label: Value(label),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
    );
  }

  factory MyAccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MyAccountRow(
      id: serializer.fromJson<String>(json['id']),
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      label: serializer.fromJson<String>(json['label']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'label': serializer.toJson<String>(label),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  MyAccountRow copyWith({
    String? id,
    String? counterpartyKey,
    String? label,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    String? syncState,
  }) => MyAccountRow(
    id: id ?? this.id,
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    label: label ?? this.label,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
  );
  MyAccountRow copyWithCompanion(MyAccountsCompanion data) {
    return MyAccountRow(
      id: data.id.present ? data.id.value : this.id,
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      label: data.label.present ? data.label.value : this.label,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MyAccountRow(')
          ..write('id: $id, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('label: $label, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, counterpartyKey, label, updatedAt, deletedAt, syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MyAccountRow &&
          other.id == this.id &&
          other.counterpartyKey == this.counterpartyKey &&
          other.label == this.label &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState);
}

class MyAccountsCompanion extends UpdateCompanion<MyAccountRow> {
  final Value<String> id;
  final Value<String> counterpartyKey;
  final Value<String> label;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const MyAccountsCompanion({
    this.id = const Value.absent(),
    this.counterpartyKey = const Value.absent(),
    this.label = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MyAccountsCompanion.insert({
    required String id,
    required String counterpartyKey,
    required String label,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       counterpartyKey = Value(counterpartyKey),
       label = Value(label),
       updatedAt = Value(updatedAt);
  static Insertable<MyAccountRow> custom({
    Expression<String>? id,
    Expression<String>? counterpartyKey,
    Expression<String>? label,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (label != null) 'label': label,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (deletedAt != null) 'deletedAt': deletedAt,
      if (syncState != null) 'syncState': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MyAccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? counterpartyKey,
    Value<String>? label,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return MyAccountsCompanion(
      id: id ?? this.id,
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      label: label ?? this.label,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deletedAt'] = Variable<int>(deletedAt.value);
    }
    if (syncState.present) {
      map['syncState'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MyAccountsCompanion(')
          ..write('id: $id, ')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('label: $label, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CounterpartyOverrides extends Table
    with TableInfo<CounterpartyOverrides, CounterpartyOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CounterpartyOverrides(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _counterpartyKeyMeta = const VerificationMeta(
    'counterpartyKey',
  );
  late final GeneratedColumn<String> counterpartyKey = GeneratedColumn<String>(
    'counterpartyKey',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _counterpartyClassMeta = const VerificationMeta(
    'counterpartyClass',
  );
  late final GeneratedColumn<String> counterpartyClass =
      GeneratedColumn<String>(
        'counterpartyClass',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'syncState',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'dirty\'',
    defaultValue: const CustomExpression('\'dirty\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    counterpartyKey,
    counterpartyClass,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'counterparty_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<CounterpartyOverrideRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('counterpartyKey')) {
      context.handle(
        _counterpartyKeyMeta,
        counterpartyKey.isAcceptableOrUnknown(
          data['counterpartyKey']!,
          _counterpartyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_counterpartyKeyMeta);
    }
    if (data.containsKey('counterpartyClass')) {
      context.handle(
        _counterpartyClassMeta,
        counterpartyClass.isAcceptableOrUnknown(
          data['counterpartyClass']!,
          _counterpartyClassMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_counterpartyClassMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('syncState')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['syncState']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {counterpartyKey};
  @override
  CounterpartyOverrideRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CounterpartyOverrideRow(
      counterpartyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyKey'],
      )!,
      counterpartyClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterpartyClass'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}syncState'],
      )!,
    );
  }

  @override
  CounterpartyOverrides createAlias(String alias) {
    return CounterpartyOverrides(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CounterpartyOverrideRow extends DataClass
    implements Insertable<CounterpartyOverrideRow> {
  final String counterpartyKey;
  final String counterpartyClass;
  final int updatedAt;
  final String syncState;
  const CounterpartyOverrideRow({
    required this.counterpartyKey,
    required this.counterpartyClass,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['counterpartyKey'] = Variable<String>(counterpartyKey);
    map['counterpartyClass'] = Variable<String>(counterpartyClass);
    map['updatedAt'] = Variable<int>(updatedAt);
    map['syncState'] = Variable<String>(syncState);
    return map;
  }

  CounterpartyOverridesCompanion toCompanion(bool nullToAbsent) {
    return CounterpartyOverridesCompanion(
      counterpartyKey: Value(counterpartyKey),
      counterpartyClass: Value(counterpartyClass),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory CounterpartyOverrideRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CounterpartyOverrideRow(
      counterpartyKey: serializer.fromJson<String>(json['counterpartyKey']),
      counterpartyClass: serializer.fromJson<String>(json['counterpartyClass']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'counterpartyKey': serializer.toJson<String>(counterpartyKey),
      'counterpartyClass': serializer.toJson<String>(counterpartyClass),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  CounterpartyOverrideRow copyWith({
    String? counterpartyKey,
    String? counterpartyClass,
    int? updatedAt,
    String? syncState,
  }) => CounterpartyOverrideRow(
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    counterpartyClass: counterpartyClass ?? this.counterpartyClass,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  CounterpartyOverrideRow copyWithCompanion(
    CounterpartyOverridesCompanion data,
  ) {
    return CounterpartyOverrideRow(
      counterpartyKey: data.counterpartyKey.present
          ? data.counterpartyKey.value
          : this.counterpartyKey,
      counterpartyClass: data.counterpartyClass.present
          ? data.counterpartyClass.value
          : this.counterpartyClass,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CounterpartyOverrideRow(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(counterpartyKey, counterpartyClass, updatedAt, syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CounterpartyOverrideRow &&
          other.counterpartyKey == this.counterpartyKey &&
          other.counterpartyClass == this.counterpartyClass &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class CounterpartyOverridesCompanion
    extends UpdateCompanion<CounterpartyOverrideRow> {
  final Value<String> counterpartyKey;
  final Value<String> counterpartyClass;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const CounterpartyOverridesCompanion({
    this.counterpartyKey = const Value.absent(),
    this.counterpartyClass = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CounterpartyOverridesCompanion.insert({
    required String counterpartyKey,
    required String counterpartyClass,
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : counterpartyKey = Value(counterpartyKey),
       counterpartyClass = Value(counterpartyClass),
       updatedAt = Value(updatedAt);
  static Insertable<CounterpartyOverrideRow> custom({
    Expression<String>? counterpartyKey,
    Expression<String>? counterpartyClass,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (counterpartyKey != null) 'counterpartyKey': counterpartyKey,
      if (counterpartyClass != null) 'counterpartyClass': counterpartyClass,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (syncState != null) 'syncState': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CounterpartyOverridesCompanion copyWith({
    Value<String>? counterpartyKey,
    Value<String>? counterpartyClass,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return CounterpartyOverridesCompanion(
      counterpartyKey: counterpartyKey ?? this.counterpartyKey,
      counterpartyClass: counterpartyClass ?? this.counterpartyClass,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (counterpartyKey.present) {
      map['counterpartyKey'] = Variable<String>(counterpartyKey.value);
    }
    if (counterpartyClass.present) {
      map['counterpartyClass'] = Variable<String>(counterpartyClass.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['syncState'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CounterpartyOverridesCompanion(')
          ..write('counterpartyKey: $counterpartyKey, ')
          ..write('counterpartyClass: $counterpartyClass, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PlanTargets extends Table with TableInfo<PlanTargets, PlanTargetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlanTargets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _needsPctMeta = const VerificationMeta(
    'needsPct',
  );
  late final GeneratedColumn<int> needsPct = GeneratedColumn<int>(
    'needsPct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _wantsPctMeta = const VerificationMeta(
    'wantsPct',
  );
  late final GeneratedColumn<int> wantsPct = GeneratedColumn<int>(
    'wantsPct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _savingsPctMeta = const VerificationMeta(
    'savingsPct',
  );
  late final GeneratedColumn<int> savingsPct = GeneratedColumn<int>(
    'savingsPct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'syncState',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'dirty\'',
    defaultValue: const CustomExpression('\'dirty\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    needsPct,
    wantsPct,
    savingsPct,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_targets';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanTargetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('needsPct')) {
      context.handle(
        _needsPctMeta,
        needsPct.isAcceptableOrUnknown(data['needsPct']!, _needsPctMeta),
      );
    } else if (isInserting) {
      context.missing(_needsPctMeta);
    }
    if (data.containsKey('wantsPct')) {
      context.handle(
        _wantsPctMeta,
        wantsPct.isAcceptableOrUnknown(data['wantsPct']!, _wantsPctMeta),
      );
    } else if (isInserting) {
      context.missing(_wantsPctMeta);
    }
    if (data.containsKey('savingsPct')) {
      context.handle(
        _savingsPctMeta,
        savingsPct.isAcceptableOrUnknown(data['savingsPct']!, _savingsPctMeta),
      );
    } else if (isInserting) {
      context.missing(_savingsPctMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('syncState')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['syncState']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanTargetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanTargetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      needsPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}needsPct'],
      )!,
      wantsPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wantsPct'],
      )!,
      savingsPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}savingsPct'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}syncState'],
      )!,
    );
  }

  @override
  PlanTargets createAlias(String alias) {
    return PlanTargets(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PlanTargetRow extends DataClass implements Insertable<PlanTargetRow> {
  final String id;
  final int needsPct;
  final int wantsPct;
  final int savingsPct;
  final int updatedAt;
  final String syncState;
  const PlanTargetRow({
    required this.id,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['needsPct'] = Variable<int>(needsPct);
    map['wantsPct'] = Variable<int>(wantsPct);
    map['savingsPct'] = Variable<int>(savingsPct);
    map['updatedAt'] = Variable<int>(updatedAt);
    map['syncState'] = Variable<String>(syncState);
    return map;
  }

  PlanTargetsCompanion toCompanion(bool nullToAbsent) {
    return PlanTargetsCompanion(
      id: Value(id),
      needsPct: Value(needsPct),
      wantsPct: Value(wantsPct),
      savingsPct: Value(savingsPct),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory PlanTargetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanTargetRow(
      id: serializer.fromJson<String>(json['id']),
      needsPct: serializer.fromJson<int>(json['needsPct']),
      wantsPct: serializer.fromJson<int>(json['wantsPct']),
      savingsPct: serializer.fromJson<int>(json['savingsPct']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'needsPct': serializer.toJson<int>(needsPct),
      'wantsPct': serializer.toJson<int>(wantsPct),
      'savingsPct': serializer.toJson<int>(savingsPct),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  PlanTargetRow copyWith({
    String? id,
    int? needsPct,
    int? wantsPct,
    int? savingsPct,
    int? updatedAt,
    String? syncState,
  }) => PlanTargetRow(
    id: id ?? this.id,
    needsPct: needsPct ?? this.needsPct,
    wantsPct: wantsPct ?? this.wantsPct,
    savingsPct: savingsPct ?? this.savingsPct,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  PlanTargetRow copyWithCompanion(PlanTargetsCompanion data) {
    return PlanTargetRow(
      id: data.id.present ? data.id.value : this.id,
      needsPct: data.needsPct.present ? data.needsPct.value : this.needsPct,
      wantsPct: data.wantsPct.present ? data.wantsPct.value : this.wantsPct,
      savingsPct: data.savingsPct.present
          ? data.savingsPct.value
          : this.savingsPct,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanTargetRow(')
          ..write('id: $id, ')
          ..write('needsPct: $needsPct, ')
          ..write('wantsPct: $wantsPct, ')
          ..write('savingsPct: $savingsPct, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, needsPct, wantsPct, savingsPct, updatedAt, syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanTargetRow &&
          other.id == this.id &&
          other.needsPct == this.needsPct &&
          other.wantsPct == this.wantsPct &&
          other.savingsPct == this.savingsPct &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class PlanTargetsCompanion extends UpdateCompanion<PlanTargetRow> {
  final Value<String> id;
  final Value<int> needsPct;
  final Value<int> wantsPct;
  final Value<int> savingsPct;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const PlanTargetsCompanion({
    this.id = const Value.absent(),
    this.needsPct = const Value.absent(),
    this.wantsPct = const Value.absent(),
    this.savingsPct = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanTargetsCompanion.insert({
    required String id,
    required int needsPct,
    required int wantsPct,
    required int savingsPct,
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       needsPct = Value(needsPct),
       wantsPct = Value(wantsPct),
       savingsPct = Value(savingsPct),
       updatedAt = Value(updatedAt);
  static Insertable<PlanTargetRow> custom({
    Expression<String>? id,
    Expression<int>? needsPct,
    Expression<int>? wantsPct,
    Expression<int>? savingsPct,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (needsPct != null) 'needsPct': needsPct,
      if (wantsPct != null) 'wantsPct': wantsPct,
      if (savingsPct != null) 'savingsPct': savingsPct,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (syncState != null) 'syncState': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanTargetsCompanion copyWith({
    Value<String>? id,
    Value<int>? needsPct,
    Value<int>? wantsPct,
    Value<int>? savingsPct,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return PlanTargetsCompanion(
      id: id ?? this.id,
      needsPct: needsPct ?? this.needsPct,
      wantsPct: wantsPct ?? this.wantsPct,
      savingsPct: savingsPct ?? this.savingsPct,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (needsPct.present) {
      map['needsPct'] = Variable<int>(needsPct.value);
    }
    if (wantsPct.present) {
      map['wantsPct'] = Variable<int>(wantsPct.value);
    }
    if (savingsPct.present) {
      map['savingsPct'] = Variable<int>(savingsPct.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['syncState'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanTargetsCompanion(')
          ..write('id: $id, ')
          ..write('needsPct: $needsPct, ')
          ..write('wantsPct: $wantsPct, ')
          ..write('savingsPct: $savingsPct, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final Payments payments = Payments(this);
  late final Categories categories = Categories(this);
  late final PendingPayments pendingPayments = PendingPayments(this);
  late final DroppedNotifications droppedNotifications = DroppedNotifications(
    this,
  );
  late final CaptureTemplates captureTemplates = CaptureTemplates(this);
  late final Index idxCaptureTemplatesApp = Index(
    'idx_capture_templates_app',
    'CREATE INDEX IF NOT EXISTS idx_capture_templates_app ON capture_templates (app)',
  );
  late final PromoChannels promoChannels = PromoChannels(this);
  late final TemplateFeedback templateFeedback = TemplateFeedback(this);
  late final SyncOutbox syncOutbox = SyncOutbox(this);
  late final SyncState syncState = SyncState(this);
  late final SuggestionCache suggestionCache = SuggestionCache(this);
  late final SuggestionLookupQueue suggestionLookupQueue =
      SuggestionLookupQueue(this);
  late final MyAccounts myAccounts = MyAccounts(this);
  late final Index idxMyAccountsKey = Index(
    'idx_my_accounts_key',
    'CREATE INDEX idx_my_accounts_key ON my_accounts (counterpartyKey)',
  );
  late final CounterpartyOverrides counterpartyOverrides =
      CounterpartyOverrides(this);
  late final PlanTargets planTargets = PlanTargets(this);
  late final Index idxPendingNotificationKey = Index(
    'idx_pending_notificationKey',
    'CREATE INDEX idx_pending_notificationKey ON pending_payments (notificationKey)',
  );
  late final Index idxPendingDedupKey = Index(
    'idx_pending_dedupKey',
    'CREATE INDEX idx_pending_dedupKey ON pending_payments (dedupKey)',
  );
  late final Index idxPaymentsDedupKey = Index(
    'idx_payments_dedupKey',
    'CREATE UNIQUE INDEX idx_payments_dedupKey ON payments (dedupKey)',
  );
  late final Index idxPaymentsMemory = Index(
    'idx_payments_memory',
    'CREATE INDEX idx_payments_memory ON payments (counterpartyKey, type, paidAt)',
  );
  late final Index idxPaymentsPaidAt = Index(
    'idx_payments_paidAt',
    'CREATE INDEX idx_payments_paidAt ON payments (paidAt)',
  );
  late final Index idxPaymentsNotificationKey = Index(
    'idx_payments_notificationKey',
    'CREATE INDEX idx_payments_notificationKey ON payments (notificationKey)',
  );
  Selectable<PaymentRow> activePayments() {
    return customSelect(
      'SELECT * FROM payments WHERE deletedAt IS NULL ORDER BY paidAt DESC, createdAt DESC',
      variables: [],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> activePaymentsInRange(int start, int end) {
    return customSelect(
      'SELECT * FROM payments WHERE deletedAt IS NULL AND paidAt >= ?1 AND paidAt < ?2 ORDER BY paidAt DESC, createdAt DESC',
      variables: [Variable<int>(start), Variable<int>(end)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> latestPayments(int count) {
    return customSelect(
      'SELECT * FROM payments WHERE deletedAt IS NULL ORDER BY paidAt DESC, createdAt DESC LIMIT ?1',
      variables: [Variable<int>(count)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> paymentById(String id) {
    return customSelect(
      'SELECT * FROM payments WHERE id = ?1',
      variables: [Variable<String>(id)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<String?> mostUsedCategoryIds(String type, int count) {
    return customSelect(
      'SELECT categoryId FROM payments WHERE deletedAt IS NULL AND categoryId IS NOT NULL AND type = ?1 GROUP BY categoryId ORDER BY COUNT(*) DESC, MAX(paidAt) DESC LIMIT ?2',
      variables: [Variable<String>(type), Variable<int>(count)],
      readsFrom: {payments},
    ).map((QueryRow row) => row.readNullable<String>('categoryId'));
  }

  Selectable<PaymentRow> pastForCounterparty(
    String counterpartyKey,
    String type,
    String excludeId,
    String categoryId,
  ) {
    return customSelect(
      'SELECT * FROM payments WHERE counterpartyKey = ?1 AND counterpartyKey != \'\' AND type = ?2 AND deletedAt IS NULL AND id != ?3 AND COALESCE(categoryId, \'\') != ?4',
      variables: [
        Variable<String>(counterpartyKey),
        Variable<String>(type),
        Variable<String>(excludeId),
        Variable<String>(categoryId),
      ],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<CategoryRow> allCategories() {
    return customSelect(
      'SELECT * FROM categories WHERE deletedAt IS NULL ORDER BY sortOrder ASC, name ASC',
      variables: [],
      readsFrom: {categories},
    ).asyncMap(categories.mapFromRow);
  }

  Selectable<CategoryRow> categoryById(String id) {
    return customSelect(
      'SELECT * FROM categories WHERE id = ?1',
      variables: [Variable<String>(id)],
      readsFrom: {categories},
    ).asyncMap(categories.mapFromRow);
  }

  Selectable<int> categoryCount() {
    return customSelect(
      'SELECT COUNT(*) AS _c0 FROM categories',
      variables: [],
      readsFrom: {categories},
    ).map((QueryRow row) => row.read<int>('_c0'));
  }

  Selectable<PaymentRow> findPaymentByNotificationKey(
    String? notificationKey,
    int postTime,
  ) {
    return customSelect(
      'SELECT * FROM payments WHERE notificationKey = ?1 AND paidAt = ?2 AND deletedAt IS NULL LIMIT 1',
      variables: [Variable<String>(notificationKey), Variable<int>(postTime)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> findPaymentByDedupKeySince(
    String dedupKey,
    int since,
  ) {
    return customSelect(
      'SELECT * FROM payments WHERE dedupKey = ?1 AND paidAt >= ?2 LIMIT 1',
      variables: [Variable<String>(dedupKey), Variable<int>(since)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> findPaymentByDedupKey(String dedupKey) {
    return customSelect(
      'SELECT * FROM payments WHERE dedupKey = ?1 LIMIT 1',
      variables: [Variable<String>(dedupKey)],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PaymentRow> findPaymentByAmountInWindow(
    Decimal amount,
    String type,
    int matchName,
    String name,
    int windowStart,
    int windowEnd,
  ) {
    return customSelect(
      'SELECT * FROM payments WHERE deletedAt IS NULL AND amount = ?1 AND type = ?2 AND(?3 = 0 OR counterpartyName = ?4)AND paidAt >= ?5 AND paidAt <= ?6 ORDER BY paidAt DESC LIMIT 1',
      variables: [
        Variable<String>(Payments.$converteramount.toSql(amount)),
        Variable<String>(type),
        Variable<int>(matchName),
        Variable<String>(name),
        Variable<int>(windowStart),
        Variable<int>(windowEnd),
      ],
      readsFrom: {payments},
    ).asyncMap(payments.mapFromRow);
  }

  Selectable<PendingPaymentRow> findPendingByKeys(
    String dedupKey,
    String? notificationKey,
    int postTime,
  ) {
    return customSelect(
      'SELECT * FROM pending_payments WHERE dedupKey = ?1 OR(notificationKey = ?2 AND notificationPostTime = ?3)LIMIT 1',
      variables: [
        Variable<String>(dedupKey),
        Variable<String>(notificationKey),
        Variable<int>(postTime),
      ],
      readsFrom: {pendingPayments},
    ).asyncMap(pendingPayments.mapFromRow);
  }

  Selectable<PendingPaymentRow> findPendingByAmountInWindow(
    Decimal amount,
    String type,
    int matchMerchant,
    String? merchant,
    int windowStart,
    int windowEnd,
  ) {
    return customSelect(
      'SELECT * FROM pending_payments WHERE amount = ?1 AND transactionType = ?2 AND(?3 = 0 OR merchant IS ?4)AND notificationPostTime >= ?5 AND notificationPostTime <= ?6 LIMIT 1',
      variables: [
        Variable<String>(PendingPayments.$converteramount.toSql(amount)),
        Variable<String>(type),
        Variable<int>(matchMerchant),
        Variable<String>(merchant),
        Variable<int>(windowStart),
        Variable<int>(windowEnd),
      ],
      readsFrom: {pendingPayments},
    ).asyncMap(pendingPayments.mapFromRow);
  }

  Selectable<DroppedNotificationRow> findDropped(
    String dedupKey,
    String? notificationKey,
  ) {
    return customSelect(
      'SELECT * FROM dropped_notifications WHERE dedupKey = ?1 OR notificationKey = ?2 LIMIT 1',
      variables: [
        Variable<String>(dedupKey),
        Variable<String>(notificationKey),
      ],
      readsFrom: {droppedNotifications},
    ).asyncMap(droppedNotifications.mapFromRow);
  }

  Future<int> deleteDroppedBefore(int cutoff) {
    return customUpdate(
      'DELETE FROM dropped_notifications WHERE droppedAt < ?1',
      variables: [Variable<int>(cutoff)],
      updates: {droppedNotifications},
      updateKind: UpdateKind.delete,
    );
  }

  Selectable<PendingPaymentRow> observePending() {
    return customSelect(
      'SELECT * FROM pending_payments ORDER BY createdAt ASC',
      variables: [],
      readsFrom: {pendingPayments},
    ).asyncMap(pendingPayments.mapFromRow);
  }

  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    payments,
    categories,
    pendingPayments,
    droppedNotifications,
    captureTemplates,
    idxCaptureTemplatesApp,
    promoChannels,
    templateFeedback,
    syncOutbox,
    syncState,
    suggestionCache,
    suggestionLookupQueue,
    myAccounts,
    idxMyAccountsKey,
    counterpartyOverrides,
    planTargets,
    idxPendingNotificationKey,
    idxPendingDedupKey,
    idxPaymentsDedupKey,
    idxPaymentsMemory,
    idxPaymentsPaidAt,
    idxPaymentsNotificationKey,
  ];
}

typedef $PaymentsCreateCompanionBuilder =
    PaymentsCompanion Function({
      required String id,
      required Decimal amount,
      Value<String> currency,
      required String type,
      Value<bool> ownTransfer,
      Value<String> counterpartyName,
      Value<String> counterpartyKey,
      Value<String> counterpartyClass,
      Value<String?> categoryId,
      Value<String?> note,
      required int paidAt,
      required String source,
      Value<String?> sourcePackage,
      Value<String?> rawNotificationText,
      Value<String?> notificationKey,
      required String dedupKey,
      Value<String> captureFormat,
      Value<bool> edited,
      Value<bool> hiddenFromLeaderboards,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $PaymentsUpdateCompanionBuilder =
    PaymentsCompanion Function({
      Value<String> id,
      Value<Decimal> amount,
      Value<String> currency,
      Value<String> type,
      Value<bool> ownTransfer,
      Value<String> counterpartyName,
      Value<String> counterpartyKey,
      Value<String> counterpartyClass,
      Value<String?> categoryId,
      Value<String?> note,
      Value<int> paidAt,
      Value<String> source,
      Value<String?> sourcePackage,
      Value<String?> rawNotificationText,
      Value<String?> notificationKey,
      Value<String> dedupKey,
      Value<String> captureFormat,
      Value<bool> edited,
      Value<bool> hiddenFromLeaderboards,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $PaymentsFilterComposer extends Composer<_$AppDatabase, Payments> {
  $PaymentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get amount =>
      $composableBuilder(
        column: $table.amount,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureFormat => $composableBuilder(
    column: $table.captureFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get edited => $composableBuilder(
    column: $table.edited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hiddenFromLeaderboards => $composableBuilder(
    column: $table.hiddenFromLeaderboards,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $PaymentsOrderingComposer extends Composer<_$AppDatabase, Payments> {
  $PaymentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureFormat => $composableBuilder(
    column: $table.captureFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get edited => $composableBuilder(
    column: $table.edited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hiddenFromLeaderboards => $composableBuilder(
    column: $table.hiddenFromLeaderboards,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PaymentsAnnotationComposer extends Composer<_$AppDatabase, Payments> {
  $PaymentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dedupKey =>
      $composableBuilder(column: $table.dedupKey, builder: (column) => column);

  GeneratedColumn<String> get captureFormat => $composableBuilder(
    column: $table.captureFormat,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get edited =>
      $composableBuilder(column: $table.edited, builder: (column) => column);

  GeneratedColumn<bool> get hiddenFromLeaderboards => $composableBuilder(
    column: $table.hiddenFromLeaderboards,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $PaymentsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Payments,
          PaymentRow,
          $PaymentsFilterComposer,
          $PaymentsOrderingComposer,
          $PaymentsAnnotationComposer,
          $PaymentsCreateCompanionBuilder,
          $PaymentsUpdateCompanionBuilder,
          (PaymentRow, BaseReferences<_$AppDatabase, Payments, PaymentRow>),
          PaymentRow,
          PrefetchHooks Function()
        > {
  $PaymentsTableManager(_$AppDatabase db, Payments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PaymentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PaymentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PaymentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<Decimal> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<bool> ownTransfer = const Value.absent(),
                Value<String> counterpartyName = const Value.absent(),
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> counterpartyClass = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> paidAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> sourcePackage = const Value.absent(),
                Value<String?> rawNotificationText = const Value.absent(),
                Value<String?> notificationKey = const Value.absent(),
                Value<String> dedupKey = const Value.absent(),
                Value<String> captureFormat = const Value.absent(),
                Value<bool> edited = const Value.absent(),
                Value<bool> hiddenFromLeaderboards = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                amount: amount,
                currency: currency,
                type: type,
                ownTransfer: ownTransfer,
                counterpartyName: counterpartyName,
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                categoryId: categoryId,
                note: note,
                paidAt: paidAt,
                source: source,
                sourcePackage: sourcePackage,
                rawNotificationText: rawNotificationText,
                notificationKey: notificationKey,
                dedupKey: dedupKey,
                captureFormat: captureFormat,
                edited: edited,
                hiddenFromLeaderboards: hiddenFromLeaderboards,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Decimal amount,
                Value<String> currency = const Value.absent(),
                required String type,
                Value<bool> ownTransfer = const Value.absent(),
                Value<String> counterpartyName = const Value.absent(),
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> counterpartyClass = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required int paidAt,
                required String source,
                Value<String?> sourcePackage = const Value.absent(),
                Value<String?> rawNotificationText = const Value.absent(),
                Value<String?> notificationKey = const Value.absent(),
                required String dedupKey,
                Value<String> captureFormat = const Value.absent(),
                Value<bool> edited = const Value.absent(),
                Value<bool> hiddenFromLeaderboards = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion.insert(
                id: id,
                amount: amount,
                currency: currency,
                type: type,
                ownTransfer: ownTransfer,
                counterpartyName: counterpartyName,
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                categoryId: categoryId,
                note: note,
                paidAt: paidAt,
                source: source,
                sourcePackage: sourcePackage,
                rawNotificationText: rawNotificationText,
                notificationKey: notificationKey,
                dedupKey: dedupKey,
                captureFormat: captureFormat,
                edited: edited,
                hiddenFromLeaderboards: hiddenFromLeaderboards,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PaymentsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Payments,
      PaymentRow,
      $PaymentsFilterComposer,
      $PaymentsOrderingComposer,
      $PaymentsAnnotationComposer,
      $PaymentsCreateCompanionBuilder,
      $PaymentsUpdateCompanionBuilder,
      (PaymentRow, BaseReferences<_$AppDatabase, Payments, PaymentRow>),
      PaymentRow,
      PrefetchHooks Function()
    >;
typedef $CategoriesCreateCompanionBuilder =
    CategoriesCompanion Function({
      required String id,
      required String name,
      required String type,
      Value<String?> bucket,
      Value<bool> countsAsIncome,
      Value<String?> canonicalId,
      required String colorHex,
      Value<bool> isDefault,
      Value<bool> archived,
      Value<int> sortOrder,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $CategoriesUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> type,
      Value<String?> bucket,
      Value<bool> countsAsIncome,
      Value<String?> canonicalId,
      Value<String> colorHex,
      Value<bool> isDefault,
      Value<bool> archived,
      Value<int> sortOrder,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $CategoriesFilterComposer extends Composer<_$AppDatabase, Categories> {
  $CategoriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get countsAsIncome => $composableBuilder(
    column: $table.countsAsIncome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get canonicalId => $composableBuilder(
    column: $table.canonicalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $CategoriesOrderingComposer extends Composer<_$AppDatabase, Categories> {
  $CategoriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get countsAsIncome => $composableBuilder(
    column: $table.countsAsIncome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get canonicalId => $composableBuilder(
    column: $table.canonicalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CategoriesAnnotationComposer
    extends Composer<_$AppDatabase, Categories> {
  $CategoriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<bool> get countsAsIncome => $composableBuilder(
    column: $table.countsAsIncome,
    builder: (column) => column,
  );

  GeneratedColumn<String> get canonicalId => $composableBuilder(
    column: $table.canonicalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $CategoriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Categories,
          CategoryRow,
          $CategoriesFilterComposer,
          $CategoriesOrderingComposer,
          $CategoriesAnnotationComposer,
          $CategoriesCreateCompanionBuilder,
          $CategoriesUpdateCompanionBuilder,
          (CategoryRow, BaseReferences<_$AppDatabase, Categories, CategoryRow>),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $CategoriesTableManager(_$AppDatabase db, Categories table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CategoriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CategoriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CategoriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> bucket = const Value.absent(),
                Value<bool> countsAsIncome = const Value.absent(),
                Value<String?> canonicalId = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                type: type,
                bucket: bucket,
                countsAsIncome: countsAsIncome,
                canonicalId: canonicalId,
                colorHex: colorHex,
                isDefault: isDefault,
                archived: archived,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                Value<String?> bucket = const Value.absent(),
                Value<bool> countsAsIncome = const Value.absent(),
                Value<String?> canonicalId = const Value.absent(),
                required String colorHex,
                Value<bool> isDefault = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                type: type,
                bucket: bucket,
                countsAsIncome: countsAsIncome,
                canonicalId: canonicalId,
                colorHex: colorHex,
                isDefault: isDefault,
                archived: archived,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CategoriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Categories,
      CategoryRow,
      $CategoriesFilterComposer,
      $CategoriesOrderingComposer,
      $CategoriesAnnotationComposer,
      $CategoriesCreateCompanionBuilder,
      $CategoriesUpdateCompanionBuilder,
      (CategoryRow, BaseReferences<_$AppDatabase, Categories, CategoryRow>),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $PendingPaymentsCreateCompanionBuilder =
    PendingPaymentsCompanion Function({
      required String id,
      required Decimal amount,
      required String currency,
      Value<String?> merchant,
      required String transactionType,
      required String sourcePackage,
      required String rawNotificationText,
      required int notificationPostTime,
      Value<String?> notificationKey,
      required String dedupKey,
      required String format,
      Value<String?> categoryId,
      Value<bool> likelyPromotion,
      required int createdAt,
      Value<bool> edited,
      Value<bool> directionUnclear,
      Value<String> counterpartyKey,
      Value<String> counterpartyClass,
      Value<bool> ownTransfer,
      Value<String?> categoryHint,
      Value<String?> note,
      Value<String?> notificationTitle,
      Value<String> aiStatus,
      Value<int> aiAttempts,
      Value<int> aiNextAttemptAt,
      Value<bool?> aiIsPayment,
      Value<String?> aiType,
      Value<int?> aiAmountSen,
      Value<String?> aiCurrency,
      Value<String?> aiCounterparty,
      Value<String?> aiCounterpartyKind,
      Value<String?> aiCategoryId,
      Value<double?> aiConfidence,
      Value<String?> channel,
      Value<String?> templateId,
      Value<int> rowid,
    });
typedef $PendingPaymentsUpdateCompanionBuilder =
    PendingPaymentsCompanion Function({
      Value<String> id,
      Value<Decimal> amount,
      Value<String> currency,
      Value<String?> merchant,
      Value<String> transactionType,
      Value<String> sourcePackage,
      Value<String> rawNotificationText,
      Value<int> notificationPostTime,
      Value<String?> notificationKey,
      Value<String> dedupKey,
      Value<String> format,
      Value<String?> categoryId,
      Value<bool> likelyPromotion,
      Value<int> createdAt,
      Value<bool> edited,
      Value<bool> directionUnclear,
      Value<String> counterpartyKey,
      Value<String> counterpartyClass,
      Value<bool> ownTransfer,
      Value<String?> categoryHint,
      Value<String?> note,
      Value<String?> notificationTitle,
      Value<String> aiStatus,
      Value<int> aiAttempts,
      Value<int> aiNextAttemptAt,
      Value<bool?> aiIsPayment,
      Value<String?> aiType,
      Value<int?> aiAmountSen,
      Value<String?> aiCurrency,
      Value<String?> aiCounterparty,
      Value<String?> aiCounterpartyKind,
      Value<String?> aiCategoryId,
      Value<double?> aiConfidence,
      Value<String?> channel,
      Value<String?> templateId,
      Value<int> rowid,
    });

class $PendingPaymentsFilterComposer
    extends Composer<_$AppDatabase, PendingPayments> {
  $PendingPaymentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get amount =>
      $composableBuilder(
        column: $table.amount,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notificationPostTime => $composableBuilder(
    column: $table.notificationPostTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get likelyPromotion => $composableBuilder(
    column: $table.likelyPromotion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get edited => $composableBuilder(
    column: $table.edited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get directionUnclear => $composableBuilder(
    column: $table.directionUnclear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryHint => $composableBuilder(
    column: $table.categoryHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationTitle => $composableBuilder(
    column: $table.notificationTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiStatus => $composableBuilder(
    column: $table.aiStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get aiAttempts => $composableBuilder(
    column: $table.aiAttempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get aiNextAttemptAt => $composableBuilder(
    column: $table.aiNextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aiIsPayment => $composableBuilder(
    column: $table.aiIsPayment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiType => $composableBuilder(
    column: $table.aiType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get aiAmountSen => $composableBuilder(
    column: $table.aiAmountSen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiCurrency => $composableBuilder(
    column: $table.aiCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiCounterparty => $composableBuilder(
    column: $table.aiCounterparty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiCounterpartyKind => $composableBuilder(
    column: $table.aiCounterpartyKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiCategoryId => $composableBuilder(
    column: $table.aiCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get aiConfidence => $composableBuilder(
    column: $table.aiConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );
}

class $PendingPaymentsOrderingComposer
    extends Composer<_$AppDatabase, PendingPayments> {
  $PendingPaymentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notificationPostTime => $composableBuilder(
    column: $table.notificationPostTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get likelyPromotion => $composableBuilder(
    column: $table.likelyPromotion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get edited => $composableBuilder(
    column: $table.edited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get directionUnclear => $composableBuilder(
    column: $table.directionUnclear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryHint => $composableBuilder(
    column: $table.categoryHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationTitle => $composableBuilder(
    column: $table.notificationTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiStatus => $composableBuilder(
    column: $table.aiStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get aiAttempts => $composableBuilder(
    column: $table.aiAttempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get aiNextAttemptAt => $composableBuilder(
    column: $table.aiNextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aiIsPayment => $composableBuilder(
    column: $table.aiIsPayment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiType => $composableBuilder(
    column: $table.aiType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get aiAmountSen => $composableBuilder(
    column: $table.aiAmountSen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiCurrency => $composableBuilder(
    column: $table.aiCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiCounterparty => $composableBuilder(
    column: $table.aiCounterparty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiCounterpartyKind => $composableBuilder(
    column: $table.aiCounterpartyKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiCategoryId => $composableBuilder(
    column: $table.aiCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get aiConfidence => $composableBuilder(
    column: $table.aiConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PendingPaymentsAnnotationComposer
    extends Composer<_$AppDatabase, PendingPayments> {
  $PendingPaymentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawNotificationText => $composableBuilder(
    column: $table.rawNotificationText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notificationPostTime => $composableBuilder(
    column: $table.notificationPostTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dedupKey =>
      $composableBuilder(column: $table.dedupKey, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get likelyPromotion => $composableBuilder(
    column: $table.likelyPromotion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get edited =>
      $composableBuilder(column: $table.edited, builder: (column) => column);

  GeneratedColumn<bool> get directionUnclear => $composableBuilder(
    column: $table.directionUnclear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryHint => $composableBuilder(
    column: $table.categoryHint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get notificationTitle => $composableBuilder(
    column: $table.notificationTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiStatus =>
      $composableBuilder(column: $table.aiStatus, builder: (column) => column);

  GeneratedColumn<int> get aiAttempts => $composableBuilder(
    column: $table.aiAttempts,
    builder: (column) => column,
  );

  GeneratedColumn<int> get aiNextAttemptAt => $composableBuilder(
    column: $table.aiNextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get aiIsPayment => $composableBuilder(
    column: $table.aiIsPayment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiType =>
      $composableBuilder(column: $table.aiType, builder: (column) => column);

  GeneratedColumn<int> get aiAmountSen => $composableBuilder(
    column: $table.aiAmountSen,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiCurrency => $composableBuilder(
    column: $table.aiCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiCounterparty => $composableBuilder(
    column: $table.aiCounterparty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiCounterpartyKind => $composableBuilder(
    column: $table.aiCounterpartyKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aiCategoryId => $composableBuilder(
    column: $table.aiCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get aiConfidence => $composableBuilder(
    column: $table.aiConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );
}

class $PendingPaymentsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          PendingPayments,
          PendingPaymentRow,
          $PendingPaymentsFilterComposer,
          $PendingPaymentsOrderingComposer,
          $PendingPaymentsAnnotationComposer,
          $PendingPaymentsCreateCompanionBuilder,
          $PendingPaymentsUpdateCompanionBuilder,
          (
            PendingPaymentRow,
            BaseReferences<_$AppDatabase, PendingPayments, PendingPaymentRow>,
          ),
          PendingPaymentRow,
          PrefetchHooks Function()
        > {
  $PendingPaymentsTableManager(_$AppDatabase db, PendingPayments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PendingPaymentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PendingPaymentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PendingPaymentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<Decimal> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<String> transactionType = const Value.absent(),
                Value<String> sourcePackage = const Value.absent(),
                Value<String> rawNotificationText = const Value.absent(),
                Value<int> notificationPostTime = const Value.absent(),
                Value<String?> notificationKey = const Value.absent(),
                Value<String> dedupKey = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> likelyPromotion = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<bool> edited = const Value.absent(),
                Value<bool> directionUnclear = const Value.absent(),
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> counterpartyClass = const Value.absent(),
                Value<bool> ownTransfer = const Value.absent(),
                Value<String?> categoryHint = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> notificationTitle = const Value.absent(),
                Value<String> aiStatus = const Value.absent(),
                Value<int> aiAttempts = const Value.absent(),
                Value<int> aiNextAttemptAt = const Value.absent(),
                Value<bool?> aiIsPayment = const Value.absent(),
                Value<String?> aiType = const Value.absent(),
                Value<int?> aiAmountSen = const Value.absent(),
                Value<String?> aiCurrency = const Value.absent(),
                Value<String?> aiCounterparty = const Value.absent(),
                Value<String?> aiCounterpartyKind = const Value.absent(),
                Value<String?> aiCategoryId = const Value.absent(),
                Value<double?> aiConfidence = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPaymentsCompanion(
                id: id,
                amount: amount,
                currency: currency,
                merchant: merchant,
                transactionType: transactionType,
                sourcePackage: sourcePackage,
                rawNotificationText: rawNotificationText,
                notificationPostTime: notificationPostTime,
                notificationKey: notificationKey,
                dedupKey: dedupKey,
                format: format,
                categoryId: categoryId,
                likelyPromotion: likelyPromotion,
                createdAt: createdAt,
                edited: edited,
                directionUnclear: directionUnclear,
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                ownTransfer: ownTransfer,
                categoryHint: categoryHint,
                note: note,
                notificationTitle: notificationTitle,
                aiStatus: aiStatus,
                aiAttempts: aiAttempts,
                aiNextAttemptAt: aiNextAttemptAt,
                aiIsPayment: aiIsPayment,
                aiType: aiType,
                aiAmountSen: aiAmountSen,
                aiCurrency: aiCurrency,
                aiCounterparty: aiCounterparty,
                aiCounterpartyKind: aiCounterpartyKind,
                aiCategoryId: aiCategoryId,
                aiConfidence: aiConfidence,
                channel: channel,
                templateId: templateId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Decimal amount,
                required String currency,
                Value<String?> merchant = const Value.absent(),
                required String transactionType,
                required String sourcePackage,
                required String rawNotificationText,
                required int notificationPostTime,
                Value<String?> notificationKey = const Value.absent(),
                required String dedupKey,
                required String format,
                Value<String?> categoryId = const Value.absent(),
                Value<bool> likelyPromotion = const Value.absent(),
                required int createdAt,
                Value<bool> edited = const Value.absent(),
                Value<bool> directionUnclear = const Value.absent(),
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> counterpartyClass = const Value.absent(),
                Value<bool> ownTransfer = const Value.absent(),
                Value<String?> categoryHint = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> notificationTitle = const Value.absent(),
                Value<String> aiStatus = const Value.absent(),
                Value<int> aiAttempts = const Value.absent(),
                Value<int> aiNextAttemptAt = const Value.absent(),
                Value<bool?> aiIsPayment = const Value.absent(),
                Value<String?> aiType = const Value.absent(),
                Value<int?> aiAmountSen = const Value.absent(),
                Value<String?> aiCurrency = const Value.absent(),
                Value<String?> aiCounterparty = const Value.absent(),
                Value<String?> aiCounterpartyKind = const Value.absent(),
                Value<String?> aiCategoryId = const Value.absent(),
                Value<double?> aiConfidence = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPaymentsCompanion.insert(
                id: id,
                amount: amount,
                currency: currency,
                merchant: merchant,
                transactionType: transactionType,
                sourcePackage: sourcePackage,
                rawNotificationText: rawNotificationText,
                notificationPostTime: notificationPostTime,
                notificationKey: notificationKey,
                dedupKey: dedupKey,
                format: format,
                categoryId: categoryId,
                likelyPromotion: likelyPromotion,
                createdAt: createdAt,
                edited: edited,
                directionUnclear: directionUnclear,
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                ownTransfer: ownTransfer,
                categoryHint: categoryHint,
                note: note,
                notificationTitle: notificationTitle,
                aiStatus: aiStatus,
                aiAttempts: aiAttempts,
                aiNextAttemptAt: aiNextAttemptAt,
                aiIsPayment: aiIsPayment,
                aiType: aiType,
                aiAmountSen: aiAmountSen,
                aiCurrency: aiCurrency,
                aiCounterparty: aiCounterparty,
                aiCounterpartyKind: aiCounterpartyKind,
                aiCategoryId: aiCategoryId,
                aiConfidence: aiConfidence,
                channel: channel,
                templateId: templateId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PendingPaymentsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      PendingPayments,
      PendingPaymentRow,
      $PendingPaymentsFilterComposer,
      $PendingPaymentsOrderingComposer,
      $PendingPaymentsAnnotationComposer,
      $PendingPaymentsCreateCompanionBuilder,
      $PendingPaymentsUpdateCompanionBuilder,
      (
        PendingPaymentRow,
        BaseReferences<_$AppDatabase, PendingPayments, PendingPaymentRow>,
      ),
      PendingPaymentRow,
      PrefetchHooks Function()
    >;
typedef $DroppedNotificationsCreateCompanionBuilder =
    DroppedNotificationsCompanion Function({
      required String dedupKey,
      Value<String?> notificationKey,
      required int droppedAt,
      Value<int> rowid,
    });
typedef $DroppedNotificationsUpdateCompanionBuilder =
    DroppedNotificationsCompanion Function({
      Value<String> dedupKey,
      Value<String?> notificationKey,
      Value<int> droppedAt,
      Value<int> rowid,
    });

class $DroppedNotificationsFilterComposer
    extends Composer<_$AppDatabase, DroppedNotifications> {
  $DroppedNotificationsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get droppedAt => $composableBuilder(
    column: $table.droppedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $DroppedNotificationsOrderingComposer
    extends Composer<_$AppDatabase, DroppedNotifications> {
  $DroppedNotificationsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dedupKey => $composableBuilder(
    column: $table.dedupKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get droppedAt => $composableBuilder(
    column: $table.droppedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DroppedNotificationsAnnotationComposer
    extends Composer<_$AppDatabase, DroppedNotifications> {
  $DroppedNotificationsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dedupKey =>
      $composableBuilder(column: $table.dedupKey, builder: (column) => column);

  GeneratedColumn<String> get notificationKey => $composableBuilder(
    column: $table.notificationKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get droppedAt =>
      $composableBuilder(column: $table.droppedAt, builder: (column) => column);
}

class $DroppedNotificationsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          DroppedNotifications,
          DroppedNotificationRow,
          $DroppedNotificationsFilterComposer,
          $DroppedNotificationsOrderingComposer,
          $DroppedNotificationsAnnotationComposer,
          $DroppedNotificationsCreateCompanionBuilder,
          $DroppedNotificationsUpdateCompanionBuilder,
          (
            DroppedNotificationRow,
            BaseReferences<
              _$AppDatabase,
              DroppedNotifications,
              DroppedNotificationRow
            >,
          ),
          DroppedNotificationRow,
          PrefetchHooks Function()
        > {
  $DroppedNotificationsTableManager(
    _$AppDatabase db,
    DroppedNotifications table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DroppedNotificationsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DroppedNotificationsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DroppedNotificationsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dedupKey = const Value.absent(),
                Value<String?> notificationKey = const Value.absent(),
                Value<int> droppedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DroppedNotificationsCompanion(
                dedupKey: dedupKey,
                notificationKey: notificationKey,
                droppedAt: droppedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dedupKey,
                Value<String?> notificationKey = const Value.absent(),
                required int droppedAt,
                Value<int> rowid = const Value.absent(),
              }) => DroppedNotificationsCompanion.insert(
                dedupKey: dedupKey,
                notificationKey: notificationKey,
                droppedAt: droppedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $DroppedNotificationsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      DroppedNotifications,
      DroppedNotificationRow,
      $DroppedNotificationsFilterComposer,
      $DroppedNotificationsOrderingComposer,
      $DroppedNotificationsAnnotationComposer,
      $DroppedNotificationsCreateCompanionBuilder,
      $DroppedNotificationsUpdateCompanionBuilder,
      (
        DroppedNotificationRow,
        BaseReferences<
          _$AppDatabase,
          DroppedNotifications,
          DroppedNotificationRow
        >,
      ),
      DroppedNotificationRow,
      PrefetchHooks Function()
    >;
typedef $CaptureTemplatesCreateCompanionBuilder =
    CaptureTemplatesCompanion Function({
      required String id,
      required String app,
      required String title,
      required String body,
      required bool isPayment,
      Value<String?> type,
      Value<String> counterpartyKind,
      Value<String?> categoryId,
      Value<int?> amountIndex,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $CaptureTemplatesUpdateCompanionBuilder =
    CaptureTemplatesCompanion Function({
      Value<String> id,
      Value<String> app,
      Value<String> title,
      Value<String> body,
      Value<bool> isPayment,
      Value<String?> type,
      Value<String> counterpartyKind,
      Value<String?> categoryId,
      Value<int?> amountIndex,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $CaptureTemplatesFilterComposer
    extends Composer<_$AppDatabase, CaptureTemplates> {
  $CaptureTemplatesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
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

  ColumnFilters<bool> get isPayment => $composableBuilder(
    column: $table.isPayment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyKind => $composableBuilder(
    column: $table.counterpartyKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountIndex => $composableBuilder(
    column: $table.amountIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $CaptureTemplatesOrderingComposer
    extends Composer<_$AppDatabase, CaptureTemplates> {
  $CaptureTemplatesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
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

  ColumnOrderings<bool> get isPayment => $composableBuilder(
    column: $table.isPayment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyKind => $composableBuilder(
    column: $table.counterpartyKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountIndex => $composableBuilder(
    column: $table.amountIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CaptureTemplatesAnnotationComposer
    extends Composer<_$AppDatabase, CaptureTemplates> {
  $CaptureTemplatesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get isPayment =>
      $composableBuilder(column: $table.isPayment, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get counterpartyKind => $composableBuilder(
    column: $table.counterpartyKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountIndex => $composableBuilder(
    column: $table.amountIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $CaptureTemplatesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CaptureTemplates,
          CaptureTemplateRow,
          $CaptureTemplatesFilterComposer,
          $CaptureTemplatesOrderingComposer,
          $CaptureTemplatesAnnotationComposer,
          $CaptureTemplatesCreateCompanionBuilder,
          $CaptureTemplatesUpdateCompanionBuilder,
          (
            CaptureTemplateRow,
            BaseReferences<_$AppDatabase, CaptureTemplates, CaptureTemplateRow>,
          ),
          CaptureTemplateRow,
          PrefetchHooks Function()
        > {
  $CaptureTemplatesTableManager(_$AppDatabase db, CaptureTemplates table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CaptureTemplatesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CaptureTemplatesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CaptureTemplatesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> app = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<bool> isPayment = const Value.absent(),
                Value<String?> type = const Value.absent(),
                Value<String> counterpartyKind = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int?> amountIndex = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaptureTemplatesCompanion(
                id: id,
                app: app,
                title: title,
                body: body,
                isPayment: isPayment,
                type: type,
                counterpartyKind: counterpartyKind,
                categoryId: categoryId,
                amountIndex: amountIndex,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String app,
                required String title,
                required String body,
                required bool isPayment,
                Value<String?> type = const Value.absent(),
                Value<String> counterpartyKind = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int?> amountIndex = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CaptureTemplatesCompanion.insert(
                id: id,
                app: app,
                title: title,
                body: body,
                isPayment: isPayment,
                type: type,
                counterpartyKind: counterpartyKind,
                categoryId: categoryId,
                amountIndex: amountIndex,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CaptureTemplatesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CaptureTemplates,
      CaptureTemplateRow,
      $CaptureTemplatesFilterComposer,
      $CaptureTemplatesOrderingComposer,
      $CaptureTemplatesAnnotationComposer,
      $CaptureTemplatesCreateCompanionBuilder,
      $CaptureTemplatesUpdateCompanionBuilder,
      (
        CaptureTemplateRow,
        BaseReferences<_$AppDatabase, CaptureTemplates, CaptureTemplateRow>,
      ),
      CaptureTemplateRow,
      PrefetchHooks Function()
    >;
typedef $PromoChannelsCreateCompanionBuilder =
    PromoChannelsCompanion Function({
      required String app,
      required String channel,
      Value<int> rowid,
    });
typedef $PromoChannelsUpdateCompanionBuilder =
    PromoChannelsCompanion Function({
      Value<String> app,
      Value<String> channel,
      Value<int> rowid,
    });

class $PromoChannelsFilterComposer
    extends Composer<_$AppDatabase, PromoChannels> {
  $PromoChannelsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );
}

class $PromoChannelsOrderingComposer
    extends Composer<_$AppDatabase, PromoChannels> {
  $PromoChannelsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PromoChannelsAnnotationComposer
    extends Composer<_$AppDatabase, PromoChannels> {
  $PromoChannelsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);
}

class $PromoChannelsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          PromoChannels,
          PromoChannelRow,
          $PromoChannelsFilterComposer,
          $PromoChannelsOrderingComposer,
          $PromoChannelsAnnotationComposer,
          $PromoChannelsCreateCompanionBuilder,
          $PromoChannelsUpdateCompanionBuilder,
          (
            PromoChannelRow,
            BaseReferences<_$AppDatabase, PromoChannels, PromoChannelRow>,
          ),
          PromoChannelRow,
          PrefetchHooks Function()
        > {
  $PromoChannelsTableManager(_$AppDatabase db, PromoChannels table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PromoChannelsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PromoChannelsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PromoChannelsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> app = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PromoChannelsCompanion(
                app: app,
                channel: channel,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String app,
                required String channel,
                Value<int> rowid = const Value.absent(),
              }) => PromoChannelsCompanion.insert(
                app: app,
                channel: channel,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PromoChannelsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      PromoChannels,
      PromoChannelRow,
      $PromoChannelsFilterComposer,
      $PromoChannelsOrderingComposer,
      $PromoChannelsAnnotationComposer,
      $PromoChannelsCreateCompanionBuilder,
      $PromoChannelsUpdateCompanionBuilder,
      (
        PromoChannelRow,
        BaseReferences<_$AppDatabase, PromoChannels, PromoChannelRow>,
      ),
      PromoChannelRow,
      PrefetchHooks Function()
    >;
typedef $TemplateFeedbackCreateCompanionBuilder =
    TemplateFeedbackCompanion Function({
      required String templateId,
      required bool isPayment,
      required int createdAt,
      Value<int> rowid,
    });
typedef $TemplateFeedbackUpdateCompanionBuilder =
    TemplateFeedbackCompanion Function({
      Value<String> templateId,
      Value<bool> isPayment,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $TemplateFeedbackFilterComposer
    extends Composer<_$AppDatabase, TemplateFeedback> {
  $TemplateFeedbackFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPayment => $composableBuilder(
    column: $table.isPayment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $TemplateFeedbackOrderingComposer
    extends Composer<_$AppDatabase, TemplateFeedback> {
  $TemplateFeedbackOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPayment => $composableBuilder(
    column: $table.isPayment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $TemplateFeedbackAnnotationComposer
    extends Composer<_$AppDatabase, TemplateFeedback> {
  $TemplateFeedbackAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPayment =>
      $composableBuilder(column: $table.isPayment, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $TemplateFeedbackTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          TemplateFeedback,
          TemplateFeedbackRow,
          $TemplateFeedbackFilterComposer,
          $TemplateFeedbackOrderingComposer,
          $TemplateFeedbackAnnotationComposer,
          $TemplateFeedbackCreateCompanionBuilder,
          $TemplateFeedbackUpdateCompanionBuilder,
          (
            TemplateFeedbackRow,
            BaseReferences<
              _$AppDatabase,
              TemplateFeedback,
              TemplateFeedbackRow
            >,
          ),
          TemplateFeedbackRow,
          PrefetchHooks Function()
        > {
  $TemplateFeedbackTableManager(_$AppDatabase db, TemplateFeedback table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TemplateFeedbackFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TemplateFeedbackOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TemplateFeedbackAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> templateId = const Value.absent(),
                Value<bool> isPayment = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplateFeedbackCompanion(
                templateId: templateId,
                isPayment: isPayment,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String templateId,
                required bool isPayment,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TemplateFeedbackCompanion.insert(
                templateId: templateId,
                isPayment: isPayment,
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

typedef $TemplateFeedbackProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      TemplateFeedback,
      TemplateFeedbackRow,
      $TemplateFeedbackFilterComposer,
      $TemplateFeedbackOrderingComposer,
      $TemplateFeedbackAnnotationComposer,
      $TemplateFeedbackCreateCompanionBuilder,
      $TemplateFeedbackUpdateCompanionBuilder,
      (
        TemplateFeedbackRow,
        BaseReferences<_$AppDatabase, TemplateFeedback, TemplateFeedbackRow>,
      ),
      TemplateFeedbackRow,
      PrefetchHooks Function()
    >;
typedef $SyncOutboxCreateCompanionBuilder =
    SyncOutboxCompanion Function({
      Value<int> seq,
      required String entity,
      required String entityId,
      required String op,
      required String payloadJson,
      required int enqueuedAt,
      Value<int> attempts,
      Value<String?> lastError,
    });
typedef $SyncOutboxUpdateCompanionBuilder =
    SyncOutboxCompanion Function({
      Value<int> seq,
      Value<String> entity,
      Value<String> entityId,
      Value<String> op,
      Value<String> payloadJson,
      Value<int> enqueuedAt,
      Value<int> attempts,
      Value<String?> lastError,
    });

class $SyncOutboxFilterComposer extends Composer<_$AppDatabase, SyncOutbox> {
  $SyncOutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncOutboxOrderingComposer extends Composer<_$AppDatabase, SyncOutbox> {
  $SyncOutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncOutboxAnnotationComposer
    extends Composer<_$AppDatabase, SyncOutbox> {
  $SyncOutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $SyncOutboxTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SyncOutbox,
          OutboxRow,
          $SyncOutboxFilterComposer,
          $SyncOutboxOrderingComposer,
          $SyncOutboxAnnotationComposer,
          $SyncOutboxCreateCompanionBuilder,
          $SyncOutboxUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$AppDatabase, SyncOutbox, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $SyncOutboxTableManager(_$AppDatabase db, SyncOutbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncOutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncOutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncOutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> enqueuedAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => SyncOutboxCompanion(
                seq: seq,
                entity: entity,
                entityId: entityId,
                op: op,
                payloadJson: payloadJson,
                enqueuedAt: enqueuedAt,
                attempts: attempts,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String entity,
                required String entityId,
                required String op,
                required String payloadJson,
                required int enqueuedAt,
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                seq: seq,
                entity: entity,
                entityId: entityId,
                op: op,
                payloadJson: payloadJson,
                enqueuedAt: enqueuedAt,
                attempts: attempts,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncOutboxProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SyncOutbox,
      OutboxRow,
      $SyncOutboxFilterComposer,
      $SyncOutboxOrderingComposer,
      $SyncOutboxAnnotationComposer,
      $SyncOutboxCreateCompanionBuilder,
      $SyncOutboxUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$AppDatabase, SyncOutbox, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $SyncStateCreateCompanionBuilder =
    SyncStateCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $SyncStateUpdateCompanionBuilder =
    SyncStateCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $SyncStateFilterComposer extends Composer<_$AppDatabase, SyncState> {
  $SyncStateFilterComposer({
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
}

class $SyncStateOrderingComposer extends Composer<_$AppDatabase, SyncState> {
  $SyncStateOrderingComposer({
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
}

class $SyncStateAnnotationComposer extends Composer<_$AppDatabase, SyncState> {
  $SyncStateAnnotationComposer({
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
}

class $SyncStateTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SyncState,
          SyncStateRow,
          $SyncStateFilterComposer,
          $SyncStateOrderingComposer,
          $SyncStateAnnotationComposer,
          $SyncStateCreateCompanionBuilder,
          $SyncStateUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, SyncState, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $SyncStateTableManager(_$AppDatabase db, SyncState table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncStateFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncStateOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncStateAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SyncStateCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncStateProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SyncState,
      SyncStateRow,
      $SyncStateFilterComposer,
      $SyncStateOrderingComposer,
      $SyncStateAnnotationComposer,
      $SyncStateCreateCompanionBuilder,
      $SyncStateUpdateCompanionBuilder,
      (SyncStateRow, BaseReferences<_$AppDatabase, SyncState, SyncStateRow>),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $SuggestionCacheCreateCompanionBuilder =
    SuggestionCacheCompanion Function({
      required String counterpartyKey,
      required String type,
      Value<String?> crowdJson,
      required int fetchedAt,
      Value<int> rowid,
    });
typedef $SuggestionCacheUpdateCompanionBuilder =
    SuggestionCacheCompanion Function({
      Value<String> counterpartyKey,
      Value<String> type,
      Value<String?> crowdJson,
      Value<int> fetchedAt,
      Value<int> rowid,
    });

class $SuggestionCacheFilterComposer
    extends Composer<_$AppDatabase, SuggestionCache> {
  $SuggestionCacheFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get crowdJson => $composableBuilder(
    column: $table.crowdJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $SuggestionCacheOrderingComposer
    extends Composer<_$AppDatabase, SuggestionCache> {
  $SuggestionCacheOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get crowdJson => $composableBuilder(
    column: $table.crowdJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SuggestionCacheAnnotationComposer
    extends Composer<_$AppDatabase, SuggestionCache> {
  $SuggestionCacheAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get crowdJson =>
      $composableBuilder(column: $table.crowdJson, builder: (column) => column);

  GeneratedColumn<int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $SuggestionCacheTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SuggestionCache,
          SuggestionCacheRow,
          $SuggestionCacheFilterComposer,
          $SuggestionCacheOrderingComposer,
          $SuggestionCacheAnnotationComposer,
          $SuggestionCacheCreateCompanionBuilder,
          $SuggestionCacheUpdateCompanionBuilder,
          (
            SuggestionCacheRow,
            BaseReferences<_$AppDatabase, SuggestionCache, SuggestionCacheRow>,
          ),
          SuggestionCacheRow,
          PrefetchHooks Function()
        > {
  $SuggestionCacheTableManager(_$AppDatabase db, SuggestionCache table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SuggestionCacheFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SuggestionCacheOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SuggestionCacheAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> crowdJson = const Value.absent(),
                Value<int> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuggestionCacheCompanion(
                counterpartyKey: counterpartyKey,
                type: type,
                crowdJson: crowdJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String counterpartyKey,
                required String type,
                Value<String?> crowdJson = const Value.absent(),
                required int fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => SuggestionCacheCompanion.insert(
                counterpartyKey: counterpartyKey,
                type: type,
                crowdJson: crowdJson,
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

typedef $SuggestionCacheProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SuggestionCache,
      SuggestionCacheRow,
      $SuggestionCacheFilterComposer,
      $SuggestionCacheOrderingComposer,
      $SuggestionCacheAnnotationComposer,
      $SuggestionCacheCreateCompanionBuilder,
      $SuggestionCacheUpdateCompanionBuilder,
      (
        SuggestionCacheRow,
        BaseReferences<_$AppDatabase, SuggestionCache, SuggestionCacheRow>,
      ),
      SuggestionCacheRow,
      PrefetchHooks Function()
    >;
typedef $SuggestionLookupQueueCreateCompanionBuilder =
    SuggestionLookupQueueCompanion Function({
      required String counterpartyKey,
      required String type,
      required int enqueuedAt,
      Value<int> rowid,
    });
typedef $SuggestionLookupQueueUpdateCompanionBuilder =
    SuggestionLookupQueueCompanion Function({
      Value<String> counterpartyKey,
      Value<String> type,
      Value<int> enqueuedAt,
      Value<int> rowid,
    });

class $SuggestionLookupQueueFilterComposer
    extends Composer<_$AppDatabase, SuggestionLookupQueue> {
  $SuggestionLookupQueueFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $SuggestionLookupQueueOrderingComposer
    extends Composer<_$AppDatabase, SuggestionLookupQueue> {
  $SuggestionLookupQueueOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SuggestionLookupQueueAnnotationComposer
    extends Composer<_$AppDatabase, SuggestionLookupQueue> {
  $SuggestionLookupQueueAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => column,
  );
}

class $SuggestionLookupQueueTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SuggestionLookupQueue,
          SuggestionLookupRow,
          $SuggestionLookupQueueFilterComposer,
          $SuggestionLookupQueueOrderingComposer,
          $SuggestionLookupQueueAnnotationComposer,
          $SuggestionLookupQueueCreateCompanionBuilder,
          $SuggestionLookupQueueUpdateCompanionBuilder,
          (
            SuggestionLookupRow,
            BaseReferences<
              _$AppDatabase,
              SuggestionLookupQueue,
              SuggestionLookupRow
            >,
          ),
          SuggestionLookupRow,
          PrefetchHooks Function()
        > {
  $SuggestionLookupQueueTableManager(
    _$AppDatabase db,
    SuggestionLookupQueue table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SuggestionLookupQueueFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SuggestionLookupQueueOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SuggestionLookupQueueAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> enqueuedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuggestionLookupQueueCompanion(
                counterpartyKey: counterpartyKey,
                type: type,
                enqueuedAt: enqueuedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String counterpartyKey,
                required String type,
                required int enqueuedAt,
                Value<int> rowid = const Value.absent(),
              }) => SuggestionLookupQueueCompanion.insert(
                counterpartyKey: counterpartyKey,
                type: type,
                enqueuedAt: enqueuedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SuggestionLookupQueueProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SuggestionLookupQueue,
      SuggestionLookupRow,
      $SuggestionLookupQueueFilterComposer,
      $SuggestionLookupQueueOrderingComposer,
      $SuggestionLookupQueueAnnotationComposer,
      $SuggestionLookupQueueCreateCompanionBuilder,
      $SuggestionLookupQueueUpdateCompanionBuilder,
      (
        SuggestionLookupRow,
        BaseReferences<
          _$AppDatabase,
          SuggestionLookupQueue,
          SuggestionLookupRow
        >,
      ),
      SuggestionLookupRow,
      PrefetchHooks Function()
    >;
typedef $MyAccountsCreateCompanionBuilder =
    MyAccountsCompanion Function({
      required String id,
      required String counterpartyKey,
      required String label,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $MyAccountsUpdateCompanionBuilder =
    MyAccountsCompanion Function({
      Value<String> id,
      Value<String> counterpartyKey,
      Value<String> label,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $MyAccountsFilterComposer extends Composer<_$AppDatabase, MyAccounts> {
  $MyAccountsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $MyAccountsOrderingComposer extends Composer<_$AppDatabase, MyAccounts> {
  $MyAccountsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $MyAccountsAnnotationComposer
    extends Composer<_$AppDatabase, MyAccounts> {
  $MyAccountsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $MyAccountsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          MyAccounts,
          MyAccountRow,
          $MyAccountsFilterComposer,
          $MyAccountsOrderingComposer,
          $MyAccountsAnnotationComposer,
          $MyAccountsCreateCompanionBuilder,
          $MyAccountsUpdateCompanionBuilder,
          (
            MyAccountRow,
            BaseReferences<_$AppDatabase, MyAccounts, MyAccountRow>,
          ),
          MyAccountRow,
          PrefetchHooks Function()
        > {
  $MyAccountsTableManager(_$AppDatabase db, MyAccounts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $MyAccountsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $MyAccountsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $MyAccountsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAccountsCompanion(
                id: id,
                counterpartyKey: counterpartyKey,
                label: label,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String counterpartyKey,
                required String label,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAccountsCompanion.insert(
                id: id,
                counterpartyKey: counterpartyKey,
                label: label,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $MyAccountsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      MyAccounts,
      MyAccountRow,
      $MyAccountsFilterComposer,
      $MyAccountsOrderingComposer,
      $MyAccountsAnnotationComposer,
      $MyAccountsCreateCompanionBuilder,
      $MyAccountsUpdateCompanionBuilder,
      (MyAccountRow, BaseReferences<_$AppDatabase, MyAccounts, MyAccountRow>),
      MyAccountRow,
      PrefetchHooks Function()
    >;
typedef $CounterpartyOverridesCreateCompanionBuilder =
    CounterpartyOverridesCompanion Function({
      required String counterpartyKey,
      required String counterpartyClass,
      required int updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $CounterpartyOverridesUpdateCompanionBuilder =
    CounterpartyOverridesCompanion Function({
      Value<String> counterpartyKey,
      Value<String> counterpartyClass,
      Value<int> updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $CounterpartyOverridesFilterComposer
    extends Composer<_$AppDatabase, CounterpartyOverrides> {
  $CounterpartyOverridesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $CounterpartyOverridesOrderingComposer
    extends Composer<_$AppDatabase, CounterpartyOverrides> {
  $CounterpartyOverridesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CounterpartyOverridesAnnotationComposer
    extends Composer<_$AppDatabase, CounterpartyOverrides> {
  $CounterpartyOverridesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get counterpartyKey => $composableBuilder(
    column: $table.counterpartyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyClass => $composableBuilder(
    column: $table.counterpartyClass,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $CounterpartyOverridesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CounterpartyOverrides,
          CounterpartyOverrideRow,
          $CounterpartyOverridesFilterComposer,
          $CounterpartyOverridesOrderingComposer,
          $CounterpartyOverridesAnnotationComposer,
          $CounterpartyOverridesCreateCompanionBuilder,
          $CounterpartyOverridesUpdateCompanionBuilder,
          (
            CounterpartyOverrideRow,
            BaseReferences<
              _$AppDatabase,
              CounterpartyOverrides,
              CounterpartyOverrideRow
            >,
          ),
          CounterpartyOverrideRow,
          PrefetchHooks Function()
        > {
  $CounterpartyOverridesTableManager(
    _$AppDatabase db,
    CounterpartyOverrides table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CounterpartyOverridesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CounterpartyOverridesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CounterpartyOverridesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> counterpartyKey = const Value.absent(),
                Value<String> counterpartyClass = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CounterpartyOverridesCompanion(
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String counterpartyKey,
                required String counterpartyClass,
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CounterpartyOverridesCompanion.insert(
                counterpartyKey: counterpartyKey,
                counterpartyClass: counterpartyClass,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CounterpartyOverridesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CounterpartyOverrides,
      CounterpartyOverrideRow,
      $CounterpartyOverridesFilterComposer,
      $CounterpartyOverridesOrderingComposer,
      $CounterpartyOverridesAnnotationComposer,
      $CounterpartyOverridesCreateCompanionBuilder,
      $CounterpartyOverridesUpdateCompanionBuilder,
      (
        CounterpartyOverrideRow,
        BaseReferences<
          _$AppDatabase,
          CounterpartyOverrides,
          CounterpartyOverrideRow
        >,
      ),
      CounterpartyOverrideRow,
      PrefetchHooks Function()
    >;
typedef $PlanTargetsCreateCompanionBuilder =
    PlanTargetsCompanion Function({
      required String id,
      required int needsPct,
      required int wantsPct,
      required int savingsPct,
      required int updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $PlanTargetsUpdateCompanionBuilder =
    PlanTargetsCompanion Function({
      Value<String> id,
      Value<int> needsPct,
      Value<int> wantsPct,
      Value<int> savingsPct,
      Value<int> updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $PlanTargetsFilterComposer extends Composer<_$AppDatabase, PlanTargets> {
  $PlanTargetsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get needsPct => $composableBuilder(
    column: $table.needsPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wantsPct => $composableBuilder(
    column: $table.wantsPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savingsPct => $composableBuilder(
    column: $table.savingsPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $PlanTargetsOrderingComposer
    extends Composer<_$AppDatabase, PlanTargets> {
  $PlanTargetsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get needsPct => $composableBuilder(
    column: $table.needsPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wantsPct => $composableBuilder(
    column: $table.wantsPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savingsPct => $composableBuilder(
    column: $table.savingsPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PlanTargetsAnnotationComposer
    extends Composer<_$AppDatabase, PlanTargets> {
  $PlanTargetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get needsPct =>
      $composableBuilder(column: $table.needsPct, builder: (column) => column);

  GeneratedColumn<int> get wantsPct =>
      $composableBuilder(column: $table.wantsPct, builder: (column) => column);

  GeneratedColumn<int> get savingsPct => $composableBuilder(
    column: $table.savingsPct,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $PlanTargetsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          PlanTargets,
          PlanTargetRow,
          $PlanTargetsFilterComposer,
          $PlanTargetsOrderingComposer,
          $PlanTargetsAnnotationComposer,
          $PlanTargetsCreateCompanionBuilder,
          $PlanTargetsUpdateCompanionBuilder,
          (
            PlanTargetRow,
            BaseReferences<_$AppDatabase, PlanTargets, PlanTargetRow>,
          ),
          PlanTargetRow,
          PrefetchHooks Function()
        > {
  $PlanTargetsTableManager(_$AppDatabase db, PlanTargets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PlanTargetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PlanTargetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PlanTargetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> needsPct = const Value.absent(),
                Value<int> wantsPct = const Value.absent(),
                Value<int> savingsPct = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanTargetsCompanion(
                id: id,
                needsPct: needsPct,
                wantsPct: wantsPct,
                savingsPct: savingsPct,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int needsPct,
                required int wantsPct,
                required int savingsPct,
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanTargetsCompanion.insert(
                id: id,
                needsPct: needsPct,
                wantsPct: wantsPct,
                savingsPct: savingsPct,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PlanTargetsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      PlanTargets,
      PlanTargetRow,
      $PlanTargetsFilterComposer,
      $PlanTargetsOrderingComposer,
      $PlanTargetsAnnotationComposer,
      $PlanTargetsCreateCompanionBuilder,
      $PlanTargetsUpdateCompanionBuilder,
      (
        PlanTargetRow,
        BaseReferences<_$AppDatabase, PlanTargets, PlanTargetRow>,
      ),
      PlanTargetRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $PaymentsTableManager get payments =>
      $PaymentsTableManager(_db, _db.payments);
  $CategoriesTableManager get categories =>
      $CategoriesTableManager(_db, _db.categories);
  $PendingPaymentsTableManager get pendingPayments =>
      $PendingPaymentsTableManager(_db, _db.pendingPayments);
  $DroppedNotificationsTableManager get droppedNotifications =>
      $DroppedNotificationsTableManager(_db, _db.droppedNotifications);
  $CaptureTemplatesTableManager get captureTemplates =>
      $CaptureTemplatesTableManager(_db, _db.captureTemplates);
  $PromoChannelsTableManager get promoChannels =>
      $PromoChannelsTableManager(_db, _db.promoChannels);
  $TemplateFeedbackTableManager get templateFeedback =>
      $TemplateFeedbackTableManager(_db, _db.templateFeedback);
  $SyncOutboxTableManager get syncOutbox =>
      $SyncOutboxTableManager(_db, _db.syncOutbox);
  $SyncStateTableManager get syncState =>
      $SyncStateTableManager(_db, _db.syncState);
  $SuggestionCacheTableManager get suggestionCache =>
      $SuggestionCacheTableManager(_db, _db.suggestionCache);
  $SuggestionLookupQueueTableManager get suggestionLookupQueue =>
      $SuggestionLookupQueueTableManager(_db, _db.suggestionLookupQueue);
  $MyAccountsTableManager get myAccounts =>
      $MyAccountsTableManager(_db, _db.myAccounts);
  $CounterpartyOverridesTableManager get counterpartyOverrides =>
      $CounterpartyOverridesTableManager(_db, _db.counterpartyOverrides);
  $PlanTargetsTableManager get planTargets =>
      $PlanTargetsTableManager(_db, _db.planTargets);
}
