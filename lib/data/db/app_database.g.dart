// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ClothingsTable extends Clothings
    with TableInfo<$ClothingsTable, Clothing> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClothingsTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LayerRole, String> layerRole =
      GeneratedColumn<String>(
        'layer_role',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LayerRole>($ClothingsTable.$converterlayerRole);
  @override
  late final GeneratedColumnWithTypeConverter<Sleeve, String> sleeve =
      GeneratedColumn<String>(
        'sleeve',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('long'),
      ).withConverter<Sleeve>($ClothingsTable.$convertersleeve);
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('other'),
  );
  static const VerificationMeta _warmthMeta = const VerificationMeta('warmth');
  @override
  late final GeneratedColumn<int> warmth = GeneratedColumn<int>(
    'warmth',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rValueMeta = const VerificationMeta('rValue');
  @override
  late final GeneratedColumn<double> rValue = GeneratedColumn<double>(
    'r_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windBlockMeta = const VerificationMeta(
    'windBlock',
  );
  @override
  late final GeneratedColumn<double> windBlock = GeneratedColumn<double>(
    'wind_block',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _waterproofMeta = const VerificationMeta(
    'waterproof',
  );
  @override
  late final GeneratedColumn<bool> waterproof = GeneratedColumn<bool>(
    'waterproof',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("waterproof" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _formalityMeta = const VerificationMeta(
    'formality',
  );
  @override
  late final GeneratedColumn<int> formality = GeneratedColumn<int>(
    'formality',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _activityTagsMeta = const VerificationMeta(
    'activityTags',
  );
  @override
  late final GeneratedColumn<String> activityTags = GeneratedColumn<String>(
    'activity_tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<WearStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('available'),
      ).withConverter<WearStatus>($ClothingsTable.$converterstatus);
  static const VerificationMeta _laundryDoneAtMeta = const VerificationMeta(
    'laundryDoneAt',
  );
  @override
  late final GeneratedColumn<DateTime> laundryDoneAt =
      GeneratedColumn<DateTime>(
        'laundry_done_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dryDaysMeta = const VerificationMeta(
    'dryDays',
  );
  @override
  late final GeneratedColumn<int> dryDays = GeneratedColumn<int>(
    'dry_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastWornAtMeta = const VerificationMeta(
    'lastWornAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastWornAt = GeneratedColumn<DateTime>(
    'last_worn_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wornCountMeta = const VerificationMeta(
    'wornCount',
  );
  @override
  late final GeneratedColumn<int> wornCount = GeneratedColumn<int>(
    'worn_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    layerRole,
    sleeve,
    category,
    warmth,
    rValue,
    windBlock,
    waterproof,
    imagePath,
    color,
    formality,
    activityTags,
    status,
    laundryDoneAt,
    dryDays,
    isFavorite,
    lastWornAt,
    wornCount,
    note,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clothings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Clothing> instance, {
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
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('warmth')) {
      context.handle(
        _warmthMeta,
        warmth.isAcceptableOrUnknown(data['warmth']!, _warmthMeta),
      );
    } else if (isInserting) {
      context.missing(_warmthMeta);
    }
    if (data.containsKey('r_value')) {
      context.handle(
        _rValueMeta,
        rValue.isAcceptableOrUnknown(data['r_value']!, _rValueMeta),
      );
    }
    if (data.containsKey('wind_block')) {
      context.handle(
        _windBlockMeta,
        windBlock.isAcceptableOrUnknown(data['wind_block']!, _windBlockMeta),
      );
    }
    if (data.containsKey('waterproof')) {
      context.handle(
        _waterproofMeta,
        waterproof.isAcceptableOrUnknown(data['waterproof']!, _waterproofMeta),
      );
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('formality')) {
      context.handle(
        _formalityMeta,
        formality.isAcceptableOrUnknown(data['formality']!, _formalityMeta),
      );
    }
    if (data.containsKey('activity_tags')) {
      context.handle(
        _activityTagsMeta,
        activityTags.isAcceptableOrUnknown(
          data['activity_tags']!,
          _activityTagsMeta,
        ),
      );
    }
    if (data.containsKey('laundry_done_at')) {
      context.handle(
        _laundryDoneAtMeta,
        laundryDoneAt.isAcceptableOrUnknown(
          data['laundry_done_at']!,
          _laundryDoneAtMeta,
        ),
      );
    }
    if (data.containsKey('dry_days')) {
      context.handle(
        _dryDaysMeta,
        dryDays.isAcceptableOrUnknown(data['dry_days']!, _dryDaysMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('last_worn_at')) {
      context.handle(
        _lastWornAtMeta,
        lastWornAt.isAcceptableOrUnknown(
          data['last_worn_at']!,
          _lastWornAtMeta,
        ),
      );
    }
    if (data.containsKey('worn_count')) {
      context.handle(
        _wornCountMeta,
        wornCount.isAcceptableOrUnknown(data['worn_count']!, _wornCountMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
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
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Clothing map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Clothing(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      layerRole: $ClothingsTable.$converterlayerRole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}layer_role'],
        )!,
      ),
      sleeve: $ClothingsTable.$convertersleeve.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sleeve'],
        )!,
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      warmth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}warmth'],
      )!,
      rValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}r_value'],
      ),
      windBlock: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}wind_block'],
      )!,
      waterproof: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}waterproof'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      formality: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}formality'],
      )!,
      activityTags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_tags'],
      )!,
      status: $ClothingsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      laundryDoneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}laundry_done_at'],
      ),
      dryDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dry_days'],
      ),
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      lastWornAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_worn_at'],
      ),
      wornCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}worn_count'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ClothingsTable createAlias(String alias) {
    return $ClothingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LayerRole, String, String> $converterlayerRole =
      const EnumNameConverter<LayerRole>(LayerRole.values);
  static JsonTypeConverter2<Sleeve, String, String> $convertersleeve =
      const EnumNameConverter<Sleeve>(Sleeve.values);
  static JsonTypeConverter2<WearStatus, String, String> $converterstatus =
      const EnumNameConverter<WearStatus>(WearStatus.values);
}

class Clothing extends DataClass implements Insertable<Clothing> {
  final int id;
  final String name;
  final LayerRole layerRole;
  final Sleeve sleeve;
  final String category;
  final int warmth;

  /// 等效热阻（clo 量级）。可空 = 用 warmth 映射。
  final double? rValue;

  /// 防风削弱能力 0–1。冲锋衣高、薄外套中、羽绒低。
  final double windBlock;
  final bool waterproof;
  final String? imagePath;
  final String? color;
  final int formality;
  final String activityTags;
  final WearStatus status;

  /// 洗衣时刻：NULL = 还在脏衣篓「清洗中」；非空 = 已洗完、正在晾晒。
  ///
  /// 只与 `status=laundry` 搭配使用；到期结算后清回 NULL，回到可穿。
  final DateTime? laundryDoneAt;

  /// 该件晾干天数；NULL = 默认 2 天。
  final int? dryDays;
  final bool isFavorite;
  final DateTime? lastWornAt;
  final int wornCount;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const Clothing({
    required this.id,
    required this.name,
    required this.layerRole,
    required this.sleeve,
    required this.category,
    required this.warmth,
    this.rValue,
    required this.windBlock,
    required this.waterproof,
    this.imagePath,
    this.color,
    required this.formality,
    required this.activityTags,
    required this.status,
    this.laundryDoneAt,
    this.dryDays,
    required this.isFavorite,
    this.lastWornAt,
    required this.wornCount,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['layer_role'] = Variable<String>(
        $ClothingsTable.$converterlayerRole.toSql(layerRole),
      );
    }
    {
      map['sleeve'] = Variable<String>(
        $ClothingsTable.$convertersleeve.toSql(sleeve),
      );
    }
    map['category'] = Variable<String>(category);
    map['warmth'] = Variable<int>(warmth);
    if (!nullToAbsent || rValue != null) {
      map['r_value'] = Variable<double>(rValue);
    }
    map['wind_block'] = Variable<double>(windBlock);
    map['waterproof'] = Variable<bool>(waterproof);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    map['formality'] = Variable<int>(formality);
    map['activity_tags'] = Variable<String>(activityTags);
    {
      map['status'] = Variable<String>(
        $ClothingsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || laundryDoneAt != null) {
      map['laundry_done_at'] = Variable<DateTime>(laundryDoneAt);
    }
    if (!nullToAbsent || dryDays != null) {
      map['dry_days'] = Variable<int>(dryDays);
    }
    map['is_favorite'] = Variable<bool>(isFavorite);
    if (!nullToAbsent || lastWornAt != null) {
      map['last_worn_at'] = Variable<DateTime>(lastWornAt);
    }
    map['worn_count'] = Variable<int>(wornCount);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ClothingsCompanion toCompanion(bool nullToAbsent) {
    return ClothingsCompanion(
      id: Value(id),
      name: Value(name),
      layerRole: Value(layerRole),
      sleeve: Value(sleeve),
      category: Value(category),
      warmth: Value(warmth),
      rValue: rValue == null && nullToAbsent
          ? const Value.absent()
          : Value(rValue),
      windBlock: Value(windBlock),
      waterproof: Value(waterproof),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      formality: Value(formality),
      activityTags: Value(activityTags),
      status: Value(status),
      laundryDoneAt: laundryDoneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(laundryDoneAt),
      dryDays: dryDays == null && nullToAbsent
          ? const Value.absent()
          : Value(dryDays),
      isFavorite: Value(isFavorite),
      lastWornAt: lastWornAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWornAt),
      wornCount: Value(wornCount),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Clothing.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Clothing(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      layerRole: $ClothingsTable.$converterlayerRole.fromJson(
        serializer.fromJson<String>(json['layerRole']),
      ),
      sleeve: $ClothingsTable.$convertersleeve.fromJson(
        serializer.fromJson<String>(json['sleeve']),
      ),
      category: serializer.fromJson<String>(json['category']),
      warmth: serializer.fromJson<int>(json['warmth']),
      rValue: serializer.fromJson<double?>(json['rValue']),
      windBlock: serializer.fromJson<double>(json['windBlock']),
      waterproof: serializer.fromJson<bool>(json['waterproof']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      color: serializer.fromJson<String?>(json['color']),
      formality: serializer.fromJson<int>(json['formality']),
      activityTags: serializer.fromJson<String>(json['activityTags']),
      status: $ClothingsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      laundryDoneAt: serializer.fromJson<DateTime?>(json['laundryDoneAt']),
      dryDays: serializer.fromJson<int?>(json['dryDays']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      lastWornAt: serializer.fromJson<DateTime?>(json['lastWornAt']),
      wornCount: serializer.fromJson<int>(json['wornCount']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'layerRole': serializer.toJson<String>(
        $ClothingsTable.$converterlayerRole.toJson(layerRole),
      ),
      'sleeve': serializer.toJson<String>(
        $ClothingsTable.$convertersleeve.toJson(sleeve),
      ),
      'category': serializer.toJson<String>(category),
      'warmth': serializer.toJson<int>(warmth),
      'rValue': serializer.toJson<double?>(rValue),
      'windBlock': serializer.toJson<double>(windBlock),
      'waterproof': serializer.toJson<bool>(waterproof),
      'imagePath': serializer.toJson<String?>(imagePath),
      'color': serializer.toJson<String?>(color),
      'formality': serializer.toJson<int>(formality),
      'activityTags': serializer.toJson<String>(activityTags),
      'status': serializer.toJson<String>(
        $ClothingsTable.$converterstatus.toJson(status),
      ),
      'laundryDoneAt': serializer.toJson<DateTime?>(laundryDoneAt),
      'dryDays': serializer.toJson<int?>(dryDays),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'lastWornAt': serializer.toJson<DateTime?>(lastWornAt),
      'wornCount': serializer.toJson<int>(wornCount),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  Clothing copyWith({
    int? id,
    String? name,
    LayerRole? layerRole,
    Sleeve? sleeve,
    String? category,
    int? warmth,
    Value<double?> rValue = const Value.absent(),
    double? windBlock,
    bool? waterproof,
    Value<String?> imagePath = const Value.absent(),
    Value<String?> color = const Value.absent(),
    int? formality,
    String? activityTags,
    WearStatus? status,
    Value<DateTime?> laundryDoneAt = const Value.absent(),
    Value<int?> dryDays = const Value.absent(),
    bool? isFavorite,
    Value<DateTime?> lastWornAt = const Value.absent(),
    int? wornCount,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => Clothing(
    id: id ?? this.id,
    name: name ?? this.name,
    layerRole: layerRole ?? this.layerRole,
    sleeve: sleeve ?? this.sleeve,
    category: category ?? this.category,
    warmth: warmth ?? this.warmth,
    rValue: rValue.present ? rValue.value : this.rValue,
    windBlock: windBlock ?? this.windBlock,
    waterproof: waterproof ?? this.waterproof,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    color: color.present ? color.value : this.color,
    formality: formality ?? this.formality,
    activityTags: activityTags ?? this.activityTags,
    status: status ?? this.status,
    laundryDoneAt: laundryDoneAt.present
        ? laundryDoneAt.value
        : this.laundryDoneAt,
    dryDays: dryDays.present ? dryDays.value : this.dryDays,
    isFavorite: isFavorite ?? this.isFavorite,
    lastWornAt: lastWornAt.present ? lastWornAt.value : this.lastWornAt,
    wornCount: wornCount ?? this.wornCount,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  Clothing copyWithCompanion(ClothingsCompanion data) {
    return Clothing(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      layerRole: data.layerRole.present ? data.layerRole.value : this.layerRole,
      sleeve: data.sleeve.present ? data.sleeve.value : this.sleeve,
      category: data.category.present ? data.category.value : this.category,
      warmth: data.warmth.present ? data.warmth.value : this.warmth,
      rValue: data.rValue.present ? data.rValue.value : this.rValue,
      windBlock: data.windBlock.present ? data.windBlock.value : this.windBlock,
      waterproof: data.waterproof.present
          ? data.waterproof.value
          : this.waterproof,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      color: data.color.present ? data.color.value : this.color,
      formality: data.formality.present ? data.formality.value : this.formality,
      activityTags: data.activityTags.present
          ? data.activityTags.value
          : this.activityTags,
      status: data.status.present ? data.status.value : this.status,
      laundryDoneAt: data.laundryDoneAt.present
          ? data.laundryDoneAt.value
          : this.laundryDoneAt,
      dryDays: data.dryDays.present ? data.dryDays.value : this.dryDays,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      lastWornAt: data.lastWornAt.present
          ? data.lastWornAt.value
          : this.lastWornAt,
      wornCount: data.wornCount.present ? data.wornCount.value : this.wornCount,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Clothing(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('layerRole: $layerRole, ')
          ..write('sleeve: $sleeve, ')
          ..write('category: $category, ')
          ..write('warmth: $warmth, ')
          ..write('rValue: $rValue, ')
          ..write('windBlock: $windBlock, ')
          ..write('waterproof: $waterproof, ')
          ..write('imagePath: $imagePath, ')
          ..write('color: $color, ')
          ..write('formality: $formality, ')
          ..write('activityTags: $activityTags, ')
          ..write('status: $status, ')
          ..write('laundryDoneAt: $laundryDoneAt, ')
          ..write('dryDays: $dryDays, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastWornAt: $lastWornAt, ')
          ..write('wornCount: $wornCount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    layerRole,
    sleeve,
    category,
    warmth,
    rValue,
    windBlock,
    waterproof,
    imagePath,
    color,
    formality,
    activityTags,
    status,
    laundryDoneAt,
    dryDays,
    isFavorite,
    lastWornAt,
    wornCount,
    note,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Clothing &&
          other.id == this.id &&
          other.name == this.name &&
          other.layerRole == this.layerRole &&
          other.sleeve == this.sleeve &&
          other.category == this.category &&
          other.warmth == this.warmth &&
          other.rValue == this.rValue &&
          other.windBlock == this.windBlock &&
          other.waterproof == this.waterproof &&
          other.imagePath == this.imagePath &&
          other.color == this.color &&
          other.formality == this.formality &&
          other.activityTags == this.activityTags &&
          other.status == this.status &&
          other.laundryDoneAt == this.laundryDoneAt &&
          other.dryDays == this.dryDays &&
          other.isFavorite == this.isFavorite &&
          other.lastWornAt == this.lastWornAt &&
          other.wornCount == this.wornCount &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ClothingsCompanion extends UpdateCompanion<Clothing> {
  final Value<int> id;
  final Value<String> name;
  final Value<LayerRole> layerRole;
  final Value<Sleeve> sleeve;
  final Value<String> category;
  final Value<int> warmth;
  final Value<double?> rValue;
  final Value<double> windBlock;
  final Value<bool> waterproof;
  final Value<String?> imagePath;
  final Value<String?> color;
  final Value<int> formality;
  final Value<String> activityTags;
  final Value<WearStatus> status;
  final Value<DateTime?> laundryDoneAt;
  final Value<int?> dryDays;
  final Value<bool> isFavorite;
  final Value<DateTime?> lastWornAt;
  final Value<int> wornCount;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  const ClothingsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.layerRole = const Value.absent(),
    this.sleeve = const Value.absent(),
    this.category = const Value.absent(),
    this.warmth = const Value.absent(),
    this.rValue = const Value.absent(),
    this.windBlock = const Value.absent(),
    this.waterproof = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.color = const Value.absent(),
    this.formality = const Value.absent(),
    this.activityTags = const Value.absent(),
    this.status = const Value.absent(),
    this.laundryDoneAt = const Value.absent(),
    this.dryDays = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastWornAt = const Value.absent(),
    this.wornCount = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  ClothingsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required LayerRole layerRole,
    this.sleeve = const Value.absent(),
    this.category = const Value.absent(),
    required int warmth,
    this.rValue = const Value.absent(),
    this.windBlock = const Value.absent(),
    this.waterproof = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.color = const Value.absent(),
    this.formality = const Value.absent(),
    this.activityTags = const Value.absent(),
    this.status = const Value.absent(),
    this.laundryDoneAt = const Value.absent(),
    this.dryDays = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastWornAt = const Value.absent(),
    this.wornCount = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
  }) : name = Value(name),
       layerRole = Value(layerRole),
       warmth = Value(warmth),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Clothing> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? layerRole,
    Expression<String>? sleeve,
    Expression<String>? category,
    Expression<int>? warmth,
    Expression<double>? rValue,
    Expression<double>? windBlock,
    Expression<bool>? waterproof,
    Expression<String>? imagePath,
    Expression<String>? color,
    Expression<int>? formality,
    Expression<String>? activityTags,
    Expression<String>? status,
    Expression<DateTime>? laundryDoneAt,
    Expression<int>? dryDays,
    Expression<bool>? isFavorite,
    Expression<DateTime>? lastWornAt,
    Expression<int>? wornCount,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (layerRole != null) 'layer_role': layerRole,
      if (sleeve != null) 'sleeve': sleeve,
      if (category != null) 'category': category,
      if (warmth != null) 'warmth': warmth,
      if (rValue != null) 'r_value': rValue,
      if (windBlock != null) 'wind_block': windBlock,
      if (waterproof != null) 'waterproof': waterproof,
      if (imagePath != null) 'image_path': imagePath,
      if (color != null) 'color': color,
      if (formality != null) 'formality': formality,
      if (activityTags != null) 'activity_tags': activityTags,
      if (status != null) 'status': status,
      if (laundryDoneAt != null) 'laundry_done_at': laundryDoneAt,
      if (dryDays != null) 'dry_days': dryDays,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (lastWornAt != null) 'last_worn_at': lastWornAt,
      if (wornCount != null) 'worn_count': wornCount,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  ClothingsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<LayerRole>? layerRole,
    Value<Sleeve>? sleeve,
    Value<String>? category,
    Value<int>? warmth,
    Value<double?>? rValue,
    Value<double>? windBlock,
    Value<bool>? waterproof,
    Value<String?>? imagePath,
    Value<String?>? color,
    Value<int>? formality,
    Value<String>? activityTags,
    Value<WearStatus>? status,
    Value<DateTime?>? laundryDoneAt,
    Value<int?>? dryDays,
    Value<bool>? isFavorite,
    Value<DateTime?>? lastWornAt,
    Value<int>? wornCount,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
  }) {
    return ClothingsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      layerRole: layerRole ?? this.layerRole,
      sleeve: sleeve ?? this.sleeve,
      category: category ?? this.category,
      warmth: warmth ?? this.warmth,
      rValue: rValue ?? this.rValue,
      windBlock: windBlock ?? this.windBlock,
      waterproof: waterproof ?? this.waterproof,
      imagePath: imagePath ?? this.imagePath,
      color: color ?? this.color,
      formality: formality ?? this.formality,
      activityTags: activityTags ?? this.activityTags,
      status: status ?? this.status,
      laundryDoneAt: laundryDoneAt ?? this.laundryDoneAt,
      dryDays: dryDays ?? this.dryDays,
      isFavorite: isFavorite ?? this.isFavorite,
      lastWornAt: lastWornAt ?? this.lastWornAt,
      wornCount: wornCount ?? this.wornCount,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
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
    if (layerRole.present) {
      map['layer_role'] = Variable<String>(
        $ClothingsTable.$converterlayerRole.toSql(layerRole.value),
      );
    }
    if (sleeve.present) {
      map['sleeve'] = Variable<String>(
        $ClothingsTable.$convertersleeve.toSql(sleeve.value),
      );
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (warmth.present) {
      map['warmth'] = Variable<int>(warmth.value);
    }
    if (rValue.present) {
      map['r_value'] = Variable<double>(rValue.value);
    }
    if (windBlock.present) {
      map['wind_block'] = Variable<double>(windBlock.value);
    }
    if (waterproof.present) {
      map['waterproof'] = Variable<bool>(waterproof.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (formality.present) {
      map['formality'] = Variable<int>(formality.value);
    }
    if (activityTags.present) {
      map['activity_tags'] = Variable<String>(activityTags.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ClothingsTable.$converterstatus.toSql(status.value),
      );
    }
    if (laundryDoneAt.present) {
      map['laundry_done_at'] = Variable<DateTime>(laundryDoneAt.value);
    }
    if (dryDays.present) {
      map['dry_days'] = Variable<int>(dryDays.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (lastWornAt.present) {
      map['last_worn_at'] = Variable<DateTime>(lastWornAt.value);
    }
    if (wornCount.present) {
      map['worn_count'] = Variable<int>(wornCount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClothingsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('layerRole: $layerRole, ')
          ..write('sleeve: $sleeve, ')
          ..write('category: $category, ')
          ..write('warmth: $warmth, ')
          ..write('rValue: $rValue, ')
          ..write('windBlock: $windBlock, ')
          ..write('waterproof: $waterproof, ')
          ..write('imagePath: $imagePath, ')
          ..write('color: $color, ')
          ..write('formality: $formality, ')
          ..write('activityTags: $activityTags, ')
          ..write('status: $status, ')
          ..write('laundryDoneAt: $laundryDoneAt, ')
          ..write('dryDays: $dryDays, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastWornAt: $lastWornAt, ')
          ..write('wornCount: $wornCount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $ShoesTable extends Shoes with TableInfo<$ShoesTable, Shoe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShoesTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ShoeCategory, String> category =
      GeneratedColumn<String>(
        'category',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('other'),
      ).withConverter<ShoeCategory>($ShoesTable.$convertercategory);
  static const VerificationMeta _warmthMeta = const VerificationMeta('warmth');
  @override
  late final GeneratedColumn<int> warmth = GeneratedColumn<int>(
    'warmth',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(4),
  );
  static const VerificationMeta _breathabilityMeta = const VerificationMeta(
    'breathability',
  );
  @override
  late final GeneratedColumn<int> breathability = GeneratedColumn<int>(
    'breathability',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _waterproofMeta = const VerificationMeta(
    'waterproof',
  );
  @override
  late final GeneratedColumn<bool> waterproof = GeneratedColumn<bool>(
    'waterproof',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("waterproof" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _soleGripMeta = const VerificationMeta(
    'soleGrip',
  );
  @override
  late final GeneratedColumn<int> soleGrip = GeneratedColumn<int>(
    'sole_grip',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _formalityMeta = const VerificationMeta(
    'formality',
  );
  @override
  late final GeneratedColumn<int> formality = GeneratedColumn<int>(
    'formality',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _activityTagsMeta = const VerificationMeta(
    'activityTags',
  );
  @override
  late final GeneratedColumn<String> activityTags = GeneratedColumn<String>(
    'activity_tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('["daily"]'),
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<WearStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('available'),
      ).withConverter<WearStatus>($ShoesTable.$converterstatus);
  static const VerificationMeta _laundryDoneAtMeta = const VerificationMeta(
    'laundryDoneAt',
  );
  @override
  late final GeneratedColumn<DateTime> laundryDoneAt =
      GeneratedColumn<DateTime>(
        'laundry_done_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dryDaysMeta = const VerificationMeta(
    'dryDays',
  );
  @override
  late final GeneratedColumn<int> dryDays = GeneratedColumn<int>(
    'dry_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastWornAtMeta = const VerificationMeta(
    'lastWornAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastWornAt = GeneratedColumn<DateTime>(
    'last_worn_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wornCountMeta = const VerificationMeta(
    'wornCount',
  );
  @override
  late final GeneratedColumn<int> wornCount = GeneratedColumn<int>(
    'worn_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    warmth,
    breathability,
    waterproof,
    soleGrip,
    formality,
    activityTags,
    imagePath,
    status,
    laundryDoneAt,
    dryDays,
    lastWornAt,
    wornCount,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shoes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Shoe> instance, {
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
    if (data.containsKey('warmth')) {
      context.handle(
        _warmthMeta,
        warmth.isAcceptableOrUnknown(data['warmth']!, _warmthMeta),
      );
    }
    if (data.containsKey('breathability')) {
      context.handle(
        _breathabilityMeta,
        breathability.isAcceptableOrUnknown(
          data['breathability']!,
          _breathabilityMeta,
        ),
      );
    }
    if (data.containsKey('waterproof')) {
      context.handle(
        _waterproofMeta,
        waterproof.isAcceptableOrUnknown(data['waterproof']!, _waterproofMeta),
      );
    }
    if (data.containsKey('sole_grip')) {
      context.handle(
        _soleGripMeta,
        soleGrip.isAcceptableOrUnknown(data['sole_grip']!, _soleGripMeta),
      );
    }
    if (data.containsKey('formality')) {
      context.handle(
        _formalityMeta,
        formality.isAcceptableOrUnknown(data['formality']!, _formalityMeta),
      );
    }
    if (data.containsKey('activity_tags')) {
      context.handle(
        _activityTagsMeta,
        activityTags.isAcceptableOrUnknown(
          data['activity_tags']!,
          _activityTagsMeta,
        ),
      );
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('laundry_done_at')) {
      context.handle(
        _laundryDoneAtMeta,
        laundryDoneAt.isAcceptableOrUnknown(
          data['laundry_done_at']!,
          _laundryDoneAtMeta,
        ),
      );
    }
    if (data.containsKey('dry_days')) {
      context.handle(
        _dryDaysMeta,
        dryDays.isAcceptableOrUnknown(data['dry_days']!, _dryDaysMeta),
      );
    }
    if (data.containsKey('last_worn_at')) {
      context.handle(
        _lastWornAtMeta,
        lastWornAt.isAcceptableOrUnknown(
          data['last_worn_at']!,
          _lastWornAtMeta,
        ),
      );
    }
    if (data.containsKey('worn_count')) {
      context.handle(
        _wornCountMeta,
        wornCount.isAcceptableOrUnknown(data['worn_count']!, _wornCountMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Shoe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Shoe(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: $ShoesTable.$convertercategory.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}category'],
        )!,
      ),
      warmth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}warmth'],
      )!,
      breathability: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}breathability'],
      )!,
      waterproof: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}waterproof'],
      )!,
      soleGrip: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sole_grip'],
      )!,
      formality: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}formality'],
      )!,
      activityTags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_tags'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      status: $ShoesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      laundryDoneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}laundry_done_at'],
      ),
      dryDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dry_days'],
      ),
      lastWornAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_worn_at'],
      ),
      wornCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}worn_count'],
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
  $ShoesTable createAlias(String alias) {
    return $ShoesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ShoeCategory, String, String> $convertercategory =
      const EnumNameConverter<ShoeCategory>(ShoeCategory.values);
  static JsonTypeConverter2<WearStatus, String, String> $converterstatus =
      const EnumNameConverter<WearStatus>(WearStatus.values);
}

class Shoe extends DataClass implements Insertable<Shoe> {
  final int id;
  final String name;
  final ShoeCategory category;
  final int warmth;
  final int breathability;
  final bool waterproof;
  final int soleGrip;
  final int formality;
  final String activityTags;
  final String? imagePath;
  final WearStatus status;
  final DateTime? laundryDoneAt;
  final int? dryDays;
  final DateTime? lastWornAt;
  final int wornCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Shoe({
    required this.id,
    required this.name,
    required this.category,
    required this.warmth,
    required this.breathability,
    required this.waterproof,
    required this.soleGrip,
    required this.formality,
    required this.activityTags,
    this.imagePath,
    required this.status,
    this.laundryDoneAt,
    this.dryDays,
    this.lastWornAt,
    required this.wornCount,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['category'] = Variable<String>(
        $ShoesTable.$convertercategory.toSql(category),
      );
    }
    map['warmth'] = Variable<int>(warmth);
    map['breathability'] = Variable<int>(breathability);
    map['waterproof'] = Variable<bool>(waterproof);
    map['sole_grip'] = Variable<int>(soleGrip);
    map['formality'] = Variable<int>(formality);
    map['activity_tags'] = Variable<String>(activityTags);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    {
      map['status'] = Variable<String>(
        $ShoesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || laundryDoneAt != null) {
      map['laundry_done_at'] = Variable<DateTime>(laundryDoneAt);
    }
    if (!nullToAbsent || dryDays != null) {
      map['dry_days'] = Variable<int>(dryDays);
    }
    if (!nullToAbsent || lastWornAt != null) {
      map['last_worn_at'] = Variable<DateTime>(lastWornAt);
    }
    map['worn_count'] = Variable<int>(wornCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ShoesCompanion toCompanion(bool nullToAbsent) {
    return ShoesCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      warmth: Value(warmth),
      breathability: Value(breathability),
      waterproof: Value(waterproof),
      soleGrip: Value(soleGrip),
      formality: Value(formality),
      activityTags: Value(activityTags),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      status: Value(status),
      laundryDoneAt: laundryDoneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(laundryDoneAt),
      dryDays: dryDays == null && nullToAbsent
          ? const Value.absent()
          : Value(dryDays),
      lastWornAt: lastWornAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWornAt),
      wornCount: Value(wornCount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Shoe.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shoe(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: $ShoesTable.$convertercategory.fromJson(
        serializer.fromJson<String>(json['category']),
      ),
      warmth: serializer.fromJson<int>(json['warmth']),
      breathability: serializer.fromJson<int>(json['breathability']),
      waterproof: serializer.fromJson<bool>(json['waterproof']),
      soleGrip: serializer.fromJson<int>(json['soleGrip']),
      formality: serializer.fromJson<int>(json['formality']),
      activityTags: serializer.fromJson<String>(json['activityTags']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      status: $ShoesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      laundryDoneAt: serializer.fromJson<DateTime?>(json['laundryDoneAt']),
      dryDays: serializer.fromJson<int?>(json['dryDays']),
      lastWornAt: serializer.fromJson<DateTime?>(json['lastWornAt']),
      wornCount: serializer.fromJson<int>(json['wornCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(
        $ShoesTable.$convertercategory.toJson(category),
      ),
      'warmth': serializer.toJson<int>(warmth),
      'breathability': serializer.toJson<int>(breathability),
      'waterproof': serializer.toJson<bool>(waterproof),
      'soleGrip': serializer.toJson<int>(soleGrip),
      'formality': serializer.toJson<int>(formality),
      'activityTags': serializer.toJson<String>(activityTags),
      'imagePath': serializer.toJson<String?>(imagePath),
      'status': serializer.toJson<String>(
        $ShoesTable.$converterstatus.toJson(status),
      ),
      'laundryDoneAt': serializer.toJson<DateTime?>(laundryDoneAt),
      'dryDays': serializer.toJson<int?>(dryDays),
      'lastWornAt': serializer.toJson<DateTime?>(lastWornAt),
      'wornCount': serializer.toJson<int>(wornCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Shoe copyWith({
    int? id,
    String? name,
    ShoeCategory? category,
    int? warmth,
    int? breathability,
    bool? waterproof,
    int? soleGrip,
    int? formality,
    String? activityTags,
    Value<String?> imagePath = const Value.absent(),
    WearStatus? status,
    Value<DateTime?> laundryDoneAt = const Value.absent(),
    Value<int?> dryDays = const Value.absent(),
    Value<DateTime?> lastWornAt = const Value.absent(),
    int? wornCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Shoe(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    warmth: warmth ?? this.warmth,
    breathability: breathability ?? this.breathability,
    waterproof: waterproof ?? this.waterproof,
    soleGrip: soleGrip ?? this.soleGrip,
    formality: formality ?? this.formality,
    activityTags: activityTags ?? this.activityTags,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    status: status ?? this.status,
    laundryDoneAt: laundryDoneAt.present
        ? laundryDoneAt.value
        : this.laundryDoneAt,
    dryDays: dryDays.present ? dryDays.value : this.dryDays,
    lastWornAt: lastWornAt.present ? lastWornAt.value : this.lastWornAt,
    wornCount: wornCount ?? this.wornCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Shoe copyWithCompanion(ShoesCompanion data) {
    return Shoe(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      warmth: data.warmth.present ? data.warmth.value : this.warmth,
      breathability: data.breathability.present
          ? data.breathability.value
          : this.breathability,
      waterproof: data.waterproof.present
          ? data.waterproof.value
          : this.waterproof,
      soleGrip: data.soleGrip.present ? data.soleGrip.value : this.soleGrip,
      formality: data.formality.present ? data.formality.value : this.formality,
      activityTags: data.activityTags.present
          ? data.activityTags.value
          : this.activityTags,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      status: data.status.present ? data.status.value : this.status,
      laundryDoneAt: data.laundryDoneAt.present
          ? data.laundryDoneAt.value
          : this.laundryDoneAt,
      dryDays: data.dryDays.present ? data.dryDays.value : this.dryDays,
      lastWornAt: data.lastWornAt.present
          ? data.lastWornAt.value
          : this.lastWornAt,
      wornCount: data.wornCount.present ? data.wornCount.value : this.wornCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shoe(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('warmth: $warmth, ')
          ..write('breathability: $breathability, ')
          ..write('waterproof: $waterproof, ')
          ..write('soleGrip: $soleGrip, ')
          ..write('formality: $formality, ')
          ..write('activityTags: $activityTags, ')
          ..write('imagePath: $imagePath, ')
          ..write('status: $status, ')
          ..write('laundryDoneAt: $laundryDoneAt, ')
          ..write('dryDays: $dryDays, ')
          ..write('lastWornAt: $lastWornAt, ')
          ..write('wornCount: $wornCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    warmth,
    breathability,
    waterproof,
    soleGrip,
    formality,
    activityTags,
    imagePath,
    status,
    laundryDoneAt,
    dryDays,
    lastWornAt,
    wornCount,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shoe &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.warmth == this.warmth &&
          other.breathability == this.breathability &&
          other.waterproof == this.waterproof &&
          other.soleGrip == this.soleGrip &&
          other.formality == this.formality &&
          other.activityTags == this.activityTags &&
          other.imagePath == this.imagePath &&
          other.status == this.status &&
          other.laundryDoneAt == this.laundryDoneAt &&
          other.dryDays == this.dryDays &&
          other.lastWornAt == this.lastWornAt &&
          other.wornCount == this.wornCount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ShoesCompanion extends UpdateCompanion<Shoe> {
  final Value<int> id;
  final Value<String> name;
  final Value<ShoeCategory> category;
  final Value<int> warmth;
  final Value<int> breathability;
  final Value<bool> waterproof;
  final Value<int> soleGrip;
  final Value<int> formality;
  final Value<String> activityTags;
  final Value<String?> imagePath;
  final Value<WearStatus> status;
  final Value<DateTime?> laundryDoneAt;
  final Value<int?> dryDays;
  final Value<DateTime?> lastWornAt;
  final Value<int> wornCount;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ShoesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.warmth = const Value.absent(),
    this.breathability = const Value.absent(),
    this.waterproof = const Value.absent(),
    this.soleGrip = const Value.absent(),
    this.formality = const Value.absent(),
    this.activityTags = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.status = const Value.absent(),
    this.laundryDoneAt = const Value.absent(),
    this.dryDays = const Value.absent(),
    this.lastWornAt = const Value.absent(),
    this.wornCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ShoesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.category = const Value.absent(),
    this.warmth = const Value.absent(),
    this.breathability = const Value.absent(),
    this.waterproof = const Value.absent(),
    this.soleGrip = const Value.absent(),
    this.formality = const Value.absent(),
    this.activityTags = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.status = const Value.absent(),
    this.laundryDoneAt = const Value.absent(),
    this.dryDays = const Value.absent(),
    this.lastWornAt = const Value.absent(),
    this.wornCount = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Shoe> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<int>? warmth,
    Expression<int>? breathability,
    Expression<bool>? waterproof,
    Expression<int>? soleGrip,
    Expression<int>? formality,
    Expression<String>? activityTags,
    Expression<String>? imagePath,
    Expression<String>? status,
    Expression<DateTime>? laundryDoneAt,
    Expression<int>? dryDays,
    Expression<DateTime>? lastWornAt,
    Expression<int>? wornCount,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (warmth != null) 'warmth': warmth,
      if (breathability != null) 'breathability': breathability,
      if (waterproof != null) 'waterproof': waterproof,
      if (soleGrip != null) 'sole_grip': soleGrip,
      if (formality != null) 'formality': formality,
      if (activityTags != null) 'activity_tags': activityTags,
      if (imagePath != null) 'image_path': imagePath,
      if (status != null) 'status': status,
      if (laundryDoneAt != null) 'laundry_done_at': laundryDoneAt,
      if (dryDays != null) 'dry_days': dryDays,
      if (lastWornAt != null) 'last_worn_at': lastWornAt,
      if (wornCount != null) 'worn_count': wornCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ShoesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<ShoeCategory>? category,
    Value<int>? warmth,
    Value<int>? breathability,
    Value<bool>? waterproof,
    Value<int>? soleGrip,
    Value<int>? formality,
    Value<String>? activityTags,
    Value<String?>? imagePath,
    Value<WearStatus>? status,
    Value<DateTime?>? laundryDoneAt,
    Value<int?>? dryDays,
    Value<DateTime?>? lastWornAt,
    Value<int>? wornCount,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return ShoesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      warmth: warmth ?? this.warmth,
      breathability: breathability ?? this.breathability,
      waterproof: waterproof ?? this.waterproof,
      soleGrip: soleGrip ?? this.soleGrip,
      formality: formality ?? this.formality,
      activityTags: activityTags ?? this.activityTags,
      imagePath: imagePath ?? this.imagePath,
      status: status ?? this.status,
      laundryDoneAt: laundryDoneAt ?? this.laundryDoneAt,
      dryDays: dryDays ?? this.dryDays,
      lastWornAt: lastWornAt ?? this.lastWornAt,
      wornCount: wornCount ?? this.wornCount,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(
        $ShoesTable.$convertercategory.toSql(category.value),
      );
    }
    if (warmth.present) {
      map['warmth'] = Variable<int>(warmth.value);
    }
    if (breathability.present) {
      map['breathability'] = Variable<int>(breathability.value);
    }
    if (waterproof.present) {
      map['waterproof'] = Variable<bool>(waterproof.value);
    }
    if (soleGrip.present) {
      map['sole_grip'] = Variable<int>(soleGrip.value);
    }
    if (formality.present) {
      map['formality'] = Variable<int>(formality.value);
    }
    if (activityTags.present) {
      map['activity_tags'] = Variable<String>(activityTags.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ShoesTable.$converterstatus.toSql(status.value),
      );
    }
    if (laundryDoneAt.present) {
      map['laundry_done_at'] = Variable<DateTime>(laundryDoneAt.value);
    }
    if (dryDays.present) {
      map['dry_days'] = Variable<int>(dryDays.value);
    }
    if (lastWornAt.present) {
      map['last_worn_at'] = Variable<DateTime>(lastWornAt.value);
    }
    if (wornCount.present) {
      map['worn_count'] = Variable<int>(wornCount.value);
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
    return (StringBuffer('ShoesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('warmth: $warmth, ')
          ..write('breathability: $breathability, ')
          ..write('waterproof: $waterproof, ')
          ..write('soleGrip: $soleGrip, ')
          ..write('formality: $formality, ')
          ..write('activityTags: $activityTags, ')
          ..write('imagePath: $imagePath, ')
          ..write('status: $status, ')
          ..write('laundryDoneAt: $laundryDoneAt, ')
          ..write('dryDays: $dryDays, ')
          ..write('lastWornAt: $lastWornAt, ')
          ..write('wornCount: $wornCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CitiesTable extends Cities with TableInfo<$CitiesTable, City> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CitiesTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _admAreaMeta = const VerificationMeta(
    'admArea',
  );
  @override
  late final GeneratedColumn<String> admArea = GeneratedColumn<String>(
    'adm_area',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Asia/Shanghai'),
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    admArea,
    latitude,
    longitude,
    timezone,
    remoteId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cities';
  @override
  VerificationContext validateIntegrity(
    Insertable<City> instance, {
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
    if (data.containsKey('adm_area')) {
      context.handle(
        _admAreaMeta,
        admArea.isAcceptableOrUnknown(data['adm_area']!, _admAreaMeta),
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
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {remoteId},
  ];
  @override
  City map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return City(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      admArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adm_area'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CitiesTable createAlias(String alias) {
    return $CitiesTable(attachedDatabase, alias);
  }
}

class City extends DataClass implements Insertable<City> {
  final int id;
  final String name;
  final String? admArea;
  final double latitude;
  final double longitude;
  final String timezone;

  /// 和风 GeoAPI 的 Location ID，可空。
  final String? remoteId;
  final DateTime createdAt;
  const City({
    required this.id,
    required this.name,
    this.admArea,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    this.remoteId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || admArea != null) {
      map['adm_area'] = Variable<String>(admArea);
    }
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['timezone'] = Variable<String>(timezone);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CitiesCompanion toCompanion(bool nullToAbsent) {
    return CitiesCompanion(
      id: Value(id),
      name: Value(name),
      admArea: admArea == null && nullToAbsent
          ? const Value.absent()
          : Value(admArea),
      latitude: Value(latitude),
      longitude: Value(longitude),
      timezone: Value(timezone),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      createdAt: Value(createdAt),
    );
  }

  factory City.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return City(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      admArea: serializer.fromJson<String?>(json['admArea']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      timezone: serializer.fromJson<String>(json['timezone']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'admArea': serializer.toJson<String?>(admArea),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'timezone': serializer.toJson<String>(timezone),
      'remoteId': serializer.toJson<String?>(remoteId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  City copyWith({
    int? id,
    String? name,
    Value<String?> admArea = const Value.absent(),
    double? latitude,
    double? longitude,
    String? timezone,
    Value<String?> remoteId = const Value.absent(),
    DateTime? createdAt,
  }) => City(
    id: id ?? this.id,
    name: name ?? this.name,
    admArea: admArea.present ? admArea.value : this.admArea,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    timezone: timezone ?? this.timezone,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    createdAt: createdAt ?? this.createdAt,
  );
  City copyWithCompanion(CitiesCompanion data) {
    return City(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      admArea: data.admArea.present ? data.admArea.value : this.admArea,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('City(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('admArea: $admArea, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timezone: $timezone, ')
          ..write('remoteId: $remoteId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    admArea,
    latitude,
    longitude,
    timezone,
    remoteId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is City &&
          other.id == this.id &&
          other.name == this.name &&
          other.admArea == this.admArea &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.timezone == this.timezone &&
          other.remoteId == this.remoteId &&
          other.createdAt == this.createdAt);
}

class CitiesCompanion extends UpdateCompanion<City> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> admArea;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String> timezone;
  final Value<String?> remoteId;
  final Value<DateTime> createdAt;
  const CitiesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.admArea = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.timezone = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CitiesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.admArea = const Value.absent(),
    required double latitude,
    required double longitude,
    this.timezone = const Value.absent(),
    this.remoteId = const Value.absent(),
    required DateTime createdAt,
  }) : name = Value(name),
       latitude = Value(latitude),
       longitude = Value(longitude),
       createdAt = Value(createdAt);
  static Insertable<City> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? admArea,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? timezone,
    Expression<String>? remoteId,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (admArea != null) 'adm_area': admArea,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (timezone != null) 'timezone': timezone,
      if (remoteId != null) 'remote_id': remoteId,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CitiesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? admArea,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String>? timezone,
    Value<String?>? remoteId,
    Value<DateTime>? createdAt,
  }) {
    return CitiesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      admArea: admArea ?? this.admArea,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezone: timezone ?? this.timezone,
      remoteId: remoteId ?? this.remoteId,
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
    if (admArea.present) {
      map['adm_area'] = Variable<String>(admArea.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CitiesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('admArea: $admArea, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timezone: $timezone, ')
          ..write('remoteId: $remoteId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $WeatherSnapshotsTable extends WeatherSnapshots
    with TableInfo<$WeatherSnapshotsTable, WeatherSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeatherSnapshotsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _cityIdMeta = const VerificationMeta('cityId');
  @override
  late final GeneratedColumn<int> cityId = GeneratedColumn<int>(
    'city_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cities (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _observedForMeta = const VerificationMeta(
    'observedFor',
  );
  @override
  late final GeneratedColumn<DateTime> observedFor = GeneratedColumn<DateTime>(
    'observed_for',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
  late final GeneratedColumnWithTypeConverter<WeatherSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<WeatherSource>($WeatherSnapshotsTable.$convertersource);
  @override
  late final GeneratedColumnWithTypeConverter<Confidence, String> confidence =
      GeneratedColumn<String>(
        'confidence',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('high'),
      ).withConverter<Confidence>($WeatherSnapshotsTable.$converterconfidence);
  static const VerificationMeta _tempMinMeta = const VerificationMeta(
    'tempMin',
  );
  @override
  late final GeneratedColumn<double> tempMin = GeneratedColumn<double>(
    'temp_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tempMaxMeta = const VerificationMeta(
    'tempMax',
  );
  @override
  late final GeneratedColumn<double> tempMax = GeneratedColumn<double>(
    'temp_max',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feelsRefMeta = const VerificationMeta(
    'feelsRef',
  );
  @override
  late final GeneratedColumn<double> feelsRef = GeneratedColumn<double>(
    'feels_ref',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feelsQwMeta = const VerificationMeta(
    'feelsQw',
  );
  @override
  late final GeneratedColumn<double> feelsQw = GeneratedColumn<double>(
    'feels_qw',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feelsUsedMeta = const VerificationMeta(
    'feelsUsed',
  );
  @override
  late final GeneratedColumn<double> feelsUsed = GeneratedColumn<double>(
    'feels_used',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceDeltaMeta = const VerificationMeta(
    'sourceDelta',
  );
  @override
  late final GeneratedColumn<double> sourceDelta = GeneratedColumn<double>(
    'source_delta',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _humidityMeta = const VerificationMeta(
    'humidity',
  );
  @override
  late final GeneratedColumn<double> humidity = GeneratedColumn<double>(
    'humidity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windSpeedMeta = const VerificationMeta(
    'windSpeed',
  );
  @override
  late final GeneratedColumn<double> windSpeed = GeneratedColumn<double>(
    'wind_speed',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windScaleMeta = const VerificationMeta(
    'windScale',
  );
  @override
  late final GeneratedColumn<int> windScale = GeneratedColumn<int>(
    'wind_scale',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _precipProbMeta = const VerificationMeta(
    'precipProb',
  );
  @override
  late final GeneratedColumn<double> precipProb = GeneratedColumn<double>(
    'precip_prob',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _precipMmMeta = const VerificationMeta(
    'precipMm',
  );
  @override
  late final GeneratedColumn<double> precipMm = GeneratedColumn<double>(
    'precip_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uvIndexMeta = const VerificationMeta(
    'uvIndex',
  );
  @override
  late final GeneratedColumn<double> uvIndex = GeneratedColumn<double>(
    'uv_index',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _condCodeMeta = const VerificationMeta(
    'condCode',
  );
  @override
  late final GeneratedColumn<String> condCode = GeneratedColumn<String>(
    'cond_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _condTextMeta = const VerificationMeta(
    'condText',
  );
  @override
  late final GeneratedColumn<String> condText = GeneratedColumn<String>(
    'cond_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hourlyJsonMeta = const VerificationMeta(
    'hourlyJson',
  );
  @override
  late final GeneratedColumn<String> hourlyJson = GeneratedColumn<String>(
    'hourly_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isStaleMeta = const VerificationMeta(
    'isStale',
  );
  @override
  late final GeneratedColumn<bool> isStale = GeneratedColumn<bool>(
    'is_stale',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_stale" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cityId,
    observedFor,
    fetchedAt,
    source,
    confidence,
    tempMin,
    tempMax,
    feelsRef,
    feelsQw,
    feelsUsed,
    sourceDelta,
    humidity,
    windSpeed,
    windScale,
    precipProb,
    precipMm,
    uvIndex,
    condCode,
    condText,
    hourlyJson,
    rawJson,
    isStale,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weather_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeatherSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('city_id')) {
      context.handle(
        _cityIdMeta,
        cityId.isAcceptableOrUnknown(data['city_id']!, _cityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cityIdMeta);
    }
    if (data.containsKey('observed_for')) {
      context.handle(
        _observedForMeta,
        observedFor.isAcceptableOrUnknown(
          data['observed_for']!,
          _observedForMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_observedForMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('temp_min')) {
      context.handle(
        _tempMinMeta,
        tempMin.isAcceptableOrUnknown(data['temp_min']!, _tempMinMeta),
      );
    }
    if (data.containsKey('temp_max')) {
      context.handle(
        _tempMaxMeta,
        tempMax.isAcceptableOrUnknown(data['temp_max']!, _tempMaxMeta),
      );
    }
    if (data.containsKey('feels_ref')) {
      context.handle(
        _feelsRefMeta,
        feelsRef.isAcceptableOrUnknown(data['feels_ref']!, _feelsRefMeta),
      );
    }
    if (data.containsKey('feels_qw')) {
      context.handle(
        _feelsQwMeta,
        feelsQw.isAcceptableOrUnknown(data['feels_qw']!, _feelsQwMeta),
      );
    }
    if (data.containsKey('feels_used')) {
      context.handle(
        _feelsUsedMeta,
        feelsUsed.isAcceptableOrUnknown(data['feels_used']!, _feelsUsedMeta),
      );
    }
    if (data.containsKey('source_delta')) {
      context.handle(
        _sourceDeltaMeta,
        sourceDelta.isAcceptableOrUnknown(
          data['source_delta']!,
          _sourceDeltaMeta,
        ),
      );
    }
    if (data.containsKey('humidity')) {
      context.handle(
        _humidityMeta,
        humidity.isAcceptableOrUnknown(data['humidity']!, _humidityMeta),
      );
    }
    if (data.containsKey('wind_speed')) {
      context.handle(
        _windSpeedMeta,
        windSpeed.isAcceptableOrUnknown(data['wind_speed']!, _windSpeedMeta),
      );
    }
    if (data.containsKey('wind_scale')) {
      context.handle(
        _windScaleMeta,
        windScale.isAcceptableOrUnknown(data['wind_scale']!, _windScaleMeta),
      );
    }
    if (data.containsKey('precip_prob')) {
      context.handle(
        _precipProbMeta,
        precipProb.isAcceptableOrUnknown(data['precip_prob']!, _precipProbMeta),
      );
    }
    if (data.containsKey('precip_mm')) {
      context.handle(
        _precipMmMeta,
        precipMm.isAcceptableOrUnknown(data['precip_mm']!, _precipMmMeta),
      );
    }
    if (data.containsKey('uv_index')) {
      context.handle(
        _uvIndexMeta,
        uvIndex.isAcceptableOrUnknown(data['uv_index']!, _uvIndexMeta),
      );
    }
    if (data.containsKey('cond_code')) {
      context.handle(
        _condCodeMeta,
        condCode.isAcceptableOrUnknown(data['cond_code']!, _condCodeMeta),
      );
    }
    if (data.containsKey('cond_text')) {
      context.handle(
        _condTextMeta,
        condText.isAcceptableOrUnknown(data['cond_text']!, _condTextMeta),
      );
    }
    if (data.containsKey('hourly_json')) {
      context.handle(
        _hourlyJsonMeta,
        hourlyJson.isAcceptableOrUnknown(data['hourly_json']!, _hourlyJsonMeta),
      );
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    }
    if (data.containsKey('is_stale')) {
      context.handle(
        _isStaleMeta,
        isStale.isAcceptableOrUnknown(data['is_stale']!, _isStaleMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {cityId, observedFor, source},
  ];
  @override
  WeatherSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeatherSnapshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}city_id'],
      )!,
      observedFor: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}observed_for'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      source: $WeatherSnapshotsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      confidence: $WeatherSnapshotsTable.$converterconfidence.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}confidence'],
        )!,
      ),
      tempMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_min'],
      ),
      tempMax: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_max'],
      ),
      feelsRef: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}feels_ref'],
      ),
      feelsQw: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}feels_qw'],
      ),
      feelsUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}feels_used'],
      ),
      sourceDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}source_delta'],
      ),
      humidity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}humidity'],
      ),
      windSpeed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}wind_speed'],
      ),
      windScale: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wind_scale'],
      ),
      precipProb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}precip_prob'],
      ),
      precipMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}precip_mm'],
      ),
      uvIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}uv_index'],
      ),
      condCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cond_code'],
      ),
      condText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cond_text'],
      ),
      hourlyJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hourly_json'],
      ),
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      ),
      isStale: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_stale'],
      )!,
    );
  }

  @override
  $WeatherSnapshotsTable createAlias(String alias) {
    return $WeatherSnapshotsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<WeatherSource, String, String> $convertersource =
      const EnumNameConverter<WeatherSource>(WeatherSource.values);
  static JsonTypeConverter2<Confidence, String, String> $converterconfidence =
      const EnumNameConverter<Confidence>(Confidence.values);
}

class WeatherSnapshot extends DataClass implements Insertable<WeatherSnapshot> {
  final int id;
  final int cityId;

  /// 预报目标日 00:00（本地时间）
  final DateTime observedFor;
  final DateTime fetchedAt;
  final WeatherSource source;
  final Confidence confidence;
  final double? tempMin;
  final double? tempMax;

  /// Open-Meteo 的 apparent_temperature
  final double? feelsRef;

  /// 和风天气的 feelsLike
  final double? feelsQw;

  /// 参与计算的体感：|Δ气温| ≤ gate 时取两源均值，否则回退主源
  final double? feelsUsed;

  /// |feelsRef − feelsQw|
  final double? sourceDelta;
  final double? humidity;
  final double? windSpeed;
  final int? windScale;
  final double? precipProb;
  final double? precipMm;
  final double? uvIndex;
  final String? condCode;
  final String? condText;

  /// 逐小时数组（用于曲线绘制与白天均值聚合）
  final String? hourlyJson;
  final String? rawJson;
  final bool isStale;
  const WeatherSnapshot({
    required this.id,
    required this.cityId,
    required this.observedFor,
    required this.fetchedAt,
    required this.source,
    required this.confidence,
    this.tempMin,
    this.tempMax,
    this.feelsRef,
    this.feelsQw,
    this.feelsUsed,
    this.sourceDelta,
    this.humidity,
    this.windSpeed,
    this.windScale,
    this.precipProb,
    this.precipMm,
    this.uvIndex,
    this.condCode,
    this.condText,
    this.hourlyJson,
    this.rawJson,
    required this.isStale,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['city_id'] = Variable<int>(cityId);
    map['observed_for'] = Variable<DateTime>(observedFor);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    {
      map['source'] = Variable<String>(
        $WeatherSnapshotsTable.$convertersource.toSql(source),
      );
    }
    {
      map['confidence'] = Variable<String>(
        $WeatherSnapshotsTable.$converterconfidence.toSql(confidence),
      );
    }
    if (!nullToAbsent || tempMin != null) {
      map['temp_min'] = Variable<double>(tempMin);
    }
    if (!nullToAbsent || tempMax != null) {
      map['temp_max'] = Variable<double>(tempMax);
    }
    if (!nullToAbsent || feelsRef != null) {
      map['feels_ref'] = Variable<double>(feelsRef);
    }
    if (!nullToAbsent || feelsQw != null) {
      map['feels_qw'] = Variable<double>(feelsQw);
    }
    if (!nullToAbsent || feelsUsed != null) {
      map['feels_used'] = Variable<double>(feelsUsed);
    }
    if (!nullToAbsent || sourceDelta != null) {
      map['source_delta'] = Variable<double>(sourceDelta);
    }
    if (!nullToAbsent || humidity != null) {
      map['humidity'] = Variable<double>(humidity);
    }
    if (!nullToAbsent || windSpeed != null) {
      map['wind_speed'] = Variable<double>(windSpeed);
    }
    if (!nullToAbsent || windScale != null) {
      map['wind_scale'] = Variable<int>(windScale);
    }
    if (!nullToAbsent || precipProb != null) {
      map['precip_prob'] = Variable<double>(precipProb);
    }
    if (!nullToAbsent || precipMm != null) {
      map['precip_mm'] = Variable<double>(precipMm);
    }
    if (!nullToAbsent || uvIndex != null) {
      map['uv_index'] = Variable<double>(uvIndex);
    }
    if (!nullToAbsent || condCode != null) {
      map['cond_code'] = Variable<String>(condCode);
    }
    if (!nullToAbsent || condText != null) {
      map['cond_text'] = Variable<String>(condText);
    }
    if (!nullToAbsent || hourlyJson != null) {
      map['hourly_json'] = Variable<String>(hourlyJson);
    }
    if (!nullToAbsent || rawJson != null) {
      map['raw_json'] = Variable<String>(rawJson);
    }
    map['is_stale'] = Variable<bool>(isStale);
    return map;
  }

  WeatherSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return WeatherSnapshotsCompanion(
      id: Value(id),
      cityId: Value(cityId),
      observedFor: Value(observedFor),
      fetchedAt: Value(fetchedAt),
      source: Value(source),
      confidence: Value(confidence),
      tempMin: tempMin == null && nullToAbsent
          ? const Value.absent()
          : Value(tempMin),
      tempMax: tempMax == null && nullToAbsent
          ? const Value.absent()
          : Value(tempMax),
      feelsRef: feelsRef == null && nullToAbsent
          ? const Value.absent()
          : Value(feelsRef),
      feelsQw: feelsQw == null && nullToAbsent
          ? const Value.absent()
          : Value(feelsQw),
      feelsUsed: feelsUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(feelsUsed),
      sourceDelta: sourceDelta == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDelta),
      humidity: humidity == null && nullToAbsent
          ? const Value.absent()
          : Value(humidity),
      windSpeed: windSpeed == null && nullToAbsent
          ? const Value.absent()
          : Value(windSpeed),
      windScale: windScale == null && nullToAbsent
          ? const Value.absent()
          : Value(windScale),
      precipProb: precipProb == null && nullToAbsent
          ? const Value.absent()
          : Value(precipProb),
      precipMm: precipMm == null && nullToAbsent
          ? const Value.absent()
          : Value(precipMm),
      uvIndex: uvIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(uvIndex),
      condCode: condCode == null && nullToAbsent
          ? const Value.absent()
          : Value(condCode),
      condText: condText == null && nullToAbsent
          ? const Value.absent()
          : Value(condText),
      hourlyJson: hourlyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(hourlyJson),
      rawJson: rawJson == null && nullToAbsent
          ? const Value.absent()
          : Value(rawJson),
      isStale: Value(isStale),
    );
  }

  factory WeatherSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeatherSnapshot(
      id: serializer.fromJson<int>(json['id']),
      cityId: serializer.fromJson<int>(json['cityId']),
      observedFor: serializer.fromJson<DateTime>(json['observedFor']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      source: $WeatherSnapshotsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      confidence: $WeatherSnapshotsTable.$converterconfidence.fromJson(
        serializer.fromJson<String>(json['confidence']),
      ),
      tempMin: serializer.fromJson<double?>(json['tempMin']),
      tempMax: serializer.fromJson<double?>(json['tempMax']),
      feelsRef: serializer.fromJson<double?>(json['feelsRef']),
      feelsQw: serializer.fromJson<double?>(json['feelsQw']),
      feelsUsed: serializer.fromJson<double?>(json['feelsUsed']),
      sourceDelta: serializer.fromJson<double?>(json['sourceDelta']),
      humidity: serializer.fromJson<double?>(json['humidity']),
      windSpeed: serializer.fromJson<double?>(json['windSpeed']),
      windScale: serializer.fromJson<int?>(json['windScale']),
      precipProb: serializer.fromJson<double?>(json['precipProb']),
      precipMm: serializer.fromJson<double?>(json['precipMm']),
      uvIndex: serializer.fromJson<double?>(json['uvIndex']),
      condCode: serializer.fromJson<String?>(json['condCode']),
      condText: serializer.fromJson<String?>(json['condText']),
      hourlyJson: serializer.fromJson<String?>(json['hourlyJson']),
      rawJson: serializer.fromJson<String?>(json['rawJson']),
      isStale: serializer.fromJson<bool>(json['isStale']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cityId': serializer.toJson<int>(cityId),
      'observedFor': serializer.toJson<DateTime>(observedFor),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'source': serializer.toJson<String>(
        $WeatherSnapshotsTable.$convertersource.toJson(source),
      ),
      'confidence': serializer.toJson<String>(
        $WeatherSnapshotsTable.$converterconfidence.toJson(confidence),
      ),
      'tempMin': serializer.toJson<double?>(tempMin),
      'tempMax': serializer.toJson<double?>(tempMax),
      'feelsRef': serializer.toJson<double?>(feelsRef),
      'feelsQw': serializer.toJson<double?>(feelsQw),
      'feelsUsed': serializer.toJson<double?>(feelsUsed),
      'sourceDelta': serializer.toJson<double?>(sourceDelta),
      'humidity': serializer.toJson<double?>(humidity),
      'windSpeed': serializer.toJson<double?>(windSpeed),
      'windScale': serializer.toJson<int?>(windScale),
      'precipProb': serializer.toJson<double?>(precipProb),
      'precipMm': serializer.toJson<double?>(precipMm),
      'uvIndex': serializer.toJson<double?>(uvIndex),
      'condCode': serializer.toJson<String?>(condCode),
      'condText': serializer.toJson<String?>(condText),
      'hourlyJson': serializer.toJson<String?>(hourlyJson),
      'rawJson': serializer.toJson<String?>(rawJson),
      'isStale': serializer.toJson<bool>(isStale),
    };
  }

  WeatherSnapshot copyWith({
    int? id,
    int? cityId,
    DateTime? observedFor,
    DateTime? fetchedAt,
    WeatherSource? source,
    Confidence? confidence,
    Value<double?> tempMin = const Value.absent(),
    Value<double?> tempMax = const Value.absent(),
    Value<double?> feelsRef = const Value.absent(),
    Value<double?> feelsQw = const Value.absent(),
    Value<double?> feelsUsed = const Value.absent(),
    Value<double?> sourceDelta = const Value.absent(),
    Value<double?> humidity = const Value.absent(),
    Value<double?> windSpeed = const Value.absent(),
    Value<int?> windScale = const Value.absent(),
    Value<double?> precipProb = const Value.absent(),
    Value<double?> precipMm = const Value.absent(),
    Value<double?> uvIndex = const Value.absent(),
    Value<String?> condCode = const Value.absent(),
    Value<String?> condText = const Value.absent(),
    Value<String?> hourlyJson = const Value.absent(),
    Value<String?> rawJson = const Value.absent(),
    bool? isStale,
  }) => WeatherSnapshot(
    id: id ?? this.id,
    cityId: cityId ?? this.cityId,
    observedFor: observedFor ?? this.observedFor,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    source: source ?? this.source,
    confidence: confidence ?? this.confidence,
    tempMin: tempMin.present ? tempMin.value : this.tempMin,
    tempMax: tempMax.present ? tempMax.value : this.tempMax,
    feelsRef: feelsRef.present ? feelsRef.value : this.feelsRef,
    feelsQw: feelsQw.present ? feelsQw.value : this.feelsQw,
    feelsUsed: feelsUsed.present ? feelsUsed.value : this.feelsUsed,
    sourceDelta: sourceDelta.present ? sourceDelta.value : this.sourceDelta,
    humidity: humidity.present ? humidity.value : this.humidity,
    windSpeed: windSpeed.present ? windSpeed.value : this.windSpeed,
    windScale: windScale.present ? windScale.value : this.windScale,
    precipProb: precipProb.present ? precipProb.value : this.precipProb,
    precipMm: precipMm.present ? precipMm.value : this.precipMm,
    uvIndex: uvIndex.present ? uvIndex.value : this.uvIndex,
    condCode: condCode.present ? condCode.value : this.condCode,
    condText: condText.present ? condText.value : this.condText,
    hourlyJson: hourlyJson.present ? hourlyJson.value : this.hourlyJson,
    rawJson: rawJson.present ? rawJson.value : this.rawJson,
    isStale: isStale ?? this.isStale,
  );
  WeatherSnapshot copyWithCompanion(WeatherSnapshotsCompanion data) {
    return WeatherSnapshot(
      id: data.id.present ? data.id.value : this.id,
      cityId: data.cityId.present ? data.cityId.value : this.cityId,
      observedFor: data.observedFor.present
          ? data.observedFor.value
          : this.observedFor,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      source: data.source.present ? data.source.value : this.source,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      tempMin: data.tempMin.present ? data.tempMin.value : this.tempMin,
      tempMax: data.tempMax.present ? data.tempMax.value : this.tempMax,
      feelsRef: data.feelsRef.present ? data.feelsRef.value : this.feelsRef,
      feelsQw: data.feelsQw.present ? data.feelsQw.value : this.feelsQw,
      feelsUsed: data.feelsUsed.present ? data.feelsUsed.value : this.feelsUsed,
      sourceDelta: data.sourceDelta.present
          ? data.sourceDelta.value
          : this.sourceDelta,
      humidity: data.humidity.present ? data.humidity.value : this.humidity,
      windSpeed: data.windSpeed.present ? data.windSpeed.value : this.windSpeed,
      windScale: data.windScale.present ? data.windScale.value : this.windScale,
      precipProb: data.precipProb.present
          ? data.precipProb.value
          : this.precipProb,
      precipMm: data.precipMm.present ? data.precipMm.value : this.precipMm,
      uvIndex: data.uvIndex.present ? data.uvIndex.value : this.uvIndex,
      condCode: data.condCode.present ? data.condCode.value : this.condCode,
      condText: data.condText.present ? data.condText.value : this.condText,
      hourlyJson: data.hourlyJson.present
          ? data.hourlyJson.value
          : this.hourlyJson,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
      isStale: data.isStale.present ? data.isStale.value : this.isStale,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeatherSnapshot(')
          ..write('id: $id, ')
          ..write('cityId: $cityId, ')
          ..write('observedFor: $observedFor, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('tempMin: $tempMin, ')
          ..write('tempMax: $tempMax, ')
          ..write('feelsRef: $feelsRef, ')
          ..write('feelsQw: $feelsQw, ')
          ..write('feelsUsed: $feelsUsed, ')
          ..write('sourceDelta: $sourceDelta, ')
          ..write('humidity: $humidity, ')
          ..write('windSpeed: $windSpeed, ')
          ..write('windScale: $windScale, ')
          ..write('precipProb: $precipProb, ')
          ..write('precipMm: $precipMm, ')
          ..write('uvIndex: $uvIndex, ')
          ..write('condCode: $condCode, ')
          ..write('condText: $condText, ')
          ..write('hourlyJson: $hourlyJson, ')
          ..write('rawJson: $rawJson, ')
          ..write('isStale: $isStale')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    cityId,
    observedFor,
    fetchedAt,
    source,
    confidence,
    tempMin,
    tempMax,
    feelsRef,
    feelsQw,
    feelsUsed,
    sourceDelta,
    humidity,
    windSpeed,
    windScale,
    precipProb,
    precipMm,
    uvIndex,
    condCode,
    condText,
    hourlyJson,
    rawJson,
    isStale,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeatherSnapshot &&
          other.id == this.id &&
          other.cityId == this.cityId &&
          other.observedFor == this.observedFor &&
          other.fetchedAt == this.fetchedAt &&
          other.source == this.source &&
          other.confidence == this.confidence &&
          other.tempMin == this.tempMin &&
          other.tempMax == this.tempMax &&
          other.feelsRef == this.feelsRef &&
          other.feelsQw == this.feelsQw &&
          other.feelsUsed == this.feelsUsed &&
          other.sourceDelta == this.sourceDelta &&
          other.humidity == this.humidity &&
          other.windSpeed == this.windSpeed &&
          other.windScale == this.windScale &&
          other.precipProb == this.precipProb &&
          other.precipMm == this.precipMm &&
          other.uvIndex == this.uvIndex &&
          other.condCode == this.condCode &&
          other.condText == this.condText &&
          other.hourlyJson == this.hourlyJson &&
          other.rawJson == this.rawJson &&
          other.isStale == this.isStale);
}

class WeatherSnapshotsCompanion extends UpdateCompanion<WeatherSnapshot> {
  final Value<int> id;
  final Value<int> cityId;
  final Value<DateTime> observedFor;
  final Value<DateTime> fetchedAt;
  final Value<WeatherSource> source;
  final Value<Confidence> confidence;
  final Value<double?> tempMin;
  final Value<double?> tempMax;
  final Value<double?> feelsRef;
  final Value<double?> feelsQw;
  final Value<double?> feelsUsed;
  final Value<double?> sourceDelta;
  final Value<double?> humidity;
  final Value<double?> windSpeed;
  final Value<int?> windScale;
  final Value<double?> precipProb;
  final Value<double?> precipMm;
  final Value<double?> uvIndex;
  final Value<String?> condCode;
  final Value<String?> condText;
  final Value<String?> hourlyJson;
  final Value<String?> rawJson;
  final Value<bool> isStale;
  const WeatherSnapshotsCompanion({
    this.id = const Value.absent(),
    this.cityId = const Value.absent(),
    this.observedFor = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.confidence = const Value.absent(),
    this.tempMin = const Value.absent(),
    this.tempMax = const Value.absent(),
    this.feelsRef = const Value.absent(),
    this.feelsQw = const Value.absent(),
    this.feelsUsed = const Value.absent(),
    this.sourceDelta = const Value.absent(),
    this.humidity = const Value.absent(),
    this.windSpeed = const Value.absent(),
    this.windScale = const Value.absent(),
    this.precipProb = const Value.absent(),
    this.precipMm = const Value.absent(),
    this.uvIndex = const Value.absent(),
    this.condCode = const Value.absent(),
    this.condText = const Value.absent(),
    this.hourlyJson = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.isStale = const Value.absent(),
  });
  WeatherSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required int cityId,
    required DateTime observedFor,
    required DateTime fetchedAt,
    required WeatherSource source,
    this.confidence = const Value.absent(),
    this.tempMin = const Value.absent(),
    this.tempMax = const Value.absent(),
    this.feelsRef = const Value.absent(),
    this.feelsQw = const Value.absent(),
    this.feelsUsed = const Value.absent(),
    this.sourceDelta = const Value.absent(),
    this.humidity = const Value.absent(),
    this.windSpeed = const Value.absent(),
    this.windScale = const Value.absent(),
    this.precipProb = const Value.absent(),
    this.precipMm = const Value.absent(),
    this.uvIndex = const Value.absent(),
    this.condCode = const Value.absent(),
    this.condText = const Value.absent(),
    this.hourlyJson = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.isStale = const Value.absent(),
  }) : cityId = Value(cityId),
       observedFor = Value(observedFor),
       fetchedAt = Value(fetchedAt),
       source = Value(source);
  static Insertable<WeatherSnapshot> custom({
    Expression<int>? id,
    Expression<int>? cityId,
    Expression<DateTime>? observedFor,
    Expression<DateTime>? fetchedAt,
    Expression<String>? source,
    Expression<String>? confidence,
    Expression<double>? tempMin,
    Expression<double>? tempMax,
    Expression<double>? feelsRef,
    Expression<double>? feelsQw,
    Expression<double>? feelsUsed,
    Expression<double>? sourceDelta,
    Expression<double>? humidity,
    Expression<double>? windSpeed,
    Expression<int>? windScale,
    Expression<double>? precipProb,
    Expression<double>? precipMm,
    Expression<double>? uvIndex,
    Expression<String>? condCode,
    Expression<String>? condText,
    Expression<String>? hourlyJson,
    Expression<String>? rawJson,
    Expression<bool>? isStale,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cityId != null) 'city_id': cityId,
      if (observedFor != null) 'observed_for': observedFor,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (source != null) 'source': source,
      if (confidence != null) 'confidence': confidence,
      if (tempMin != null) 'temp_min': tempMin,
      if (tempMax != null) 'temp_max': tempMax,
      if (feelsRef != null) 'feels_ref': feelsRef,
      if (feelsQw != null) 'feels_qw': feelsQw,
      if (feelsUsed != null) 'feels_used': feelsUsed,
      if (sourceDelta != null) 'source_delta': sourceDelta,
      if (humidity != null) 'humidity': humidity,
      if (windSpeed != null) 'wind_speed': windSpeed,
      if (windScale != null) 'wind_scale': windScale,
      if (precipProb != null) 'precip_prob': precipProb,
      if (precipMm != null) 'precip_mm': precipMm,
      if (uvIndex != null) 'uv_index': uvIndex,
      if (condCode != null) 'cond_code': condCode,
      if (condText != null) 'cond_text': condText,
      if (hourlyJson != null) 'hourly_json': hourlyJson,
      if (rawJson != null) 'raw_json': rawJson,
      if (isStale != null) 'is_stale': isStale,
    });
  }

  WeatherSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<int>? cityId,
    Value<DateTime>? observedFor,
    Value<DateTime>? fetchedAt,
    Value<WeatherSource>? source,
    Value<Confidence>? confidence,
    Value<double?>? tempMin,
    Value<double?>? tempMax,
    Value<double?>? feelsRef,
    Value<double?>? feelsQw,
    Value<double?>? feelsUsed,
    Value<double?>? sourceDelta,
    Value<double?>? humidity,
    Value<double?>? windSpeed,
    Value<int?>? windScale,
    Value<double?>? precipProb,
    Value<double?>? precipMm,
    Value<double?>? uvIndex,
    Value<String?>? condCode,
    Value<String?>? condText,
    Value<String?>? hourlyJson,
    Value<String?>? rawJson,
    Value<bool>? isStale,
  }) {
    return WeatherSnapshotsCompanion(
      id: id ?? this.id,
      cityId: cityId ?? this.cityId,
      observedFor: observedFor ?? this.observedFor,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      feelsRef: feelsRef ?? this.feelsRef,
      feelsQw: feelsQw ?? this.feelsQw,
      feelsUsed: feelsUsed ?? this.feelsUsed,
      sourceDelta: sourceDelta ?? this.sourceDelta,
      humidity: humidity ?? this.humidity,
      windSpeed: windSpeed ?? this.windSpeed,
      windScale: windScale ?? this.windScale,
      precipProb: precipProb ?? this.precipProb,
      precipMm: precipMm ?? this.precipMm,
      uvIndex: uvIndex ?? this.uvIndex,
      condCode: condCode ?? this.condCode,
      condText: condText ?? this.condText,
      hourlyJson: hourlyJson ?? this.hourlyJson,
      rawJson: rawJson ?? this.rawJson,
      isStale: isStale ?? this.isStale,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cityId.present) {
      map['city_id'] = Variable<int>(cityId.value);
    }
    if (observedFor.present) {
      map['observed_for'] = Variable<DateTime>(observedFor.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $WeatherSnapshotsTable.$convertersource.toSql(source.value),
      );
    }
    if (confidence.present) {
      map['confidence'] = Variable<String>(
        $WeatherSnapshotsTable.$converterconfidence.toSql(confidence.value),
      );
    }
    if (tempMin.present) {
      map['temp_min'] = Variable<double>(tempMin.value);
    }
    if (tempMax.present) {
      map['temp_max'] = Variable<double>(tempMax.value);
    }
    if (feelsRef.present) {
      map['feels_ref'] = Variable<double>(feelsRef.value);
    }
    if (feelsQw.present) {
      map['feels_qw'] = Variable<double>(feelsQw.value);
    }
    if (feelsUsed.present) {
      map['feels_used'] = Variable<double>(feelsUsed.value);
    }
    if (sourceDelta.present) {
      map['source_delta'] = Variable<double>(sourceDelta.value);
    }
    if (humidity.present) {
      map['humidity'] = Variable<double>(humidity.value);
    }
    if (windSpeed.present) {
      map['wind_speed'] = Variable<double>(windSpeed.value);
    }
    if (windScale.present) {
      map['wind_scale'] = Variable<int>(windScale.value);
    }
    if (precipProb.present) {
      map['precip_prob'] = Variable<double>(precipProb.value);
    }
    if (precipMm.present) {
      map['precip_mm'] = Variable<double>(precipMm.value);
    }
    if (uvIndex.present) {
      map['uv_index'] = Variable<double>(uvIndex.value);
    }
    if (condCode.present) {
      map['cond_code'] = Variable<String>(condCode.value);
    }
    if (condText.present) {
      map['cond_text'] = Variable<String>(condText.value);
    }
    if (hourlyJson.present) {
      map['hourly_json'] = Variable<String>(hourlyJson.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (isStale.present) {
      map['is_stale'] = Variable<bool>(isStale.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeatherSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('cityId: $cityId, ')
          ..write('observedFor: $observedFor, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('tempMin: $tempMin, ')
          ..write('tempMax: $tempMax, ')
          ..write('feelsRef: $feelsRef, ')
          ..write('feelsQw: $feelsQw, ')
          ..write('feelsUsed: $feelsUsed, ')
          ..write('sourceDelta: $sourceDelta, ')
          ..write('humidity: $humidity, ')
          ..write('windSpeed: $windSpeed, ')
          ..write('windScale: $windScale, ')
          ..write('precipProb: $precipProb, ')
          ..write('precipMm: $precipMm, ')
          ..write('uvIndex: $uvIndex, ')
          ..write('condCode: $condCode, ')
          ..write('condText: $condText, ')
          ..write('hourlyJson: $hourlyJson, ')
          ..write('rawJson: $rawJson, ')
          ..write('isStale: $isStale')
          ..write(')'))
        .toString();
  }
}

class $OutfitsTable extends Outfits with TableInfo<$OutfitsTable, Outfit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutfitsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _briefDateMeta = const VerificationMeta(
    'briefDate',
  );
  @override
  late final GeneratedColumn<String> briefDate = GeneratedColumn<String>(
    'brief_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityIdMeta = const VerificationMeta('cityId');
  @override
  late final GeneratedColumn<int> cityId = GeneratedColumn<int>(
    'city_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cities (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _cityNameMeta = const VerificationMeta(
    'cityName',
  );
  @override
  late final GeneratedColumn<String> cityName = GeneratedColumn<String>(
    'city_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weatherIdMeta = const VerificationMeta(
    'weatherId',
  );
  @override
  late final GeneratedColumn<int> weatherId = GeneratedColumn<int>(
    'weather_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES weather_snapshots (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _rNeedMeta = const VerificationMeta('rNeed');
  @override
  late final GeneratedColumn<double> rNeed = GeneratedColumn<double>(
    'r_need',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rWearMeta = const VerificationMeta('rWear');
  @override
  late final GeneratedColumn<double> rWear = GeneratedColumn<double>(
    'r_wear',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _misfitMeta = const VerificationMeta('misfit');
  @override
  late final GeneratedColumn<double> misfit = GeneratedColumn<double>(
    'misfit',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<double> score = GeneratedColumn<double>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonJsonMeta = const VerificationMeta(
    'reasonJson',
  );
  @override
  late final GeneratedColumn<String> reasonJson = GeneratedColumn<String>(
    'reason_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Feedback?, String> feedback =
      GeneratedColumn<String>(
        'feedback',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Feedback?>($OutfitsTable.$converterfeedbackn);
  static const VerificationMeta _feedbackSeverityMeta = const VerificationMeta(
    'feedbackSeverity',
  );
  @override
  late final GeneratedColumn<int> feedbackSeverity = GeneratedColumn<int>(
    'feedback_severity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _feedbackAtMeta = const VerificationMeta(
    'feedbackAt',
  );
  @override
  late final GeneratedColumn<DateTime> feedbackAt = GeneratedColumn<DateTime>(
    'feedback_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isManualMeta = const VerificationMeta(
    'isManual',
  );
  @override
  late final GeneratedColumn<bool> isManual = GeneratedColumn<bool>(
    'is_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_manual" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _confirmedMeta = const VerificationMeta(
    'confirmed',
  );
  @override
  late final GeneratedColumn<bool> confirmed = GeneratedColumn<bool>(
    'confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirmed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _algoVersionMeta = const VerificationMeta(
    'algoVersion',
  );
  @override
  late final GeneratedColumn<String> algoVersion = GeneratedColumn<String>(
    'algo_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('v1'),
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
    briefDate,
    cityId,
    cityName,
    weatherId,
    rNeed,
    rWear,
    misfit,
    score,
    reasonJson,
    feedback,
    feedbackSeverity,
    feedbackAt,
    isManual,
    confirmed,
    algoVersion,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outfits';
  @override
  VerificationContext validateIntegrity(
    Insertable<Outfit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('brief_date')) {
      context.handle(
        _briefDateMeta,
        briefDate.isAcceptableOrUnknown(data['brief_date']!, _briefDateMeta),
      );
    } else if (isInserting) {
      context.missing(_briefDateMeta);
    }
    if (data.containsKey('city_id')) {
      context.handle(
        _cityIdMeta,
        cityId.isAcceptableOrUnknown(data['city_id']!, _cityIdMeta),
      );
    }
    if (data.containsKey('city_name')) {
      context.handle(
        _cityNameMeta,
        cityName.isAcceptableOrUnknown(data['city_name']!, _cityNameMeta),
      );
    } else if (isInserting) {
      context.missing(_cityNameMeta);
    }
    if (data.containsKey('weather_id')) {
      context.handle(
        _weatherIdMeta,
        weatherId.isAcceptableOrUnknown(data['weather_id']!, _weatherIdMeta),
      );
    }
    if (data.containsKey('r_need')) {
      context.handle(
        _rNeedMeta,
        rNeed.isAcceptableOrUnknown(data['r_need']!, _rNeedMeta),
      );
    } else if (isInserting) {
      context.missing(_rNeedMeta);
    }
    if (data.containsKey('r_wear')) {
      context.handle(
        _rWearMeta,
        rWear.isAcceptableOrUnknown(data['r_wear']!, _rWearMeta),
      );
    } else if (isInserting) {
      context.missing(_rWearMeta);
    }
    if (data.containsKey('misfit')) {
      context.handle(
        _misfitMeta,
        misfit.isAcceptableOrUnknown(data['misfit']!, _misfitMeta),
      );
    } else if (isInserting) {
      context.missing(_misfitMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('reason_json')) {
      context.handle(
        _reasonJsonMeta,
        reasonJson.isAcceptableOrUnknown(data['reason_json']!, _reasonJsonMeta),
      );
    }
    if (data.containsKey('feedback_severity')) {
      context.handle(
        _feedbackSeverityMeta,
        feedbackSeverity.isAcceptableOrUnknown(
          data['feedback_severity']!,
          _feedbackSeverityMeta,
        ),
      );
    }
    if (data.containsKey('feedback_at')) {
      context.handle(
        _feedbackAtMeta,
        feedbackAt.isAcceptableOrUnknown(data['feedback_at']!, _feedbackAtMeta),
      );
    }
    if (data.containsKey('is_manual')) {
      context.handle(
        _isManualMeta,
        isManual.isAcceptableOrUnknown(data['is_manual']!, _isManualMeta),
      );
    }
    if (data.containsKey('confirmed')) {
      context.handle(
        _confirmedMeta,
        confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta),
      );
    }
    if (data.containsKey('algo_version')) {
      context.handle(
        _algoVersionMeta,
        algoVersion.isAcceptableOrUnknown(
          data['algo_version']!,
          _algoVersionMeta,
        ),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {briefDate},
  ];
  @override
  Outfit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Outfit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      briefDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brief_date'],
      )!,
      cityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}city_id'],
      ),
      cityName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_name'],
      )!,
      weatherId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weather_id'],
      ),
      rNeed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}r_need'],
      )!,
      rWear: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}r_wear'],
      )!,
      misfit: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}misfit'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}score'],
      )!,
      reasonJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_json'],
      ),
      feedback: $OutfitsTable.$converterfeedbackn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}feedback'],
        ),
      ),
      feedbackSeverity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feedback_severity'],
      )!,
      feedbackAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}feedback_at'],
      ),
      isManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_manual'],
      )!,
      confirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirmed'],
      )!,
      algoVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algo_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OutfitsTable createAlias(String alias) {
    return $OutfitsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Feedback, String, String> $converterfeedback =
      const EnumNameConverter<Feedback>(Feedback.values);
  static JsonTypeConverter2<Feedback?, String?, String?> $converterfeedbackn =
      JsonTypeConverter2.asNullable($converterfeedback);
}

class Outfit extends DataClass implements Insertable<Outfit> {
  final int id;

  /// 'YYYY-MM-DD'，用文本便于去重与按日查询
  final String briefDate;
  final int? cityId;
  final String cityName;
  final int? weatherId;

  /// 需求热阻与供给热阻，是算法唯一可断言的数值链
  final double rNeed;
  final double rWear;
  final double misfit;
  final double score;

  /// 命中/否决了哪些约束、各项得分、被哪个分箱偏移修正过
  final String? reasonJson;
  final Feedback? feedback;
  final int feedbackSeverity;
  final DateTime? feedbackAt;
  final bool isManual;
  final bool confirmed;
  final String algoVersion;
  final DateTime createdAt;
  const Outfit({
    required this.id,
    required this.briefDate,
    this.cityId,
    required this.cityName,
    this.weatherId,
    required this.rNeed,
    required this.rWear,
    required this.misfit,
    required this.score,
    this.reasonJson,
    this.feedback,
    required this.feedbackSeverity,
    this.feedbackAt,
    required this.isManual,
    required this.confirmed,
    required this.algoVersion,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['brief_date'] = Variable<String>(briefDate);
    if (!nullToAbsent || cityId != null) {
      map['city_id'] = Variable<int>(cityId);
    }
    map['city_name'] = Variable<String>(cityName);
    if (!nullToAbsent || weatherId != null) {
      map['weather_id'] = Variable<int>(weatherId);
    }
    map['r_need'] = Variable<double>(rNeed);
    map['r_wear'] = Variable<double>(rWear);
    map['misfit'] = Variable<double>(misfit);
    map['score'] = Variable<double>(score);
    if (!nullToAbsent || reasonJson != null) {
      map['reason_json'] = Variable<String>(reasonJson);
    }
    if (!nullToAbsent || feedback != null) {
      map['feedback'] = Variable<String>(
        $OutfitsTable.$converterfeedbackn.toSql(feedback),
      );
    }
    map['feedback_severity'] = Variable<int>(feedbackSeverity);
    if (!nullToAbsent || feedbackAt != null) {
      map['feedback_at'] = Variable<DateTime>(feedbackAt);
    }
    map['is_manual'] = Variable<bool>(isManual);
    map['confirmed'] = Variable<bool>(confirmed);
    map['algo_version'] = Variable<String>(algoVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OutfitsCompanion toCompanion(bool nullToAbsent) {
    return OutfitsCompanion(
      id: Value(id),
      briefDate: Value(briefDate),
      cityId: cityId == null && nullToAbsent
          ? const Value.absent()
          : Value(cityId),
      cityName: Value(cityName),
      weatherId: weatherId == null && nullToAbsent
          ? const Value.absent()
          : Value(weatherId),
      rNeed: Value(rNeed),
      rWear: Value(rWear),
      misfit: Value(misfit),
      score: Value(score),
      reasonJson: reasonJson == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonJson),
      feedback: feedback == null && nullToAbsent
          ? const Value.absent()
          : Value(feedback),
      feedbackSeverity: Value(feedbackSeverity),
      feedbackAt: feedbackAt == null && nullToAbsent
          ? const Value.absent()
          : Value(feedbackAt),
      isManual: Value(isManual),
      confirmed: Value(confirmed),
      algoVersion: Value(algoVersion),
      createdAt: Value(createdAt),
    );
  }

  factory Outfit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Outfit(
      id: serializer.fromJson<int>(json['id']),
      briefDate: serializer.fromJson<String>(json['briefDate']),
      cityId: serializer.fromJson<int?>(json['cityId']),
      cityName: serializer.fromJson<String>(json['cityName']),
      weatherId: serializer.fromJson<int?>(json['weatherId']),
      rNeed: serializer.fromJson<double>(json['rNeed']),
      rWear: serializer.fromJson<double>(json['rWear']),
      misfit: serializer.fromJson<double>(json['misfit']),
      score: serializer.fromJson<double>(json['score']),
      reasonJson: serializer.fromJson<String?>(json['reasonJson']),
      feedback: $OutfitsTable.$converterfeedbackn.fromJson(
        serializer.fromJson<String?>(json['feedback']),
      ),
      feedbackSeverity: serializer.fromJson<int>(json['feedbackSeverity']),
      feedbackAt: serializer.fromJson<DateTime?>(json['feedbackAt']),
      isManual: serializer.fromJson<bool>(json['isManual']),
      confirmed: serializer.fromJson<bool>(json['confirmed']),
      algoVersion: serializer.fromJson<String>(json['algoVersion']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'briefDate': serializer.toJson<String>(briefDate),
      'cityId': serializer.toJson<int?>(cityId),
      'cityName': serializer.toJson<String>(cityName),
      'weatherId': serializer.toJson<int?>(weatherId),
      'rNeed': serializer.toJson<double>(rNeed),
      'rWear': serializer.toJson<double>(rWear),
      'misfit': serializer.toJson<double>(misfit),
      'score': serializer.toJson<double>(score),
      'reasonJson': serializer.toJson<String?>(reasonJson),
      'feedback': serializer.toJson<String?>(
        $OutfitsTable.$converterfeedbackn.toJson(feedback),
      ),
      'feedbackSeverity': serializer.toJson<int>(feedbackSeverity),
      'feedbackAt': serializer.toJson<DateTime?>(feedbackAt),
      'isManual': serializer.toJson<bool>(isManual),
      'confirmed': serializer.toJson<bool>(confirmed),
      'algoVersion': serializer.toJson<String>(algoVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Outfit copyWith({
    int? id,
    String? briefDate,
    Value<int?> cityId = const Value.absent(),
    String? cityName,
    Value<int?> weatherId = const Value.absent(),
    double? rNeed,
    double? rWear,
    double? misfit,
    double? score,
    Value<String?> reasonJson = const Value.absent(),
    Value<Feedback?> feedback = const Value.absent(),
    int? feedbackSeverity,
    Value<DateTime?> feedbackAt = const Value.absent(),
    bool? isManual,
    bool? confirmed,
    String? algoVersion,
    DateTime? createdAt,
  }) => Outfit(
    id: id ?? this.id,
    briefDate: briefDate ?? this.briefDate,
    cityId: cityId.present ? cityId.value : this.cityId,
    cityName: cityName ?? this.cityName,
    weatherId: weatherId.present ? weatherId.value : this.weatherId,
    rNeed: rNeed ?? this.rNeed,
    rWear: rWear ?? this.rWear,
    misfit: misfit ?? this.misfit,
    score: score ?? this.score,
    reasonJson: reasonJson.present ? reasonJson.value : this.reasonJson,
    feedback: feedback.present ? feedback.value : this.feedback,
    feedbackSeverity: feedbackSeverity ?? this.feedbackSeverity,
    feedbackAt: feedbackAt.present ? feedbackAt.value : this.feedbackAt,
    isManual: isManual ?? this.isManual,
    confirmed: confirmed ?? this.confirmed,
    algoVersion: algoVersion ?? this.algoVersion,
    createdAt: createdAt ?? this.createdAt,
  );
  Outfit copyWithCompanion(OutfitsCompanion data) {
    return Outfit(
      id: data.id.present ? data.id.value : this.id,
      briefDate: data.briefDate.present ? data.briefDate.value : this.briefDate,
      cityId: data.cityId.present ? data.cityId.value : this.cityId,
      cityName: data.cityName.present ? data.cityName.value : this.cityName,
      weatherId: data.weatherId.present ? data.weatherId.value : this.weatherId,
      rNeed: data.rNeed.present ? data.rNeed.value : this.rNeed,
      rWear: data.rWear.present ? data.rWear.value : this.rWear,
      misfit: data.misfit.present ? data.misfit.value : this.misfit,
      score: data.score.present ? data.score.value : this.score,
      reasonJson: data.reasonJson.present
          ? data.reasonJson.value
          : this.reasonJson,
      feedback: data.feedback.present ? data.feedback.value : this.feedback,
      feedbackSeverity: data.feedbackSeverity.present
          ? data.feedbackSeverity.value
          : this.feedbackSeverity,
      feedbackAt: data.feedbackAt.present
          ? data.feedbackAt.value
          : this.feedbackAt,
      isManual: data.isManual.present ? data.isManual.value : this.isManual,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
      algoVersion: data.algoVersion.present
          ? data.algoVersion.value
          : this.algoVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Outfit(')
          ..write('id: $id, ')
          ..write('briefDate: $briefDate, ')
          ..write('cityId: $cityId, ')
          ..write('cityName: $cityName, ')
          ..write('weatherId: $weatherId, ')
          ..write('rNeed: $rNeed, ')
          ..write('rWear: $rWear, ')
          ..write('misfit: $misfit, ')
          ..write('score: $score, ')
          ..write('reasonJson: $reasonJson, ')
          ..write('feedback: $feedback, ')
          ..write('feedbackSeverity: $feedbackSeverity, ')
          ..write('feedbackAt: $feedbackAt, ')
          ..write('isManual: $isManual, ')
          ..write('confirmed: $confirmed, ')
          ..write('algoVersion: $algoVersion, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    briefDate,
    cityId,
    cityName,
    weatherId,
    rNeed,
    rWear,
    misfit,
    score,
    reasonJson,
    feedback,
    feedbackSeverity,
    feedbackAt,
    isManual,
    confirmed,
    algoVersion,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Outfit &&
          other.id == this.id &&
          other.briefDate == this.briefDate &&
          other.cityId == this.cityId &&
          other.cityName == this.cityName &&
          other.weatherId == this.weatherId &&
          other.rNeed == this.rNeed &&
          other.rWear == this.rWear &&
          other.misfit == this.misfit &&
          other.score == this.score &&
          other.reasonJson == this.reasonJson &&
          other.feedback == this.feedback &&
          other.feedbackSeverity == this.feedbackSeverity &&
          other.feedbackAt == this.feedbackAt &&
          other.isManual == this.isManual &&
          other.confirmed == this.confirmed &&
          other.algoVersion == this.algoVersion &&
          other.createdAt == this.createdAt);
}

class OutfitsCompanion extends UpdateCompanion<Outfit> {
  final Value<int> id;
  final Value<String> briefDate;
  final Value<int?> cityId;
  final Value<String> cityName;
  final Value<int?> weatherId;
  final Value<double> rNeed;
  final Value<double> rWear;
  final Value<double> misfit;
  final Value<double> score;
  final Value<String?> reasonJson;
  final Value<Feedback?> feedback;
  final Value<int> feedbackSeverity;
  final Value<DateTime?> feedbackAt;
  final Value<bool> isManual;
  final Value<bool> confirmed;
  final Value<String> algoVersion;
  final Value<DateTime> createdAt;
  const OutfitsCompanion({
    this.id = const Value.absent(),
    this.briefDate = const Value.absent(),
    this.cityId = const Value.absent(),
    this.cityName = const Value.absent(),
    this.weatherId = const Value.absent(),
    this.rNeed = const Value.absent(),
    this.rWear = const Value.absent(),
    this.misfit = const Value.absent(),
    this.score = const Value.absent(),
    this.reasonJson = const Value.absent(),
    this.feedback = const Value.absent(),
    this.feedbackSeverity = const Value.absent(),
    this.feedbackAt = const Value.absent(),
    this.isManual = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.algoVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  OutfitsCompanion.insert({
    this.id = const Value.absent(),
    required String briefDate,
    this.cityId = const Value.absent(),
    required String cityName,
    this.weatherId = const Value.absent(),
    required double rNeed,
    required double rWear,
    required double misfit,
    required double score,
    this.reasonJson = const Value.absent(),
    this.feedback = const Value.absent(),
    this.feedbackSeverity = const Value.absent(),
    this.feedbackAt = const Value.absent(),
    this.isManual = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.algoVersion = const Value.absent(),
    required DateTime createdAt,
  }) : briefDate = Value(briefDate),
       cityName = Value(cityName),
       rNeed = Value(rNeed),
       rWear = Value(rWear),
       misfit = Value(misfit),
       score = Value(score),
       createdAt = Value(createdAt);
  static Insertable<Outfit> custom({
    Expression<int>? id,
    Expression<String>? briefDate,
    Expression<int>? cityId,
    Expression<String>? cityName,
    Expression<int>? weatherId,
    Expression<double>? rNeed,
    Expression<double>? rWear,
    Expression<double>? misfit,
    Expression<double>? score,
    Expression<String>? reasonJson,
    Expression<String>? feedback,
    Expression<int>? feedbackSeverity,
    Expression<DateTime>? feedbackAt,
    Expression<bool>? isManual,
    Expression<bool>? confirmed,
    Expression<String>? algoVersion,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (briefDate != null) 'brief_date': briefDate,
      if (cityId != null) 'city_id': cityId,
      if (cityName != null) 'city_name': cityName,
      if (weatherId != null) 'weather_id': weatherId,
      if (rNeed != null) 'r_need': rNeed,
      if (rWear != null) 'r_wear': rWear,
      if (misfit != null) 'misfit': misfit,
      if (score != null) 'score': score,
      if (reasonJson != null) 'reason_json': reasonJson,
      if (feedback != null) 'feedback': feedback,
      if (feedbackSeverity != null) 'feedback_severity': feedbackSeverity,
      if (feedbackAt != null) 'feedback_at': feedbackAt,
      if (isManual != null) 'is_manual': isManual,
      if (confirmed != null) 'confirmed': confirmed,
      if (algoVersion != null) 'algo_version': algoVersion,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  OutfitsCompanion copyWith({
    Value<int>? id,
    Value<String>? briefDate,
    Value<int?>? cityId,
    Value<String>? cityName,
    Value<int?>? weatherId,
    Value<double>? rNeed,
    Value<double>? rWear,
    Value<double>? misfit,
    Value<double>? score,
    Value<String?>? reasonJson,
    Value<Feedback?>? feedback,
    Value<int>? feedbackSeverity,
    Value<DateTime?>? feedbackAt,
    Value<bool>? isManual,
    Value<bool>? confirmed,
    Value<String>? algoVersion,
    Value<DateTime>? createdAt,
  }) {
    return OutfitsCompanion(
      id: id ?? this.id,
      briefDate: briefDate ?? this.briefDate,
      cityId: cityId ?? this.cityId,
      cityName: cityName ?? this.cityName,
      weatherId: weatherId ?? this.weatherId,
      rNeed: rNeed ?? this.rNeed,
      rWear: rWear ?? this.rWear,
      misfit: misfit ?? this.misfit,
      score: score ?? this.score,
      reasonJson: reasonJson ?? this.reasonJson,
      feedback: feedback ?? this.feedback,
      feedbackSeverity: feedbackSeverity ?? this.feedbackSeverity,
      feedbackAt: feedbackAt ?? this.feedbackAt,
      isManual: isManual ?? this.isManual,
      confirmed: confirmed ?? this.confirmed,
      algoVersion: algoVersion ?? this.algoVersion,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (briefDate.present) {
      map['brief_date'] = Variable<String>(briefDate.value);
    }
    if (cityId.present) {
      map['city_id'] = Variable<int>(cityId.value);
    }
    if (cityName.present) {
      map['city_name'] = Variable<String>(cityName.value);
    }
    if (weatherId.present) {
      map['weather_id'] = Variable<int>(weatherId.value);
    }
    if (rNeed.present) {
      map['r_need'] = Variable<double>(rNeed.value);
    }
    if (rWear.present) {
      map['r_wear'] = Variable<double>(rWear.value);
    }
    if (misfit.present) {
      map['misfit'] = Variable<double>(misfit.value);
    }
    if (score.present) {
      map['score'] = Variable<double>(score.value);
    }
    if (reasonJson.present) {
      map['reason_json'] = Variable<String>(reasonJson.value);
    }
    if (feedback.present) {
      map['feedback'] = Variable<String>(
        $OutfitsTable.$converterfeedbackn.toSql(feedback.value),
      );
    }
    if (feedbackSeverity.present) {
      map['feedback_severity'] = Variable<int>(feedbackSeverity.value);
    }
    if (feedbackAt.present) {
      map['feedback_at'] = Variable<DateTime>(feedbackAt.value);
    }
    if (isManual.present) {
      map['is_manual'] = Variable<bool>(isManual.value);
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<bool>(confirmed.value);
    }
    if (algoVersion.present) {
      map['algo_version'] = Variable<String>(algoVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutfitsCompanion(')
          ..write('id: $id, ')
          ..write('briefDate: $briefDate, ')
          ..write('cityId: $cityId, ')
          ..write('cityName: $cityName, ')
          ..write('weatherId: $weatherId, ')
          ..write('rNeed: $rNeed, ')
          ..write('rWear: $rWear, ')
          ..write('misfit: $misfit, ')
          ..write('score: $score, ')
          ..write('reasonJson: $reasonJson, ')
          ..write('feedback: $feedback, ')
          ..write('feedbackSeverity: $feedbackSeverity, ')
          ..write('feedbackAt: $feedbackAt, ')
          ..write('isManual: $isManual, ')
          ..write('confirmed: $confirmed, ')
          ..write('algoVersion: $algoVersion, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $OutfitItemsTable extends OutfitItems
    with TableInfo<$OutfitItemsTable, OutfitItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutfitItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _outfitIdMeta = const VerificationMeta(
    'outfitId',
  );
  @override
  late final GeneratedColumn<int> outfitId = GeneratedColumn<int>(
    'outfit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES outfits (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClothingSlot, String> slot =
      GeneratedColumn<String>(
        'slot',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ClothingSlot>($OutfitItemsTable.$converterslot);
  static const VerificationMeta _layerMeta = const VerificationMeta('layer');
  @override
  late final GeneratedColumn<int> layer = GeneratedColumn<int>(
    'layer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _clothingIdMeta = const VerificationMeta(
    'clothingId',
  );
  @override
  late final GeneratedColumn<int> clothingId = GeneratedColumn<int>(
    'clothing_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES clothings (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _nameSnapshotMeta = const VerificationMeta(
    'nameSnapshot',
  );
  @override
  late final GeneratedColumn<String> nameSnapshot = GeneratedColumn<String>(
    'name_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _warmthSnapshotMeta = const VerificationMeta(
    'warmthSnapshot',
  );
  @override
  late final GeneratedColumn<int> warmthSnapshot = GeneratedColumn<int>(
    'warmth_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rSnapshotMeta = const VerificationMeta(
    'rSnapshot',
  );
  @override
  late final GeneratedColumn<double> rSnapshot = GeneratedColumn<double>(
    'r_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageSnapshotMeta = const VerificationMeta(
    'imageSnapshot',
  );
  @override
  late final GeneratedColumn<String> imageSnapshot = GeneratedColumn<String>(
    'image_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonJsonMeta = const VerificationMeta(
    'reasonJson',
  );
  @override
  late final GeneratedColumn<String> reasonJson = GeneratedColumn<String>(
    'reason_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    outfitId,
    slot,
    layer,
    clothingId,
    nameSnapshot,
    warmthSnapshot,
    rSnapshot,
    imageSnapshot,
    reasonJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outfit_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutfitItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('outfit_id')) {
      context.handle(
        _outfitIdMeta,
        outfitId.isAcceptableOrUnknown(data['outfit_id']!, _outfitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outfitIdMeta);
    }
    if (data.containsKey('layer')) {
      context.handle(
        _layerMeta,
        layer.isAcceptableOrUnknown(data['layer']!, _layerMeta),
      );
    }
    if (data.containsKey('clothing_id')) {
      context.handle(
        _clothingIdMeta,
        clothingId.isAcceptableOrUnknown(data['clothing_id']!, _clothingIdMeta),
      );
    }
    if (data.containsKey('name_snapshot')) {
      context.handle(
        _nameSnapshotMeta,
        nameSnapshot.isAcceptableOrUnknown(
          data['name_snapshot']!,
          _nameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nameSnapshotMeta);
    }
    if (data.containsKey('warmth_snapshot')) {
      context.handle(
        _warmthSnapshotMeta,
        warmthSnapshot.isAcceptableOrUnknown(
          data['warmth_snapshot']!,
          _warmthSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_warmthSnapshotMeta);
    }
    if (data.containsKey('r_snapshot')) {
      context.handle(
        _rSnapshotMeta,
        rSnapshot.isAcceptableOrUnknown(data['r_snapshot']!, _rSnapshotMeta),
      );
    }
    if (data.containsKey('image_snapshot')) {
      context.handle(
        _imageSnapshotMeta,
        imageSnapshot.isAcceptableOrUnknown(
          data['image_snapshot']!,
          _imageSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('reason_json')) {
      context.handle(
        _reasonJsonMeta,
        reasonJson.isAcceptableOrUnknown(data['reason_json']!, _reasonJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {outfitId, slot, layer};
  @override
  OutfitItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutfitItem(
      outfitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}outfit_id'],
      )!,
      slot: $OutfitItemsTable.$converterslot.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}slot'],
        )!,
      ),
      layer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}layer'],
      )!,
      clothingId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}clothing_id'],
      ),
      nameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_snapshot'],
      )!,
      warmthSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}warmth_snapshot'],
      )!,
      rSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}r_snapshot'],
      ),
      imageSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_snapshot'],
      ),
      reasonJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_json'],
      ),
    );
  }

  @override
  $OutfitItemsTable createAlias(String alias) {
    return $OutfitItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClothingSlot, String, String> $converterslot =
      const EnumNameConverter<ClothingSlot>(ClothingSlot.values);
}

class OutfitItem extends DataClass implements Insertable<OutfitItem> {
  final int outfitId;
  final ClothingSlot slot;
  final int layer;
  final int? clothingId;
  final String nameSnapshot;
  final int warmthSnapshot;
  final double? rSnapshot;
  final String? imageSnapshot;
  final String? reasonJson;
  const OutfitItem({
    required this.outfitId,
    required this.slot,
    required this.layer,
    this.clothingId,
    required this.nameSnapshot,
    required this.warmthSnapshot,
    this.rSnapshot,
    this.imageSnapshot,
    this.reasonJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['outfit_id'] = Variable<int>(outfitId);
    {
      map['slot'] = Variable<String>(
        $OutfitItemsTable.$converterslot.toSql(slot),
      );
    }
    map['layer'] = Variable<int>(layer);
    if (!nullToAbsent || clothingId != null) {
      map['clothing_id'] = Variable<int>(clothingId);
    }
    map['name_snapshot'] = Variable<String>(nameSnapshot);
    map['warmth_snapshot'] = Variable<int>(warmthSnapshot);
    if (!nullToAbsent || rSnapshot != null) {
      map['r_snapshot'] = Variable<double>(rSnapshot);
    }
    if (!nullToAbsent || imageSnapshot != null) {
      map['image_snapshot'] = Variable<String>(imageSnapshot);
    }
    if (!nullToAbsent || reasonJson != null) {
      map['reason_json'] = Variable<String>(reasonJson);
    }
    return map;
  }

  OutfitItemsCompanion toCompanion(bool nullToAbsent) {
    return OutfitItemsCompanion(
      outfitId: Value(outfitId),
      slot: Value(slot),
      layer: Value(layer),
      clothingId: clothingId == null && nullToAbsent
          ? const Value.absent()
          : Value(clothingId),
      nameSnapshot: Value(nameSnapshot),
      warmthSnapshot: Value(warmthSnapshot),
      rSnapshot: rSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(rSnapshot),
      imageSnapshot: imageSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(imageSnapshot),
      reasonJson: reasonJson == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonJson),
    );
  }

  factory OutfitItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutfitItem(
      outfitId: serializer.fromJson<int>(json['outfitId']),
      slot: $OutfitItemsTable.$converterslot.fromJson(
        serializer.fromJson<String>(json['slot']),
      ),
      layer: serializer.fromJson<int>(json['layer']),
      clothingId: serializer.fromJson<int?>(json['clothingId']),
      nameSnapshot: serializer.fromJson<String>(json['nameSnapshot']),
      warmthSnapshot: serializer.fromJson<int>(json['warmthSnapshot']),
      rSnapshot: serializer.fromJson<double?>(json['rSnapshot']),
      imageSnapshot: serializer.fromJson<String?>(json['imageSnapshot']),
      reasonJson: serializer.fromJson<String?>(json['reasonJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'outfitId': serializer.toJson<int>(outfitId),
      'slot': serializer.toJson<String>(
        $OutfitItemsTable.$converterslot.toJson(slot),
      ),
      'layer': serializer.toJson<int>(layer),
      'clothingId': serializer.toJson<int?>(clothingId),
      'nameSnapshot': serializer.toJson<String>(nameSnapshot),
      'warmthSnapshot': serializer.toJson<int>(warmthSnapshot),
      'rSnapshot': serializer.toJson<double?>(rSnapshot),
      'imageSnapshot': serializer.toJson<String?>(imageSnapshot),
      'reasonJson': serializer.toJson<String?>(reasonJson),
    };
  }

  OutfitItem copyWith({
    int? outfitId,
    ClothingSlot? slot,
    int? layer,
    Value<int?> clothingId = const Value.absent(),
    String? nameSnapshot,
    int? warmthSnapshot,
    Value<double?> rSnapshot = const Value.absent(),
    Value<String?> imageSnapshot = const Value.absent(),
    Value<String?> reasonJson = const Value.absent(),
  }) => OutfitItem(
    outfitId: outfitId ?? this.outfitId,
    slot: slot ?? this.slot,
    layer: layer ?? this.layer,
    clothingId: clothingId.present ? clothingId.value : this.clothingId,
    nameSnapshot: nameSnapshot ?? this.nameSnapshot,
    warmthSnapshot: warmthSnapshot ?? this.warmthSnapshot,
    rSnapshot: rSnapshot.present ? rSnapshot.value : this.rSnapshot,
    imageSnapshot: imageSnapshot.present
        ? imageSnapshot.value
        : this.imageSnapshot,
    reasonJson: reasonJson.present ? reasonJson.value : this.reasonJson,
  );
  OutfitItem copyWithCompanion(OutfitItemsCompanion data) {
    return OutfitItem(
      outfitId: data.outfitId.present ? data.outfitId.value : this.outfitId,
      slot: data.slot.present ? data.slot.value : this.slot,
      layer: data.layer.present ? data.layer.value : this.layer,
      clothingId: data.clothingId.present
          ? data.clothingId.value
          : this.clothingId,
      nameSnapshot: data.nameSnapshot.present
          ? data.nameSnapshot.value
          : this.nameSnapshot,
      warmthSnapshot: data.warmthSnapshot.present
          ? data.warmthSnapshot.value
          : this.warmthSnapshot,
      rSnapshot: data.rSnapshot.present ? data.rSnapshot.value : this.rSnapshot,
      imageSnapshot: data.imageSnapshot.present
          ? data.imageSnapshot.value
          : this.imageSnapshot,
      reasonJson: data.reasonJson.present
          ? data.reasonJson.value
          : this.reasonJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutfitItem(')
          ..write('outfitId: $outfitId, ')
          ..write('slot: $slot, ')
          ..write('layer: $layer, ')
          ..write('clothingId: $clothingId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('warmthSnapshot: $warmthSnapshot, ')
          ..write('rSnapshot: $rSnapshot, ')
          ..write('imageSnapshot: $imageSnapshot, ')
          ..write('reasonJson: $reasonJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    outfitId,
    slot,
    layer,
    clothingId,
    nameSnapshot,
    warmthSnapshot,
    rSnapshot,
    imageSnapshot,
    reasonJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutfitItem &&
          other.outfitId == this.outfitId &&
          other.slot == this.slot &&
          other.layer == this.layer &&
          other.clothingId == this.clothingId &&
          other.nameSnapshot == this.nameSnapshot &&
          other.warmthSnapshot == this.warmthSnapshot &&
          other.rSnapshot == this.rSnapshot &&
          other.imageSnapshot == this.imageSnapshot &&
          other.reasonJson == this.reasonJson);
}

class OutfitItemsCompanion extends UpdateCompanion<OutfitItem> {
  final Value<int> outfitId;
  final Value<ClothingSlot> slot;
  final Value<int> layer;
  final Value<int?> clothingId;
  final Value<String> nameSnapshot;
  final Value<int> warmthSnapshot;
  final Value<double?> rSnapshot;
  final Value<String?> imageSnapshot;
  final Value<String?> reasonJson;
  final Value<int> rowid;
  const OutfitItemsCompanion({
    this.outfitId = const Value.absent(),
    this.slot = const Value.absent(),
    this.layer = const Value.absent(),
    this.clothingId = const Value.absent(),
    this.nameSnapshot = const Value.absent(),
    this.warmthSnapshot = const Value.absent(),
    this.rSnapshot = const Value.absent(),
    this.imageSnapshot = const Value.absent(),
    this.reasonJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutfitItemsCompanion.insert({
    required int outfitId,
    required ClothingSlot slot,
    this.layer = const Value.absent(),
    this.clothingId = const Value.absent(),
    required String nameSnapshot,
    required int warmthSnapshot,
    this.rSnapshot = const Value.absent(),
    this.imageSnapshot = const Value.absent(),
    this.reasonJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : outfitId = Value(outfitId),
       slot = Value(slot),
       nameSnapshot = Value(nameSnapshot),
       warmthSnapshot = Value(warmthSnapshot);
  static Insertable<OutfitItem> custom({
    Expression<int>? outfitId,
    Expression<String>? slot,
    Expression<int>? layer,
    Expression<int>? clothingId,
    Expression<String>? nameSnapshot,
    Expression<int>? warmthSnapshot,
    Expression<double>? rSnapshot,
    Expression<String>? imageSnapshot,
    Expression<String>? reasonJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (outfitId != null) 'outfit_id': outfitId,
      if (slot != null) 'slot': slot,
      if (layer != null) 'layer': layer,
      if (clothingId != null) 'clothing_id': clothingId,
      if (nameSnapshot != null) 'name_snapshot': nameSnapshot,
      if (warmthSnapshot != null) 'warmth_snapshot': warmthSnapshot,
      if (rSnapshot != null) 'r_snapshot': rSnapshot,
      if (imageSnapshot != null) 'image_snapshot': imageSnapshot,
      if (reasonJson != null) 'reason_json': reasonJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutfitItemsCompanion copyWith({
    Value<int>? outfitId,
    Value<ClothingSlot>? slot,
    Value<int>? layer,
    Value<int?>? clothingId,
    Value<String>? nameSnapshot,
    Value<int>? warmthSnapshot,
    Value<double?>? rSnapshot,
    Value<String?>? imageSnapshot,
    Value<String?>? reasonJson,
    Value<int>? rowid,
  }) {
    return OutfitItemsCompanion(
      outfitId: outfitId ?? this.outfitId,
      slot: slot ?? this.slot,
      layer: layer ?? this.layer,
      clothingId: clothingId ?? this.clothingId,
      nameSnapshot: nameSnapshot ?? this.nameSnapshot,
      warmthSnapshot: warmthSnapshot ?? this.warmthSnapshot,
      rSnapshot: rSnapshot ?? this.rSnapshot,
      imageSnapshot: imageSnapshot ?? this.imageSnapshot,
      reasonJson: reasonJson ?? this.reasonJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (outfitId.present) {
      map['outfit_id'] = Variable<int>(outfitId.value);
    }
    if (slot.present) {
      map['slot'] = Variable<String>(
        $OutfitItemsTable.$converterslot.toSql(slot.value),
      );
    }
    if (layer.present) {
      map['layer'] = Variable<int>(layer.value);
    }
    if (clothingId.present) {
      map['clothing_id'] = Variable<int>(clothingId.value);
    }
    if (nameSnapshot.present) {
      map['name_snapshot'] = Variable<String>(nameSnapshot.value);
    }
    if (warmthSnapshot.present) {
      map['warmth_snapshot'] = Variable<int>(warmthSnapshot.value);
    }
    if (rSnapshot.present) {
      map['r_snapshot'] = Variable<double>(rSnapshot.value);
    }
    if (imageSnapshot.present) {
      map['image_snapshot'] = Variable<String>(imageSnapshot.value);
    }
    if (reasonJson.present) {
      map['reason_json'] = Variable<String>(reasonJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutfitItemsCompanion(')
          ..write('outfitId: $outfitId, ')
          ..write('slot: $slot, ')
          ..write('layer: $layer, ')
          ..write('clothingId: $clothingId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('warmthSnapshot: $warmthSnapshot, ')
          ..write('rSnapshot: $rSnapshot, ')
          ..write('imageSnapshot: $imageSnapshot, ')
          ..write('reasonJson: $reasonJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutfitShoesTable extends OutfitShoes
    with TableInfo<$OutfitShoesTable, OutfitShoe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutfitShoesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _outfitIdMeta = const VerificationMeta(
    'outfitId',
  );
  @override
  late final GeneratedColumn<int> outfitId = GeneratedColumn<int>(
    'outfit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES outfits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _shoeIdMeta = const VerificationMeta('shoeId');
  @override
  late final GeneratedColumn<int> shoeId = GeneratedColumn<int>(
    'shoe_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shoes (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _nameSnapshotMeta = const VerificationMeta(
    'nameSnapshot',
  );
  @override
  late final GeneratedColumn<String> nameSnapshot = GeneratedColumn<String>(
    'name_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categorySnapshotMeta = const VerificationMeta(
    'categorySnapshot',
  );
  @override
  late final GeneratedColumn<String> categorySnapshot = GeneratedColumn<String>(
    'category_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageSnapshotMeta = const VerificationMeta(
    'imageSnapshot',
  );
  @override
  late final GeneratedColumn<String> imageSnapshot = GeneratedColumn<String>(
    'image_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonJsonMeta = const VerificationMeta(
    'reasonJson',
  );
  @override
  late final GeneratedColumn<String> reasonJson = GeneratedColumn<String>(
    'reason_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    outfitId,
    shoeId,
    nameSnapshot,
    categorySnapshot,
    imageSnapshot,
    reasonJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outfit_shoes';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutfitShoe> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('outfit_id')) {
      context.handle(
        _outfitIdMeta,
        outfitId.isAcceptableOrUnknown(data['outfit_id']!, _outfitIdMeta),
      );
    }
    if (data.containsKey('shoe_id')) {
      context.handle(
        _shoeIdMeta,
        shoeId.isAcceptableOrUnknown(data['shoe_id']!, _shoeIdMeta),
      );
    }
    if (data.containsKey('name_snapshot')) {
      context.handle(
        _nameSnapshotMeta,
        nameSnapshot.isAcceptableOrUnknown(
          data['name_snapshot']!,
          _nameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nameSnapshotMeta);
    }
    if (data.containsKey('category_snapshot')) {
      context.handle(
        _categorySnapshotMeta,
        categorySnapshot.isAcceptableOrUnknown(
          data['category_snapshot']!,
          _categorySnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_categorySnapshotMeta);
    }
    if (data.containsKey('image_snapshot')) {
      context.handle(
        _imageSnapshotMeta,
        imageSnapshot.isAcceptableOrUnknown(
          data['image_snapshot']!,
          _imageSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('reason_json')) {
      context.handle(
        _reasonJsonMeta,
        reasonJson.isAcceptableOrUnknown(data['reason_json']!, _reasonJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {outfitId};
  @override
  OutfitShoe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutfitShoe(
      outfitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}outfit_id'],
      )!,
      shoeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shoe_id'],
      ),
      nameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_snapshot'],
      )!,
      categorySnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_snapshot'],
      )!,
      imageSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_snapshot'],
      ),
      reasonJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_json'],
      ),
    );
  }

  @override
  $OutfitShoesTable createAlias(String alias) {
    return $OutfitShoesTable(attachedDatabase, alias);
  }
}

class OutfitShoe extends DataClass implements Insertable<OutfitShoe> {
  final int outfitId;
  final int? shoeId;
  final String nameSnapshot;
  final String categorySnapshot;
  final String? imageSnapshot;

  /// 命中的硬约束（体育课 / 防水 / 透气排除）
  final String? reasonJson;
  const OutfitShoe({
    required this.outfitId,
    this.shoeId,
    required this.nameSnapshot,
    required this.categorySnapshot,
    this.imageSnapshot,
    this.reasonJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['outfit_id'] = Variable<int>(outfitId);
    if (!nullToAbsent || shoeId != null) {
      map['shoe_id'] = Variable<int>(shoeId);
    }
    map['name_snapshot'] = Variable<String>(nameSnapshot);
    map['category_snapshot'] = Variable<String>(categorySnapshot);
    if (!nullToAbsent || imageSnapshot != null) {
      map['image_snapshot'] = Variable<String>(imageSnapshot);
    }
    if (!nullToAbsent || reasonJson != null) {
      map['reason_json'] = Variable<String>(reasonJson);
    }
    return map;
  }

  OutfitShoesCompanion toCompanion(bool nullToAbsent) {
    return OutfitShoesCompanion(
      outfitId: Value(outfitId),
      shoeId: shoeId == null && nullToAbsent
          ? const Value.absent()
          : Value(shoeId),
      nameSnapshot: Value(nameSnapshot),
      categorySnapshot: Value(categorySnapshot),
      imageSnapshot: imageSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(imageSnapshot),
      reasonJson: reasonJson == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonJson),
    );
  }

  factory OutfitShoe.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutfitShoe(
      outfitId: serializer.fromJson<int>(json['outfitId']),
      shoeId: serializer.fromJson<int?>(json['shoeId']),
      nameSnapshot: serializer.fromJson<String>(json['nameSnapshot']),
      categorySnapshot: serializer.fromJson<String>(json['categorySnapshot']),
      imageSnapshot: serializer.fromJson<String?>(json['imageSnapshot']),
      reasonJson: serializer.fromJson<String?>(json['reasonJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'outfitId': serializer.toJson<int>(outfitId),
      'shoeId': serializer.toJson<int?>(shoeId),
      'nameSnapshot': serializer.toJson<String>(nameSnapshot),
      'categorySnapshot': serializer.toJson<String>(categorySnapshot),
      'imageSnapshot': serializer.toJson<String?>(imageSnapshot),
      'reasonJson': serializer.toJson<String?>(reasonJson),
    };
  }

  OutfitShoe copyWith({
    int? outfitId,
    Value<int?> shoeId = const Value.absent(),
    String? nameSnapshot,
    String? categorySnapshot,
    Value<String?> imageSnapshot = const Value.absent(),
    Value<String?> reasonJson = const Value.absent(),
  }) => OutfitShoe(
    outfitId: outfitId ?? this.outfitId,
    shoeId: shoeId.present ? shoeId.value : this.shoeId,
    nameSnapshot: nameSnapshot ?? this.nameSnapshot,
    categorySnapshot: categorySnapshot ?? this.categorySnapshot,
    imageSnapshot: imageSnapshot.present
        ? imageSnapshot.value
        : this.imageSnapshot,
    reasonJson: reasonJson.present ? reasonJson.value : this.reasonJson,
  );
  OutfitShoe copyWithCompanion(OutfitShoesCompanion data) {
    return OutfitShoe(
      outfitId: data.outfitId.present ? data.outfitId.value : this.outfitId,
      shoeId: data.shoeId.present ? data.shoeId.value : this.shoeId,
      nameSnapshot: data.nameSnapshot.present
          ? data.nameSnapshot.value
          : this.nameSnapshot,
      categorySnapshot: data.categorySnapshot.present
          ? data.categorySnapshot.value
          : this.categorySnapshot,
      imageSnapshot: data.imageSnapshot.present
          ? data.imageSnapshot.value
          : this.imageSnapshot,
      reasonJson: data.reasonJson.present
          ? data.reasonJson.value
          : this.reasonJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutfitShoe(')
          ..write('outfitId: $outfitId, ')
          ..write('shoeId: $shoeId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('categorySnapshot: $categorySnapshot, ')
          ..write('imageSnapshot: $imageSnapshot, ')
          ..write('reasonJson: $reasonJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    outfitId,
    shoeId,
    nameSnapshot,
    categorySnapshot,
    imageSnapshot,
    reasonJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutfitShoe &&
          other.outfitId == this.outfitId &&
          other.shoeId == this.shoeId &&
          other.nameSnapshot == this.nameSnapshot &&
          other.categorySnapshot == this.categorySnapshot &&
          other.imageSnapshot == this.imageSnapshot &&
          other.reasonJson == this.reasonJson);
}

class OutfitShoesCompanion extends UpdateCompanion<OutfitShoe> {
  final Value<int> outfitId;
  final Value<int?> shoeId;
  final Value<String> nameSnapshot;
  final Value<String> categorySnapshot;
  final Value<String?> imageSnapshot;
  final Value<String?> reasonJson;
  const OutfitShoesCompanion({
    this.outfitId = const Value.absent(),
    this.shoeId = const Value.absent(),
    this.nameSnapshot = const Value.absent(),
    this.categorySnapshot = const Value.absent(),
    this.imageSnapshot = const Value.absent(),
    this.reasonJson = const Value.absent(),
  });
  OutfitShoesCompanion.insert({
    this.outfitId = const Value.absent(),
    this.shoeId = const Value.absent(),
    required String nameSnapshot,
    required String categorySnapshot,
    this.imageSnapshot = const Value.absent(),
    this.reasonJson = const Value.absent(),
  }) : nameSnapshot = Value(nameSnapshot),
       categorySnapshot = Value(categorySnapshot);
  static Insertable<OutfitShoe> custom({
    Expression<int>? outfitId,
    Expression<int>? shoeId,
    Expression<String>? nameSnapshot,
    Expression<String>? categorySnapshot,
    Expression<String>? imageSnapshot,
    Expression<String>? reasonJson,
  }) {
    return RawValuesInsertable({
      if (outfitId != null) 'outfit_id': outfitId,
      if (shoeId != null) 'shoe_id': shoeId,
      if (nameSnapshot != null) 'name_snapshot': nameSnapshot,
      if (categorySnapshot != null) 'category_snapshot': categorySnapshot,
      if (imageSnapshot != null) 'image_snapshot': imageSnapshot,
      if (reasonJson != null) 'reason_json': reasonJson,
    });
  }

  OutfitShoesCompanion copyWith({
    Value<int>? outfitId,
    Value<int?>? shoeId,
    Value<String>? nameSnapshot,
    Value<String>? categorySnapshot,
    Value<String?>? imageSnapshot,
    Value<String?>? reasonJson,
  }) {
    return OutfitShoesCompanion(
      outfitId: outfitId ?? this.outfitId,
      shoeId: shoeId ?? this.shoeId,
      nameSnapshot: nameSnapshot ?? this.nameSnapshot,
      categorySnapshot: categorySnapshot ?? this.categorySnapshot,
      imageSnapshot: imageSnapshot ?? this.imageSnapshot,
      reasonJson: reasonJson ?? this.reasonJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (outfitId.present) {
      map['outfit_id'] = Variable<int>(outfitId.value);
    }
    if (shoeId.present) {
      map['shoe_id'] = Variable<int>(shoeId.value);
    }
    if (nameSnapshot.present) {
      map['name_snapshot'] = Variable<String>(nameSnapshot.value);
    }
    if (categorySnapshot.present) {
      map['category_snapshot'] = Variable<String>(categorySnapshot.value);
    }
    if (imageSnapshot.present) {
      map['image_snapshot'] = Variable<String>(imageSnapshot.value);
    }
    if (reasonJson.present) {
      map['reason_json'] = Variable<String>(reasonJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutfitShoesCompanion(')
          ..write('outfitId: $outfitId, ')
          ..write('shoeId: $shoeId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('categorySnapshot: $categorySnapshot, ')
          ..write('imageSnapshot: $imageSnapshot, ')
          ..write('reasonJson: $reasonJson')
          ..write(')'))
        .toString();
  }
}

class $OutfitLocksTable extends OutfitLocks
    with TableInfo<$OutfitLocksTable, OutfitLock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutfitLocksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _briefDateMeta = const VerificationMeta(
    'briefDate',
  );
  @override
  late final GeneratedColumn<String> briefDate = GeneratedColumn<String>(
    'brief_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotJsonMeta = const VerificationMeta(
    'snapshotJson',
  );
  @override
  late final GeneratedColumn<String> snapshotJson = GeneratedColumn<String>(
    'snapshot_json',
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
    id,
    briefDate,
    snapshotJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outfit_locks';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutfitLock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('brief_date')) {
      context.handle(
        _briefDateMeta,
        briefDate.isAcceptableOrUnknown(data['brief_date']!, _briefDateMeta),
      );
    } else if (isInserting) {
      context.missing(_briefDateMeta);
    }
    if (data.containsKey('snapshot_json')) {
      context.handle(
        _snapshotJsonMeta,
        snapshotJson.isAcceptableOrUnknown(
          data['snapshot_json']!,
          _snapshotJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snapshotJsonMeta);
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
    {briefDate},
  ];
  @override
  OutfitLock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutfitLock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      briefDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brief_date'],
      )!,
      snapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OutfitLocksTable createAlias(String alias) {
    return $OutfitLocksTable(attachedDatabase, alias);
  }
}

class OutfitLock extends DataClass implements Insertable<OutfitLock> {
  final int id;

  /// 'YYYY-MM-DD'；只认当天，不锁未来/历史
  final String briefDate;
  final String snapshotJson;
  final DateTime createdAt;
  const OutfitLock({
    required this.id,
    required this.briefDate,
    required this.snapshotJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['brief_date'] = Variable<String>(briefDate);
    map['snapshot_json'] = Variable<String>(snapshotJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OutfitLocksCompanion toCompanion(bool nullToAbsent) {
    return OutfitLocksCompanion(
      id: Value(id),
      briefDate: Value(briefDate),
      snapshotJson: Value(snapshotJson),
      createdAt: Value(createdAt),
    );
  }

  factory OutfitLock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutfitLock(
      id: serializer.fromJson<int>(json['id']),
      briefDate: serializer.fromJson<String>(json['briefDate']),
      snapshotJson: serializer.fromJson<String>(json['snapshotJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'briefDate': serializer.toJson<String>(briefDate),
      'snapshotJson': serializer.toJson<String>(snapshotJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OutfitLock copyWith({
    int? id,
    String? briefDate,
    String? snapshotJson,
    DateTime? createdAt,
  }) => OutfitLock(
    id: id ?? this.id,
    briefDate: briefDate ?? this.briefDate,
    snapshotJson: snapshotJson ?? this.snapshotJson,
    createdAt: createdAt ?? this.createdAt,
  );
  OutfitLock copyWithCompanion(OutfitLocksCompanion data) {
    return OutfitLock(
      id: data.id.present ? data.id.value : this.id,
      briefDate: data.briefDate.present ? data.briefDate.value : this.briefDate,
      snapshotJson: data.snapshotJson.present
          ? data.snapshotJson.value
          : this.snapshotJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutfitLock(')
          ..write('id: $id, ')
          ..write('briefDate: $briefDate, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, briefDate, snapshotJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutfitLock &&
          other.id == this.id &&
          other.briefDate == this.briefDate &&
          other.snapshotJson == this.snapshotJson &&
          other.createdAt == this.createdAt);
}

class OutfitLocksCompanion extends UpdateCompanion<OutfitLock> {
  final Value<int> id;
  final Value<String> briefDate;
  final Value<String> snapshotJson;
  final Value<DateTime> createdAt;
  const OutfitLocksCompanion({
    this.id = const Value.absent(),
    this.briefDate = const Value.absent(),
    this.snapshotJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  OutfitLocksCompanion.insert({
    this.id = const Value.absent(),
    required String briefDate,
    required String snapshotJson,
    required DateTime createdAt,
  }) : briefDate = Value(briefDate),
       snapshotJson = Value(snapshotJson),
       createdAt = Value(createdAt);
  static Insertable<OutfitLock> custom({
    Expression<int>? id,
    Expression<String>? briefDate,
    Expression<String>? snapshotJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (briefDate != null) 'brief_date': briefDate,
      if (snapshotJson != null) 'snapshot_json': snapshotJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  OutfitLocksCompanion copyWith({
    Value<int>? id,
    Value<String>? briefDate,
    Value<String>? snapshotJson,
    Value<DateTime>? createdAt,
  }) {
    return OutfitLocksCompanion(
      id: id ?? this.id,
      briefDate: briefDate ?? this.briefDate,
      snapshotJson: snapshotJson ?? this.snapshotJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (briefDate.present) {
      map['brief_date'] = Variable<String>(briefDate.value);
    }
    if (snapshotJson.present) {
      map['snapshot_json'] = Variable<String>(snapshotJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutfitLocksCompanion(')
          ..write('id: $id, ')
          ..write('briefDate: $briefDate, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MicroclimateZonesTable extends MicroclimateZones
    with TableInfo<$MicroclimateZonesTable, MicroclimateZone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MicroclimateZonesTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchKeywordsMeta = const VerificationMeta(
    'matchKeywords',
  );
  @override
  late final GeneratedColumn<String> matchKeywords = GeneratedColumn<String>(
    'match_keywords',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _feelsDeltaMeta = const VerificationMeta(
    'feelsDelta',
  );
  @override
  late final GeneratedColumn<double> feelsDelta = GeneratedColumn<double>(
    'feels_delta',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _windScaleDeltaMeta = const VerificationMeta(
    'windScaleDelta',
  );
  @override
  late final GeneratedColumn<int> windScaleDelta = GeneratedColumn<int>(
    'wind_scale_delta',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _forceOuterCategoryMeta =
      const VerificationMeta('forceOuterCategory');
  @override
  late final GeneratedColumn<String> forceOuterCategory =
      GeneratedColumn<String>(
        'force_outer_category',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    matchKeywords,
    feelsDelta,
    windScaleDelta,
    forceOuterCategory,
    colorHex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'microclimate_zones';
  @override
  VerificationContext validateIntegrity(
    Insertable<MicroclimateZone> instance, {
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
    if (data.containsKey('match_keywords')) {
      context.handle(
        _matchKeywordsMeta,
        matchKeywords.isAcceptableOrUnknown(
          data['match_keywords']!,
          _matchKeywordsMeta,
        ),
      );
    }
    if (data.containsKey('feels_delta')) {
      context.handle(
        _feelsDeltaMeta,
        feelsDelta.isAcceptableOrUnknown(data['feels_delta']!, _feelsDeltaMeta),
      );
    }
    if (data.containsKey('wind_scale_delta')) {
      context.handle(
        _windScaleDeltaMeta,
        windScaleDelta.isAcceptableOrUnknown(
          data['wind_scale_delta']!,
          _windScaleDeltaMeta,
        ),
      );
    }
    if (data.containsKey('force_outer_category')) {
      context.handle(
        _forceOuterCategoryMeta,
        forceOuterCategory.isAcceptableOrUnknown(
          data['force_outer_category']!,
          _forceOuterCategoryMeta,
        ),
      );
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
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
  MicroclimateZone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MicroclimateZone(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      matchKeywords: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_keywords'],
      )!,
      feelsDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}feels_delta'],
      )!,
      windScaleDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wind_scale_delta'],
      )!,
      forceOuterCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}force_outer_category'],
      ),
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_hex'],
      ),
    );
  }

  @override
  $MicroclimateZonesTable createAlias(String alias) {
    return $MicroclimateZonesTable(attachedDatabase, alias);
  }
}

class MicroclimateZone extends DataClass
    implements Insertable<MicroclimateZone> {
  final int id;
  final String name;

  /// JSON 数组，如 ["综教2","综合教学2号楼","西山"]
  final String matchKeywords;
  final double feelsDelta;
  final int windScaleDelta;

  /// 命中时强制作为唯一外层的分类，如 'windbreaker'
  final String? forceOuterCategory;
  final String? colorHex;
  const MicroclimateZone({
    required this.id,
    required this.name,
    required this.matchKeywords,
    required this.feelsDelta,
    required this.windScaleDelta,
    this.forceOuterCategory,
    this.colorHex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['match_keywords'] = Variable<String>(matchKeywords);
    map['feels_delta'] = Variable<double>(feelsDelta);
    map['wind_scale_delta'] = Variable<int>(windScaleDelta);
    if (!nullToAbsent || forceOuterCategory != null) {
      map['force_outer_category'] = Variable<String>(forceOuterCategory);
    }
    if (!nullToAbsent || colorHex != null) {
      map['color_hex'] = Variable<String>(colorHex);
    }
    return map;
  }

  MicroclimateZonesCompanion toCompanion(bool nullToAbsent) {
    return MicroclimateZonesCompanion(
      id: Value(id),
      name: Value(name),
      matchKeywords: Value(matchKeywords),
      feelsDelta: Value(feelsDelta),
      windScaleDelta: Value(windScaleDelta),
      forceOuterCategory: forceOuterCategory == null && nullToAbsent
          ? const Value.absent()
          : Value(forceOuterCategory),
      colorHex: colorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorHex),
    );
  }

  factory MicroclimateZone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MicroclimateZone(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      matchKeywords: serializer.fromJson<String>(json['matchKeywords']),
      feelsDelta: serializer.fromJson<double>(json['feelsDelta']),
      windScaleDelta: serializer.fromJson<int>(json['windScaleDelta']),
      forceOuterCategory: serializer.fromJson<String?>(
        json['forceOuterCategory'],
      ),
      colorHex: serializer.fromJson<String?>(json['colorHex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'matchKeywords': serializer.toJson<String>(matchKeywords),
      'feelsDelta': serializer.toJson<double>(feelsDelta),
      'windScaleDelta': serializer.toJson<int>(windScaleDelta),
      'forceOuterCategory': serializer.toJson<String?>(forceOuterCategory),
      'colorHex': serializer.toJson<String?>(colorHex),
    };
  }

  MicroclimateZone copyWith({
    int? id,
    String? name,
    String? matchKeywords,
    double? feelsDelta,
    int? windScaleDelta,
    Value<String?> forceOuterCategory = const Value.absent(),
    Value<String?> colorHex = const Value.absent(),
  }) => MicroclimateZone(
    id: id ?? this.id,
    name: name ?? this.name,
    matchKeywords: matchKeywords ?? this.matchKeywords,
    feelsDelta: feelsDelta ?? this.feelsDelta,
    windScaleDelta: windScaleDelta ?? this.windScaleDelta,
    forceOuterCategory: forceOuterCategory.present
        ? forceOuterCategory.value
        : this.forceOuterCategory,
    colorHex: colorHex.present ? colorHex.value : this.colorHex,
  );
  MicroclimateZone copyWithCompanion(MicroclimateZonesCompanion data) {
    return MicroclimateZone(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      matchKeywords: data.matchKeywords.present
          ? data.matchKeywords.value
          : this.matchKeywords,
      feelsDelta: data.feelsDelta.present
          ? data.feelsDelta.value
          : this.feelsDelta,
      windScaleDelta: data.windScaleDelta.present
          ? data.windScaleDelta.value
          : this.windScaleDelta,
      forceOuterCategory: data.forceOuterCategory.present
          ? data.forceOuterCategory.value
          : this.forceOuterCategory,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MicroclimateZone(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('matchKeywords: $matchKeywords, ')
          ..write('feelsDelta: $feelsDelta, ')
          ..write('windScaleDelta: $windScaleDelta, ')
          ..write('forceOuterCategory: $forceOuterCategory, ')
          ..write('colorHex: $colorHex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    matchKeywords,
    feelsDelta,
    windScaleDelta,
    forceOuterCategory,
    colorHex,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MicroclimateZone &&
          other.id == this.id &&
          other.name == this.name &&
          other.matchKeywords == this.matchKeywords &&
          other.feelsDelta == this.feelsDelta &&
          other.windScaleDelta == this.windScaleDelta &&
          other.forceOuterCategory == this.forceOuterCategory &&
          other.colorHex == this.colorHex);
}

class MicroclimateZonesCompanion extends UpdateCompanion<MicroclimateZone> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> matchKeywords;
  final Value<double> feelsDelta;
  final Value<int> windScaleDelta;
  final Value<String?> forceOuterCategory;
  final Value<String?> colorHex;
  const MicroclimateZonesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.matchKeywords = const Value.absent(),
    this.feelsDelta = const Value.absent(),
    this.windScaleDelta = const Value.absent(),
    this.forceOuterCategory = const Value.absent(),
    this.colorHex = const Value.absent(),
  });
  MicroclimateZonesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.matchKeywords = const Value.absent(),
    this.feelsDelta = const Value.absent(),
    this.windScaleDelta = const Value.absent(),
    this.forceOuterCategory = const Value.absent(),
    this.colorHex = const Value.absent(),
  }) : name = Value(name);
  static Insertable<MicroclimateZone> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? matchKeywords,
    Expression<double>? feelsDelta,
    Expression<int>? windScaleDelta,
    Expression<String>? forceOuterCategory,
    Expression<String>? colorHex,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (matchKeywords != null) 'match_keywords': matchKeywords,
      if (feelsDelta != null) 'feels_delta': feelsDelta,
      if (windScaleDelta != null) 'wind_scale_delta': windScaleDelta,
      if (forceOuterCategory != null)
        'force_outer_category': forceOuterCategory,
      if (colorHex != null) 'color_hex': colorHex,
    });
  }

  MicroclimateZonesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? matchKeywords,
    Value<double>? feelsDelta,
    Value<int>? windScaleDelta,
    Value<String?>? forceOuterCategory,
    Value<String?>? colorHex,
  }) {
    return MicroclimateZonesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      matchKeywords: matchKeywords ?? this.matchKeywords,
      feelsDelta: feelsDelta ?? this.feelsDelta,
      windScaleDelta: windScaleDelta ?? this.windScaleDelta,
      forceOuterCategory: forceOuterCategory ?? this.forceOuterCategory,
      colorHex: colorHex ?? this.colorHex,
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
    if (matchKeywords.present) {
      map['match_keywords'] = Variable<String>(matchKeywords.value);
    }
    if (feelsDelta.present) {
      map['feels_delta'] = Variable<double>(feelsDelta.value);
    }
    if (windScaleDelta.present) {
      map['wind_scale_delta'] = Variable<int>(windScaleDelta.value);
    }
    if (forceOuterCategory.present) {
      map['force_outer_category'] = Variable<String>(forceOuterCategory.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MicroclimateZonesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('matchKeywords: $matchKeywords, ')
          ..write('feelsDelta: $feelsDelta, ')
          ..write('windScaleDelta: $windScaleDelta, ')
          ..write('forceOuterCategory: $forceOuterCategory, ')
          ..write('colorHex: $colorHex')
          ..write(')'))
        .toString();
  }
}

class $ScheduleSlotsTable extends ScheduleSlots
    with TableInfo<$ScheduleSlotsTable, ScheduleSlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduleSlotsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _weekdayMeta = const VerificationMeta(
    'weekday',
  );
  @override
  late final GeneratedColumn<int> weekday = GeneratedColumn<int>(
    'weekday',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMinMeta = const VerificationMeta(
    'startMin',
  );
  @override
  late final GeneratedColumn<int> startMin = GeneratedColumn<int>(
    'start_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMinMeta = const VerificationMeta('endMin');
  @override
  late final GeneratedColumn<int> endMin = GeneratedColumn<int>(
    'end_min',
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
  @override
  late final GeneratedColumnWithTypeConverter<Activity, String> activity =
      GeneratedColumn<String>(
        'activity',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('lesson'),
      ).withConverter<Activity>($ScheduleSlotsTable.$converteractivity);
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<int> zoneId = GeneratedColumn<int>(
    'zone_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES microclimate_zones (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _locationTextMeta = const VerificationMeta(
    'locationText',
  );
  @override
  late final GeneratedColumn<String> locationText = GeneratedColumn<String>(
    'location_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weekFromMeta = const VerificationMeta(
    'weekFrom',
  );
  @override
  late final GeneratedColumn<int> weekFrom = GeneratedColumn<int>(
    'week_from',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _weekToMeta = const VerificationMeta('weekTo');
  @override
  late final GeneratedColumn<int> weekTo = GeneratedColumn<int>(
    'week_to',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(18),
  );
  static const VerificationMeta _weeksMaskMeta = const VerificationMeta(
    'weeksMask',
  );
  @override
  late final GeneratedColumn<int> weeksMask = GeneratedColumn<int>(
    'weeks_mask',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _fromPeriodMeta = const VerificationMeta(
    'fromPeriod',
  );
  @override
  late final GeneratedColumn<int> fromPeriod = GeneratedColumn<int>(
    'from_period',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toPeriodMeta = const VerificationMeta(
    'toPeriod',
  );
  @override
  late final GeneratedColumn<int> toPeriod = GeneratedColumn<int>(
    'to_period',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    weekday,
    startMin,
    endMin,
    title,
    activity,
    zoneId,
    locationText,
    weekFrom,
    weekTo,
    weeksMask,
    fromPeriod,
    toPeriod,
    enabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleSlot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('weekday')) {
      context.handle(
        _weekdayMeta,
        weekday.isAcceptableOrUnknown(data['weekday']!, _weekdayMeta),
      );
    } else if (isInserting) {
      context.missing(_weekdayMeta);
    }
    if (data.containsKey('start_min')) {
      context.handle(
        _startMinMeta,
        startMin.isAcceptableOrUnknown(data['start_min']!, _startMinMeta),
      );
    } else if (isInserting) {
      context.missing(_startMinMeta);
    }
    if (data.containsKey('end_min')) {
      context.handle(
        _endMinMeta,
        endMin.isAcceptableOrUnknown(data['end_min']!, _endMinMeta),
      );
    } else if (isInserting) {
      context.missing(_endMinMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    }
    if (data.containsKey('location_text')) {
      context.handle(
        _locationTextMeta,
        locationText.isAcceptableOrUnknown(
          data['location_text']!,
          _locationTextMeta,
        ),
      );
    }
    if (data.containsKey('week_from')) {
      context.handle(
        _weekFromMeta,
        weekFrom.isAcceptableOrUnknown(data['week_from']!, _weekFromMeta),
      );
    }
    if (data.containsKey('week_to')) {
      context.handle(
        _weekToMeta,
        weekTo.isAcceptableOrUnknown(data['week_to']!, _weekToMeta),
      );
    }
    if (data.containsKey('weeks_mask')) {
      context.handle(
        _weeksMaskMeta,
        weeksMask.isAcceptableOrUnknown(data['weeks_mask']!, _weeksMaskMeta),
      );
    }
    if (data.containsKey('from_period')) {
      context.handle(
        _fromPeriodMeta,
        fromPeriod.isAcceptableOrUnknown(data['from_period']!, _fromPeriodMeta),
      );
    }
    if (data.containsKey('to_period')) {
      context.handle(
        _toPeriodMeta,
        toPeriod.isAcceptableOrUnknown(data['to_period']!, _toPeriodMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {weekday, startMin, title, weekFrom},
  ];
  @override
  ScheduleSlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleSlot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      weekday: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekday'],
      )!,
      startMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_min'],
      )!,
      endMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_min'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      activity: $ScheduleSlotsTable.$converteractivity.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}activity'],
        )!,
      ),
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}zone_id'],
      ),
      locationText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_text'],
      ),
      weekFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_from'],
      )!,
      weekTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_to'],
      )!,
      weeksMask: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weeks_mask'],
      )!,
      fromPeriod: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_period'],
      ),
      toPeriod: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_period'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
    );
  }

  @override
  $ScheduleSlotsTable createAlias(String alias) {
    return $ScheduleSlotsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Activity, String, String> $converteractivity =
      const EnumNameConverter<Activity>(Activity.values);
}

class ScheduleSlot extends DataClass implements Insertable<ScheduleSlot> {
  final int id;

  /// ISO：1 = 周一 … 7 = 周日
  final int weekday;
  final int startMin;
  final int endMin;
  final String title;
  final Activity activity;
  final int? zoneId;
  final String? locationText;

  /// 学期周次范围，用于"第 12–14 周"这类差异周
  final int weekFrom;
  final int weekTo;

  /// 周次位图：bit0 = 第 1 周；0 = 每周都上（截图导入 = 0，PDF 导入按实际周次）
  final int weeksMask;

  /// PDF/手动选择的第几节到第几节；NULL 时回退按 startMin/endMin 反推
  final int? fromPeriod;
  final int? toPeriod;
  final bool enabled;
  const ScheduleSlot({
    required this.id,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.title,
    required this.activity,
    this.zoneId,
    this.locationText,
    required this.weekFrom,
    required this.weekTo,
    required this.weeksMask,
    this.fromPeriod,
    this.toPeriod,
    required this.enabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['weekday'] = Variable<int>(weekday);
    map['start_min'] = Variable<int>(startMin);
    map['end_min'] = Variable<int>(endMin);
    map['title'] = Variable<String>(title);
    {
      map['activity'] = Variable<String>(
        $ScheduleSlotsTable.$converteractivity.toSql(activity),
      );
    }
    if (!nullToAbsent || zoneId != null) {
      map['zone_id'] = Variable<int>(zoneId);
    }
    if (!nullToAbsent || locationText != null) {
      map['location_text'] = Variable<String>(locationText);
    }
    map['week_from'] = Variable<int>(weekFrom);
    map['week_to'] = Variable<int>(weekTo);
    map['weeks_mask'] = Variable<int>(weeksMask);
    if (!nullToAbsent || fromPeriod != null) {
      map['from_period'] = Variable<int>(fromPeriod);
    }
    if (!nullToAbsent || toPeriod != null) {
      map['to_period'] = Variable<int>(toPeriod);
    }
    map['enabled'] = Variable<bool>(enabled);
    return map;
  }

  ScheduleSlotsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleSlotsCompanion(
      id: Value(id),
      weekday: Value(weekday),
      startMin: Value(startMin),
      endMin: Value(endMin),
      title: Value(title),
      activity: Value(activity),
      zoneId: zoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(zoneId),
      locationText: locationText == null && nullToAbsent
          ? const Value.absent()
          : Value(locationText),
      weekFrom: Value(weekFrom),
      weekTo: Value(weekTo),
      weeksMask: Value(weeksMask),
      fromPeriod: fromPeriod == null && nullToAbsent
          ? const Value.absent()
          : Value(fromPeriod),
      toPeriod: toPeriod == null && nullToAbsent
          ? const Value.absent()
          : Value(toPeriod),
      enabled: Value(enabled),
    );
  }

  factory ScheduleSlot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleSlot(
      id: serializer.fromJson<int>(json['id']),
      weekday: serializer.fromJson<int>(json['weekday']),
      startMin: serializer.fromJson<int>(json['startMin']),
      endMin: serializer.fromJson<int>(json['endMin']),
      title: serializer.fromJson<String>(json['title']),
      activity: $ScheduleSlotsTable.$converteractivity.fromJson(
        serializer.fromJson<String>(json['activity']),
      ),
      zoneId: serializer.fromJson<int?>(json['zoneId']),
      locationText: serializer.fromJson<String?>(json['locationText']),
      weekFrom: serializer.fromJson<int>(json['weekFrom']),
      weekTo: serializer.fromJson<int>(json['weekTo']),
      weeksMask: serializer.fromJson<int>(json['weeksMask']),
      fromPeriod: serializer.fromJson<int?>(json['fromPeriod']),
      toPeriod: serializer.fromJson<int?>(json['toPeriod']),
      enabled: serializer.fromJson<bool>(json['enabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'weekday': serializer.toJson<int>(weekday),
      'startMin': serializer.toJson<int>(startMin),
      'endMin': serializer.toJson<int>(endMin),
      'title': serializer.toJson<String>(title),
      'activity': serializer.toJson<String>(
        $ScheduleSlotsTable.$converteractivity.toJson(activity),
      ),
      'zoneId': serializer.toJson<int?>(zoneId),
      'locationText': serializer.toJson<String?>(locationText),
      'weekFrom': serializer.toJson<int>(weekFrom),
      'weekTo': serializer.toJson<int>(weekTo),
      'weeksMask': serializer.toJson<int>(weeksMask),
      'fromPeriod': serializer.toJson<int?>(fromPeriod),
      'toPeriod': serializer.toJson<int?>(toPeriod),
      'enabled': serializer.toJson<bool>(enabled),
    };
  }

  ScheduleSlot copyWith({
    int? id,
    int? weekday,
    int? startMin,
    int? endMin,
    String? title,
    Activity? activity,
    Value<int?> zoneId = const Value.absent(),
    Value<String?> locationText = const Value.absent(),
    int? weekFrom,
    int? weekTo,
    int? weeksMask,
    Value<int?> fromPeriod = const Value.absent(),
    Value<int?> toPeriod = const Value.absent(),
    bool? enabled,
  }) => ScheduleSlot(
    id: id ?? this.id,
    weekday: weekday ?? this.weekday,
    startMin: startMin ?? this.startMin,
    endMin: endMin ?? this.endMin,
    title: title ?? this.title,
    activity: activity ?? this.activity,
    zoneId: zoneId.present ? zoneId.value : this.zoneId,
    locationText: locationText.present ? locationText.value : this.locationText,
    weekFrom: weekFrom ?? this.weekFrom,
    weekTo: weekTo ?? this.weekTo,
    weeksMask: weeksMask ?? this.weeksMask,
    fromPeriod: fromPeriod.present ? fromPeriod.value : this.fromPeriod,
    toPeriod: toPeriod.present ? toPeriod.value : this.toPeriod,
    enabled: enabled ?? this.enabled,
  );
  ScheduleSlot copyWithCompanion(ScheduleSlotsCompanion data) {
    return ScheduleSlot(
      id: data.id.present ? data.id.value : this.id,
      weekday: data.weekday.present ? data.weekday.value : this.weekday,
      startMin: data.startMin.present ? data.startMin.value : this.startMin,
      endMin: data.endMin.present ? data.endMin.value : this.endMin,
      title: data.title.present ? data.title.value : this.title,
      activity: data.activity.present ? data.activity.value : this.activity,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      locationText: data.locationText.present
          ? data.locationText.value
          : this.locationText,
      weekFrom: data.weekFrom.present ? data.weekFrom.value : this.weekFrom,
      weekTo: data.weekTo.present ? data.weekTo.value : this.weekTo,
      weeksMask: data.weeksMask.present ? data.weeksMask.value : this.weeksMask,
      fromPeriod: data.fromPeriod.present
          ? data.fromPeriod.value
          : this.fromPeriod,
      toPeriod: data.toPeriod.present ? data.toPeriod.value : this.toPeriod,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleSlot(')
          ..write('id: $id, ')
          ..write('weekday: $weekday, ')
          ..write('startMin: $startMin, ')
          ..write('endMin: $endMin, ')
          ..write('title: $title, ')
          ..write('activity: $activity, ')
          ..write('zoneId: $zoneId, ')
          ..write('locationText: $locationText, ')
          ..write('weekFrom: $weekFrom, ')
          ..write('weekTo: $weekTo, ')
          ..write('weeksMask: $weeksMask, ')
          ..write('fromPeriod: $fromPeriod, ')
          ..write('toPeriod: $toPeriod, ')
          ..write('enabled: $enabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    weekday,
    startMin,
    endMin,
    title,
    activity,
    zoneId,
    locationText,
    weekFrom,
    weekTo,
    weeksMask,
    fromPeriod,
    toPeriod,
    enabled,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleSlot &&
          other.id == this.id &&
          other.weekday == this.weekday &&
          other.startMin == this.startMin &&
          other.endMin == this.endMin &&
          other.title == this.title &&
          other.activity == this.activity &&
          other.zoneId == this.zoneId &&
          other.locationText == this.locationText &&
          other.weekFrom == this.weekFrom &&
          other.weekTo == this.weekTo &&
          other.weeksMask == this.weeksMask &&
          other.fromPeriod == this.fromPeriod &&
          other.toPeriod == this.toPeriod &&
          other.enabled == this.enabled);
}

class ScheduleSlotsCompanion extends UpdateCompanion<ScheduleSlot> {
  final Value<int> id;
  final Value<int> weekday;
  final Value<int> startMin;
  final Value<int> endMin;
  final Value<String> title;
  final Value<Activity> activity;
  final Value<int?> zoneId;
  final Value<String?> locationText;
  final Value<int> weekFrom;
  final Value<int> weekTo;
  final Value<int> weeksMask;
  final Value<int?> fromPeriod;
  final Value<int?> toPeriod;
  final Value<bool> enabled;
  const ScheduleSlotsCompanion({
    this.id = const Value.absent(),
    this.weekday = const Value.absent(),
    this.startMin = const Value.absent(),
    this.endMin = const Value.absent(),
    this.title = const Value.absent(),
    this.activity = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.locationText = const Value.absent(),
    this.weekFrom = const Value.absent(),
    this.weekTo = const Value.absent(),
    this.weeksMask = const Value.absent(),
    this.fromPeriod = const Value.absent(),
    this.toPeriod = const Value.absent(),
    this.enabled = const Value.absent(),
  });
  ScheduleSlotsCompanion.insert({
    this.id = const Value.absent(),
    required int weekday,
    required int startMin,
    required int endMin,
    required String title,
    this.activity = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.locationText = const Value.absent(),
    this.weekFrom = const Value.absent(),
    this.weekTo = const Value.absent(),
    this.weeksMask = const Value.absent(),
    this.fromPeriod = const Value.absent(),
    this.toPeriod = const Value.absent(),
    this.enabled = const Value.absent(),
  }) : weekday = Value(weekday),
       startMin = Value(startMin),
       endMin = Value(endMin),
       title = Value(title);
  static Insertable<ScheduleSlot> custom({
    Expression<int>? id,
    Expression<int>? weekday,
    Expression<int>? startMin,
    Expression<int>? endMin,
    Expression<String>? title,
    Expression<String>? activity,
    Expression<int>? zoneId,
    Expression<String>? locationText,
    Expression<int>? weekFrom,
    Expression<int>? weekTo,
    Expression<int>? weeksMask,
    Expression<int>? fromPeriod,
    Expression<int>? toPeriod,
    Expression<bool>? enabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (weekday != null) 'weekday': weekday,
      if (startMin != null) 'start_min': startMin,
      if (endMin != null) 'end_min': endMin,
      if (title != null) 'title': title,
      if (activity != null) 'activity': activity,
      if (zoneId != null) 'zone_id': zoneId,
      if (locationText != null) 'location_text': locationText,
      if (weekFrom != null) 'week_from': weekFrom,
      if (weekTo != null) 'week_to': weekTo,
      if (weeksMask != null) 'weeks_mask': weeksMask,
      if (fromPeriod != null) 'from_period': fromPeriod,
      if (toPeriod != null) 'to_period': toPeriod,
      if (enabled != null) 'enabled': enabled,
    });
  }

  ScheduleSlotsCompanion copyWith({
    Value<int>? id,
    Value<int>? weekday,
    Value<int>? startMin,
    Value<int>? endMin,
    Value<String>? title,
    Value<Activity>? activity,
    Value<int?>? zoneId,
    Value<String?>? locationText,
    Value<int>? weekFrom,
    Value<int>? weekTo,
    Value<int>? weeksMask,
    Value<int?>? fromPeriod,
    Value<int?>? toPeriod,
    Value<bool>? enabled,
  }) {
    return ScheduleSlotsCompanion(
      id: id ?? this.id,
      weekday: weekday ?? this.weekday,
      startMin: startMin ?? this.startMin,
      endMin: endMin ?? this.endMin,
      title: title ?? this.title,
      activity: activity ?? this.activity,
      zoneId: zoneId ?? this.zoneId,
      locationText: locationText ?? this.locationText,
      weekFrom: weekFrom ?? this.weekFrom,
      weekTo: weekTo ?? this.weekTo,
      weeksMask: weeksMask ?? this.weeksMask,
      fromPeriod: fromPeriod ?? this.fromPeriod,
      toPeriod: toPeriod ?? this.toPeriod,
      enabled: enabled ?? this.enabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (weekday.present) {
      map['weekday'] = Variable<int>(weekday.value);
    }
    if (startMin.present) {
      map['start_min'] = Variable<int>(startMin.value);
    }
    if (endMin.present) {
      map['end_min'] = Variable<int>(endMin.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (activity.present) {
      map['activity'] = Variable<String>(
        $ScheduleSlotsTable.$converteractivity.toSql(activity.value),
      );
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<int>(zoneId.value);
    }
    if (locationText.present) {
      map['location_text'] = Variable<String>(locationText.value);
    }
    if (weekFrom.present) {
      map['week_from'] = Variable<int>(weekFrom.value);
    }
    if (weekTo.present) {
      map['week_to'] = Variable<int>(weekTo.value);
    }
    if (weeksMask.present) {
      map['weeks_mask'] = Variable<int>(weeksMask.value);
    }
    if (fromPeriod.present) {
      map['from_period'] = Variable<int>(fromPeriod.value);
    }
    if (toPeriod.present) {
      map['to_period'] = Variable<int>(toPeriod.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleSlotsCompanion(')
          ..write('id: $id, ')
          ..write('weekday: $weekday, ')
          ..write('startMin: $startMin, ')
          ..write('endMin: $endMin, ')
          ..write('title: $title, ')
          ..write('activity: $activity, ')
          ..write('zoneId: $zoneId, ')
          ..write('locationText: $locationText, ')
          ..write('weekFrom: $weekFrom, ')
          ..write('weekTo: $weekTo, ')
          ..write('weeksMask: $weeksMask, ')
          ..write('fromPeriod: $fromPeriod, ')
          ..write('toPeriod: $toPeriod, ')
          ..write('enabled: $enabled')
          ..write(')'))
        .toString();
  }
}

class $TimetablePrefsTable extends TimetablePrefs
    with TableInfo<$TimetablePrefsTable, TimetablePref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TimetablePrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _periodsJsonMeta = const VerificationMeta(
    'periodsJson',
  );
  @override
  late final GeneratedColumn<String> periodsJson = GeneratedColumn<String>(
    'periods_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _semesterStartMeta = const VerificationMeta(
    'semesterStart',
  );
  @override
  late final GeneratedColumn<String> semesterStart = GeneratedColumn<String>(
    'semester_start',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxWeekMeta = const VerificationMeta(
    'maxWeek',
  );
  @override
  late final GeneratedColumn<int> maxWeek = GeneratedColumn<int>(
    'max_week',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    periodsJson,
    semesterStart,
    maxWeek,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'timetable_prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<TimetablePref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('periods_json')) {
      context.handle(
        _periodsJsonMeta,
        periodsJson.isAcceptableOrUnknown(
          data['periods_json']!,
          _periodsJsonMeta,
        ),
      );
    }
    if (data.containsKey('semester_start')) {
      context.handle(
        _semesterStartMeta,
        semesterStart.isAcceptableOrUnknown(
          data['semester_start']!,
          _semesterStartMeta,
        ),
      );
    }
    if (data.containsKey('max_week')) {
      context.handle(
        _maxWeekMeta,
        maxWeek.isAcceptableOrUnknown(data['max_week']!, _maxWeekMeta),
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
  TimetablePref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TimetablePref(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      periodsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}periods_json'],
      )!,
      semesterStart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}semester_start'],
      ),
      maxWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_week'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TimetablePrefsTable createAlias(String alias) {
    return $TimetablePrefsTable(attachedDatabase, alias);
  }
}

class TimetablePref extends DataClass implements Insertable<TimetablePref> {
  final int id;

  /// JSON 数组：[{"i":1,"s":510,"e":550}, …]
  final String periodsJson;

  /// 学期开学日（yyyy-MM-dd），用于把「今天」换算成第几周；截图导入可为空。
  final String? semesterStart;

  /// 这学期的最大周数（PDF 周次列数）；空则界面按 18 周兜底。
  final int? maxWeek;
  final DateTime updatedAt;
  const TimetablePref({
    required this.id,
    required this.periodsJson,
    this.semesterStart,
    this.maxWeek,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['periods_json'] = Variable<String>(periodsJson);
    if (!nullToAbsent || semesterStart != null) {
      map['semester_start'] = Variable<String>(semesterStart);
    }
    if (!nullToAbsent || maxWeek != null) {
      map['max_week'] = Variable<int>(maxWeek);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TimetablePrefsCompanion toCompanion(bool nullToAbsent) {
    return TimetablePrefsCompanion(
      id: Value(id),
      periodsJson: Value(periodsJson),
      semesterStart: semesterStart == null && nullToAbsent
          ? const Value.absent()
          : Value(semesterStart),
      maxWeek: maxWeek == null && nullToAbsent
          ? const Value.absent()
          : Value(maxWeek),
      updatedAt: Value(updatedAt),
    );
  }

  factory TimetablePref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TimetablePref(
      id: serializer.fromJson<int>(json['id']),
      periodsJson: serializer.fromJson<String>(json['periodsJson']),
      semesterStart: serializer.fromJson<String?>(json['semesterStart']),
      maxWeek: serializer.fromJson<int?>(json['maxWeek']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'periodsJson': serializer.toJson<String>(periodsJson),
      'semesterStart': serializer.toJson<String?>(semesterStart),
      'maxWeek': serializer.toJson<int?>(maxWeek),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TimetablePref copyWith({
    int? id,
    String? periodsJson,
    Value<String?> semesterStart = const Value.absent(),
    Value<int?> maxWeek = const Value.absent(),
    DateTime? updatedAt,
  }) => TimetablePref(
    id: id ?? this.id,
    periodsJson: periodsJson ?? this.periodsJson,
    semesterStart: semesterStart.present
        ? semesterStart.value
        : this.semesterStart,
    maxWeek: maxWeek.present ? maxWeek.value : this.maxWeek,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TimetablePref copyWithCompanion(TimetablePrefsCompanion data) {
    return TimetablePref(
      id: data.id.present ? data.id.value : this.id,
      periodsJson: data.periodsJson.present
          ? data.periodsJson.value
          : this.periodsJson,
      semesterStart: data.semesterStart.present
          ? data.semesterStart.value
          : this.semesterStart,
      maxWeek: data.maxWeek.present ? data.maxWeek.value : this.maxWeek,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TimetablePref(')
          ..write('id: $id, ')
          ..write('periodsJson: $periodsJson, ')
          ..write('semesterStart: $semesterStart, ')
          ..write('maxWeek: $maxWeek, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, periodsJson, semesterStart, maxWeek, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TimetablePref &&
          other.id == this.id &&
          other.periodsJson == this.periodsJson &&
          other.semesterStart == this.semesterStart &&
          other.maxWeek == this.maxWeek &&
          other.updatedAt == this.updatedAt);
}

class TimetablePrefsCompanion extends UpdateCompanion<TimetablePref> {
  final Value<int> id;
  final Value<String> periodsJson;
  final Value<String?> semesterStart;
  final Value<int?> maxWeek;
  final Value<DateTime> updatedAt;
  const TimetablePrefsCompanion({
    this.id = const Value.absent(),
    this.periodsJson = const Value.absent(),
    this.semesterStart = const Value.absent(),
    this.maxWeek = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TimetablePrefsCompanion.insert({
    this.id = const Value.absent(),
    this.periodsJson = const Value.absent(),
    this.semesterStart = const Value.absent(),
    this.maxWeek = const Value.absent(),
    required DateTime updatedAt,
  }) : updatedAt = Value(updatedAt);
  static Insertable<TimetablePref> custom({
    Expression<int>? id,
    Expression<String>? periodsJson,
    Expression<String>? semesterStart,
    Expression<int>? maxWeek,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (periodsJson != null) 'periods_json': periodsJson,
      if (semesterStart != null) 'semester_start': semesterStart,
      if (maxWeek != null) 'max_week': maxWeek,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TimetablePrefsCompanion copyWith({
    Value<int>? id,
    Value<String>? periodsJson,
    Value<String?>? semesterStart,
    Value<int?>? maxWeek,
    Value<DateTime>? updatedAt,
  }) {
    return TimetablePrefsCompanion(
      id: id ?? this.id,
      periodsJson: periodsJson ?? this.periodsJson,
      semesterStart: semesterStart ?? this.semesterStart,
      maxWeek: maxWeek ?? this.maxWeek,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (periodsJson.present) {
      map['periods_json'] = Variable<String>(periodsJson.value);
    }
    if (semesterStart.present) {
      map['semester_start'] = Variable<String>(semesterStart.value);
    }
    if (maxWeek.present) {
      map['max_week'] = Variable<int>(maxWeek.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimetablePrefsCompanion(')
          ..write('id: $id, ')
          ..write('periodsJson: $periodsJson, ')
          ..write('semesterStart: $semesterStart, ')
          ..write('maxWeek: $maxWeek, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $UnscheduledCoursesTable extends UnscheduledCourses
    with TableInfo<$UnscheduledCoursesTable, UnscheduledCourse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnscheduledCoursesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _creditsMeta = const VerificationMeta(
    'credits',
  );
  @override
  late final GeneratedColumn<String> credits = GeneratedColumn<String>(
    'credits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, credits];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unscheduled_courses';
  @override
  VerificationContext validateIntegrity(
    Insertable<UnscheduledCourse> instance, {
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
    if (data.containsKey('credits')) {
      context.handle(
        _creditsMeta,
        credits.isAcceptableOrUnknown(data['credits']!, _creditsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UnscheduledCourse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnscheduledCourse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      credits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credits'],
      )!,
    );
  }

  @override
  $UnscheduledCoursesTable createAlias(String alias) {
    return $UnscheduledCoursesTable(attachedDatabase, alias);
  }
}

class UnscheduledCourse extends DataClass
    implements Insertable<UnscheduledCourse> {
  final int id;
  final String title;

  /// 学分/学时原文，如 `32.0/2.0`；没有就空串。
  final String credits;
  const UnscheduledCourse({
    required this.id,
    required this.title,
    required this.credits,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['credits'] = Variable<String>(credits);
    return map;
  }

  UnscheduledCoursesCompanion toCompanion(bool nullToAbsent) {
    return UnscheduledCoursesCompanion(
      id: Value(id),
      title: Value(title),
      credits: Value(credits),
    );
  }

  factory UnscheduledCourse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnscheduledCourse(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      credits: serializer.fromJson<String>(json['credits']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'credits': serializer.toJson<String>(credits),
    };
  }

  UnscheduledCourse copyWith({int? id, String? title, String? credits}) =>
      UnscheduledCourse(
        id: id ?? this.id,
        title: title ?? this.title,
        credits: credits ?? this.credits,
      );
  UnscheduledCourse copyWithCompanion(UnscheduledCoursesCompanion data) {
    return UnscheduledCourse(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      credits: data.credits.present ? data.credits.value : this.credits,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnscheduledCourse(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('credits: $credits')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, credits);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnscheduledCourse &&
          other.id == this.id &&
          other.title == this.title &&
          other.credits == this.credits);
}

class UnscheduledCoursesCompanion extends UpdateCompanion<UnscheduledCourse> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> credits;
  const UnscheduledCoursesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.credits = const Value.absent(),
  });
  UnscheduledCoursesCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.credits = const Value.absent(),
  }) : title = Value(title);
  static Insertable<UnscheduledCourse> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? credits,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (credits != null) 'credits': credits,
    });
  }

  UnscheduledCoursesCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? credits,
  }) {
    return UnscheduledCoursesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      credits: credits ?? this.credits,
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
    if (credits.present) {
      map['credits'] = Variable<String>(credits.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnscheduledCoursesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('credits: $credits')
          ..write(')'))
        .toString();
  }
}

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
  static const VerificationMeta _tempUnitMeta = const VerificationMeta(
    'tempUnit',
  );
  @override
  late final GeneratedColumn<String> tempUnit = GeneratedColumn<String>(
    'temp_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('C'),
  );
  static const VerificationMeta _tempBiasCMeta = const VerificationMeta(
    'tempBiasC',
  );
  @override
  late final GeneratedColumn<double> tempBiasC = GeneratedColumn<double>(
    'temp_bias_c',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _defaultCityIdMeta = const VerificationMeta(
    'defaultCityId',
  );
  @override
  late final GeneratedColumn<int> defaultCityId = GeneratedColumn<int>(
    'default_city_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cities (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _notifyEnabledMeta = const VerificationMeta(
    'notifyEnabled',
  );
  @override
  late final GeneratedColumn<bool> notifyEnabled = GeneratedColumn<bool>(
    'notify_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notify_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _notifyHourMeta = const VerificationMeta(
    'notifyHour',
  );
  @override
  late final GeneratedColumn<int> notifyHour = GeneratedColumn<int>(
    'notify_hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(7),
  );
  static const VerificationMeta _notifyMinuteMeta = const VerificationMeta(
    'notifyMinute',
  );
  @override
  late final GeneratedColumn<int> notifyMinute = GeneratedColumn<int>(
    'notify_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _algoVersionMeta = const VerificationMeta(
    'algoVersion',
  );
  @override
  late final GeneratedColumn<String> algoVersion = GeneratedColumn<String>(
    'algo_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('v1'),
  );
  static const VerificationMeta _guideVersionMeta = const VerificationMeta(
    'guideVersion',
  );
  @override
  late final GeneratedColumn<int> guideVersion = GeneratedColumn<int>(
    'guide_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tempUnit,
    tempBiasC,
    defaultCityId,
    notifyEnabled,
    notifyHour,
    notifyMinute,
    algoVersion,
    guideVersion,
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
    if (data.containsKey('temp_unit')) {
      context.handle(
        _tempUnitMeta,
        tempUnit.isAcceptableOrUnknown(data['temp_unit']!, _tempUnitMeta),
      );
    }
    if (data.containsKey('temp_bias_c')) {
      context.handle(
        _tempBiasCMeta,
        tempBiasC.isAcceptableOrUnknown(data['temp_bias_c']!, _tempBiasCMeta),
      );
    }
    if (data.containsKey('default_city_id')) {
      context.handle(
        _defaultCityIdMeta,
        defaultCityId.isAcceptableOrUnknown(
          data['default_city_id']!,
          _defaultCityIdMeta,
        ),
      );
    }
    if (data.containsKey('notify_enabled')) {
      context.handle(
        _notifyEnabledMeta,
        notifyEnabled.isAcceptableOrUnknown(
          data['notify_enabled']!,
          _notifyEnabledMeta,
        ),
      );
    }
    if (data.containsKey('notify_hour')) {
      context.handle(
        _notifyHourMeta,
        notifyHour.isAcceptableOrUnknown(data['notify_hour']!, _notifyHourMeta),
      );
    }
    if (data.containsKey('notify_minute')) {
      context.handle(
        _notifyMinuteMeta,
        notifyMinute.isAcceptableOrUnknown(
          data['notify_minute']!,
          _notifyMinuteMeta,
        ),
      );
    }
    if (data.containsKey('algo_version')) {
      context.handle(
        _algoVersionMeta,
        algoVersion.isAcceptableOrUnknown(
          data['algo_version']!,
          _algoVersionMeta,
        ),
      );
    }
    if (data.containsKey('guide_version')) {
      context.handle(
        _guideVersionMeta,
        guideVersion.isAcceptableOrUnknown(
          data['guide_version']!,
          _guideVersionMeta,
        ),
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
      tempUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}temp_unit'],
      )!,
      tempBiasC: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_bias_c'],
      )!,
      defaultCityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_city_id'],
      ),
      notifyEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notify_enabled'],
      )!,
      notifyHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notify_hour'],
      )!,
      notifyMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notify_minute'],
      )!,
      algoVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algo_version'],
      )!,
      guideVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}guide_version'],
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
  final String tempUnit;

  /// 个体冷热偏移（℃）。由反馈累积，clamp 在 ±4。
  final double tempBiasC;
  final int? defaultCityId;
  final bool notifyEnabled;
  final int notifyHour;
  final int notifyMinute;
  final String algoVersion;

  /// 已看过的引导版本（R21）：0 = 新用户还没看过；等于当前版本 = 不再自动弹。
  /// 老库迁移时（v9→v10）视为已看当前版本；仅「新手引导」走完/跳过才写入。
  final int guideVersion;
  final DateTime createdAt;
  final DateTime updatedAt;
  const UserProfile({
    required this.id,
    required this.tempUnit,
    required this.tempBiasC,
    this.defaultCityId,
    required this.notifyEnabled,
    required this.notifyHour,
    required this.notifyMinute,
    required this.algoVersion,
    required this.guideVersion,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['temp_unit'] = Variable<String>(tempUnit);
    map['temp_bias_c'] = Variable<double>(tempBiasC);
    if (!nullToAbsent || defaultCityId != null) {
      map['default_city_id'] = Variable<int>(defaultCityId);
    }
    map['notify_enabled'] = Variable<bool>(notifyEnabled);
    map['notify_hour'] = Variable<int>(notifyHour);
    map['notify_minute'] = Variable<int>(notifyMinute);
    map['algo_version'] = Variable<String>(algoVersion);
    map['guide_version'] = Variable<int>(guideVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      id: Value(id),
      tempUnit: Value(tempUnit),
      tempBiasC: Value(tempBiasC),
      defaultCityId: defaultCityId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultCityId),
      notifyEnabled: Value(notifyEnabled),
      notifyHour: Value(notifyHour),
      notifyMinute: Value(notifyMinute),
      algoVersion: Value(algoVersion),
      guideVersion: Value(guideVersion),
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
      tempUnit: serializer.fromJson<String>(json['tempUnit']),
      tempBiasC: serializer.fromJson<double>(json['tempBiasC']),
      defaultCityId: serializer.fromJson<int?>(json['defaultCityId']),
      notifyEnabled: serializer.fromJson<bool>(json['notifyEnabled']),
      notifyHour: serializer.fromJson<int>(json['notifyHour']),
      notifyMinute: serializer.fromJson<int>(json['notifyMinute']),
      algoVersion: serializer.fromJson<String>(json['algoVersion']),
      guideVersion: serializer.fromJson<int>(json['guideVersion']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'tempUnit': serializer.toJson<String>(tempUnit),
      'tempBiasC': serializer.toJson<double>(tempBiasC),
      'defaultCityId': serializer.toJson<int?>(defaultCityId),
      'notifyEnabled': serializer.toJson<bool>(notifyEnabled),
      'notifyHour': serializer.toJson<int>(notifyHour),
      'notifyMinute': serializer.toJson<int>(notifyMinute),
      'algoVersion': serializer.toJson<String>(algoVersion),
      'guideVersion': serializer.toJson<int>(guideVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserProfile copyWith({
    int? id,
    String? tempUnit,
    double? tempBiasC,
    Value<int?> defaultCityId = const Value.absent(),
    bool? notifyEnabled,
    int? notifyHour,
    int? notifyMinute,
    String? algoVersion,
    int? guideVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserProfile(
    id: id ?? this.id,
    tempUnit: tempUnit ?? this.tempUnit,
    tempBiasC: tempBiasC ?? this.tempBiasC,
    defaultCityId: defaultCityId.present
        ? defaultCityId.value
        : this.defaultCityId,
    notifyEnabled: notifyEnabled ?? this.notifyEnabled,
    notifyHour: notifyHour ?? this.notifyHour,
    notifyMinute: notifyMinute ?? this.notifyMinute,
    algoVersion: algoVersion ?? this.algoVersion,
    guideVersion: guideVersion ?? this.guideVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserProfile copyWithCompanion(UserProfilesCompanion data) {
    return UserProfile(
      id: data.id.present ? data.id.value : this.id,
      tempUnit: data.tempUnit.present ? data.tempUnit.value : this.tempUnit,
      tempBiasC: data.tempBiasC.present ? data.tempBiasC.value : this.tempBiasC,
      defaultCityId: data.defaultCityId.present
          ? data.defaultCityId.value
          : this.defaultCityId,
      notifyEnabled: data.notifyEnabled.present
          ? data.notifyEnabled.value
          : this.notifyEnabled,
      notifyHour: data.notifyHour.present
          ? data.notifyHour.value
          : this.notifyHour,
      notifyMinute: data.notifyMinute.present
          ? data.notifyMinute.value
          : this.notifyMinute,
      algoVersion: data.algoVersion.present
          ? data.algoVersion.value
          : this.algoVersion,
      guideVersion: data.guideVersion.present
          ? data.guideVersion.value
          : this.guideVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfile(')
          ..write('id: $id, ')
          ..write('tempUnit: $tempUnit, ')
          ..write('tempBiasC: $tempBiasC, ')
          ..write('defaultCityId: $defaultCityId, ')
          ..write('notifyEnabled: $notifyEnabled, ')
          ..write('notifyHour: $notifyHour, ')
          ..write('notifyMinute: $notifyMinute, ')
          ..write('algoVersion: $algoVersion, ')
          ..write('guideVersion: $guideVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tempUnit,
    tempBiasC,
    defaultCityId,
    notifyEnabled,
    notifyHour,
    notifyMinute,
    algoVersion,
    guideVersion,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfile &&
          other.id == this.id &&
          other.tempUnit == this.tempUnit &&
          other.tempBiasC == this.tempBiasC &&
          other.defaultCityId == this.defaultCityId &&
          other.notifyEnabled == this.notifyEnabled &&
          other.notifyHour == this.notifyHour &&
          other.notifyMinute == this.notifyMinute &&
          other.algoVersion == this.algoVersion &&
          other.guideVersion == this.guideVersion &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfile> {
  final Value<int> id;
  final Value<String> tempUnit;
  final Value<double> tempBiasC;
  final Value<int?> defaultCityId;
  final Value<bool> notifyEnabled;
  final Value<int> notifyHour;
  final Value<int> notifyMinute;
  final Value<String> algoVersion;
  final Value<int> guideVersion;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const UserProfilesCompanion({
    this.id = const Value.absent(),
    this.tempUnit = const Value.absent(),
    this.tempBiasC = const Value.absent(),
    this.defaultCityId = const Value.absent(),
    this.notifyEnabled = const Value.absent(),
    this.notifyHour = const Value.absent(),
    this.notifyMinute = const Value.absent(),
    this.algoVersion = const Value.absent(),
    this.guideVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.tempUnit = const Value.absent(),
    this.tempBiasC = const Value.absent(),
    this.defaultCityId = const Value.absent(),
    this.notifyEnabled = const Value.absent(),
    this.notifyHour = const Value.absent(),
    this.notifyMinute = const Value.absent(),
    this.algoVersion = const Value.absent(),
    this.guideVersion = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<UserProfile> custom({
    Expression<int>? id,
    Expression<String>? tempUnit,
    Expression<double>? tempBiasC,
    Expression<int>? defaultCityId,
    Expression<bool>? notifyEnabled,
    Expression<int>? notifyHour,
    Expression<int>? notifyMinute,
    Expression<String>? algoVersion,
    Expression<int>? guideVersion,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tempUnit != null) 'temp_unit': tempUnit,
      if (tempBiasC != null) 'temp_bias_c': tempBiasC,
      if (defaultCityId != null) 'default_city_id': defaultCityId,
      if (notifyEnabled != null) 'notify_enabled': notifyEnabled,
      if (notifyHour != null) 'notify_hour': notifyHour,
      if (notifyMinute != null) 'notify_minute': notifyMinute,
      if (algoVersion != null) 'algo_version': algoVersion,
      if (guideVersion != null) 'guide_version': guideVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  UserProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? tempUnit,
    Value<double>? tempBiasC,
    Value<int?>? defaultCityId,
    Value<bool>? notifyEnabled,
    Value<int>? notifyHour,
    Value<int>? notifyMinute,
    Value<String>? algoVersion,
    Value<int>? guideVersion,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return UserProfilesCompanion(
      id: id ?? this.id,
      tempUnit: tempUnit ?? this.tempUnit,
      tempBiasC: tempBiasC ?? this.tempBiasC,
      defaultCityId: defaultCityId ?? this.defaultCityId,
      notifyEnabled: notifyEnabled ?? this.notifyEnabled,
      notifyHour: notifyHour ?? this.notifyHour,
      notifyMinute: notifyMinute ?? this.notifyMinute,
      algoVersion: algoVersion ?? this.algoVersion,
      guideVersion: guideVersion ?? this.guideVersion,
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
    if (tempUnit.present) {
      map['temp_unit'] = Variable<String>(tempUnit.value);
    }
    if (tempBiasC.present) {
      map['temp_bias_c'] = Variable<double>(tempBiasC.value);
    }
    if (defaultCityId.present) {
      map['default_city_id'] = Variable<int>(defaultCityId.value);
    }
    if (notifyEnabled.present) {
      map['notify_enabled'] = Variable<bool>(notifyEnabled.value);
    }
    if (notifyHour.present) {
      map['notify_hour'] = Variable<int>(notifyHour.value);
    }
    if (notifyMinute.present) {
      map['notify_minute'] = Variable<int>(notifyMinute.value);
    }
    if (algoVersion.present) {
      map['algo_version'] = Variable<String>(algoVersion.value);
    }
    if (guideVersion.present) {
      map['guide_version'] = Variable<int>(guideVersion.value);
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
          ..write('tempUnit: $tempUnit, ')
          ..write('tempBiasC: $tempBiasC, ')
          ..write('defaultCityId: $defaultCityId, ')
          ..write('notifyEnabled: $notifyEnabled, ')
          ..write('notifyHour: $notifyHour, ')
          ..write('notifyMinute: $notifyMinute, ')
          ..write('algoVersion: $algoVersion, ')
          ..write('guideVersion: $guideVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AlgorithmConfigsTable extends AlgorithmConfigs
    with TableInfo<$AlgorithmConfigsTable, AlgorithmConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlgorithmConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paramsJsonMeta = const VerificationMeta(
    'paramsJson',
  );
  @override
  late final GeneratedColumn<String> paramsJson = GeneratedColumn<String>(
    'params_json',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, paramsJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'algorithm_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlgorithmConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('params_json')) {
      context.handle(
        _paramsJsonMeta,
        paramsJson.isAcceptableOrUnknown(data['params_json']!, _paramsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_paramsJsonMeta);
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
  AlgorithmConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlgorithmConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paramsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}params_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AlgorithmConfigsTable createAlias(String alias) {
    return $AlgorithmConfigsTable(attachedDatabase, alias);
  }
}

class AlgorithmConfig extends DataClass implements Insertable<AlgorithmConfig> {
  final int id;
  final String paramsJson;
  final DateTime updatedAt;
  const AlgorithmConfig({
    required this.id,
    required this.paramsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['params_json'] = Variable<String>(paramsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AlgorithmConfigsCompanion toCompanion(bool nullToAbsent) {
    return AlgorithmConfigsCompanion(
      id: Value(id),
      paramsJson: Value(paramsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory AlgorithmConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlgorithmConfig(
      id: serializer.fromJson<int>(json['id']),
      paramsJson: serializer.fromJson<String>(json['paramsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paramsJson': serializer.toJson<String>(paramsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AlgorithmConfig copyWith({
    int? id,
    String? paramsJson,
    DateTime? updatedAt,
  }) => AlgorithmConfig(
    id: id ?? this.id,
    paramsJson: paramsJson ?? this.paramsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AlgorithmConfig copyWithCompanion(AlgorithmConfigsCompanion data) {
    return AlgorithmConfig(
      id: data.id.present ? data.id.value : this.id,
      paramsJson: data.paramsJson.present
          ? data.paramsJson.value
          : this.paramsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlgorithmConfig(')
          ..write('id: $id, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, paramsJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlgorithmConfig &&
          other.id == this.id &&
          other.paramsJson == this.paramsJson &&
          other.updatedAt == this.updatedAt);
}

class AlgorithmConfigsCompanion extends UpdateCompanion<AlgorithmConfig> {
  final Value<int> id;
  final Value<String> paramsJson;
  final Value<DateTime> updatedAt;
  const AlgorithmConfigsCompanion({
    this.id = const Value.absent(),
    this.paramsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  AlgorithmConfigsCompanion.insert({
    this.id = const Value.absent(),
    required String paramsJson,
    required DateTime updatedAt,
  }) : paramsJson = Value(paramsJson),
       updatedAt = Value(updatedAt);
  static Insertable<AlgorithmConfig> custom({
    Expression<int>? id,
    Expression<String>? paramsJson,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paramsJson != null) 'params_json': paramsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  AlgorithmConfigsCompanion copyWith({
    Value<int>? id,
    Value<String>? paramsJson,
    Value<DateTime>? updatedAt,
  }) {
    return AlgorithmConfigsCompanion(
      id: id ?? this.id,
      paramsJson: paramsJson ?? this.paramsJson,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paramsJson.present) {
      map['params_json'] = Variable<String>(paramsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlgorithmConfigsCompanion(')
          ..write('id: $id, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CalibrationBinsTable extends CalibrationBins
    with TableInfo<$CalibrationBinsTable, CalibrationBin> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalibrationBinsTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<CalibrationLevel, String> level =
      GeneratedColumn<String>(
        'level',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('coarse'),
      ).withConverter<CalibrationLevel>($CalibrationBinsTable.$converterlevel);
  static const VerificationMeta _tempLoMeta = const VerificationMeta('tempLo');
  @override
  late final GeneratedColumn<double> tempLo = GeneratedColumn<double>(
    'temp_lo',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tempHiMeta = const VerificationMeta('tempHi');
  @override
  late final GeneratedColumn<double> tempHi = GeneratedColumn<double>(
    'temp_hi',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rBiasMeta = const VerificationMeta('rBias');
  @override
  late final GeneratedColumn<double> rBias = GeneratedColumn<double>(
    'r_bias',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tempBiasCMeta = const VerificationMeta(
    'tempBiasC',
  );
  @override
  late final GeneratedColumn<double> tempBiasC = GeneratedColumn<double>(
    'temp_bias_c',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _samplesMeta = const VerificationMeta(
    'samples',
  );
  @override
  late final GeneratedColumn<int> samples = GeneratedColumn<int>(
    'samples',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    level,
    tempLo,
    tempHi,
    rBias,
    tempBiasC,
    samples,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calibration_bins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalibrationBin> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('temp_lo')) {
      context.handle(
        _tempLoMeta,
        tempLo.isAcceptableOrUnknown(data['temp_lo']!, _tempLoMeta),
      );
    } else if (isInserting) {
      context.missing(_tempLoMeta);
    }
    if (data.containsKey('temp_hi')) {
      context.handle(
        _tempHiMeta,
        tempHi.isAcceptableOrUnknown(data['temp_hi']!, _tempHiMeta),
      );
    } else if (isInserting) {
      context.missing(_tempHiMeta);
    }
    if (data.containsKey('r_bias')) {
      context.handle(
        _rBiasMeta,
        rBias.isAcceptableOrUnknown(data['r_bias']!, _rBiasMeta),
      );
    }
    if (data.containsKey('temp_bias_c')) {
      context.handle(
        _tempBiasCMeta,
        tempBiasC.isAcceptableOrUnknown(data['temp_bias_c']!, _tempBiasCMeta),
      );
    }
    if (data.containsKey('samples')) {
      context.handle(
        _samplesMeta,
        samples.isAcceptableOrUnknown(data['samples']!, _samplesMeta),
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
    {level, tempLo, tempHi},
  ];
  @override
  CalibrationBin map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalibrationBin(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      level: $CalibrationBinsTable.$converterlevel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}level'],
        )!,
      ),
      tempLo: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_lo'],
      )!,
      tempHi: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_hi'],
      )!,
      rBias: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}r_bias'],
      )!,
      tempBiasC: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temp_bias_c'],
      )!,
      samples: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}samples'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CalibrationBinsTable createAlias(String alias) {
    return $CalibrationBinsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalibrationLevel, String, String> $converterlevel =
      const EnumNameConverter<CalibrationLevel>(CalibrationLevel.values);
}

class CalibrationBin extends DataClass implements Insertable<CalibrationBin> {
  final int id;
  final CalibrationLevel level;
  final double tempLo;
  final double tempHi;
  final double rBias;
  final double tempBiasC;
  final int samples;
  final DateTime updatedAt;
  const CalibrationBin({
    required this.id,
    required this.level,
    required this.tempLo,
    required this.tempHi,
    required this.rBias,
    required this.tempBiasC,
    required this.samples,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['level'] = Variable<String>(
        $CalibrationBinsTable.$converterlevel.toSql(level),
      );
    }
    map['temp_lo'] = Variable<double>(tempLo);
    map['temp_hi'] = Variable<double>(tempHi);
    map['r_bias'] = Variable<double>(rBias);
    map['temp_bias_c'] = Variable<double>(tempBiasC);
    map['samples'] = Variable<int>(samples);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CalibrationBinsCompanion toCompanion(bool nullToAbsent) {
    return CalibrationBinsCompanion(
      id: Value(id),
      level: Value(level),
      tempLo: Value(tempLo),
      tempHi: Value(tempHi),
      rBias: Value(rBias),
      tempBiasC: Value(tempBiasC),
      samples: Value(samples),
      updatedAt: Value(updatedAt),
    );
  }

  factory CalibrationBin.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalibrationBin(
      id: serializer.fromJson<int>(json['id']),
      level: $CalibrationBinsTable.$converterlevel.fromJson(
        serializer.fromJson<String>(json['level']),
      ),
      tempLo: serializer.fromJson<double>(json['tempLo']),
      tempHi: serializer.fromJson<double>(json['tempHi']),
      rBias: serializer.fromJson<double>(json['rBias']),
      tempBiasC: serializer.fromJson<double>(json['tempBiasC']),
      samples: serializer.fromJson<int>(json['samples']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'level': serializer.toJson<String>(
        $CalibrationBinsTable.$converterlevel.toJson(level),
      ),
      'tempLo': serializer.toJson<double>(tempLo),
      'tempHi': serializer.toJson<double>(tempHi),
      'rBias': serializer.toJson<double>(rBias),
      'tempBiasC': serializer.toJson<double>(tempBiasC),
      'samples': serializer.toJson<int>(samples),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CalibrationBin copyWith({
    int? id,
    CalibrationLevel? level,
    double? tempLo,
    double? tempHi,
    double? rBias,
    double? tempBiasC,
    int? samples,
    DateTime? updatedAt,
  }) => CalibrationBin(
    id: id ?? this.id,
    level: level ?? this.level,
    tempLo: tempLo ?? this.tempLo,
    tempHi: tempHi ?? this.tempHi,
    rBias: rBias ?? this.rBias,
    tempBiasC: tempBiasC ?? this.tempBiasC,
    samples: samples ?? this.samples,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CalibrationBin copyWithCompanion(CalibrationBinsCompanion data) {
    return CalibrationBin(
      id: data.id.present ? data.id.value : this.id,
      level: data.level.present ? data.level.value : this.level,
      tempLo: data.tempLo.present ? data.tempLo.value : this.tempLo,
      tempHi: data.tempHi.present ? data.tempHi.value : this.tempHi,
      rBias: data.rBias.present ? data.rBias.value : this.rBias,
      tempBiasC: data.tempBiasC.present ? data.tempBiasC.value : this.tempBiasC,
      samples: data.samples.present ? data.samples.value : this.samples,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalibrationBin(')
          ..write('id: $id, ')
          ..write('level: $level, ')
          ..write('tempLo: $tempLo, ')
          ..write('tempHi: $tempHi, ')
          ..write('rBias: $rBias, ')
          ..write('tempBiasC: $tempBiasC, ')
          ..write('samples: $samples, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    level,
    tempLo,
    tempHi,
    rBias,
    tempBiasC,
    samples,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalibrationBin &&
          other.id == this.id &&
          other.level == this.level &&
          other.tempLo == this.tempLo &&
          other.tempHi == this.tempHi &&
          other.rBias == this.rBias &&
          other.tempBiasC == this.tempBiasC &&
          other.samples == this.samples &&
          other.updatedAt == this.updatedAt);
}

class CalibrationBinsCompanion extends UpdateCompanion<CalibrationBin> {
  final Value<int> id;
  final Value<CalibrationLevel> level;
  final Value<double> tempLo;
  final Value<double> tempHi;
  final Value<double> rBias;
  final Value<double> tempBiasC;
  final Value<int> samples;
  final Value<DateTime> updatedAt;
  const CalibrationBinsCompanion({
    this.id = const Value.absent(),
    this.level = const Value.absent(),
    this.tempLo = const Value.absent(),
    this.tempHi = const Value.absent(),
    this.rBias = const Value.absent(),
    this.tempBiasC = const Value.absent(),
    this.samples = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  CalibrationBinsCompanion.insert({
    this.id = const Value.absent(),
    this.level = const Value.absent(),
    required double tempLo,
    required double tempHi,
    this.rBias = const Value.absent(),
    this.tempBiasC = const Value.absent(),
    this.samples = const Value.absent(),
    required DateTime updatedAt,
  }) : tempLo = Value(tempLo),
       tempHi = Value(tempHi),
       updatedAt = Value(updatedAt);
  static Insertable<CalibrationBin> custom({
    Expression<int>? id,
    Expression<String>? level,
    Expression<double>? tempLo,
    Expression<double>? tempHi,
    Expression<double>? rBias,
    Expression<double>? tempBiasC,
    Expression<int>? samples,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (level != null) 'level': level,
      if (tempLo != null) 'temp_lo': tempLo,
      if (tempHi != null) 'temp_hi': tempHi,
      if (rBias != null) 'r_bias': rBias,
      if (tempBiasC != null) 'temp_bias_c': tempBiasC,
      if (samples != null) 'samples': samples,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  CalibrationBinsCompanion copyWith({
    Value<int>? id,
    Value<CalibrationLevel>? level,
    Value<double>? tempLo,
    Value<double>? tempHi,
    Value<double>? rBias,
    Value<double>? tempBiasC,
    Value<int>? samples,
    Value<DateTime>? updatedAt,
  }) {
    return CalibrationBinsCompanion(
      id: id ?? this.id,
      level: level ?? this.level,
      tempLo: tempLo ?? this.tempLo,
      tempHi: tempHi ?? this.tempHi,
      rBias: rBias ?? this.rBias,
      tempBiasC: tempBiasC ?? this.tempBiasC,
      samples: samples ?? this.samples,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(
        $CalibrationBinsTable.$converterlevel.toSql(level.value),
      );
    }
    if (tempLo.present) {
      map['temp_lo'] = Variable<double>(tempLo.value);
    }
    if (tempHi.present) {
      map['temp_hi'] = Variable<double>(tempHi.value);
    }
    if (rBias.present) {
      map['r_bias'] = Variable<double>(rBias.value);
    }
    if (tempBiasC.present) {
      map['temp_bias_c'] = Variable<double>(tempBiasC.value);
    }
    if (samples.present) {
      map['samples'] = Variable<int>(samples.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalibrationBinsCompanion(')
          ..write('id: $id, ')
          ..write('level: $level, ')
          ..write('tempLo: $tempLo, ')
          ..write('tempHi: $tempHi, ')
          ..write('rBias: $rBias, ')
          ..write('tempBiasC: $tempBiasC, ')
          ..write('samples: $samples, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ApiUsagesTable extends ApiUsages
    with TableInfo<$ApiUsagesTable, ApiUsage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ApiUsagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _callsMeta = const VerificationMeta('calls');
  @override
  late final GeneratedColumn<int> calls = GeneratedColumn<int>(
    'calls',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  List<GeneratedColumn> get $columns => [day, source, calls, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'api_usages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ApiUsage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('calls')) {
      context.handle(
        _callsMeta,
        calls.isAcceptableOrUnknown(data['calls']!, _callsMeta),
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
  Set<GeneratedColumn> get $primaryKey => {day, source};
  @override
  ApiUsage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ApiUsage(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      calls: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calls'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ApiUsagesTable createAlias(String alias) {
    return $ApiUsagesTable(attachedDatabase, alias);
  }
}

class ApiUsage extends DataClass implements Insertable<ApiUsage> {
  /// 'YYYY-MM-DD'（本地日期）
  final String day;

  /// 'qweather' | 'openMeteo'
  final String source;
  final int calls;
  final DateTime updatedAt;
  const ApiUsage({
    required this.day,
    required this.source,
    required this.calls,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['source'] = Variable<String>(source);
    map['calls'] = Variable<int>(calls);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ApiUsagesCompanion toCompanion(bool nullToAbsent) {
    return ApiUsagesCompanion(
      day: Value(day),
      source: Value(source),
      calls: Value(calls),
      updatedAt: Value(updatedAt),
    );
  }

  factory ApiUsage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ApiUsage(
      day: serializer.fromJson<String>(json['day']),
      source: serializer.fromJson<String>(json['source']),
      calls: serializer.fromJson<int>(json['calls']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'source': serializer.toJson<String>(source),
      'calls': serializer.toJson<int>(calls),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ApiUsage copyWith({
    String? day,
    String? source,
    int? calls,
    DateTime? updatedAt,
  }) => ApiUsage(
    day: day ?? this.day,
    source: source ?? this.source,
    calls: calls ?? this.calls,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ApiUsage copyWithCompanion(ApiUsagesCompanion data) {
    return ApiUsage(
      day: data.day.present ? data.day.value : this.day,
      source: data.source.present ? data.source.value : this.source,
      calls: data.calls.present ? data.calls.value : this.calls,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ApiUsage(')
          ..write('day: $day, ')
          ..write('source: $source, ')
          ..write('calls: $calls, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, source, calls, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApiUsage &&
          other.day == this.day &&
          other.source == this.source &&
          other.calls == this.calls &&
          other.updatedAt == this.updatedAt);
}

class ApiUsagesCompanion extends UpdateCompanion<ApiUsage> {
  final Value<String> day;
  final Value<String> source;
  final Value<int> calls;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ApiUsagesCompanion({
    this.day = const Value.absent(),
    this.source = const Value.absent(),
    this.calls = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ApiUsagesCompanion.insert({
    required String day,
    required String source,
    this.calls = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       source = Value(source),
       updatedAt = Value(updatedAt);
  static Insertable<ApiUsage> custom({
    Expression<String>? day,
    Expression<String>? source,
    Expression<int>? calls,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (source != null) 'source': source,
      if (calls != null) 'calls': calls,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ApiUsagesCompanion copyWith({
    Value<String>? day,
    Value<String>? source,
    Value<int>? calls,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ApiUsagesCompanion(
      day: day ?? this.day,
      source: source ?? this.source,
      calls: calls ?? this.calls,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (calls.present) {
      map['calls'] = Variable<int>(calls.value);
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
    return (StringBuffer('ApiUsagesCompanion(')
          ..write('day: $day, ')
          ..write('source: $source, ')
          ..write('calls: $calls, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TodosTable extends Todos with TableInfo<$TodosTable, Todo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TodosTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<int> dueAt = GeneratedColumn<int>(
    'due_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueLabelMeta = const VerificationMeta(
    'dueLabel',
  );
  @override
  late final GeneratedColumn<String> dueLabel = GeneratedColumn<String>(
    'due_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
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
  late final GeneratedColumn<int> doneAt = GeneratedColumn<int>(
    'done_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<int> startAt = GeneratedColumn<int>(
    'start_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    note,
    dueAt,
    dueLabel,
    priority,
    done,
    doneAt,
    createdAt,
    startAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'todos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Todo> instance, {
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
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    }
    if (data.containsKey('due_label')) {
      context.handle(
        _dueLabelMeta,
        dueLabel.isAcceptableOrUnknown(data['due_label']!, _dueLabelMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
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
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Todo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Todo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_at'],
      ),
      dueLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_label'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      doneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}done_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      startAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_at'],
      ),
    );
  }

  @override
  $TodosTable createAlias(String alias) {
    return $TodosTable(attachedDatabase, alias);
  }
}

class Todo extends DataClass implements Insertable<Todo> {
  final int id;
  final String title;
  final String? note;
  final int? dueAt;
  final String? dueLabel;
  final int priority;
  final bool done;
  final int? doneAt;
  final int createdAt;
  final int? startAt;
  const Todo({
    required this.id,
    required this.title,
    this.note,
    this.dueAt,
    this.dueLabel,
    required this.priority,
    required this.done,
    this.doneAt,
    required this.createdAt,
    this.startAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<int>(dueAt);
    }
    if (!nullToAbsent || dueLabel != null) {
      map['due_label'] = Variable<String>(dueLabel);
    }
    map['priority'] = Variable<int>(priority);
    map['done'] = Variable<bool>(done);
    if (!nullToAbsent || doneAt != null) {
      map['done_at'] = Variable<int>(doneAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || startAt != null) {
      map['start_at'] = Variable<int>(startAt);
    }
    return map;
  }

  TodosCompanion toCompanion(bool nullToAbsent) {
    return TodosCompanion(
      id: Value(id),
      title: Value(title),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      dueAt: dueAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dueAt),
      dueLabel: dueLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(dueLabel),
      priority: Value(priority),
      done: Value(done),
      doneAt: doneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(doneAt),
      createdAt: Value(createdAt),
      startAt: startAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startAt),
    );
  }

  factory Todo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Todo(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      note: serializer.fromJson<String?>(json['note']),
      dueAt: serializer.fromJson<int?>(json['dueAt']),
      dueLabel: serializer.fromJson<String?>(json['dueLabel']),
      priority: serializer.fromJson<int>(json['priority']),
      done: serializer.fromJson<bool>(json['done']),
      doneAt: serializer.fromJson<int?>(json['doneAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      startAt: serializer.fromJson<int?>(json['startAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'note': serializer.toJson<String?>(note),
      'dueAt': serializer.toJson<int?>(dueAt),
      'dueLabel': serializer.toJson<String?>(dueLabel),
      'priority': serializer.toJson<int>(priority),
      'done': serializer.toJson<bool>(done),
      'doneAt': serializer.toJson<int?>(doneAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'startAt': serializer.toJson<int?>(startAt),
    };
  }

  Todo copyWith({
    int? id,
    String? title,
    Value<String?> note = const Value.absent(),
    Value<int?> dueAt = const Value.absent(),
    Value<String?> dueLabel = const Value.absent(),
    int? priority,
    bool? done,
    Value<int?> doneAt = const Value.absent(),
    int? createdAt,
    Value<int?> startAt = const Value.absent(),
  }) => Todo(
    id: id ?? this.id,
    title: title ?? this.title,
    note: note.present ? note.value : this.note,
    dueAt: dueAt.present ? dueAt.value : this.dueAt,
    dueLabel: dueLabel.present ? dueLabel.value : this.dueLabel,
    priority: priority ?? this.priority,
    done: done ?? this.done,
    doneAt: doneAt.present ? doneAt.value : this.doneAt,
    createdAt: createdAt ?? this.createdAt,
    startAt: startAt.present ? startAt.value : this.startAt,
  );
  Todo copyWithCompanion(TodosCompanion data) {
    return Todo(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      dueLabel: data.dueLabel.present ? data.dueLabel.value : this.dueLabel,
      priority: data.priority.present ? data.priority.value : this.priority,
      done: data.done.present ? data.done.value : this.done,
      doneAt: data.doneAt.present ? data.doneAt.value : this.doneAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Todo(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('dueAt: $dueAt, ')
          ..write('dueLabel: $dueLabel, ')
          ..write('priority: $priority, ')
          ..write('done: $done, ')
          ..write('doneAt: $doneAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('startAt: $startAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    note,
    dueAt,
    dueLabel,
    priority,
    done,
    doneAt,
    createdAt,
    startAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Todo &&
          other.id == this.id &&
          other.title == this.title &&
          other.note == this.note &&
          other.dueAt == this.dueAt &&
          other.dueLabel == this.dueLabel &&
          other.priority == this.priority &&
          other.done == this.done &&
          other.doneAt == this.doneAt &&
          other.createdAt == this.createdAt &&
          other.startAt == this.startAt);
}

class TodosCompanion extends UpdateCompanion<Todo> {
  final Value<int> id;
  final Value<String> title;
  final Value<String?> note;
  final Value<int?> dueAt;
  final Value<String?> dueLabel;
  final Value<int> priority;
  final Value<bool> done;
  final Value<int?> doneAt;
  final Value<int> createdAt;
  final Value<int?> startAt;
  const TodosCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.dueLabel = const Value.absent(),
    this.priority = const Value.absent(),
    this.done = const Value.absent(),
    this.doneAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.startAt = const Value.absent(),
  });
  TodosCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.note = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.dueLabel = const Value.absent(),
    this.priority = const Value.absent(),
    this.done = const Value.absent(),
    this.doneAt = const Value.absent(),
    required int createdAt,
    this.startAt = const Value.absent(),
  }) : title = Value(title),
       createdAt = Value(createdAt);
  static Insertable<Todo> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? note,
    Expression<int>? dueAt,
    Expression<String>? dueLabel,
    Expression<int>? priority,
    Expression<bool>? done,
    Expression<int>? doneAt,
    Expression<int>? createdAt,
    Expression<int>? startAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (dueAt != null) 'due_at': dueAt,
      if (dueLabel != null) 'due_label': dueLabel,
      if (priority != null) 'priority': priority,
      if (done != null) 'done': done,
      if (doneAt != null) 'done_at': doneAt,
      if (createdAt != null) 'created_at': createdAt,
      if (startAt != null) 'start_at': startAt,
    });
  }

  TodosCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String?>? note,
    Value<int?>? dueAt,
    Value<String?>? dueLabel,
    Value<int>? priority,
    Value<bool>? done,
    Value<int?>? doneAt,
    Value<int>? createdAt,
    Value<int?>? startAt,
  }) {
    return TodosCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      dueAt: dueAt ?? this.dueAt,
      dueLabel: dueLabel ?? this.dueLabel,
      priority: priority ?? this.priority,
      done: done ?? this.done,
      doneAt: doneAt ?? this.doneAt,
      createdAt: createdAt ?? this.createdAt,
      startAt: startAt ?? this.startAt,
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
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<int>(dueAt.value);
    }
    if (dueLabel.present) {
      map['due_label'] = Variable<String>(dueLabel.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (doneAt.present) {
      map['done_at'] = Variable<int>(doneAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<int>(startAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TodosCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('dueAt: $dueAt, ')
          ..write('dueLabel: $dueLabel, ')
          ..write('priority: $priority, ')
          ..write('done: $done, ')
          ..write('doneAt: $doneAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('startAt: $startAt')
          ..write(')'))
        .toString();
  }
}

class $FocusSessionsTable extends FocusSessions
    with TableInfo<$FocusSessionsTable, FocusSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSessionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plannedMinutesMeta = const VerificationMeta(
    'plannedMinutes',
  );
  @override
  late final GeneratedColumn<int> plannedMinutes = GeneratedColumn<int>(
    'planned_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    endedAt,
    plannedMinutes,
    completed,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<FocusSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('planned_minutes')) {
      context.handle(
        _plannedMinutesMeta,
        plannedMinutes.isAcceptableOrUnknown(
          data['planned_minutes']!,
          _plannedMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_plannedMinutesMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at'],
      ),
      plannedMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_minutes'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FocusSessionsTable createAlias(String alias) {
    return $FocusSessionsTable(attachedDatabase, alias);
  }
}

class FocusSession extends DataClass implements Insertable<FocusSession> {
  final int id;
  final int startedAt;
  final int? endedAt;
  final int plannedMinutes;
  final bool completed;
  final int createdAt;
  const FocusSession({
    required this.id,
    required this.startedAt,
    this.endedAt,
    required this.plannedMinutes,
    required this.completed,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(endedAt);
    }
    map['planned_minutes'] = Variable<int>(plannedMinutes);
    map['completed'] = Variable<bool>(completed);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  FocusSessionsCompanion toCompanion(bool nullToAbsent) {
    return FocusSessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      plannedMinutes: Value(plannedMinutes),
      completed: Value(completed),
      createdAt: Value(createdAt),
    );
  }

  factory FocusSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSession(
      id: serializer.fromJson<int>(json['id']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int?>(json['endedAt']),
      plannedMinutes: serializer.fromJson<int>(json['plannedMinutes']),
      completed: serializer.fromJson<bool>(json['completed']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int?>(endedAt),
      'plannedMinutes': serializer.toJson<int>(plannedMinutes),
      'completed': serializer.toJson<bool>(completed),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  FocusSession copyWith({
    int? id,
    int? startedAt,
    Value<int?> endedAt = const Value.absent(),
    int? plannedMinutes,
    bool? completed,
    int? createdAt,
  }) => FocusSession(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    plannedMinutes: plannedMinutes ?? this.plannedMinutes,
    completed: completed ?? this.completed,
    createdAt: createdAt ?? this.createdAt,
  );
  FocusSession copyWithCompanion(FocusSessionsCompanion data) {
    return FocusSession(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      plannedMinutes: data.plannedMinutes.present
          ? data.plannedMinutes.value
          : this.plannedMinutes,
      completed: data.completed.present ? data.completed.value : this.completed,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSession(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('plannedMinutes: $plannedMinutes, ')
          ..write('completed: $completed, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, startedAt, endedAt, plannedMinutes, completed, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSession &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.plannedMinutes == this.plannedMinutes &&
          other.completed == this.completed &&
          other.createdAt == this.createdAt);
}

class FocusSessionsCompanion extends UpdateCompanion<FocusSession> {
  final Value<int> id;
  final Value<int> startedAt;
  final Value<int?> endedAt;
  final Value<int> plannedMinutes;
  final Value<bool> completed;
  final Value<int> createdAt;
  const FocusSessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.plannedMinutes = const Value.absent(),
    this.completed = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FocusSessionsCompanion.insert({
    this.id = const Value.absent(),
    required int startedAt,
    this.endedAt = const Value.absent(),
    required int plannedMinutes,
    this.completed = const Value.absent(),
    required int createdAt,
  }) : startedAt = Value(startedAt),
       plannedMinutes = Value(plannedMinutes),
       createdAt = Value(createdAt);
  static Insertable<FocusSession> custom({
    Expression<int>? id,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<int>? plannedMinutes,
    Expression<bool>? completed,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (plannedMinutes != null) 'planned_minutes': plannedMinutes,
      if (completed != null) 'completed': completed,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FocusSessionsCompanion copyWith({
    Value<int>? id,
    Value<int>? startedAt,
    Value<int?>? endedAt,
    Value<int>? plannedMinutes,
    Value<bool>? completed,
    Value<int>? createdAt,
  }) {
    return FocusSessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      plannedMinutes: plannedMinutes ?? this.plannedMinutes,
      completed: completed ?? this.completed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (plannedMinutes.present) {
      map['planned_minutes'] = Variable<int>(plannedMinutes.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('plannedMinutes: $plannedMinutes, ')
          ..write('completed: $completed, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $FocusPrefsTable extends FocusPrefs
    with TableInfo<$FocusPrefsTable, FocusPref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusPrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _focusMinutesMeta = const VerificationMeta(
    'focusMinutes',
  );
  @override
  late final GeneratedColumn<int> focusMinutes = GeneratedColumn<int>(
    'focus_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(25),
  );
  static const VerificationMeta _restMinutesMeta = const VerificationMeta(
    'restMinutes',
  );
  @override
  late final GeneratedColumn<int> restMinutes = GeneratedColumn<int>(
    'rest_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    focusMinutes,
    restMinutes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FocusPref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('focus_minutes')) {
      context.handle(
        _focusMinutesMeta,
        focusMinutes.isAcceptableOrUnknown(
          data['focus_minutes']!,
          _focusMinutesMeta,
        ),
      );
    }
    if (data.containsKey('rest_minutes')) {
      context.handle(
        _restMinutesMeta,
        restMinutes.isAcceptableOrUnknown(
          data['rest_minutes']!,
          _restMinutesMeta,
        ),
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
  FocusPref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusPref(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      focusMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}focus_minutes'],
      )!,
      restMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rest_minutes'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FocusPrefsTable createAlias(String alias) {
    return $FocusPrefsTable(attachedDatabase, alias);
  }
}

class FocusPref extends DataClass implements Insertable<FocusPref> {
  final int id;
  final int focusMinutes;
  final int restMinutes;
  final int updatedAt;
  const FocusPref({
    required this.id,
    required this.focusMinutes,
    required this.restMinutes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['focus_minutes'] = Variable<int>(focusMinutes);
    map['rest_minutes'] = Variable<int>(restMinutes);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  FocusPrefsCompanion toCompanion(bool nullToAbsent) {
    return FocusPrefsCompanion(
      id: Value(id),
      focusMinutes: Value(focusMinutes),
      restMinutes: Value(restMinutes),
      updatedAt: Value(updatedAt),
    );
  }

  factory FocusPref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusPref(
      id: serializer.fromJson<int>(json['id']),
      focusMinutes: serializer.fromJson<int>(json['focusMinutes']),
      restMinutes: serializer.fromJson<int>(json['restMinutes']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'focusMinutes': serializer.toJson<int>(focusMinutes),
      'restMinutes': serializer.toJson<int>(restMinutes),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  FocusPref copyWith({
    int? id,
    int? focusMinutes,
    int? restMinutes,
    int? updatedAt,
  }) => FocusPref(
    id: id ?? this.id,
    focusMinutes: focusMinutes ?? this.focusMinutes,
    restMinutes: restMinutes ?? this.restMinutes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FocusPref copyWithCompanion(FocusPrefsCompanion data) {
    return FocusPref(
      id: data.id.present ? data.id.value : this.id,
      focusMinutes: data.focusMinutes.present
          ? data.focusMinutes.value
          : this.focusMinutes,
      restMinutes: data.restMinutes.present
          ? data.restMinutes.value
          : this.restMinutes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusPref(')
          ..write('id: $id, ')
          ..write('focusMinutes: $focusMinutes, ')
          ..write('restMinutes: $restMinutes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, focusMinutes, restMinutes, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusPref &&
          other.id == this.id &&
          other.focusMinutes == this.focusMinutes &&
          other.restMinutes == this.restMinutes &&
          other.updatedAt == this.updatedAt);
}

class FocusPrefsCompanion extends UpdateCompanion<FocusPref> {
  final Value<int> id;
  final Value<int> focusMinutes;
  final Value<int> restMinutes;
  final Value<int> updatedAt;
  const FocusPrefsCompanion({
    this.id = const Value.absent(),
    this.focusMinutes = const Value.absent(),
    this.restMinutes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  FocusPrefsCompanion.insert({
    this.id = const Value.absent(),
    this.focusMinutes = const Value.absent(),
    this.restMinutes = const Value.absent(),
    required int updatedAt,
  }) : updatedAt = Value(updatedAt);
  static Insertable<FocusPref> custom({
    Expression<int>? id,
    Expression<int>? focusMinutes,
    Expression<int>? restMinutes,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (focusMinutes != null) 'focus_minutes': focusMinutes,
      if (restMinutes != null) 'rest_minutes': restMinutes,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  FocusPrefsCompanion copyWith({
    Value<int>? id,
    Value<int>? focusMinutes,
    Value<int>? restMinutes,
    Value<int>? updatedAt,
  }) {
    return FocusPrefsCompanion(
      id: id ?? this.id,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      restMinutes: restMinutes ?? this.restMinutes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (focusMinutes.present) {
      map['focus_minutes'] = Variable<int>(focusMinutes.value);
    }
    if (restMinutes.present) {
      map['rest_minutes'] = Variable<int>(restMinutes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusPrefsCompanion(')
          ..write('id: $id, ')
          ..write('focusMinutes: $focusMinutes, ')
          ..write('restMinutes: $restMinutes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ClothingsTable clothings = $ClothingsTable(this);
  late final $ShoesTable shoes = $ShoesTable(this);
  late final $CitiesTable cities = $CitiesTable(this);
  late final $WeatherSnapshotsTable weatherSnapshots = $WeatherSnapshotsTable(
    this,
  );
  late final $OutfitsTable outfits = $OutfitsTable(this);
  late final $OutfitItemsTable outfitItems = $OutfitItemsTable(this);
  late final $OutfitShoesTable outfitShoes = $OutfitShoesTable(this);
  late final $OutfitLocksTable outfitLocks = $OutfitLocksTable(this);
  late final $MicroclimateZonesTable microclimateZones =
      $MicroclimateZonesTable(this);
  late final $ScheduleSlotsTable scheduleSlots = $ScheduleSlotsTable(this);
  late final $TimetablePrefsTable timetablePrefs = $TimetablePrefsTable(this);
  late final $UnscheduledCoursesTable unscheduledCourses =
      $UnscheduledCoursesTable(this);
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  late final $AlgorithmConfigsTable algorithmConfigs = $AlgorithmConfigsTable(
    this,
  );
  late final $CalibrationBinsTable calibrationBins = $CalibrationBinsTable(
    this,
  );
  late final $ApiUsagesTable apiUsages = $ApiUsagesTable(this);
  late final $TodosTable todos = $TodosTable(this);
  late final $FocusSessionsTable focusSessions = $FocusSessionsTable(this);
  late final $FocusPrefsTable focusPrefs = $FocusPrefsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    clothings,
    shoes,
    cities,
    weatherSnapshots,
    outfits,
    outfitItems,
    outfitShoes,
    outfitLocks,
    microclimateZones,
    scheduleSlots,
    timetablePrefs,
    unscheduledCourses,
    userProfiles,
    algorithmConfigs,
    calibrationBins,
    apiUsages,
    todos,
    focusSessions,
    focusPrefs,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cities',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('weather_snapshots', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cities',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfits', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'weather_snapshots',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfits', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'outfits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfit_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'clothings',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfit_items', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'outfits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfit_shoes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shoes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outfit_shoes', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'microclimate_zones',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('schedule_slots', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cities',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('user_profiles', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$ClothingsTableCreateCompanionBuilder = ClothingsCompanion Function({
  Value<int> id,
  required String name,
  required LayerRole layerRole,
  Value<Sleeve> sleeve,
  Value<String> category,
  required int warmth,
  Value<double?> rValue,
  Value<double> windBlock,
  Value<bool> waterproof,
  Value<String?> imagePath,
  Value<String?> color,
  Value<int> formality,
  Value<String> activityTags,
  Value<WearStatus> status,
  Value<DateTime?> laundryDoneAt,
  Value<int?> dryDays,
  Value<bool> isFavorite,
  Value<DateTime?> lastWornAt,
  Value<int> wornCount,
  Value<String?> note,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
});
typedef $$ClothingsTableUpdateCompanionBuilder = ClothingsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<LayerRole> layerRole,
  Value<Sleeve> sleeve,
  Value<String> category,
  Value<int> warmth,
  Value<double?> rValue,
  Value<double> windBlock,
  Value<bool> waterproof,
  Value<String?> imagePath,
  Value<String?> color,
  Value<int> formality,
  Value<String> activityTags,
  Value<WearStatus> status,
  Value<DateTime?> laundryDoneAt,
  Value<int?> dryDays,
  Value<bool> isFavorite,
  Value<DateTime?> lastWornAt,
  Value<int> wornCount,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
});

final class $$ClothingsTableReferences
    extends BaseReferences<_$AppDatabase, $ClothingsTable, Clothing> {
  $$ClothingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OutfitItemsTable, List<OutfitItem>>
  _outfitItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.outfitItems,
    aliasName: 'clothings__id__outfit_items__clothing_id',
  );

  $$OutfitItemsTableProcessedTableManager get outfitItemsRefs {
    final manager = $$OutfitItemsTableTableManager(
      $_db,
      $_db.outfitItems,
    ).filter((f) => f.clothingId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ClothingsTableFilterComposer
    extends Composer<_$AppDatabase, $ClothingsTable> {
  $$ClothingsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<LayerRole, LayerRole, String> get layerRole =>
      $composableBuilder(
        column: $table.layerRole,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Sleeve, Sleeve, String> get sleeve =>
      $composableBuilder(
        column: $table.sleeve,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get warmth => $composableBuilder(
    column: $table.warmth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rValue => $composableBuilder(
    column: $table.rValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get windBlock => $composableBuilder(
    column: $table.windBlock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get formality => $composableBuilder(
    column: $table.formality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WearStatus, WearStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dryDays => $composableBuilder(
    column: $table.dryDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wornCount => $composableBuilder(
    column: $table.wornCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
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

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> outfitItemsRefs(
    Expression<bool> Function($$OutfitItemsTableFilterComposer f) f,
  ) {
    final $$OutfitItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitItems,
      getReferencedColumn: (t) => t.clothingId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitItemsTableFilterComposer(
            $db: $db,
            $table: $db.outfitItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClothingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClothingsTable> {
  $$ClothingsTableOrderingComposer({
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

  ColumnOrderings<String> get layerRole => $composableBuilder(
    column: $table.layerRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sleeve => $composableBuilder(
    column: $table.sleeve,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get warmth => $composableBuilder(
    column: $table.warmth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rValue => $composableBuilder(
    column: $table.rValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get windBlock => $composableBuilder(
    column: $table.windBlock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get formality => $composableBuilder(
    column: $table.formality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dryDays => $composableBuilder(
    column: $table.dryDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wornCount => $composableBuilder(
    column: $table.wornCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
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

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClothingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClothingsTable> {
  $$ClothingsTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<LayerRole, String> get layerRole =>
      $composableBuilder(column: $table.layerRole, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Sleeve, String> get sleeve =>
      $composableBuilder(column: $table.sleeve, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get warmth =>
      $composableBuilder(column: $table.warmth, builder: (column) => column);

  GeneratedColumn<double> get rValue =>
      $composableBuilder(column: $table.rValue, builder: (column) => column);

  GeneratedColumn<double> get windBlock =>
      $composableBuilder(column: $table.windBlock, builder: (column) => column);

  GeneratedColumn<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get formality =>
      $composableBuilder(column: $table.formality, builder: (column) => column);

  GeneratedColumn<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<WearStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dryDays =>
      $composableBuilder(column: $table.dryDays, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wornCount =>
      $composableBuilder(column: $table.wornCount, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> outfitItemsRefs<T extends Object>(
    Expression<T> Function($$OutfitItemsTableAnnotationComposer a) f,
  ) {
    final $$OutfitItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitItems,
      getReferencedColumn: (t) => t.clothingId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfitItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClothingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClothingsTable,
          Clothing,
          $$ClothingsTableFilterComposer,
          $$ClothingsTableOrderingComposer,
          $$ClothingsTableAnnotationComposer,
          $$ClothingsTableCreateCompanionBuilder,
          $$ClothingsTableUpdateCompanionBuilder,
          (Clothing, $$ClothingsTableReferences),
          Clothing,
          PrefetchHooks Function({bool outfitItemsRefs})
        > {
  $$ClothingsTableTableManager(_$AppDatabase db, $ClothingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClothingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClothingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClothingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<LayerRole> layerRole = const Value.absent(),
                Value<Sleeve> sleeve = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> warmth = const Value.absent(),
                Value<double?> rValue = const Value.absent(),
                Value<double> windBlock = const Value.absent(),
                Value<bool> waterproof = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> formality = const Value.absent(),
                Value<String> activityTags = const Value.absent(),
                Value<WearStatus> status = const Value.absent(),
                Value<DateTime?> laundryDoneAt = const Value.absent(),
                Value<int?> dryDays = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime?> lastWornAt = const Value.absent(),
                Value<int> wornCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ClothingsCompanion(
                id: id,
                name: name,
                layerRole: layerRole,
                sleeve: sleeve,
                category: category,
                warmth: warmth,
                rValue: rValue,
                windBlock: windBlock,
                waterproof: waterproof,
                imagePath: imagePath,
                color: color,
                formality: formality,
                activityTags: activityTags,
                status: status,
                laundryDoneAt: laundryDoneAt,
                dryDays: dryDays,
                isFavorite: isFavorite,
                lastWornAt: lastWornAt,
                wornCount: wornCount,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required LayerRole layerRole,
                Value<Sleeve> sleeve = const Value.absent(),
                Value<String> category = const Value.absent(),
                required int warmth,
                Value<double?> rValue = const Value.absent(),
                Value<double> windBlock = const Value.absent(),
                Value<bool> waterproof = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> formality = const Value.absent(),
                Value<String> activityTags = const Value.absent(),
                Value<WearStatus> status = const Value.absent(),
                Value<DateTime?> laundryDoneAt = const Value.absent(),
                Value<int?> dryDays = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime?> lastWornAt = const Value.absent(),
                Value<int> wornCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ClothingsCompanion.insert(
                id: id,
                name: name,
                layerRole: layerRole,
                sleeve: sleeve,
                category: category,
                warmth: warmth,
                rValue: rValue,
                windBlock: windBlock,
                waterproof: waterproof,
                imagePath: imagePath,
                color: color,
                formality: formality,
                activityTags: activityTags,
                status: status,
                laundryDoneAt: laundryDoneAt,
                dryDays: dryDays,
                isFavorite: isFavorite,
                lastWornAt: lastWornAt,
                wornCount: wornCount,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClothingsTable, Clothing>(table),
                  $$ClothingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({outfitItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (outfitItemsRefs) db.outfitItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (outfitItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      Clothing,
                      $ClothingsTable,
                      OutfitItem,
                      $OutfitItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ClothingsTableReferences
                          ._outfitItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ClothingsTableReferences(
                            db,
                            table,
                            p0,
                          ).outfitItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'clothing_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ClothingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClothingsTable,
      Clothing,
      $$ClothingsTableFilterComposer,
      $$ClothingsTableOrderingComposer,
      $$ClothingsTableAnnotationComposer,
      $$ClothingsTableCreateCompanionBuilder,
      $$ClothingsTableUpdateCompanionBuilder,
      (Clothing, $$ClothingsTableReferences),
      Clothing,
      PrefetchHooks Function({bool outfitItemsRefs})
    >;
typedef $$ShoesTableCreateCompanionBuilder = ShoesCompanion Function({
  Value<int> id,
  required String name,
  Value<ShoeCategory> category,
  Value<int> warmth,
  Value<int> breathability,
  Value<bool> waterproof,
  Value<int> soleGrip,
  Value<int> formality,
  Value<String> activityTags,
  Value<String?> imagePath,
  Value<WearStatus> status,
  Value<DateTime?> laundryDoneAt,
  Value<int?> dryDays,
  Value<DateTime?> lastWornAt,
  Value<int> wornCount,
  required DateTime createdAt,
  required DateTime updatedAt,
});
typedef $$ShoesTableUpdateCompanionBuilder = ShoesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<ShoeCategory> category,
  Value<int> warmth,
  Value<int> breathability,
  Value<bool> waterproof,
  Value<int> soleGrip,
  Value<int> formality,
  Value<String> activityTags,
  Value<String?> imagePath,
  Value<WearStatus> status,
  Value<DateTime?> laundryDoneAt,
  Value<int?> dryDays,
  Value<DateTime?> lastWornAt,
  Value<int> wornCount,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$ShoesTableReferences
    extends BaseReferences<_$AppDatabase, $ShoesTable, Shoe> {
  $$ShoesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OutfitShoesTable, List<OutfitShoe>>
  _outfitShoesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.outfitShoes,
    aliasName: 'shoes__id__outfit_shoes__shoe_id',
  );

  $$OutfitShoesTableProcessedTableManager get outfitShoesRefs {
    final manager = $$OutfitShoesTableTableManager(
      $_db,
      $_db.outfitShoes,
    ).filter((f) => f.shoeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitShoesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ShoesTableFilterComposer extends Composer<_$AppDatabase, $ShoesTable> {
  $$ShoesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<ShoeCategory, ShoeCategory, String>
  get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get warmth => $composableBuilder(
    column: $table.warmth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get breathability => $composableBuilder(
    column: $table.breathability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get soleGrip => $composableBuilder(
    column: $table.soleGrip,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get formality => $composableBuilder(
    column: $table.formality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WearStatus, WearStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dryDays => $composableBuilder(
    column: $table.dryDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wornCount => $composableBuilder(
    column: $table.wornCount,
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

  Expression<bool> outfitShoesRefs(
    Expression<bool> Function($$OutfitShoesTableFilterComposer f) f,
  ) {
    final $$OutfitShoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitShoes,
      getReferencedColumn: (t) => t.shoeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitShoesTableFilterComposer(
            $db: $db,
            $table: $db.outfitShoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShoesTableOrderingComposer
    extends Composer<_$AppDatabase, $ShoesTable> {
  $$ShoesTableOrderingComposer({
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get warmth => $composableBuilder(
    column: $table.warmth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get breathability => $composableBuilder(
    column: $table.breathability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get soleGrip => $composableBuilder(
    column: $table.soleGrip,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get formality => $composableBuilder(
    column: $table.formality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dryDays => $composableBuilder(
    column: $table.dryDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wornCount => $composableBuilder(
    column: $table.wornCount,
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

class $$ShoesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShoesTable> {
  $$ShoesTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<ShoeCategory, String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get warmth =>
      $composableBuilder(column: $table.warmth, builder: (column) => column);

  GeneratedColumn<int> get breathability => $composableBuilder(
    column: $table.breathability,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get waterproof => $composableBuilder(
    column: $table.waterproof,
    builder: (column) => column,
  );

  GeneratedColumn<int> get soleGrip =>
      $composableBuilder(column: $table.soleGrip, builder: (column) => column);

  GeneratedColumn<int> get formality =>
      $composableBuilder(column: $table.formality, builder: (column) => column);

  GeneratedColumn<String> get activityTags => $composableBuilder(
    column: $table.activityTags,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumnWithTypeConverter<WearStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get laundryDoneAt => $composableBuilder(
    column: $table.laundryDoneAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dryDays =>
      $composableBuilder(column: $table.dryDays, builder: (column) => column);

  GeneratedColumn<DateTime> get lastWornAt => $composableBuilder(
    column: $table.lastWornAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wornCount =>
      $composableBuilder(column: $table.wornCount, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> outfitShoesRefs<T extends Object>(
    Expression<T> Function($$OutfitShoesTableAnnotationComposer a) f,
  ) {
    final $$OutfitShoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitShoes,
      getReferencedColumn: (t) => t.shoeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitShoesTableAnnotationComposer(
            $db: $db,
            $table: $db.outfitShoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShoesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShoesTable,
          Shoe,
          $$ShoesTableFilterComposer,
          $$ShoesTableOrderingComposer,
          $$ShoesTableAnnotationComposer,
          $$ShoesTableCreateCompanionBuilder,
          $$ShoesTableUpdateCompanionBuilder,
          (Shoe, $$ShoesTableReferences),
          Shoe,
          PrefetchHooks Function({bool outfitShoesRefs})
        > {
  $$ShoesTableTableManager(_$AppDatabase db, $ShoesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShoesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShoesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShoesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<ShoeCategory> category = const Value.absent(),
                Value<int> warmth = const Value.absent(),
                Value<int> breathability = const Value.absent(),
                Value<bool> waterproof = const Value.absent(),
                Value<int> soleGrip = const Value.absent(),
                Value<int> formality = const Value.absent(),
                Value<String> activityTags = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<WearStatus> status = const Value.absent(),
                Value<DateTime?> laundryDoneAt = const Value.absent(),
                Value<int?> dryDays = const Value.absent(),
                Value<DateTime?> lastWornAt = const Value.absent(),
                Value<int> wornCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ShoesCompanion(
                id: id,
                name: name,
                category: category,
                warmth: warmth,
                breathability: breathability,
                waterproof: waterproof,
                soleGrip: soleGrip,
                formality: formality,
                activityTags: activityTags,
                imagePath: imagePath,
                status: status,
                laundryDoneAt: laundryDoneAt,
                dryDays: dryDays,
                lastWornAt: lastWornAt,
                wornCount: wornCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<ShoeCategory> category = const Value.absent(),
                Value<int> warmth = const Value.absent(),
                Value<int> breathability = const Value.absent(),
                Value<bool> waterproof = const Value.absent(),
                Value<int> soleGrip = const Value.absent(),
                Value<int> formality = const Value.absent(),
                Value<String> activityTags = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<WearStatus> status = const Value.absent(),
                Value<DateTime?> laundryDoneAt = const Value.absent(),
                Value<int?> dryDays = const Value.absent(),
                Value<DateTime?> lastWornAt = const Value.absent(),
                Value<int> wornCount = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => ShoesCompanion.insert(
                id: id,
                name: name,
                category: category,
                warmth: warmth,
                breathability: breathability,
                waterproof: waterproof,
                soleGrip: soleGrip,
                formality: formality,
                activityTags: activityTags,
                imagePath: imagePath,
                status: status,
                laundryDoneAt: laundryDoneAt,
                dryDays: dryDays,
                lastWornAt: lastWornAt,
                wornCount: wornCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShoesTable, Shoe>(table),
                  $$ShoesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({outfitShoesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (outfitShoesRefs) db.outfitShoes],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (outfitShoesRefs)
                    await $_getPrefetchedDataByColumns<
                      Shoe,
                      $ShoesTable,
                      OutfitShoe,
                      $OutfitShoesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ShoesTableReferences
                          ._outfitShoesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ShoesTableReferences(db, table, p0).outfitShoesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'shoe_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ShoesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShoesTable,
      Shoe,
      $$ShoesTableFilterComposer,
      $$ShoesTableOrderingComposer,
      $$ShoesTableAnnotationComposer,
      $$ShoesTableCreateCompanionBuilder,
      $$ShoesTableUpdateCompanionBuilder,
      (Shoe, $$ShoesTableReferences),
      Shoe,
      PrefetchHooks Function({bool outfitShoesRefs})
    >;
typedef $$CitiesTableCreateCompanionBuilder = CitiesCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> admArea,
  required double latitude,
  required double longitude,
  Value<String> timezone,
  Value<String?> remoteId,
  required DateTime createdAt,
});
typedef $$CitiesTableUpdateCompanionBuilder = CitiesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> admArea,
  Value<double> latitude,
  Value<double> longitude,
  Value<String> timezone,
  Value<String?> remoteId,
  Value<DateTime> createdAt,
});

final class $$CitiesTableReferences
    extends BaseReferences<_$AppDatabase, $CitiesTable, City> {
  $$CitiesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WeatherSnapshotsTable, List<WeatherSnapshot>>
  _weatherSnapshotsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.weatherSnapshots,
    aliasName: 'cities__id__weather_snapshots__city_id',
  );

  $$WeatherSnapshotsTableProcessedTableManager get weatherSnapshotsRefs {
    final manager = $$WeatherSnapshotsTableTableManager(
      $_db,
      $_db.weatherSnapshots,
    ).filter((f) => f.cityId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _weatherSnapshotsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OutfitsTable, List<Outfit>> _outfitsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.outfits,
    aliasName: 'cities__id__outfits__city_id',
  );

  $$OutfitsTableProcessedTableManager get outfitsRefs {
    final manager = $$OutfitsTableTableManager(
      $_db,
      $_db.outfits,
    ).filter((f) => f.cityId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$UserProfilesTable, List<UserProfile>>
  _userProfilesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userProfiles,
    aliasName: 'cities__id__user_profiles__default_city_id',
  );

  $$UserProfilesTableProcessedTableManager get userProfilesRefs {
    final manager = $$UserProfilesTableTableManager(
      $_db,
      $_db.userProfiles,
    ).filter((f) => f.defaultCityId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_userProfilesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CitiesTableFilterComposer
    extends Composer<_$AppDatabase, $CitiesTable> {
  $$CitiesTableFilterComposer({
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

  ColumnFilters<String> get admArea => $composableBuilder(
    column: $table.admArea,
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

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> weatherSnapshotsRefs(
    Expression<bool> Function($$WeatherSnapshotsTableFilterComposer f) f,
  ) {
    final $$WeatherSnapshotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.weatherSnapshots,
      getReferencedColumn: (t) => t.cityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeatherSnapshotsTableFilterComposer(
            $db: $db,
            $table: $db.weatherSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outfitsRefs(
    Expression<bool> Function($$OutfitsTableFilterComposer f) f,
  ) {
    final $$OutfitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.cityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableFilterComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userProfilesRefs(
    Expression<bool> Function($$UserProfilesTableFilterComposer f) f,
  ) {
    final $$UserProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userProfiles,
      getReferencedColumn: (t) => t.defaultCityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserProfilesTableFilterComposer(
            $db: $db,
            $table: $db.userProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CitiesTableOrderingComposer
    extends Composer<_$AppDatabase, $CitiesTable> {
  $$CitiesTableOrderingComposer({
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

  ColumnOrderings<String> get admArea => $composableBuilder(
    column: $table.admArea,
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

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CitiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CitiesTable> {
  $$CitiesTableAnnotationComposer({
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

  GeneratedColumn<String> get admArea =>
      $composableBuilder(column: $table.admArea, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> weatherSnapshotsRefs<T extends Object>(
    Expression<T> Function($$WeatherSnapshotsTableAnnotationComposer a) f,
  ) {
    final $$WeatherSnapshotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.weatherSnapshots,
      getReferencedColumn: (t) => t.cityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeatherSnapshotsTableAnnotationComposer(
            $db: $db,
            $table: $db.weatherSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> outfitsRefs<T extends Object>(
    Expression<T> Function($$OutfitsTableAnnotationComposer a) f,
  ) {
    final $$OutfitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.cityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userProfilesRefs<T extends Object>(
    Expression<T> Function($$UserProfilesTableAnnotationComposer a) f,
  ) {
    final $$UserProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userProfiles,
      getReferencedColumn: (t) => t.defaultCityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.userProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CitiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CitiesTable,
          City,
          $$CitiesTableFilterComposer,
          $$CitiesTableOrderingComposer,
          $$CitiesTableAnnotationComposer,
          $$CitiesTableCreateCompanionBuilder,
          $$CitiesTableUpdateCompanionBuilder,
          (City, $$CitiesTableReferences),
          City,
          PrefetchHooks Function({
            bool weatherSnapshotsRefs,
            bool outfitsRefs,
            bool userProfilesRefs,
          })
        > {
  $$CitiesTableTableManager(_$AppDatabase db, $CitiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> admArea = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CitiesCompanion(
                id: id,
                name: name,
                admArea: admArea,
                latitude: latitude,
                longitude: longitude,
                timezone: timezone,
                remoteId: remoteId,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> admArea = const Value.absent(),
                required double latitude,
                required double longitude,
                Value<String> timezone = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                required DateTime createdAt,
              }) => CitiesCompanion.insert(
                id: id,
                name: name,
                admArea: admArea,
                latitude: latitude,
                longitude: longitude,
                timezone: timezone,
                remoteId: remoteId,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CitiesTable, City>(table),
                  $$CitiesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                weatherSnapshotsRefs = false,
                outfitsRefs = false,
                userProfilesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (weatherSnapshotsRefs) db.weatherSnapshots,
                    if (outfitsRefs) db.outfits,
                    if (userProfilesRefs) db.userProfiles,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (weatherSnapshotsRefs)
                        await $_getPrefetchedDataByColumns<
                          City,
                          $CitiesTable,
                          WeatherSnapshot,
                          $WeatherSnapshotsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CitiesTableReferences
                              ._weatherSnapshotsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CitiesTableReferences(
                                db,
                                table,
                                p0,
                              ).weatherSnapshotsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'city_id',
                          typedResults: items,
                        ),
                      if (outfitsRefs)
                        await $_getPrefetchedDataByColumns<
                          City,
                          $CitiesTable,
                          Outfit,
                          $OutfitsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CitiesTableReferences
                              ._outfitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CitiesTableReferences(
                                db,
                                table,
                                p0,
                              ).outfitsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'city_id',
                          typedResults: items,
                        ),
                      if (userProfilesRefs)
                        await $_getPrefetchedDataByColumns<
                          City,
                          $CitiesTable,
                          UserProfile,
                          $UserProfilesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CitiesTableReferences
                              ._userProfilesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CitiesTableReferences(
                                db,
                                table,
                                p0,
                              ).userProfilesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'default_city_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CitiesTable,
      City,
      $$CitiesTableFilterComposer,
      $$CitiesTableOrderingComposer,
      $$CitiesTableAnnotationComposer,
      $$CitiesTableCreateCompanionBuilder,
      $$CitiesTableUpdateCompanionBuilder,
      (City, $$CitiesTableReferences),
      City,
      PrefetchHooks Function({
        bool weatherSnapshotsRefs,
        bool outfitsRefs,
        bool userProfilesRefs,
      })
    >;
typedef $$WeatherSnapshotsTableCreateCompanionBuilder =
    WeatherSnapshotsCompanion Function({
      Value<int> id,
      required int cityId,
      required DateTime observedFor,
      required DateTime fetchedAt,
      required WeatherSource source,
      Value<Confidence> confidence,
      Value<double?> tempMin,
      Value<double?> tempMax,
      Value<double?> feelsRef,
      Value<double?> feelsQw,
      Value<double?> feelsUsed,
      Value<double?> sourceDelta,
      Value<double?> humidity,
      Value<double?> windSpeed,
      Value<int?> windScale,
      Value<double?> precipProb,
      Value<double?> precipMm,
      Value<double?> uvIndex,
      Value<String?> condCode,
      Value<String?> condText,
      Value<String?> hourlyJson,
      Value<String?> rawJson,
      Value<bool> isStale,
    });
typedef $$WeatherSnapshotsTableUpdateCompanionBuilder =
    WeatherSnapshotsCompanion Function({
      Value<int> id,
      Value<int> cityId,
      Value<DateTime> observedFor,
      Value<DateTime> fetchedAt,
      Value<WeatherSource> source,
      Value<Confidence> confidence,
      Value<double?> tempMin,
      Value<double?> tempMax,
      Value<double?> feelsRef,
      Value<double?> feelsQw,
      Value<double?> feelsUsed,
      Value<double?> sourceDelta,
      Value<double?> humidity,
      Value<double?> windSpeed,
      Value<int?> windScale,
      Value<double?> precipProb,
      Value<double?> precipMm,
      Value<double?> uvIndex,
      Value<String?> condCode,
      Value<String?> condText,
      Value<String?> hourlyJson,
      Value<String?> rawJson,
      Value<bool> isStale,
    });

final class $$WeatherSnapshotsTableReferences
    extends
        BaseReferences<_$AppDatabase, $WeatherSnapshotsTable, WeatherSnapshot> {
  $$WeatherSnapshotsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CitiesTable _cityIdTable(_$AppDatabase db) =>
      db.cities.createAlias('weather_snapshots__city_id__cities__id');

  $$CitiesTableProcessedTableManager get cityId {
    final $_column = $_itemColumn<int>('city_id')!;

    final manager = $$CitiesTableTableManager(
      $_db,
      $_db.cities,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cityIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$OutfitsTable, List<Outfit>> _outfitsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.outfits,
    aliasName: 'weather_snapshots__id__outfits__weather_id',
  );

  $$OutfitsTableProcessedTableManager get outfitsRefs {
    final manager = $$OutfitsTableTableManager(
      $_db,
      $_db.outfits,
    ).filter((f) => f.weatherId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WeatherSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTable> {
  $$WeatherSnapshotsTableFilterComposer({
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

  ColumnFilters<DateTime> get observedFor => $composableBuilder(
    column: $table.observedFor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WeatherSource, WeatherSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Confidence, Confidence, String>
  get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get tempMin => $composableBuilder(
    column: $table.tempMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get tempMax => $composableBuilder(
    column: $table.tempMax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get feelsRef => $composableBuilder(
    column: $table.feelsRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get feelsQw => $composableBuilder(
    column: $table.feelsQw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get feelsUsed => $composableBuilder(
    column: $table.feelsUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sourceDelta => $composableBuilder(
    column: $table.sourceDelta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get humidity => $composableBuilder(
    column: $table.humidity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get windSpeed => $composableBuilder(
    column: $table.windSpeed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get windScale => $composableBuilder(
    column: $table.windScale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get precipProb => $composableBuilder(
    column: $table.precipProb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get precipMm => $composableBuilder(
    column: $table.precipMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get uvIndex => $composableBuilder(
    column: $table.uvIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get condCode => $composableBuilder(
    column: $table.condCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get condText => $composableBuilder(
    column: $table.condText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hourlyJson => $composableBuilder(
    column: $table.hourlyJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isStale => $composableBuilder(
    column: $table.isStale,
    builder: (column) => ColumnFilters(column),
  );

  $$CitiesTableFilterComposer get cityId {
    final $$CitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableFilterComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> outfitsRefs(
    Expression<bool> Function($$OutfitsTableFilterComposer f) f,
  ) {
    final $$OutfitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.weatherId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableFilterComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WeatherSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTable> {
  $$WeatherSnapshotsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get observedFor => $composableBuilder(
    column: $table.observedFor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempMin => $composableBuilder(
    column: $table.tempMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempMax => $composableBuilder(
    column: $table.tempMax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get feelsRef => $composableBuilder(
    column: $table.feelsRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get feelsQw => $composableBuilder(
    column: $table.feelsQw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get feelsUsed => $composableBuilder(
    column: $table.feelsUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sourceDelta => $composableBuilder(
    column: $table.sourceDelta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get humidity => $composableBuilder(
    column: $table.humidity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get windSpeed => $composableBuilder(
    column: $table.windSpeed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windScale => $composableBuilder(
    column: $table.windScale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get precipProb => $composableBuilder(
    column: $table.precipProb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get precipMm => $composableBuilder(
    column: $table.precipMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get uvIndex => $composableBuilder(
    column: $table.uvIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get condCode => $composableBuilder(
    column: $table.condCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get condText => $composableBuilder(
    column: $table.condText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hourlyJson => $composableBuilder(
    column: $table.hourlyJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isStale => $composableBuilder(
    column: $table.isStale,
    builder: (column) => ColumnOrderings(column),
  );

  $$CitiesTableOrderingComposer get cityId {
    final $$CitiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableOrderingComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeatherSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTable> {
  $$WeatherSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get observedFor => $composableBuilder(
    column: $table.observedFor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<WeatherSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Confidence, String> get confidence =>
      $composableBuilder(
        column: $table.confidence,
        builder: (column) => column,
      );

  GeneratedColumn<double> get tempMin =>
      $composableBuilder(column: $table.tempMin, builder: (column) => column);

  GeneratedColumn<double> get tempMax =>
      $composableBuilder(column: $table.tempMax, builder: (column) => column);

  GeneratedColumn<double> get feelsRef =>
      $composableBuilder(column: $table.feelsRef, builder: (column) => column);

  GeneratedColumn<double> get feelsQw =>
      $composableBuilder(column: $table.feelsQw, builder: (column) => column);

  GeneratedColumn<double> get feelsUsed =>
      $composableBuilder(column: $table.feelsUsed, builder: (column) => column);

  GeneratedColumn<double> get sourceDelta => $composableBuilder(
    column: $table.sourceDelta,
    builder: (column) => column,
  );

  GeneratedColumn<double> get humidity =>
      $composableBuilder(column: $table.humidity, builder: (column) => column);

  GeneratedColumn<double> get windSpeed =>
      $composableBuilder(column: $table.windSpeed, builder: (column) => column);

  GeneratedColumn<int> get windScale =>
      $composableBuilder(column: $table.windScale, builder: (column) => column);

  GeneratedColumn<double> get precipProb => $composableBuilder(
    column: $table.precipProb,
    builder: (column) => column,
  );

  GeneratedColumn<double> get precipMm =>
      $composableBuilder(column: $table.precipMm, builder: (column) => column);

  GeneratedColumn<double> get uvIndex =>
      $composableBuilder(column: $table.uvIndex, builder: (column) => column);

  GeneratedColumn<String> get condCode =>
      $composableBuilder(column: $table.condCode, builder: (column) => column);

  GeneratedColumn<String> get condText =>
      $composableBuilder(column: $table.condText, builder: (column) => column);

  GeneratedColumn<String> get hourlyJson => $composableBuilder(
    column: $table.hourlyJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);

  GeneratedColumn<bool> get isStale =>
      $composableBuilder(column: $table.isStale, builder: (column) => column);

  $$CitiesTableAnnotationComposer get cityId {
    final $$CitiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableAnnotationComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> outfitsRefs<T extends Object>(
    Expression<T> Function($$OutfitsTableAnnotationComposer a) f,
  ) {
    final $$OutfitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.weatherId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WeatherSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeatherSnapshotsTable,
          WeatherSnapshot,
          $$WeatherSnapshotsTableFilterComposer,
          $$WeatherSnapshotsTableOrderingComposer,
          $$WeatherSnapshotsTableAnnotationComposer,
          $$WeatherSnapshotsTableCreateCompanionBuilder,
          $$WeatherSnapshotsTableUpdateCompanionBuilder,
          (WeatherSnapshot, $$WeatherSnapshotsTableReferences),
          WeatherSnapshot,
          PrefetchHooks Function({bool cityId, bool outfitsRefs})
        > {
  $$WeatherSnapshotsTableTableManager(
    _$AppDatabase db,
    $WeatherSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeatherSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeatherSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeatherSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cityId = const Value.absent(),
                Value<DateTime> observedFor = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<WeatherSource> source = const Value.absent(),
                Value<Confidence> confidence = const Value.absent(),
                Value<double?> tempMin = const Value.absent(),
                Value<double?> tempMax = const Value.absent(),
                Value<double?> feelsRef = const Value.absent(),
                Value<double?> feelsQw = const Value.absent(),
                Value<double?> feelsUsed = const Value.absent(),
                Value<double?> sourceDelta = const Value.absent(),
                Value<double?> humidity = const Value.absent(),
                Value<double?> windSpeed = const Value.absent(),
                Value<int?> windScale = const Value.absent(),
                Value<double?> precipProb = const Value.absent(),
                Value<double?> precipMm = const Value.absent(),
                Value<double?> uvIndex = const Value.absent(),
                Value<String?> condCode = const Value.absent(),
                Value<String?> condText = const Value.absent(),
                Value<String?> hourlyJson = const Value.absent(),
                Value<String?> rawJson = const Value.absent(),
                Value<bool> isStale = const Value.absent(),
              }) => WeatherSnapshotsCompanion(
                id: id,
                cityId: cityId,
                observedFor: observedFor,
                fetchedAt: fetchedAt,
                source: source,
                confidence: confidence,
                tempMin: tempMin,
                tempMax: tempMax,
                feelsRef: feelsRef,
                feelsQw: feelsQw,
                feelsUsed: feelsUsed,
                sourceDelta: sourceDelta,
                humidity: humidity,
                windSpeed: windSpeed,
                windScale: windScale,
                precipProb: precipProb,
                precipMm: precipMm,
                uvIndex: uvIndex,
                condCode: condCode,
                condText: condText,
                hourlyJson: hourlyJson,
                rawJson: rawJson,
                isStale: isStale,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int cityId,
                required DateTime observedFor,
                required DateTime fetchedAt,
                required WeatherSource source,
                Value<Confidence> confidence = const Value.absent(),
                Value<double?> tempMin = const Value.absent(),
                Value<double?> tempMax = const Value.absent(),
                Value<double?> feelsRef = const Value.absent(),
                Value<double?> feelsQw = const Value.absent(),
                Value<double?> feelsUsed = const Value.absent(),
                Value<double?> sourceDelta = const Value.absent(),
                Value<double?> humidity = const Value.absent(),
                Value<double?> windSpeed = const Value.absent(),
                Value<int?> windScale = const Value.absent(),
                Value<double?> precipProb = const Value.absent(),
                Value<double?> precipMm = const Value.absent(),
                Value<double?> uvIndex = const Value.absent(),
                Value<String?> condCode = const Value.absent(),
                Value<String?> condText = const Value.absent(),
                Value<String?> hourlyJson = const Value.absent(),
                Value<String?> rawJson = const Value.absent(),
                Value<bool> isStale = const Value.absent(),
              }) => WeatherSnapshotsCompanion.insert(
                id: id,
                cityId: cityId,
                observedFor: observedFor,
                fetchedAt: fetchedAt,
                source: source,
                confidence: confidence,
                tempMin: tempMin,
                tempMax: tempMax,
                feelsRef: feelsRef,
                feelsQw: feelsQw,
                feelsUsed: feelsUsed,
                sourceDelta: sourceDelta,
                humidity: humidity,
                windSpeed: windSpeed,
                windScale: windScale,
                precipProb: precipProb,
                precipMm: precipMm,
                uvIndex: uvIndex,
                condCode: condCode,
                condText: condText,
                hourlyJson: hourlyJson,
                rawJson: rawJson,
                isStale: isStale,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeatherSnapshotsTable, WeatherSnapshot>(table),
                  $$WeatherSnapshotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cityId = false, outfitsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (outfitsRefs) db.outfits],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cityId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cityId,
                        referencedTable: $$WeatherSnapshotsTableReferences
                            ._cityIdTable(db),
                        referencedColumn: $$WeatherSnapshotsTableReferences
                            ._cityIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (outfitsRefs)
                    await $_getPrefetchedDataByColumns<
                      WeatherSnapshot,
                      $WeatherSnapshotsTable,
                      Outfit,
                      $OutfitsTable
                    >(
                      currentTable: table,
                      referencedTable: $$WeatherSnapshotsTableReferences
                          ._outfitsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$WeatherSnapshotsTableReferences(
                            db,
                            table,
                            p0,
                          ).outfitsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'weather_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$WeatherSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeatherSnapshotsTable,
      WeatherSnapshot,
      $$WeatherSnapshotsTableFilterComposer,
      $$WeatherSnapshotsTableOrderingComposer,
      $$WeatherSnapshotsTableAnnotationComposer,
      $$WeatherSnapshotsTableCreateCompanionBuilder,
      $$WeatherSnapshotsTableUpdateCompanionBuilder,
      (WeatherSnapshot, $$WeatherSnapshotsTableReferences),
      WeatherSnapshot,
      PrefetchHooks Function({bool cityId, bool outfitsRefs})
    >;
typedef $$OutfitsTableCreateCompanionBuilder = OutfitsCompanion Function({
  Value<int> id,
  required String briefDate,
  Value<int?> cityId,
  required String cityName,
  Value<int?> weatherId,
  required double rNeed,
  required double rWear,
  required double misfit,
  required double score,
  Value<String?> reasonJson,
  Value<Feedback?> feedback,
  Value<int> feedbackSeverity,
  Value<DateTime?> feedbackAt,
  Value<bool> isManual,
  Value<bool> confirmed,
  Value<String> algoVersion,
  required DateTime createdAt,
});
typedef $$OutfitsTableUpdateCompanionBuilder = OutfitsCompanion Function({
  Value<int> id,
  Value<String> briefDate,
  Value<int?> cityId,
  Value<String> cityName,
  Value<int?> weatherId,
  Value<double> rNeed,
  Value<double> rWear,
  Value<double> misfit,
  Value<double> score,
  Value<String?> reasonJson,
  Value<Feedback?> feedback,
  Value<int> feedbackSeverity,
  Value<DateTime?> feedbackAt,
  Value<bool> isManual,
  Value<bool> confirmed,
  Value<String> algoVersion,
  Value<DateTime> createdAt,
});

final class $$OutfitsTableReferences
    extends BaseReferences<_$AppDatabase, $OutfitsTable, Outfit> {
  $$OutfitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CitiesTable _cityIdTable(_$AppDatabase db) =>
      db.cities.createAlias('outfits__city_id__cities__id');

  $$CitiesTableProcessedTableManager? get cityId {
    final $_column = $_itemColumn<int>('city_id');
    if ($_column == null) return null;
    final manager = $$CitiesTableTableManager(
      $_db,
      $_db.cities,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cityIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $WeatherSnapshotsTable _weatherIdTable(_$AppDatabase db) => db
      .weatherSnapshots
      .createAlias('outfits__weather_id__weather_snapshots__id');

  $$WeatherSnapshotsTableProcessedTableManager? get weatherId {
    final $_column = $_itemColumn<int>('weather_id');
    if ($_column == null) return null;
    final manager = $$WeatherSnapshotsTableTableManager(
      $_db,
      $_db.weatherSnapshots,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_weatherIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$OutfitItemsTable, List<OutfitItem>>
  _outfitItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.outfitItems,
    aliasName: 'outfits__id__outfit_items__outfit_id',
  );

  $$OutfitItemsTableProcessedTableManager get outfitItemsRefs {
    final manager = $$OutfitItemsTableTableManager(
      $_db,
      $_db.outfitItems,
    ).filter((f) => f.outfitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OutfitShoesTable, List<OutfitShoe>>
  _outfitShoesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.outfitShoes,
    aliasName: 'outfits__id__outfit_shoes__outfit_id',
  );

  $$OutfitShoesTableProcessedTableManager get outfitShoesRefs {
    final manager = $$OutfitShoesTableTableManager(
      $_db,
      $_db.outfitShoes,
    ).filter((f) => f.outfitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_outfitShoesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$OutfitsTableFilterComposer
    extends Composer<_$AppDatabase, $OutfitsTable> {
  $$OutfitsTableFilterComposer({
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

  ColumnFilters<String> get briefDate => $composableBuilder(
    column: $table.briefDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cityName => $composableBuilder(
    column: $table.cityName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rNeed => $composableBuilder(
    column: $table.rNeed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rWear => $composableBuilder(
    column: $table.rWear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get misfit => $composableBuilder(
    column: $table.misfit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Feedback?, Feedback, String> get feedback =>
      $composableBuilder(
        column: $table.feedback,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get feedbackSeverity => $composableBuilder(
    column: $table.feedbackSeverity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get feedbackAt => $composableBuilder(
    column: $table.feedbackAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CitiesTableFilterComposer get cityId {
    final $$CitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableFilterComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WeatherSnapshotsTableFilterComposer get weatherId {
    final $$WeatherSnapshotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.weatherId,
      referencedTable: $db.weatherSnapshots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeatherSnapshotsTableFilterComposer(
            $db: $db,
            $table: $db.weatherSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> outfitItemsRefs(
    Expression<bool> Function($$OutfitItemsTableFilterComposer f) f,
  ) {
    final $$OutfitItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitItems,
      getReferencedColumn: (t) => t.outfitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitItemsTableFilterComposer(
            $db: $db,
            $table: $db.outfitItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outfitShoesRefs(
    Expression<bool> Function($$OutfitShoesTableFilterComposer f) f,
  ) {
    final $$OutfitShoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitShoes,
      getReferencedColumn: (t) => t.outfitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitShoesTableFilterComposer(
            $db: $db,
            $table: $db.outfitShoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OutfitsTableOrderingComposer
    extends Composer<_$AppDatabase, $OutfitsTable> {
  $$OutfitsTableOrderingComposer({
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

  ColumnOrderings<String> get briefDate => $composableBuilder(
    column: $table.briefDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cityName => $composableBuilder(
    column: $table.cityName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rNeed => $composableBuilder(
    column: $table.rNeed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rWear => $composableBuilder(
    column: $table.rWear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get misfit => $composableBuilder(
    column: $table.misfit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedback => $composableBuilder(
    column: $table.feedback,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feedbackSeverity => $composableBuilder(
    column: $table.feedbackSeverity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get feedbackAt => $composableBuilder(
    column: $table.feedbackAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CitiesTableOrderingComposer get cityId {
    final $$CitiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableOrderingComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WeatherSnapshotsTableOrderingComposer get weatherId {
    final $$WeatherSnapshotsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.weatherId,
      referencedTable: $db.weatherSnapshots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeatherSnapshotsTableOrderingComposer(
            $db: $db,
            $table: $db.weatherSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutfitsTable> {
  $$OutfitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get briefDate =>
      $composableBuilder(column: $table.briefDate, builder: (column) => column);

  GeneratedColumn<String> get cityName =>
      $composableBuilder(column: $table.cityName, builder: (column) => column);

  GeneratedColumn<double> get rNeed =>
      $composableBuilder(column: $table.rNeed, builder: (column) => column);

  GeneratedColumn<double> get rWear =>
      $composableBuilder(column: $table.rWear, builder: (column) => column);

  GeneratedColumn<double> get misfit =>
      $composableBuilder(column: $table.misfit, builder: (column) => column);

  GeneratedColumn<double> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Feedback?, String> get feedback =>
      $composableBuilder(column: $table.feedback, builder: (column) => column);

  GeneratedColumn<int> get feedbackSeverity => $composableBuilder(
    column: $table.feedbackSeverity,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get feedbackAt => $composableBuilder(
    column: $table.feedbackAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isManual =>
      $composableBuilder(column: $table.isManual, builder: (column) => column);

  GeneratedColumn<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);

  GeneratedColumn<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CitiesTableAnnotationComposer get cityId {
    final $$CitiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableAnnotationComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WeatherSnapshotsTableAnnotationComposer get weatherId {
    final $$WeatherSnapshotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.weatherId,
      referencedTable: $db.weatherSnapshots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeatherSnapshotsTableAnnotationComposer(
            $db: $db,
            $table: $db.weatherSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> outfitItemsRefs<T extends Object>(
    Expression<T> Function($$OutfitItemsTableAnnotationComposer a) f,
  ) {
    final $$OutfitItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitItems,
      getReferencedColumn: (t) => t.outfitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfitItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> outfitShoesRefs<T extends Object>(
    Expression<T> Function($$OutfitShoesTableAnnotationComposer a) f,
  ) {
    final $$OutfitShoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outfitShoes,
      getReferencedColumn: (t) => t.outfitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitShoesTableAnnotationComposer(
            $db: $db,
            $table: $db.outfitShoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OutfitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutfitsTable,
          Outfit,
          $$OutfitsTableFilterComposer,
          $$OutfitsTableOrderingComposer,
          $$OutfitsTableAnnotationComposer,
          $$OutfitsTableCreateCompanionBuilder,
          $$OutfitsTableUpdateCompanionBuilder,
          (Outfit, $$OutfitsTableReferences),
          Outfit,
          PrefetchHooks Function({
            bool cityId,
            bool weatherId,
            bool outfitItemsRefs,
            bool outfitShoesRefs,
          })
        > {
  $$OutfitsTableTableManager(_$AppDatabase db, $OutfitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutfitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutfitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutfitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> briefDate = const Value.absent(),
                Value<int?> cityId = const Value.absent(),
                Value<String> cityName = const Value.absent(),
                Value<int?> weatherId = const Value.absent(),
                Value<double> rNeed = const Value.absent(),
                Value<double> rWear = const Value.absent(),
                Value<double> misfit = const Value.absent(),
                Value<double> score = const Value.absent(),
                Value<String?> reasonJson = const Value.absent(),
                Value<Feedback?> feedback = const Value.absent(),
                Value<int> feedbackSeverity = const Value.absent(),
                Value<DateTime?> feedbackAt = const Value.absent(),
                Value<bool> isManual = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<String> algoVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => OutfitsCompanion(
                id: id,
                briefDate: briefDate,
                cityId: cityId,
                cityName: cityName,
                weatherId: weatherId,
                rNeed: rNeed,
                rWear: rWear,
                misfit: misfit,
                score: score,
                reasonJson: reasonJson,
                feedback: feedback,
                feedbackSeverity: feedbackSeverity,
                feedbackAt: feedbackAt,
                isManual: isManual,
                confirmed: confirmed,
                algoVersion: algoVersion,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String briefDate,
                Value<int?> cityId = const Value.absent(),
                required String cityName,
                Value<int?> weatherId = const Value.absent(),
                required double rNeed,
                required double rWear,
                required double misfit,
                required double score,
                Value<String?> reasonJson = const Value.absent(),
                Value<Feedback?> feedback = const Value.absent(),
                Value<int> feedbackSeverity = const Value.absent(),
                Value<DateTime?> feedbackAt = const Value.absent(),
                Value<bool> isManual = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<String> algoVersion = const Value.absent(),
                required DateTime createdAt,
              }) => OutfitsCompanion.insert(
                id: id,
                briefDate: briefDate,
                cityId: cityId,
                cityName: cityName,
                weatherId: weatherId,
                rNeed: rNeed,
                rWear: rWear,
                misfit: misfit,
                score: score,
                reasonJson: reasonJson,
                feedback: feedback,
                feedbackSeverity: feedbackSeverity,
                feedbackAt: feedbackAt,
                isManual: isManual,
                confirmed: confirmed,
                algoVersion: algoVersion,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutfitsTable, Outfit>(table),
                  $$OutfitsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                cityId = false,
                weatherId = false,
                outfitItemsRefs = false,
                outfitShoesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (outfitItemsRefs) db.outfitItems,
                    if (outfitShoesRefs) db.outfitShoes,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (cityId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.cityId,
                            referencedTable: $$OutfitsTableReferences
                                ._cityIdTable(db),
                            referencedColumn: $$OutfitsTableReferences
                                ._cityIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (weatherId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.weatherId,
                            referencedTable: $$OutfitsTableReferences
                                ._weatherIdTable(db),
                            referencedColumn: $$OutfitsTableReferences
                                ._weatherIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (outfitItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Outfit,
                          $OutfitsTable,
                          OutfitItem,
                          $OutfitItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OutfitsTableReferences
                              ._outfitItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OutfitsTableReferences(
                                db,
                                table,
                                p0,
                              ).outfitItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'outfit_id',
                          typedResults: items,
                        ),
                      if (outfitShoesRefs)
                        await $_getPrefetchedDataByColumns<
                          Outfit,
                          $OutfitsTable,
                          OutfitShoe,
                          $OutfitShoesTable
                        >(
                          currentTable: table,
                          referencedTable: $$OutfitsTableReferences
                              ._outfitShoesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OutfitsTableReferences(
                                db,
                                table,
                                p0,
                              ).outfitShoesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'outfit_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$OutfitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutfitsTable,
      Outfit,
      $$OutfitsTableFilterComposer,
      $$OutfitsTableOrderingComposer,
      $$OutfitsTableAnnotationComposer,
      $$OutfitsTableCreateCompanionBuilder,
      $$OutfitsTableUpdateCompanionBuilder,
      (Outfit, $$OutfitsTableReferences),
      Outfit,
      PrefetchHooks Function({
        bool cityId,
        bool weatherId,
        bool outfitItemsRefs,
        bool outfitShoesRefs,
      })
    >;
typedef $$OutfitItemsTableCreateCompanionBuilder =
    OutfitItemsCompanion Function({
      required int outfitId,
      required ClothingSlot slot,
      Value<int> layer,
      Value<int?> clothingId,
      required String nameSnapshot,
      required int warmthSnapshot,
      Value<double?> rSnapshot,
      Value<String?> imageSnapshot,
      Value<String?> reasonJson,
      Value<int> rowid,
    });
typedef $$OutfitItemsTableUpdateCompanionBuilder =
    OutfitItemsCompanion Function({
      Value<int> outfitId,
      Value<ClothingSlot> slot,
      Value<int> layer,
      Value<int?> clothingId,
      Value<String> nameSnapshot,
      Value<int> warmthSnapshot,
      Value<double?> rSnapshot,
      Value<String?> imageSnapshot,
      Value<String?> reasonJson,
      Value<int> rowid,
    });

final class $$OutfitItemsTableReferences
    extends BaseReferences<_$AppDatabase, $OutfitItemsTable, OutfitItem> {
  $$OutfitItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OutfitsTable _outfitIdTable(_$AppDatabase db) =>
      db.outfits.createAlias('outfit_items__outfit_id__outfits__id');

  $$OutfitsTableProcessedTableManager get outfitId {
    final $_column = $_itemColumn<int>('outfit_id')!;

    final manager = $$OutfitsTableTableManager(
      $_db,
      $_db.outfits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outfitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ClothingsTable _clothingIdTable(_$AppDatabase db) =>
      db.clothings.createAlias('outfit_items__clothing_id__clothings__id');

  $$ClothingsTableProcessedTableManager? get clothingId {
    final $_column = $_itemColumn<int>('clothing_id');
    if ($_column == null) return null;
    final manager = $$ClothingsTableTableManager(
      $_db,
      $_db.clothings,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_clothingIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutfitItemsTableFilterComposer
    extends Composer<_$AppDatabase, $OutfitItemsTable> {
  $$OutfitItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<ClothingSlot, ClothingSlot, String> get slot =>
      $composableBuilder(
        column: $table.slot,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get layer => $composableBuilder(
    column: $table.layer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get warmthSnapshot => $composableBuilder(
    column: $table.warmthSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rSnapshot => $composableBuilder(
    column: $table.rSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnFilters(column),
  );

  $$OutfitsTableFilterComposer get outfitId {
    final $$OutfitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableFilterComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ClothingsTableFilterComposer get clothingId {
    final $$ClothingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clothingId,
      referencedTable: $db.clothings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClothingsTableFilterComposer(
            $db: $db,
            $table: $db.clothings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $OutfitItemsTable> {
  $$OutfitItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get layer => $composableBuilder(
    column: $table.layer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get warmthSnapshot => $composableBuilder(
    column: $table.warmthSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rSnapshot => $composableBuilder(
    column: $table.rSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$OutfitsTableOrderingComposer get outfitId {
    final $$OutfitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableOrderingComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ClothingsTableOrderingComposer get clothingId {
    final $$ClothingsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clothingId,
      referencedTable: $db.clothings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClothingsTableOrderingComposer(
            $db: $db,
            $table: $db.clothings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutfitItemsTable> {
  $$OutfitItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<ClothingSlot, String> get slot =>
      $composableBuilder(column: $table.slot, builder: (column) => column);

  GeneratedColumn<int> get layer =>
      $composableBuilder(column: $table.layer, builder: (column) => column);

  GeneratedColumn<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get warmthSnapshot => $composableBuilder(
    column: $table.warmthSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<double> get rSnapshot =>
      $composableBuilder(column: $table.rSnapshot, builder: (column) => column);

  GeneratedColumn<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => column,
  );

  $$OutfitsTableAnnotationComposer get outfitId {
    final $$OutfitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ClothingsTableAnnotationComposer get clothingId {
    final $$ClothingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clothingId,
      referencedTable: $db.clothings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClothingsTableAnnotationComposer(
            $db: $db,
            $table: $db.clothings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutfitItemsTable,
          OutfitItem,
          $$OutfitItemsTableFilterComposer,
          $$OutfitItemsTableOrderingComposer,
          $$OutfitItemsTableAnnotationComposer,
          $$OutfitItemsTableCreateCompanionBuilder,
          $$OutfitItemsTableUpdateCompanionBuilder,
          (OutfitItem, $$OutfitItemsTableReferences),
          OutfitItem,
          PrefetchHooks Function({bool outfitId, bool clothingId})
        > {
  $$OutfitItemsTableTableManager(_$AppDatabase db, $OutfitItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutfitItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutfitItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutfitItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> outfitId = const Value.absent(),
                Value<ClothingSlot> slot = const Value.absent(),
                Value<int> layer = const Value.absent(),
                Value<int?> clothingId = const Value.absent(),
                Value<String> nameSnapshot = const Value.absent(),
                Value<int> warmthSnapshot = const Value.absent(),
                Value<double?> rSnapshot = const Value.absent(),
                Value<String?> imageSnapshot = const Value.absent(),
                Value<String?> reasonJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutfitItemsCompanion(
                outfitId: outfitId,
                slot: slot,
                layer: layer,
                clothingId: clothingId,
                nameSnapshot: nameSnapshot,
                warmthSnapshot: warmthSnapshot,
                rSnapshot: rSnapshot,
                imageSnapshot: imageSnapshot,
                reasonJson: reasonJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int outfitId,
                required ClothingSlot slot,
                Value<int> layer = const Value.absent(),
                Value<int?> clothingId = const Value.absent(),
                required String nameSnapshot,
                required int warmthSnapshot,
                Value<double?> rSnapshot = const Value.absent(),
                Value<String?> imageSnapshot = const Value.absent(),
                Value<String?> reasonJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutfitItemsCompanion.insert(
                outfitId: outfitId,
                slot: slot,
                layer: layer,
                clothingId: clothingId,
                nameSnapshot: nameSnapshot,
                warmthSnapshot: warmthSnapshot,
                rSnapshot: rSnapshot,
                imageSnapshot: imageSnapshot,
                reasonJson: reasonJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutfitItemsTable, OutfitItem>(table),
                  $$OutfitItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({outfitId = false, clothingId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (outfitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outfitId,
                        referencedTable: $$OutfitItemsTableReferences
                            ._outfitIdTable(db),
                        referencedColumn: $$OutfitItemsTableReferences
                            ._outfitIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (clothingId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.clothingId,
                        referencedTable: $$OutfitItemsTableReferences
                            ._clothingIdTable(db),
                        referencedColumn: $$OutfitItemsTableReferences
                            ._clothingIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OutfitItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutfitItemsTable,
      OutfitItem,
      $$OutfitItemsTableFilterComposer,
      $$OutfitItemsTableOrderingComposer,
      $$OutfitItemsTableAnnotationComposer,
      $$OutfitItemsTableCreateCompanionBuilder,
      $$OutfitItemsTableUpdateCompanionBuilder,
      (OutfitItem, $$OutfitItemsTableReferences),
      OutfitItem,
      PrefetchHooks Function({bool outfitId, bool clothingId})
    >;
typedef $$OutfitShoesTableCreateCompanionBuilder =
    OutfitShoesCompanion Function({
      Value<int> outfitId,
      Value<int?> shoeId,
      required String nameSnapshot,
      required String categorySnapshot,
      Value<String?> imageSnapshot,
      Value<String?> reasonJson,
    });
typedef $$OutfitShoesTableUpdateCompanionBuilder =
    OutfitShoesCompanion Function({
      Value<int> outfitId,
      Value<int?> shoeId,
      Value<String> nameSnapshot,
      Value<String> categorySnapshot,
      Value<String?> imageSnapshot,
      Value<String?> reasonJson,
    });

final class $$OutfitShoesTableReferences
    extends BaseReferences<_$AppDatabase, $OutfitShoesTable, OutfitShoe> {
  $$OutfitShoesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OutfitsTable _outfitIdTable(_$AppDatabase db) =>
      db.outfits.createAlias('outfit_shoes__outfit_id__outfits__id');

  $$OutfitsTableProcessedTableManager get outfitId {
    final $_column = $_itemColumn<int>('outfit_id')!;

    final manager = $$OutfitsTableTableManager(
      $_db,
      $_db.outfits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outfitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ShoesTable _shoeIdTable(_$AppDatabase db) =>
      db.shoes.createAlias('outfit_shoes__shoe_id__shoes__id');

  $$ShoesTableProcessedTableManager? get shoeId {
    final $_column = $_itemColumn<int>('shoe_id');
    if ($_column == null) return null;
    final manager = $$ShoesTableTableManager(
      $_db,
      $_db.shoes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shoeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutfitShoesTableFilterComposer
    extends Composer<_$AppDatabase, $OutfitShoesTable> {
  $$OutfitShoesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categorySnapshot => $composableBuilder(
    column: $table.categorySnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnFilters(column),
  );

  $$OutfitsTableFilterComposer get outfitId {
    final $$OutfitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableFilterComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ShoesTableFilterComposer get shoeId {
    final $$ShoesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shoeId,
      referencedTable: $db.shoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShoesTableFilterComposer(
            $db: $db,
            $table: $db.shoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitShoesTableOrderingComposer
    extends Composer<_$AppDatabase, $OutfitShoesTable> {
  $$OutfitShoesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categorySnapshot => $composableBuilder(
    column: $table.categorySnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$OutfitsTableOrderingComposer get outfitId {
    final $$OutfitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableOrderingComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ShoesTableOrderingComposer get shoeId {
    final $$ShoesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shoeId,
      referencedTable: $db.shoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShoesTableOrderingComposer(
            $db: $db,
            $table: $db.shoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitShoesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutfitShoesTable> {
  $$OutfitShoesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categorySnapshot => $composableBuilder(
    column: $table.categorySnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageSnapshot => $composableBuilder(
    column: $table.imageSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reasonJson => $composableBuilder(
    column: $table.reasonJson,
    builder: (column) => column,
  );

  $$OutfitsTableAnnotationComposer get outfitId {
    final $$OutfitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outfitId,
      referencedTable: $db.outfits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutfitsTableAnnotationComposer(
            $db: $db,
            $table: $db.outfits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ShoesTableAnnotationComposer get shoeId {
    final $$ShoesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shoeId,
      referencedTable: $db.shoes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShoesTableAnnotationComposer(
            $db: $db,
            $table: $db.shoes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutfitShoesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutfitShoesTable,
          OutfitShoe,
          $$OutfitShoesTableFilterComposer,
          $$OutfitShoesTableOrderingComposer,
          $$OutfitShoesTableAnnotationComposer,
          $$OutfitShoesTableCreateCompanionBuilder,
          $$OutfitShoesTableUpdateCompanionBuilder,
          (OutfitShoe, $$OutfitShoesTableReferences),
          OutfitShoe,
          PrefetchHooks Function({bool outfitId, bool shoeId})
        > {
  $$OutfitShoesTableTableManager(_$AppDatabase db, $OutfitShoesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutfitShoesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutfitShoesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutfitShoesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> outfitId = const Value.absent(),
                Value<int?> shoeId = const Value.absent(),
                Value<String> nameSnapshot = const Value.absent(),
                Value<String> categorySnapshot = const Value.absent(),
                Value<String?> imageSnapshot = const Value.absent(),
                Value<String?> reasonJson = const Value.absent(),
              }) => OutfitShoesCompanion(
                outfitId: outfitId,
                shoeId: shoeId,
                nameSnapshot: nameSnapshot,
                categorySnapshot: categorySnapshot,
                imageSnapshot: imageSnapshot,
                reasonJson: reasonJson,
              ),
          createCompanionCallback:
              ({
                Value<int> outfitId = const Value.absent(),
                Value<int?> shoeId = const Value.absent(),
                required String nameSnapshot,
                required String categorySnapshot,
                Value<String?> imageSnapshot = const Value.absent(),
                Value<String?> reasonJson = const Value.absent(),
              }) => OutfitShoesCompanion.insert(
                outfitId: outfitId,
                shoeId: shoeId,
                nameSnapshot: nameSnapshot,
                categorySnapshot: categorySnapshot,
                imageSnapshot: imageSnapshot,
                reasonJson: reasonJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutfitShoesTable, OutfitShoe>(table),
                  $$OutfitShoesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({outfitId = false, shoeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (outfitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outfitId,
                        referencedTable: $$OutfitShoesTableReferences
                            ._outfitIdTable(db),
                        referencedColumn: $$OutfitShoesTableReferences
                            ._outfitIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (shoeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.shoeId,
                        referencedTable: $$OutfitShoesTableReferences
                            ._shoeIdTable(db),
                        referencedColumn: $$OutfitShoesTableReferences
                            ._shoeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OutfitShoesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutfitShoesTable,
      OutfitShoe,
      $$OutfitShoesTableFilterComposer,
      $$OutfitShoesTableOrderingComposer,
      $$OutfitShoesTableAnnotationComposer,
      $$OutfitShoesTableCreateCompanionBuilder,
      $$OutfitShoesTableUpdateCompanionBuilder,
      (OutfitShoe, $$OutfitShoesTableReferences),
      OutfitShoe,
      PrefetchHooks Function({bool outfitId, bool shoeId})
    >;
typedef $$OutfitLocksTableCreateCompanionBuilder =
    OutfitLocksCompanion Function({
      Value<int> id,
      required String briefDate,
      required String snapshotJson,
      required DateTime createdAt,
    });
typedef $$OutfitLocksTableUpdateCompanionBuilder =
    OutfitLocksCompanion Function({
      Value<int> id,
      Value<String> briefDate,
      Value<String> snapshotJson,
      Value<DateTime> createdAt,
    });

class $$OutfitLocksTableFilterComposer
    extends Composer<_$AppDatabase, $OutfitLocksTable> {
  $$OutfitLocksTableFilterComposer({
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

  ColumnFilters<String> get briefDate => $composableBuilder(
    column: $table.briefDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutfitLocksTableOrderingComposer
    extends Composer<_$AppDatabase, $OutfitLocksTable> {
  $$OutfitLocksTableOrderingComposer({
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

  ColumnOrderings<String> get briefDate => $composableBuilder(
    column: $table.briefDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutfitLocksTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutfitLocksTable> {
  $$OutfitLocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get briefDate =>
      $composableBuilder(column: $table.briefDate, builder: (column) => column);

  GeneratedColumn<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OutfitLocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutfitLocksTable,
          OutfitLock,
          $$OutfitLocksTableFilterComposer,
          $$OutfitLocksTableOrderingComposer,
          $$OutfitLocksTableAnnotationComposer,
          $$OutfitLocksTableCreateCompanionBuilder,
          $$OutfitLocksTableUpdateCompanionBuilder,
          (
            OutfitLock,
            BaseReferences<_$AppDatabase, $OutfitLocksTable, OutfitLock>,
          ),
          OutfitLock,
          PrefetchHooks Function()
        > {
  $$OutfitLocksTableTableManager(_$AppDatabase db, $OutfitLocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutfitLocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutfitLocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutfitLocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> briefDate = const Value.absent(),
                Value<String> snapshotJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => OutfitLocksCompanion(
                id: id,
                briefDate: briefDate,
                snapshotJson: snapshotJson,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String briefDate,
                required String snapshotJson,
                required DateTime createdAt,
              }) => OutfitLocksCompanion.insert(
                id: id,
                briefDate: briefDate,
                snapshotJson: snapshotJson,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutfitLocksTable, OutfitLock>(table),
                  BaseReferences<_$AppDatabase, $OutfitLocksTable, OutfitLock>(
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

typedef $$OutfitLocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutfitLocksTable,
      OutfitLock,
      $$OutfitLocksTableFilterComposer,
      $$OutfitLocksTableOrderingComposer,
      $$OutfitLocksTableAnnotationComposer,
      $$OutfitLocksTableCreateCompanionBuilder,
      $$OutfitLocksTableUpdateCompanionBuilder,
      (
        OutfitLock,
        BaseReferences<_$AppDatabase, $OutfitLocksTable, OutfitLock>,
      ),
      OutfitLock,
      PrefetchHooks Function()
    >;
typedef $$MicroclimateZonesTableCreateCompanionBuilder =
    MicroclimateZonesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> matchKeywords,
      Value<double> feelsDelta,
      Value<int> windScaleDelta,
      Value<String?> forceOuterCategory,
      Value<String?> colorHex,
    });
typedef $$MicroclimateZonesTableUpdateCompanionBuilder =
    MicroclimateZonesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> matchKeywords,
      Value<double> feelsDelta,
      Value<int> windScaleDelta,
      Value<String?> forceOuterCategory,
      Value<String?> colorHex,
    });

final class $$MicroclimateZonesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $MicroclimateZonesTable,
          MicroclimateZone
        > {
  $$MicroclimateZonesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ScheduleSlotsTable, List<ScheduleSlot>>
  _scheduleSlotsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.scheduleSlots,
    aliasName: 'microclimate_zones__id__schedule_slots__zone_id',
  );

  $$ScheduleSlotsTableProcessedTableManager get scheduleSlotsRefs {
    final manager = $$ScheduleSlotsTableTableManager(
      $_db,
      $_db.scheduleSlots,
    ).filter((f) => f.zoneId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_scheduleSlotsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MicroclimateZonesTableFilterComposer
    extends Composer<_$AppDatabase, $MicroclimateZonesTable> {
  $$MicroclimateZonesTableFilterComposer({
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

  ColumnFilters<String> get matchKeywords => $composableBuilder(
    column: $table.matchKeywords,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get feelsDelta => $composableBuilder(
    column: $table.feelsDelta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get windScaleDelta => $composableBuilder(
    column: $table.windScaleDelta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get forceOuterCategory => $composableBuilder(
    column: $table.forceOuterCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> scheduleSlotsRefs(
    Expression<bool> Function($$ScheduleSlotsTableFilterComposer f) f,
  ) {
    final $$ScheduleSlotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduleSlots,
      getReferencedColumn: (t) => t.zoneId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleSlotsTableFilterComposer(
            $db: $db,
            $table: $db.scheduleSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MicroclimateZonesTableOrderingComposer
    extends Composer<_$AppDatabase, $MicroclimateZonesTable> {
  $$MicroclimateZonesTableOrderingComposer({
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

  ColumnOrderings<String> get matchKeywords => $composableBuilder(
    column: $table.matchKeywords,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get feelsDelta => $composableBuilder(
    column: $table.feelsDelta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windScaleDelta => $composableBuilder(
    column: $table.windScaleDelta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get forceOuterCategory => $composableBuilder(
    column: $table.forceOuterCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MicroclimateZonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MicroclimateZonesTable> {
  $$MicroclimateZonesTableAnnotationComposer({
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

  GeneratedColumn<String> get matchKeywords => $composableBuilder(
    column: $table.matchKeywords,
    builder: (column) => column,
  );

  GeneratedColumn<double> get feelsDelta => $composableBuilder(
    column: $table.feelsDelta,
    builder: (column) => column,
  );

  GeneratedColumn<int> get windScaleDelta => $composableBuilder(
    column: $table.windScaleDelta,
    builder: (column) => column,
  );

  GeneratedColumn<String> get forceOuterCategory => $composableBuilder(
    column: $table.forceOuterCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  Expression<T> scheduleSlotsRefs<T extends Object>(
    Expression<T> Function($$ScheduleSlotsTableAnnotationComposer a) f,
  ) {
    final $$ScheduleSlotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduleSlots,
      getReferencedColumn: (t) => t.zoneId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleSlotsTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduleSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MicroclimateZonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MicroclimateZonesTable,
          MicroclimateZone,
          $$MicroclimateZonesTableFilterComposer,
          $$MicroclimateZonesTableOrderingComposer,
          $$MicroclimateZonesTableAnnotationComposer,
          $$MicroclimateZonesTableCreateCompanionBuilder,
          $$MicroclimateZonesTableUpdateCompanionBuilder,
          (MicroclimateZone, $$MicroclimateZonesTableReferences),
          MicroclimateZone,
          PrefetchHooks Function({bool scheduleSlotsRefs})
        > {
  $$MicroclimateZonesTableTableManager(
    _$AppDatabase db,
    $MicroclimateZonesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MicroclimateZonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MicroclimateZonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MicroclimateZonesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> matchKeywords = const Value.absent(),
                Value<double> feelsDelta = const Value.absent(),
                Value<int> windScaleDelta = const Value.absent(),
                Value<String?> forceOuterCategory = const Value.absent(),
                Value<String?> colorHex = const Value.absent(),
              }) => MicroclimateZonesCompanion(
                id: id,
                name: name,
                matchKeywords: matchKeywords,
                feelsDelta: feelsDelta,
                windScaleDelta: windScaleDelta,
                forceOuterCategory: forceOuterCategory,
                colorHex: colorHex,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> matchKeywords = const Value.absent(),
                Value<double> feelsDelta = const Value.absent(),
                Value<int> windScaleDelta = const Value.absent(),
                Value<String?> forceOuterCategory = const Value.absent(),
                Value<String?> colorHex = const Value.absent(),
              }) => MicroclimateZonesCompanion.insert(
                id: id,
                name: name,
                matchKeywords: matchKeywords,
                feelsDelta: feelsDelta,
                windScaleDelta: windScaleDelta,
                forceOuterCategory: forceOuterCategory,
                colorHex: colorHex,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MicroclimateZonesTable, MicroclimateZone>(table),
                  $$MicroclimateZonesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scheduleSlotsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (scheduleSlotsRefs) db.scheduleSlots,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (scheduleSlotsRefs)
                    await $_getPrefetchedDataByColumns<
                      MicroclimateZone,
                      $MicroclimateZonesTable,
                      ScheduleSlot,
                      $ScheduleSlotsTable
                    >(
                      currentTable: table,
                      referencedTable: $$MicroclimateZonesTableReferences
                          ._scheduleSlotsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$MicroclimateZonesTableReferences(
                            db,
                            table,
                            p0,
                          ).scheduleSlotsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'zone_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MicroclimateZonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MicroclimateZonesTable,
      MicroclimateZone,
      $$MicroclimateZonesTableFilterComposer,
      $$MicroclimateZonesTableOrderingComposer,
      $$MicroclimateZonesTableAnnotationComposer,
      $$MicroclimateZonesTableCreateCompanionBuilder,
      $$MicroclimateZonesTableUpdateCompanionBuilder,
      (MicroclimateZone, $$MicroclimateZonesTableReferences),
      MicroclimateZone,
      PrefetchHooks Function({bool scheduleSlotsRefs})
    >;
typedef $$ScheduleSlotsTableCreateCompanionBuilder =
    ScheduleSlotsCompanion Function({
      Value<int> id,
      required int weekday,
      required int startMin,
      required int endMin,
      required String title,
      Value<Activity> activity,
      Value<int?> zoneId,
      Value<String?> locationText,
      Value<int> weekFrom,
      Value<int> weekTo,
      Value<int> weeksMask,
      Value<int?> fromPeriod,
      Value<int?> toPeriod,
      Value<bool> enabled,
    });
typedef $$ScheduleSlotsTableUpdateCompanionBuilder =
    ScheduleSlotsCompanion Function({
      Value<int> id,
      Value<int> weekday,
      Value<int> startMin,
      Value<int> endMin,
      Value<String> title,
      Value<Activity> activity,
      Value<int?> zoneId,
      Value<String?> locationText,
      Value<int> weekFrom,
      Value<int> weekTo,
      Value<int> weeksMask,
      Value<int?> fromPeriod,
      Value<int?> toPeriod,
      Value<bool> enabled,
    });

final class $$ScheduleSlotsTableReferences
    extends BaseReferences<_$AppDatabase, $ScheduleSlotsTable, ScheduleSlot> {
  $$ScheduleSlotsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MicroclimateZonesTable _zoneIdTable(_$AppDatabase db) => db
      .microclimateZones
      .createAlias('schedule_slots__zone_id__microclimate_zones__id');

  $$MicroclimateZonesTableProcessedTableManager? get zoneId {
    final $_column = $_itemColumn<int>('zone_id');
    if ($_column == null) return null;
    final manager = $$MicroclimateZonesTableTableManager(
      $_db,
      $_db.microclimateZones,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_zoneIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScheduleSlotsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduleSlotsTable> {
  $$ScheduleSlotsTableFilterComposer({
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

  ColumnFilters<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Activity, Activity, String> get activity =>
      $composableBuilder(
        column: $table.activity,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get locationText => $composableBuilder(
    column: $table.locationText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekFrom => $composableBuilder(
    column: $table.weekFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekTo => $composableBuilder(
    column: $table.weekTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weeksMask => $composableBuilder(
    column: $table.weeksMask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fromPeriod => $composableBuilder(
    column: $table.fromPeriod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toPeriod => $composableBuilder(
    column: $table.toPeriod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  $$MicroclimateZonesTableFilterComposer get zoneId {
    final $$MicroclimateZonesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.zoneId,
      referencedTable: $db.microclimateZones,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MicroclimateZonesTableFilterComposer(
            $db: $db,
            $table: $db.microclimateZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduleSlotsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduleSlotsTable> {
  $$ScheduleSlotsTableOrderingComposer({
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

  ColumnOrderings<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activity => $composableBuilder(
    column: $table.activity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationText => $composableBuilder(
    column: $table.locationText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekFrom => $composableBuilder(
    column: $table.weekFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekTo => $composableBuilder(
    column: $table.weekTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weeksMask => $composableBuilder(
    column: $table.weeksMask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fromPeriod => $composableBuilder(
    column: $table.fromPeriod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toPeriod => $composableBuilder(
    column: $table.toPeriod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  $$MicroclimateZonesTableOrderingComposer get zoneId {
    final $$MicroclimateZonesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.zoneId,
      referencedTable: $db.microclimateZones,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MicroclimateZonesTableOrderingComposer(
            $db: $db,
            $table: $db.microclimateZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduleSlotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduleSlotsTable> {
  $$ScheduleSlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get weekday =>
      $composableBuilder(column: $table.weekday, builder: (column) => column);

  GeneratedColumn<int> get startMin =>
      $composableBuilder(column: $table.startMin, builder: (column) => column);

  GeneratedColumn<int> get endMin =>
      $composableBuilder(column: $table.endMin, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Activity, String> get activity =>
      $composableBuilder(column: $table.activity, builder: (column) => column);

  GeneratedColumn<String> get locationText => $composableBuilder(
    column: $table.locationText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weekFrom =>
      $composableBuilder(column: $table.weekFrom, builder: (column) => column);

  GeneratedColumn<int> get weekTo =>
      $composableBuilder(column: $table.weekTo, builder: (column) => column);

  GeneratedColumn<int> get weeksMask =>
      $composableBuilder(column: $table.weeksMask, builder: (column) => column);

  GeneratedColumn<int> get fromPeriod => $composableBuilder(
    column: $table.fromPeriod,
    builder: (column) => column,
  );

  GeneratedColumn<int> get toPeriod =>
      $composableBuilder(column: $table.toPeriod, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  $$MicroclimateZonesTableAnnotationComposer get zoneId {
    final $$MicroclimateZonesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.zoneId,
          referencedTable: $db.microclimateZones,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$MicroclimateZonesTableAnnotationComposer(
                $db: $db,
                $table: $db.microclimateZones,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$ScheduleSlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduleSlotsTable,
          ScheduleSlot,
          $$ScheduleSlotsTableFilterComposer,
          $$ScheduleSlotsTableOrderingComposer,
          $$ScheduleSlotsTableAnnotationComposer,
          $$ScheduleSlotsTableCreateCompanionBuilder,
          $$ScheduleSlotsTableUpdateCompanionBuilder,
          (ScheduleSlot, $$ScheduleSlotsTableReferences),
          ScheduleSlot,
          PrefetchHooks Function({bool zoneId})
        > {
  $$ScheduleSlotsTableTableManager(_$AppDatabase db, $ScheduleSlotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduleSlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduleSlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduleSlotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> weekday = const Value.absent(),
                Value<int> startMin = const Value.absent(),
                Value<int> endMin = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<Activity> activity = const Value.absent(),
                Value<int?> zoneId = const Value.absent(),
                Value<String?> locationText = const Value.absent(),
                Value<int> weekFrom = const Value.absent(),
                Value<int> weekTo = const Value.absent(),
                Value<int> weeksMask = const Value.absent(),
                Value<int?> fromPeriod = const Value.absent(),
                Value<int?> toPeriod = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
              }) => ScheduleSlotsCompanion(
                id: id,
                weekday: weekday,
                startMin: startMin,
                endMin: endMin,
                title: title,
                activity: activity,
                zoneId: zoneId,
                locationText: locationText,
                weekFrom: weekFrom,
                weekTo: weekTo,
                weeksMask: weeksMask,
                fromPeriod: fromPeriod,
                toPeriod: toPeriod,
                enabled: enabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int weekday,
                required int startMin,
                required int endMin,
                required String title,
                Value<Activity> activity = const Value.absent(),
                Value<int?> zoneId = const Value.absent(),
                Value<String?> locationText = const Value.absent(),
                Value<int> weekFrom = const Value.absent(),
                Value<int> weekTo = const Value.absent(),
                Value<int> weeksMask = const Value.absent(),
                Value<int?> fromPeriod = const Value.absent(),
                Value<int?> toPeriod = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
              }) => ScheduleSlotsCompanion.insert(
                id: id,
                weekday: weekday,
                startMin: startMin,
                endMin: endMin,
                title: title,
                activity: activity,
                zoneId: zoneId,
                locationText: locationText,
                weekFrom: weekFrom,
                weekTo: weekTo,
                weeksMask: weeksMask,
                fromPeriod: fromPeriod,
                toPeriod: toPeriod,
                enabled: enabled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduleSlotsTable, ScheduleSlot>(table),
                  $$ScheduleSlotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({zoneId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (zoneId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.zoneId,
                        referencedTable: $$ScheduleSlotsTableReferences
                            ._zoneIdTable(db),
                        referencedColumn: $$ScheduleSlotsTableReferences
                            ._zoneIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ScheduleSlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduleSlotsTable,
      ScheduleSlot,
      $$ScheduleSlotsTableFilterComposer,
      $$ScheduleSlotsTableOrderingComposer,
      $$ScheduleSlotsTableAnnotationComposer,
      $$ScheduleSlotsTableCreateCompanionBuilder,
      $$ScheduleSlotsTableUpdateCompanionBuilder,
      (ScheduleSlot, $$ScheduleSlotsTableReferences),
      ScheduleSlot,
      PrefetchHooks Function({bool zoneId})
    >;
typedef $$TimetablePrefsTableCreateCompanionBuilder =
    TimetablePrefsCompanion Function({
      Value<int> id,
      Value<String> periodsJson,
      Value<String?> semesterStart,
      Value<int?> maxWeek,
      required DateTime updatedAt,
    });
typedef $$TimetablePrefsTableUpdateCompanionBuilder =
    TimetablePrefsCompanion Function({
      Value<int> id,
      Value<String> periodsJson,
      Value<String?> semesterStart,
      Value<int?> maxWeek,
      Value<DateTime> updatedAt,
    });

class $$TimetablePrefsTableFilterComposer
    extends Composer<_$AppDatabase, $TimetablePrefsTable> {
  $$TimetablePrefsTableFilterComposer({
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

  ColumnFilters<String> get periodsJson => $composableBuilder(
    column: $table.periodsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get semesterStart => $composableBuilder(
    column: $table.semesterStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxWeek => $composableBuilder(
    column: $table.maxWeek,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TimetablePrefsTableOrderingComposer
    extends Composer<_$AppDatabase, $TimetablePrefsTable> {
  $$TimetablePrefsTableOrderingComposer({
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

  ColumnOrderings<String> get periodsJson => $composableBuilder(
    column: $table.periodsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get semesterStart => $composableBuilder(
    column: $table.semesterStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxWeek => $composableBuilder(
    column: $table.maxWeek,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TimetablePrefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TimetablePrefsTable> {
  $$TimetablePrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get periodsJson => $composableBuilder(
    column: $table.periodsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get semesterStart => $composableBuilder(
    column: $table.semesterStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxWeek =>
      $composableBuilder(column: $table.maxWeek, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TimetablePrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TimetablePrefsTable,
          TimetablePref,
          $$TimetablePrefsTableFilterComposer,
          $$TimetablePrefsTableOrderingComposer,
          $$TimetablePrefsTableAnnotationComposer,
          $$TimetablePrefsTableCreateCompanionBuilder,
          $$TimetablePrefsTableUpdateCompanionBuilder,
          (
            TimetablePref,
            BaseReferences<_$AppDatabase, $TimetablePrefsTable, TimetablePref>,
          ),
          TimetablePref,
          PrefetchHooks Function()
        > {
  $$TimetablePrefsTableTableManager(
    _$AppDatabase db,
    $TimetablePrefsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TimetablePrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TimetablePrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TimetablePrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> periodsJson = const Value.absent(),
                Value<String?> semesterStart = const Value.absent(),
                Value<int?> maxWeek = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => TimetablePrefsCompanion(
                id: id,
                periodsJson: periodsJson,
                semesterStart: semesterStart,
                maxWeek: maxWeek,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> periodsJson = const Value.absent(),
                Value<String?> semesterStart = const Value.absent(),
                Value<int?> maxWeek = const Value.absent(),
                required DateTime updatedAt,
              }) => TimetablePrefsCompanion.insert(
                id: id,
                periodsJson: periodsJson,
                semesterStart: semesterStart,
                maxWeek: maxWeek,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TimetablePrefsTable, TimetablePref>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TimetablePrefsTable,
                    TimetablePref
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TimetablePrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TimetablePrefsTable,
      TimetablePref,
      $$TimetablePrefsTableFilterComposer,
      $$TimetablePrefsTableOrderingComposer,
      $$TimetablePrefsTableAnnotationComposer,
      $$TimetablePrefsTableCreateCompanionBuilder,
      $$TimetablePrefsTableUpdateCompanionBuilder,
      (
        TimetablePref,
        BaseReferences<_$AppDatabase, $TimetablePrefsTable, TimetablePref>,
      ),
      TimetablePref,
      PrefetchHooks Function()
    >;
typedef $$UnscheduledCoursesTableCreateCompanionBuilder =
    UnscheduledCoursesCompanion Function({
      Value<int> id,
      required String title,
      Value<String> credits,
    });
typedef $$UnscheduledCoursesTableUpdateCompanionBuilder =
    UnscheduledCoursesCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> credits,
    });

class $$UnscheduledCoursesTableFilterComposer
    extends Composer<_$AppDatabase, $UnscheduledCoursesTable> {
  $$UnscheduledCoursesTableFilterComposer({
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

  ColumnFilters<String> get credits => $composableBuilder(
    column: $table.credits,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnscheduledCoursesTableOrderingComposer
    extends Composer<_$AppDatabase, $UnscheduledCoursesTable> {
  $$UnscheduledCoursesTableOrderingComposer({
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

  ColumnOrderings<String> get credits => $composableBuilder(
    column: $table.credits,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnscheduledCoursesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UnscheduledCoursesTable> {
  $$UnscheduledCoursesTableAnnotationComposer({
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

  GeneratedColumn<String> get credits =>
      $composableBuilder(column: $table.credits, builder: (column) => column);
}

class $$UnscheduledCoursesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UnscheduledCoursesTable,
          UnscheduledCourse,
          $$UnscheduledCoursesTableFilterComposer,
          $$UnscheduledCoursesTableOrderingComposer,
          $$UnscheduledCoursesTableAnnotationComposer,
          $$UnscheduledCoursesTableCreateCompanionBuilder,
          $$UnscheduledCoursesTableUpdateCompanionBuilder,
          (
            UnscheduledCourse,
            BaseReferences<
              _$AppDatabase,
              $UnscheduledCoursesTable,
              UnscheduledCourse
            >,
          ),
          UnscheduledCourse,
          PrefetchHooks Function()
        > {
  $$UnscheduledCoursesTableTableManager(
    _$AppDatabase db,
    $UnscheduledCoursesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnscheduledCoursesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnscheduledCoursesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnscheduledCoursesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> credits = const Value.absent(),
              }) => UnscheduledCoursesCompanion(
                id: id,
                title: title,
                credits: credits,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String> credits = const Value.absent(),
              }) => UnscheduledCoursesCompanion.insert(
                id: id,
                title: title,
                credits: credits,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnscheduledCoursesTable, UnscheduledCourse>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $UnscheduledCoursesTable,
                    UnscheduledCourse
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnscheduledCoursesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UnscheduledCoursesTable,
      UnscheduledCourse,
      $$UnscheduledCoursesTableFilterComposer,
      $$UnscheduledCoursesTableOrderingComposer,
      $$UnscheduledCoursesTableAnnotationComposer,
      $$UnscheduledCoursesTableCreateCompanionBuilder,
      $$UnscheduledCoursesTableUpdateCompanionBuilder,
      (
        UnscheduledCourse,
        BaseReferences<
          _$AppDatabase,
          $UnscheduledCoursesTable,
          UnscheduledCourse
        >,
      ),
      UnscheduledCourse,
      PrefetchHooks Function()
    >;
typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> tempUnit,
      Value<double> tempBiasC,
      Value<int?> defaultCityId,
      Value<bool> notifyEnabled,
      Value<int> notifyHour,
      Value<int> notifyMinute,
      Value<String> algoVersion,
      Value<int> guideVersion,
      required DateTime createdAt,
      required DateTime updatedAt,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> tempUnit,
      Value<double> tempBiasC,
      Value<int?> defaultCityId,
      Value<bool> notifyEnabled,
      Value<int> notifyHour,
      Value<int> notifyMinute,
      Value<String> algoVersion,
      Value<int> guideVersion,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

final class $$UserProfilesTableReferences
    extends BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile> {
  $$UserProfilesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CitiesTable _defaultCityIdTable(_$AppDatabase db) =>
      db.cities.createAlias('user_profiles__default_city_id__cities__id');

  $$CitiesTableProcessedTableManager? get defaultCityId {
    final $_column = $_itemColumn<int>('default_city_id');
    if ($_column == null) return null;
    final manager = $$CitiesTableTableManager(
      $_db,
      $_db.cities,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_defaultCityIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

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

  ColumnFilters<String> get tempUnit => $composableBuilder(
    column: $table.tempUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get tempBiasC => $composableBuilder(
    column: $table.tempBiasC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notifyEnabled => $composableBuilder(
    column: $table.notifyEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notifyHour => $composableBuilder(
    column: $table.notifyHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notifyMinute => $composableBuilder(
    column: $table.notifyMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get guideVersion => $composableBuilder(
    column: $table.guideVersion,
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

  $$CitiesTableFilterComposer get defaultCityId {
    final $$CitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableFilterComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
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

  ColumnOrderings<String> get tempUnit => $composableBuilder(
    column: $table.tempUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempBiasC => $composableBuilder(
    column: $table.tempBiasC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notifyEnabled => $composableBuilder(
    column: $table.notifyEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notifyHour => $composableBuilder(
    column: $table.notifyHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notifyMinute => $composableBuilder(
    column: $table.notifyMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get guideVersion => $composableBuilder(
    column: $table.guideVersion,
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

  $$CitiesTableOrderingComposer get defaultCityId {
    final $$CitiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableOrderingComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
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

  GeneratedColumn<String> get tempUnit =>
      $composableBuilder(column: $table.tempUnit, builder: (column) => column);

  GeneratedColumn<double> get tempBiasC =>
      $composableBuilder(column: $table.tempBiasC, builder: (column) => column);

  GeneratedColumn<bool> get notifyEnabled => $composableBuilder(
    column: $table.notifyEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notifyHour => $composableBuilder(
    column: $table.notifyHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notifyMinute => $composableBuilder(
    column: $table.notifyMinute,
    builder: (column) => column,
  );

  GeneratedColumn<String> get algoVersion => $composableBuilder(
    column: $table.algoVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get guideVersion => $composableBuilder(
    column: $table.guideVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CitiesTableAnnotationComposer get defaultCityId {
    final $$CitiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCityId,
      referencedTable: $db.cities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CitiesTableAnnotationComposer(
            $db: $db,
            $table: $db.cities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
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
          (UserProfile, $$UserProfilesTableReferences),
          UserProfile,
          PrefetchHooks Function({bool defaultCityId})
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
                Value<String> tempUnit = const Value.absent(),
                Value<double> tempBiasC = const Value.absent(),
                Value<int?> defaultCityId = const Value.absent(),
                Value<bool> notifyEnabled = const Value.absent(),
                Value<int> notifyHour = const Value.absent(),
                Value<int> notifyMinute = const Value.absent(),
                Value<String> algoVersion = const Value.absent(),
                Value<int> guideVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => UserProfilesCompanion(
                id: id,
                tempUnit: tempUnit,
                tempBiasC: tempBiasC,
                defaultCityId: defaultCityId,
                notifyEnabled: notifyEnabled,
                notifyHour: notifyHour,
                notifyMinute: notifyMinute,
                algoVersion: algoVersion,
                guideVersion: guideVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> tempUnit = const Value.absent(),
                Value<double> tempBiasC = const Value.absent(),
                Value<int?> defaultCityId = const Value.absent(),
                Value<bool> notifyEnabled = const Value.absent(),
                Value<int> notifyHour = const Value.absent(),
                Value<int> notifyMinute = const Value.absent(),
                Value<String> algoVersion = const Value.absent(),
                Value<int> guideVersion = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => UserProfilesCompanion.insert(
                id: id,
                tempUnit: tempUnit,
                tempBiasC: tempBiasC,
                defaultCityId: defaultCityId,
                notifyEnabled: notifyEnabled,
                notifyHour: notifyHour,
                notifyMinute: notifyMinute,
                algoVersion: algoVersion,
                guideVersion: guideVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfilesTable, UserProfile>(table),
                  $$UserProfilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({defaultCityId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (defaultCityId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.defaultCityId,
                        referencedTable: $$UserProfilesTableReferences
                            ._defaultCityIdTable(db),
                        referencedColumn: $$UserProfilesTableReferences
                            ._defaultCityIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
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
      (UserProfile, $$UserProfilesTableReferences),
      UserProfile,
      PrefetchHooks Function({bool defaultCityId})
    >;
typedef $$AlgorithmConfigsTableCreateCompanionBuilder =
    AlgorithmConfigsCompanion Function({
      Value<int> id,
      required String paramsJson,
      required DateTime updatedAt,
    });
typedef $$AlgorithmConfigsTableUpdateCompanionBuilder =
    AlgorithmConfigsCompanion Function({
      Value<int> id,
      Value<String> paramsJson,
      Value<DateTime> updatedAt,
    });

class $$AlgorithmConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $AlgorithmConfigsTable> {
  $$AlgorithmConfigsTableFilterComposer({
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

  ColumnFilters<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlgorithmConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $AlgorithmConfigsTable> {
  $$AlgorithmConfigsTableOrderingComposer({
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

  ColumnOrderings<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlgorithmConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlgorithmConfigsTable> {
  $$AlgorithmConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AlgorithmConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlgorithmConfigsTable,
          AlgorithmConfig,
          $$AlgorithmConfigsTableFilterComposer,
          $$AlgorithmConfigsTableOrderingComposer,
          $$AlgorithmConfigsTableAnnotationComposer,
          $$AlgorithmConfigsTableCreateCompanionBuilder,
          $$AlgorithmConfigsTableUpdateCompanionBuilder,
          (
            AlgorithmConfig,
            BaseReferences<
              _$AppDatabase,
              $AlgorithmConfigsTable,
              AlgorithmConfig
            >,
          ),
          AlgorithmConfig,
          PrefetchHooks Function()
        > {
  $$AlgorithmConfigsTableTableManager(
    _$AppDatabase db,
    $AlgorithmConfigsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlgorithmConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlgorithmConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlgorithmConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> paramsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => AlgorithmConfigsCompanion(
                id: id,
                paramsJson: paramsJson,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String paramsJson,
                required DateTime updatedAt,
              }) => AlgorithmConfigsCompanion.insert(
                id: id,
                paramsJson: paramsJson,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlgorithmConfigsTable, AlgorithmConfig>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AlgorithmConfigsTable,
                    AlgorithmConfig
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlgorithmConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlgorithmConfigsTable,
      AlgorithmConfig,
      $$AlgorithmConfigsTableFilterComposer,
      $$AlgorithmConfigsTableOrderingComposer,
      $$AlgorithmConfigsTableAnnotationComposer,
      $$AlgorithmConfigsTableCreateCompanionBuilder,
      $$AlgorithmConfigsTableUpdateCompanionBuilder,
      (
        AlgorithmConfig,
        BaseReferences<_$AppDatabase, $AlgorithmConfigsTable, AlgorithmConfig>,
      ),
      AlgorithmConfig,
      PrefetchHooks Function()
    >;
typedef $$CalibrationBinsTableCreateCompanionBuilder =
    CalibrationBinsCompanion Function({
      Value<int> id,
      Value<CalibrationLevel> level,
      required double tempLo,
      required double tempHi,
      Value<double> rBias,
      Value<double> tempBiasC,
      Value<int> samples,
      required DateTime updatedAt,
    });
typedef $$CalibrationBinsTableUpdateCompanionBuilder =
    CalibrationBinsCompanion Function({
      Value<int> id,
      Value<CalibrationLevel> level,
      Value<double> tempLo,
      Value<double> tempHi,
      Value<double> rBias,
      Value<double> tempBiasC,
      Value<int> samples,
      Value<DateTime> updatedAt,
    });

class $$CalibrationBinsTableFilterComposer
    extends Composer<_$AppDatabase, $CalibrationBinsTable> {
  $$CalibrationBinsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<CalibrationLevel, CalibrationLevel, String>
  get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get tempLo => $composableBuilder(
    column: $table.tempLo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get tempHi => $composableBuilder(
    column: $table.tempHi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rBias => $composableBuilder(
    column: $table.rBias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get tempBiasC => $composableBuilder(
    column: $table.tempBiasC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalibrationBinsTableOrderingComposer
    extends Composer<_$AppDatabase, $CalibrationBinsTable> {
  $$CalibrationBinsTableOrderingComposer({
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

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempLo => $composableBuilder(
    column: $table.tempLo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempHi => $composableBuilder(
    column: $table.tempHi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rBias => $composableBuilder(
    column: $table.rBias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tempBiasC => $composableBuilder(
    column: $table.tempBiasC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalibrationBinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalibrationBinsTable> {
  $$CalibrationBinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalibrationLevel, String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<double> get tempLo =>
      $composableBuilder(column: $table.tempLo, builder: (column) => column);

  GeneratedColumn<double> get tempHi =>
      $composableBuilder(column: $table.tempHi, builder: (column) => column);

  GeneratedColumn<double> get rBias =>
      $composableBuilder(column: $table.rBias, builder: (column) => column);

  GeneratedColumn<double> get tempBiasC =>
      $composableBuilder(column: $table.tempBiasC, builder: (column) => column);

  GeneratedColumn<int> get samples =>
      $composableBuilder(column: $table.samples, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CalibrationBinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalibrationBinsTable,
          CalibrationBin,
          $$CalibrationBinsTableFilterComposer,
          $$CalibrationBinsTableOrderingComposer,
          $$CalibrationBinsTableAnnotationComposer,
          $$CalibrationBinsTableCreateCompanionBuilder,
          $$CalibrationBinsTableUpdateCompanionBuilder,
          (
            CalibrationBin,
            BaseReferences<
              _$AppDatabase,
              $CalibrationBinsTable,
              CalibrationBin
            >,
          ),
          CalibrationBin,
          PrefetchHooks Function()
        > {
  $$CalibrationBinsTableTableManager(
    _$AppDatabase db,
    $CalibrationBinsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalibrationBinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalibrationBinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalibrationBinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<CalibrationLevel> level = const Value.absent(),
                Value<double> tempLo = const Value.absent(),
                Value<double> tempHi = const Value.absent(),
                Value<double> rBias = const Value.absent(),
                Value<double> tempBiasC = const Value.absent(),
                Value<int> samples = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CalibrationBinsCompanion(
                id: id,
                level: level,
                tempLo: tempLo,
                tempHi: tempHi,
                rBias: rBias,
                tempBiasC: tempBiasC,
                samples: samples,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<CalibrationLevel> level = const Value.absent(),
                required double tempLo,
                required double tempHi,
                Value<double> rBias = const Value.absent(),
                Value<double> tempBiasC = const Value.absent(),
                Value<int> samples = const Value.absent(),
                required DateTime updatedAt,
              }) => CalibrationBinsCompanion.insert(
                id: id,
                level: level,
                tempLo: tempLo,
                tempHi: tempHi,
                rBias: rBias,
                tempBiasC: tempBiasC,
                samples: samples,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalibrationBinsTable, CalibrationBin>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CalibrationBinsTable,
                    CalibrationBin
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalibrationBinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalibrationBinsTable,
      CalibrationBin,
      $$CalibrationBinsTableFilterComposer,
      $$CalibrationBinsTableOrderingComposer,
      $$CalibrationBinsTableAnnotationComposer,
      $$CalibrationBinsTableCreateCompanionBuilder,
      $$CalibrationBinsTableUpdateCompanionBuilder,
      (
        CalibrationBin,
        BaseReferences<_$AppDatabase, $CalibrationBinsTable, CalibrationBin>,
      ),
      CalibrationBin,
      PrefetchHooks Function()
    >;
typedef $$ApiUsagesTableCreateCompanionBuilder = ApiUsagesCompanion Function({
  required String day,
  required String source,
  Value<int> calls,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ApiUsagesTableUpdateCompanionBuilder = ApiUsagesCompanion Function({
  Value<String> day,
  Value<String> source,
  Value<int> calls,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ApiUsagesTableFilterComposer
    extends Composer<_$AppDatabase, $ApiUsagesTable> {
  $$ApiUsagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calls => $composableBuilder(
    column: $table.calls,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ApiUsagesTableOrderingComposer
    extends Composer<_$AppDatabase, $ApiUsagesTable> {
  $$ApiUsagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calls => $composableBuilder(
    column: $table.calls,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ApiUsagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ApiUsagesTable> {
  $$ApiUsagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get calls =>
      $composableBuilder(column: $table.calls, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ApiUsagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ApiUsagesTable,
          ApiUsage,
          $$ApiUsagesTableFilterComposer,
          $$ApiUsagesTableOrderingComposer,
          $$ApiUsagesTableAnnotationComposer,
          $$ApiUsagesTableCreateCompanionBuilder,
          $$ApiUsagesTableUpdateCompanionBuilder,
          (ApiUsage, BaseReferences<_$AppDatabase, $ApiUsagesTable, ApiUsage>),
          ApiUsage,
          PrefetchHooks Function()
        > {
  $$ApiUsagesTableTableManager(_$AppDatabase db, $ApiUsagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ApiUsagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ApiUsagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ApiUsagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> calls = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ApiUsagesCompanion(
                day: day,
                source: source,
                calls: calls,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                required String source,
                Value<int> calls = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ApiUsagesCompanion.insert(
                day: day,
                source: source,
                calls: calls,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ApiUsagesTable, ApiUsage>(table),
                  BaseReferences<_$AppDatabase, $ApiUsagesTable, ApiUsage>(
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

typedef $$ApiUsagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ApiUsagesTable,
      ApiUsage,
      $$ApiUsagesTableFilterComposer,
      $$ApiUsagesTableOrderingComposer,
      $$ApiUsagesTableAnnotationComposer,
      $$ApiUsagesTableCreateCompanionBuilder,
      $$ApiUsagesTableUpdateCompanionBuilder,
      (ApiUsage, BaseReferences<_$AppDatabase, $ApiUsagesTable, ApiUsage>),
      ApiUsage,
      PrefetchHooks Function()
    >;
typedef $$TodosTableCreateCompanionBuilder = TodosCompanion Function({
  Value<int> id,
  required String title,
  Value<String?> note,
  Value<int?> dueAt,
  Value<String?> dueLabel,
  Value<int> priority,
  Value<bool> done,
  Value<int?> doneAt,
  required int createdAt,
  Value<int?> startAt,
});
typedef $$TodosTableUpdateCompanionBuilder = TodosCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String?> note,
  Value<int?> dueAt,
  Value<String?> dueLabel,
  Value<int> priority,
  Value<bool> done,
  Value<int?> doneAt,
  Value<int> createdAt,
  Value<int?> startAt,
});

class $$TodosTableFilterComposer extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableFilterComposer({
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

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dueLabel => $composableBuilder(
    column: $table.dueLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TodosTableOrderingComposer
    extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableOrderingComposer({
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

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dueLabel => $composableBuilder(
    column: $table.dueLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get doneAt => $composableBuilder(
    column: $table.doneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TodosTableAnnotationComposer
    extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableAnnotationComposer({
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

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<String> get dueLabel =>
      $composableBuilder(column: $table.dueLabel, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<int> get doneAt =>
      $composableBuilder(column: $table.doneAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);
}

class $$TodosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TodosTable,
          Todo,
          $$TodosTableFilterComposer,
          $$TodosTableOrderingComposer,
          $$TodosTableAnnotationComposer,
          $$TodosTableCreateCompanionBuilder,
          $$TodosTableUpdateCompanionBuilder,
          (Todo, BaseReferences<_$AppDatabase, $TodosTable, Todo>),
          Todo,
          PrefetchHooks Function()
        > {
  $$TodosTableTableManager(_$AppDatabase db, $TodosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TodosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TodosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TodosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> dueAt = const Value.absent(),
                Value<String?> dueLabel = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int?> doneAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> startAt = const Value.absent(),
              }) => TodosCompanion(
                id: id,
                title: title,
                note: note,
                dueAt: dueAt,
                dueLabel: dueLabel,
                priority: priority,
                done: done,
                doneAt: doneAt,
                createdAt: createdAt,
                startAt: startAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String?> note = const Value.absent(),
                Value<int?> dueAt = const Value.absent(),
                Value<String?> dueLabel = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int?> doneAt = const Value.absent(),
                required int createdAt,
                Value<int?> startAt = const Value.absent(),
              }) => TodosCompanion.insert(
                id: id,
                title: title,
                note: note,
                dueAt: dueAt,
                dueLabel: dueLabel,
                priority: priority,
                done: done,
                doneAt: doneAt,
                createdAt: createdAt,
                startAt: startAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TodosTable, Todo>(table),
                  BaseReferences<_$AppDatabase, $TodosTable, Todo>(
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

typedef $$TodosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TodosTable,
      Todo,
      $$TodosTableFilterComposer,
      $$TodosTableOrderingComposer,
      $$TodosTableAnnotationComposer,
      $$TodosTableCreateCompanionBuilder,
      $$TodosTableUpdateCompanionBuilder,
      (Todo, BaseReferences<_$AppDatabase, $TodosTable, Todo>),
      Todo,
      PrefetchHooks Function()
    >;
typedef $$FocusSessionsTableCreateCompanionBuilder =
    FocusSessionsCompanion Function({
      Value<int> id,
      required int startedAt,
      Value<int?> endedAt,
      required int plannedMinutes,
      Value<bool> completed,
      required int createdAt,
    });
typedef $$FocusSessionsTableUpdateCompanionBuilder =
    FocusSessionsCompanion Function({
      Value<int> id,
      Value<int> startedAt,
      Value<int?> endedAt,
      Value<int> plannedMinutes,
      Value<bool> completed,
      Value<int> createdAt,
    });

class $$FocusSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableFilterComposer({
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

  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get plannedMinutes => $composableBuilder(
    column: $table.plannedMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FocusSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableOrderingComposer({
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

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get plannedMinutes => $composableBuilder(
    column: $table.plannedMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FocusSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get plannedMinutes => $composableBuilder(
    column: $table.plannedMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$FocusSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FocusSessionsTable,
          FocusSession,
          $$FocusSessionsTableFilterComposer,
          $$FocusSessionsTableOrderingComposer,
          $$FocusSessionsTableAnnotationComposer,
          $$FocusSessionsTableCreateCompanionBuilder,
          $$FocusSessionsTableUpdateCompanionBuilder,
          (
            FocusSession,
            BaseReferences<_$AppDatabase, $FocusSessionsTable, FocusSession>,
          ),
          FocusSession,
          PrefetchHooks Function()
        > {
  $$FocusSessionsTableTableManager(_$AppDatabase db, $FocusSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int?> endedAt = const Value.absent(),
                Value<int> plannedMinutes = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => FocusSessionsCompanion(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                plannedMinutes: plannedMinutes,
                completed: completed,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int startedAt,
                Value<int?> endedAt = const Value.absent(),
                required int plannedMinutes,
                Value<bool> completed = const Value.absent(),
                required int createdAt,
              }) => FocusSessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                plannedMinutes: plannedMinutes,
                completed: completed,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FocusSessionsTable, FocusSession>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FocusSessionsTable,
                    FocusSession
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FocusSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FocusSessionsTable,
      FocusSession,
      $$FocusSessionsTableFilterComposer,
      $$FocusSessionsTableOrderingComposer,
      $$FocusSessionsTableAnnotationComposer,
      $$FocusSessionsTableCreateCompanionBuilder,
      $$FocusSessionsTableUpdateCompanionBuilder,
      (
        FocusSession,
        BaseReferences<_$AppDatabase, $FocusSessionsTable, FocusSession>,
      ),
      FocusSession,
      PrefetchHooks Function()
    >;
typedef $$FocusPrefsTableCreateCompanionBuilder = FocusPrefsCompanion Function({
  Value<int> id,
  Value<int> focusMinutes,
  Value<int> restMinutes,
  required int updatedAt,
});
typedef $$FocusPrefsTableUpdateCompanionBuilder = FocusPrefsCompanion Function({
  Value<int> id,
  Value<int> focusMinutes,
  Value<int> restMinutes,
  Value<int> updatedAt,
});

class $$FocusPrefsTableFilterComposer
    extends Composer<_$AppDatabase, $FocusPrefsTable> {
  $$FocusPrefsTableFilterComposer({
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

  ColumnFilters<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get restMinutes => $composableBuilder(
    column: $table.restMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FocusPrefsTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusPrefsTable> {
  $$FocusPrefsTableOrderingComposer({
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

  ColumnOrderings<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get restMinutes => $composableBuilder(
    column: $table.restMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FocusPrefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusPrefsTable> {
  $$FocusPrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get restMinutes => $composableBuilder(
    column: $table.restMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FocusPrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FocusPrefsTable,
          FocusPref,
          $$FocusPrefsTableFilterComposer,
          $$FocusPrefsTableOrderingComposer,
          $$FocusPrefsTableAnnotationComposer,
          $$FocusPrefsTableCreateCompanionBuilder,
          $$FocusPrefsTableUpdateCompanionBuilder,
          (
            FocusPref,
            BaseReferences<_$AppDatabase, $FocusPrefsTable, FocusPref>,
          ),
          FocusPref,
          PrefetchHooks Function()
        > {
  $$FocusPrefsTableTableManager(_$AppDatabase db, $FocusPrefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusPrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusPrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusPrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> focusMinutes = const Value.absent(),
                Value<int> restMinutes = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => FocusPrefsCompanion(
                id: id,
                focusMinutes: focusMinutes,
                restMinutes: restMinutes,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> focusMinutes = const Value.absent(),
                Value<int> restMinutes = const Value.absent(),
                required int updatedAt,
              }) => FocusPrefsCompanion.insert(
                id: id,
                focusMinutes: focusMinutes,
                restMinutes: restMinutes,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FocusPrefsTable, FocusPref>(table),
                  BaseReferences<_$AppDatabase, $FocusPrefsTable, FocusPref>(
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

typedef $$FocusPrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FocusPrefsTable,
      FocusPref,
      $$FocusPrefsTableFilterComposer,
      $$FocusPrefsTableOrderingComposer,
      $$FocusPrefsTableAnnotationComposer,
      $$FocusPrefsTableCreateCompanionBuilder,
      $$FocusPrefsTableUpdateCompanionBuilder,
      (FocusPref, BaseReferences<_$AppDatabase, $FocusPrefsTable, FocusPref>),
      FocusPref,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ClothingsTableTableManager get clothings =>
      $$ClothingsTableTableManager(_db, _db.clothings);
  $$ShoesTableTableManager get shoes =>
      $$ShoesTableTableManager(_db, _db.shoes);
  $$CitiesTableTableManager get cities =>
      $$CitiesTableTableManager(_db, _db.cities);
  $$WeatherSnapshotsTableTableManager get weatherSnapshots =>
      $$WeatherSnapshotsTableTableManager(_db, _db.weatherSnapshots);
  $$OutfitsTableTableManager get outfits =>
      $$OutfitsTableTableManager(_db, _db.outfits);
  $$OutfitItemsTableTableManager get outfitItems =>
      $$OutfitItemsTableTableManager(_db, _db.outfitItems);
  $$OutfitShoesTableTableManager get outfitShoes =>
      $$OutfitShoesTableTableManager(_db, _db.outfitShoes);
  $$OutfitLocksTableTableManager get outfitLocks =>
      $$OutfitLocksTableTableManager(_db, _db.outfitLocks);
  $$MicroclimateZonesTableTableManager get microclimateZones =>
      $$MicroclimateZonesTableTableManager(_db, _db.microclimateZones);
  $$ScheduleSlotsTableTableManager get scheduleSlots =>
      $$ScheduleSlotsTableTableManager(_db, _db.scheduleSlots);
  $$TimetablePrefsTableTableManager get timetablePrefs =>
      $$TimetablePrefsTableTableManager(_db, _db.timetablePrefs);
  $$UnscheduledCoursesTableTableManager get unscheduledCourses =>
      $$UnscheduledCoursesTableTableManager(_db, _db.unscheduledCourses);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
  $$AlgorithmConfigsTableTableManager get algorithmConfigs =>
      $$AlgorithmConfigsTableTableManager(_db, _db.algorithmConfigs);
  $$CalibrationBinsTableTableManager get calibrationBins =>
      $$CalibrationBinsTableTableManager(_db, _db.calibrationBins);
  $$ApiUsagesTableTableManager get apiUsages =>
      $$ApiUsagesTableTableManager(_db, _db.apiUsages);
  $$TodosTableTableManager get todos =>
      $$TodosTableTableManager(_db, _db.todos);
  $$FocusSessionsTableTableManager get focusSessions =>
      $$FocusSessionsTableTableManager(_db, _db.focusSessions);
  $$FocusPrefsTableTableManager get focusPrefs =>
      $$FocusPrefsTableTableManager(_db, _db.focusPrefs);
}
