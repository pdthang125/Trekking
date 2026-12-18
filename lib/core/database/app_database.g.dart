// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $FirstAidGuidesTable extends FirstAidGuides
    with TableInfo<$FirstAidGuidesTable, FirstAidGuideData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FirstAidGuidesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _conditionNameMeta =
      const VerificationMeta('conditionName');
  @override
  late final GeneratedColumn<String> conditionName = GeneratedColumn<String>(
      'condition_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _conditionNameViMeta =
      const VerificationMeta('conditionNameVi');
  @override
  late final GeneratedColumn<String> conditionNameVi = GeneratedColumn<String>(
      'condition_name_vi', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _severityMeta =
      const VerificationMeta('severity');
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
      'severity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionViMeta =
      const VerificationMeta('descriptionVi');
  @override
  late final GeneratedColumn<String> descriptionVi = GeneratedColumn<String>(
      'description_vi', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _stepsJsonMeta =
      const VerificationMeta('stepsJson');
  @override
  late final GeneratedColumn<String> stepsJson = GeneratedColumn<String>(
      'steps_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _doNotsJsonMeta =
      const VerificationMeta('doNotsJson');
  @override
  late final GeneratedColumn<String> doNotsJson = GeneratedColumn<String>(
      'do_nots_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _doNotsViJsonMeta =
      const VerificationMeta('doNotsViJson');
  @override
  late final GeneratedColumn<String> doNotsViJson = GeneratedColumn<String>(
      'do_nots_vi_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tagsJsonMeta =
      const VerificationMeta('tagsJson');
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
      'tags_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _whenToEvacuateMeta =
      const VerificationMeta('whenToEvacuate');
  @override
  late final GeneratedColumn<String> whenToEvacuate = GeneratedColumn<String>(
      'when_to_evacuate', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _whenToEvacuateViMeta =
      const VerificationMeta('whenToEvacuateVi');
  @override
  late final GeneratedColumn<String> whenToEvacuateVi = GeneratedColumn<String>(
      'when_to_evacuate_vi', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        conditionName,
        conditionNameVi,
        severity,
        description,
        descriptionVi,
        stepsJson,
        doNotsJson,
        doNotsViJson,
        tagsJson,
        whenToEvacuate,
        whenToEvacuateVi,
        version,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'first_aid_guides';
  @override
  VerificationContext validateIntegrity(Insertable<FirstAidGuideData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('condition_name')) {
      context.handle(
          _conditionNameMeta,
          conditionName.isAcceptableOrUnknown(
              data['condition_name']!, _conditionNameMeta));
    } else if (isInserting) {
      context.missing(_conditionNameMeta);
    }
    if (data.containsKey('condition_name_vi')) {
      context.handle(
          _conditionNameViMeta,
          conditionNameVi.isAcceptableOrUnknown(
              data['condition_name_vi']!, _conditionNameViMeta));
    } else if (isInserting) {
      context.missing(_conditionNameViMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(_severityMeta,
          severity.isAcceptableOrUnknown(data['severity']!, _severityMeta));
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('description_vi')) {
      context.handle(
          _descriptionViMeta,
          descriptionVi.isAcceptableOrUnknown(
              data['description_vi']!, _descriptionViMeta));
    } else if (isInserting) {
      context.missing(_descriptionViMeta);
    }
    if (data.containsKey('steps_json')) {
      context.handle(_stepsJsonMeta,
          stepsJson.isAcceptableOrUnknown(data['steps_json']!, _stepsJsonMeta));
    } else if (isInserting) {
      context.missing(_stepsJsonMeta);
    }
    if (data.containsKey('do_nots_json')) {
      context.handle(
          _doNotsJsonMeta,
          doNotsJson.isAcceptableOrUnknown(
              data['do_nots_json']!, _doNotsJsonMeta));
    } else if (isInserting) {
      context.missing(_doNotsJsonMeta);
    }
    if (data.containsKey('do_nots_vi_json')) {
      context.handle(
          _doNotsViJsonMeta,
          doNotsViJson.isAcceptableOrUnknown(
              data['do_nots_vi_json']!, _doNotsViJsonMeta));
    } else if (isInserting) {
      context.missing(_doNotsViJsonMeta);
    }
    if (data.containsKey('tags_json')) {
      context.handle(_tagsJsonMeta,
          tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta));
    } else if (isInserting) {
      context.missing(_tagsJsonMeta);
    }
    if (data.containsKey('when_to_evacuate')) {
      context.handle(
          _whenToEvacuateMeta,
          whenToEvacuate.isAcceptableOrUnknown(
              data['when_to_evacuate']!, _whenToEvacuateMeta));
    }
    if (data.containsKey('when_to_evacuate_vi')) {
      context.handle(
          _whenToEvacuateViMeta,
          whenToEvacuateVi.isAcceptableOrUnknown(
              data['when_to_evacuate_vi']!, _whenToEvacuateViMeta));
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FirstAidGuideData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FirstAidGuideData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      conditionName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}condition_name'])!,
      conditionNameVi: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}condition_name_vi'])!,
      severity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}severity'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      descriptionVi: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description_vi'])!,
      stepsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}steps_json'])!,
      doNotsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}do_nots_json'])!,
      doNotsViJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}do_nots_vi_json'])!,
      tagsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tags_json'])!,
      whenToEvacuate: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}when_to_evacuate']),
      whenToEvacuateVi: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}when_to_evacuate_vi']),
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FirstAidGuidesTable createAlias(String alias) {
    return $FirstAidGuidesTable(attachedDatabase, alias);
  }
}

class FirstAidGuideData extends DataClass
    implements Insertable<FirstAidGuideData> {
  final String id;
  final String conditionName;
  final String conditionNameVi;
  final String severity;
  final String description;
  final String descriptionVi;
  final String stepsJson;
  final String doNotsJson;
  final String doNotsViJson;
  final String tagsJson;
  final String? whenToEvacuate;
  final String? whenToEvacuateVi;

  /// Tăng khi nội dung được cập nhật; dùng để kéo bản mới từ server.
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  const FirstAidGuideData(
      {required this.id,
      required this.conditionName,
      required this.conditionNameVi,
      required this.severity,
      required this.description,
      required this.descriptionVi,
      required this.stepsJson,
      required this.doNotsJson,
      required this.doNotsViJson,
      required this.tagsJson,
      this.whenToEvacuate,
      this.whenToEvacuateVi,
      required this.version,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['condition_name'] = Variable<String>(conditionName);
    map['condition_name_vi'] = Variable<String>(conditionNameVi);
    map['severity'] = Variable<String>(severity);
    map['description'] = Variable<String>(description);
    map['description_vi'] = Variable<String>(descriptionVi);
    map['steps_json'] = Variable<String>(stepsJson);
    map['do_nots_json'] = Variable<String>(doNotsJson);
    map['do_nots_vi_json'] = Variable<String>(doNotsViJson);
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || whenToEvacuate != null) {
      map['when_to_evacuate'] = Variable<String>(whenToEvacuate);
    }
    if (!nullToAbsent || whenToEvacuateVi != null) {
      map['when_to_evacuate_vi'] = Variable<String>(whenToEvacuateVi);
    }
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FirstAidGuidesCompanion toCompanion(bool nullToAbsent) {
    return FirstAidGuidesCompanion(
      id: Value(id),
      conditionName: Value(conditionName),
      conditionNameVi: Value(conditionNameVi),
      severity: Value(severity),
      description: Value(description),
      descriptionVi: Value(descriptionVi),
      stepsJson: Value(stepsJson),
      doNotsJson: Value(doNotsJson),
      doNotsViJson: Value(doNotsViJson),
      tagsJson: Value(tagsJson),
      whenToEvacuate: whenToEvacuate == null && nullToAbsent
          ? const Value.absent()
          : Value(whenToEvacuate),
      whenToEvacuateVi: whenToEvacuateVi == null && nullToAbsent
          ? const Value.absent()
          : Value(whenToEvacuateVi),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FirstAidGuideData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FirstAidGuideData(
      id: serializer.fromJson<String>(json['id']),
      conditionName: serializer.fromJson<String>(json['conditionName']),
      conditionNameVi: serializer.fromJson<String>(json['conditionNameVi']),
      severity: serializer.fromJson<String>(json['severity']),
      description: serializer.fromJson<String>(json['description']),
      descriptionVi: serializer.fromJson<String>(json['descriptionVi']),
      stepsJson: serializer.fromJson<String>(json['stepsJson']),
      doNotsJson: serializer.fromJson<String>(json['doNotsJson']),
      doNotsViJson: serializer.fromJson<String>(json['doNotsViJson']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      whenToEvacuate: serializer.fromJson<String?>(json['whenToEvacuate']),
      whenToEvacuateVi: serializer.fromJson<String?>(json['whenToEvacuateVi']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conditionName': serializer.toJson<String>(conditionName),
      'conditionNameVi': serializer.toJson<String>(conditionNameVi),
      'severity': serializer.toJson<String>(severity),
      'description': serializer.toJson<String>(description),
      'descriptionVi': serializer.toJson<String>(descriptionVi),
      'stepsJson': serializer.toJson<String>(stepsJson),
      'doNotsJson': serializer.toJson<String>(doNotsJson),
      'doNotsViJson': serializer.toJson<String>(doNotsViJson),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'whenToEvacuate': serializer.toJson<String?>(whenToEvacuate),
      'whenToEvacuateVi': serializer.toJson<String?>(whenToEvacuateVi),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FirstAidGuideData copyWith(
          {String? id,
          String? conditionName,
          String? conditionNameVi,
          String? severity,
          String? description,
          String? descriptionVi,
          String? stepsJson,
          String? doNotsJson,
          String? doNotsViJson,
          String? tagsJson,
          Value<String?> whenToEvacuate = const Value.absent(),
          Value<String?> whenToEvacuateVi = const Value.absent(),
          int? version,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      FirstAidGuideData(
        id: id ?? this.id,
        conditionName: conditionName ?? this.conditionName,
        conditionNameVi: conditionNameVi ?? this.conditionNameVi,
        severity: severity ?? this.severity,
        description: description ?? this.description,
        descriptionVi: descriptionVi ?? this.descriptionVi,
        stepsJson: stepsJson ?? this.stepsJson,
        doNotsJson: doNotsJson ?? this.doNotsJson,
        doNotsViJson: doNotsViJson ?? this.doNotsViJson,
        tagsJson: tagsJson ?? this.tagsJson,
        whenToEvacuate:
            whenToEvacuate.present ? whenToEvacuate.value : this.whenToEvacuate,
        whenToEvacuateVi: whenToEvacuateVi.present
            ? whenToEvacuateVi.value
            : this.whenToEvacuateVi,
        version: version ?? this.version,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  FirstAidGuideData copyWithCompanion(FirstAidGuidesCompanion data) {
    return FirstAidGuideData(
      id: data.id.present ? data.id.value : this.id,
      conditionName: data.conditionName.present
          ? data.conditionName.value
          : this.conditionName,
      conditionNameVi: data.conditionNameVi.present
          ? data.conditionNameVi.value
          : this.conditionNameVi,
      severity: data.severity.present ? data.severity.value : this.severity,
      description:
          data.description.present ? data.description.value : this.description,
      descriptionVi: data.descriptionVi.present
          ? data.descriptionVi.value
          : this.descriptionVi,
      stepsJson: data.stepsJson.present ? data.stepsJson.value : this.stepsJson,
      doNotsJson:
          data.doNotsJson.present ? data.doNotsJson.value : this.doNotsJson,
      doNotsViJson: data.doNotsViJson.present
          ? data.doNotsViJson.value
          : this.doNotsViJson,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      whenToEvacuate: data.whenToEvacuate.present
          ? data.whenToEvacuate.value
          : this.whenToEvacuate,
      whenToEvacuateVi: data.whenToEvacuateVi.present
          ? data.whenToEvacuateVi.value
          : this.whenToEvacuateVi,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FirstAidGuideData(')
          ..write('id: $id, ')
          ..write('conditionName: $conditionName, ')
          ..write('conditionNameVi: $conditionNameVi, ')
          ..write('severity: $severity, ')
          ..write('description: $description, ')
          ..write('descriptionVi: $descriptionVi, ')
          ..write('stepsJson: $stepsJson, ')
          ..write('doNotsJson: $doNotsJson, ')
          ..write('doNotsViJson: $doNotsViJson, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('whenToEvacuate: $whenToEvacuate, ')
          ..write('whenToEvacuateVi: $whenToEvacuateVi, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      conditionName,
      conditionNameVi,
      severity,
      description,
      descriptionVi,
      stepsJson,
      doNotsJson,
      doNotsViJson,
      tagsJson,
      whenToEvacuate,
      whenToEvacuateVi,
      version,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FirstAidGuideData &&
          other.id == this.id &&
          other.conditionName == this.conditionName &&
          other.conditionNameVi == this.conditionNameVi &&
          other.severity == this.severity &&
          other.description == this.description &&
          other.descriptionVi == this.descriptionVi &&
          other.stepsJson == this.stepsJson &&
          other.doNotsJson == this.doNotsJson &&
          other.doNotsViJson == this.doNotsViJson &&
          other.tagsJson == this.tagsJson &&
          other.whenToEvacuate == this.whenToEvacuate &&
          other.whenToEvacuateVi == this.whenToEvacuateVi &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FirstAidGuidesCompanion extends UpdateCompanion<FirstAidGuideData> {
  final Value<String> id;
  final Value<String> conditionName;
  final Value<String> conditionNameVi;
  final Value<String> severity;
  final Value<String> description;
  final Value<String> descriptionVi;
  final Value<String> stepsJson;
  final Value<String> doNotsJson;
  final Value<String> doNotsViJson;
  final Value<String> tagsJson;
  final Value<String?> whenToEvacuate;
  final Value<String?> whenToEvacuateVi;
  final Value<int> version;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FirstAidGuidesCompanion({
    this.id = const Value.absent(),
    this.conditionName = const Value.absent(),
    this.conditionNameVi = const Value.absent(),
    this.severity = const Value.absent(),
    this.description = const Value.absent(),
    this.descriptionVi = const Value.absent(),
    this.stepsJson = const Value.absent(),
    this.doNotsJson = const Value.absent(),
    this.doNotsViJson = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.whenToEvacuate = const Value.absent(),
    this.whenToEvacuateVi = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FirstAidGuidesCompanion.insert({
    required String id,
    required String conditionName,
    required String conditionNameVi,
    required String severity,
    required String description,
    required String descriptionVi,
    required String stepsJson,
    required String doNotsJson,
    required String doNotsViJson,
    required String tagsJson,
    this.whenToEvacuate = const Value.absent(),
    this.whenToEvacuateVi = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        conditionName = Value(conditionName),
        conditionNameVi = Value(conditionNameVi),
        severity = Value(severity),
        description = Value(description),
        descriptionVi = Value(descriptionVi),
        stepsJson = Value(stepsJson),
        doNotsJson = Value(doNotsJson),
        doNotsViJson = Value(doNotsViJson),
        tagsJson = Value(tagsJson);
  static Insertable<FirstAidGuideData> custom({
    Expression<String>? id,
    Expression<String>? conditionName,
    Expression<String>? conditionNameVi,
    Expression<String>? severity,
    Expression<String>? description,
    Expression<String>? descriptionVi,
    Expression<String>? stepsJson,
    Expression<String>? doNotsJson,
    Expression<String>? doNotsViJson,
    Expression<String>? tagsJson,
    Expression<String>? whenToEvacuate,
    Expression<String>? whenToEvacuateVi,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conditionName != null) 'condition_name': conditionName,
      if (conditionNameVi != null) 'condition_name_vi': conditionNameVi,
      if (severity != null) 'severity': severity,
      if (description != null) 'description': description,
      if (descriptionVi != null) 'description_vi': descriptionVi,
      if (stepsJson != null) 'steps_json': stepsJson,
      if (doNotsJson != null) 'do_nots_json': doNotsJson,
      if (doNotsViJson != null) 'do_nots_vi_json': doNotsViJson,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (whenToEvacuate != null) 'when_to_evacuate': whenToEvacuate,
      if (whenToEvacuateVi != null) 'when_to_evacuate_vi': whenToEvacuateVi,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FirstAidGuidesCompanion copyWith(
      {Value<String>? id,
      Value<String>? conditionName,
      Value<String>? conditionNameVi,
      Value<String>? severity,
      Value<String>? description,
      Value<String>? descriptionVi,
      Value<String>? stepsJson,
      Value<String>? doNotsJson,
      Value<String>? doNotsViJson,
      Value<String>? tagsJson,
      Value<String?>? whenToEvacuate,
      Value<String?>? whenToEvacuateVi,
      Value<int>? version,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return FirstAidGuidesCompanion(
      id: id ?? this.id,
      conditionName: conditionName ?? this.conditionName,
      conditionNameVi: conditionNameVi ?? this.conditionNameVi,
      severity: severity ?? this.severity,
      description: description ?? this.description,
      descriptionVi: descriptionVi ?? this.descriptionVi,
      stepsJson: stepsJson ?? this.stepsJson,
      doNotsJson: doNotsJson ?? this.doNotsJson,
      doNotsViJson: doNotsViJson ?? this.doNotsViJson,
      tagsJson: tagsJson ?? this.tagsJson,
      whenToEvacuate: whenToEvacuate ?? this.whenToEvacuate,
      whenToEvacuateVi: whenToEvacuateVi ?? this.whenToEvacuateVi,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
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
    if (conditionName.present) {
      map['condition_name'] = Variable<String>(conditionName.value);
    }
    if (conditionNameVi.present) {
      map['condition_name_vi'] = Variable<String>(conditionNameVi.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (descriptionVi.present) {
      map['description_vi'] = Variable<String>(descriptionVi.value);
    }
    if (stepsJson.present) {
      map['steps_json'] = Variable<String>(stepsJson.value);
    }
    if (doNotsJson.present) {
      map['do_nots_json'] = Variable<String>(doNotsJson.value);
    }
    if (doNotsViJson.present) {
      map['do_nots_vi_json'] = Variable<String>(doNotsViJson.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (whenToEvacuate.present) {
      map['when_to_evacuate'] = Variable<String>(whenToEvacuate.value);
    }
    if (whenToEvacuateVi.present) {
      map['when_to_evacuate_vi'] = Variable<String>(whenToEvacuateVi.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('FirstAidGuidesCompanion(')
          ..write('id: $id, ')
          ..write('conditionName: $conditionName, ')
          ..write('conditionNameVi: $conditionNameVi, ')
          ..write('severity: $severity, ')
          ..write('description: $description, ')
          ..write('descriptionVi: $descriptionVi, ')
          ..write('stepsJson: $stepsJson, ')
          ..write('doNotsJson: $doNotsJson, ')
          ..write('doNotsViJson: $doNotsViJson, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('whenToEvacuate: $whenToEvacuate, ')
          ..write('whenToEvacuateVi: $whenToEvacuateVi, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackPointsTable extends TrackPoints
    with TableInfo<$TrackPointsTable, TrackPoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackPointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
      'trip_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _segmentIndexMeta =
      const VerificationMeta('segmentIndex');
  @override
  late final GeneratedColumn<int> segmentIndex = GeneratedColumn<int>(
      'segment_index', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _latitudeMeta =
      const VerificationMeta('latitude');
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
      'latitude', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _longitudeMeta =
      const VerificationMeta('longitude');
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
      'longitude', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _altitudeMeta =
      const VerificationMeta('altitude');
  @override
  late final GeneratedColumn<double> altitude = GeneratedColumn<double>(
      'altitude', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _accuracyMeta =
      const VerificationMeta('accuracy');
  @override
  late final GeneratedColumn<double> accuracy = GeneratedColumn<double>(
      'accuracy', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _recordedAtMeta =
      const VerificationMeta('recordedAt');
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
      'recorded_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
      'synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        tripId,
        segmentIndex,
        latitude,
        longitude,
        altitude,
        accuracy,
        recordedAt,
        synced
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_points';
  @override
  VerificationContext validateIntegrity(Insertable<TrackPoint> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta,
          tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('segment_index')) {
      context.handle(
          _segmentIndexMeta,
          segmentIndex.isAcceptableOrUnknown(
              data['segment_index']!, _segmentIndexMeta));
    }
    if (data.containsKey('latitude')) {
      context.handle(_latitudeMeta,
          latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta));
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(_longitudeMeta,
          longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta));
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('altitude')) {
      context.handle(_altitudeMeta,
          altitude.isAcceptableOrUnknown(data['altitude']!, _altitudeMeta));
    }
    if (data.containsKey('accuracy')) {
      context.handle(_accuracyMeta,
          accuracy.isAcceptableOrUnknown(data['accuracy']!, _accuracyMeta));
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
          _recordedAtMeta,
          recordedAt.isAcceptableOrUnknown(
              data['recorded_at']!, _recordedAtMeta));
    }
    if (data.containsKey('synced')) {
      context.handle(_syncedMeta,
          synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackPoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackPoint(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      tripId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trip_id'])!,
      segmentIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}segment_index'])!,
      latitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}latitude'])!,
      longitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}longitude'])!,
      altitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}altitude']),
      accuracy: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}accuracy']),
      recordedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}recorded_at'])!,
      synced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}synced'])!,
    );
  }

  @override
  $TrackPointsTable createAlias(String alias) {
    return $TrackPointsTable(attachedDatabase, alias);
  }
}

class TrackPoint extends DataClass implements Insertable<TrackPoint> {
  final String id;
  final String tripId;
  final int segmentIndex;
  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracy;
  final DateTime recordedAt;
  final bool synced;
  const TrackPoint(
      {required this.id,
      required this.tripId,
      required this.segmentIndex,
      required this.latitude,
      required this.longitude,
      this.altitude,
      this.accuracy,
      required this.recordedAt,
      required this.synced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['trip_id'] = Variable<String>(tripId);
    map['segment_index'] = Variable<int>(segmentIndex);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    if (!nullToAbsent || altitude != null) {
      map['altitude'] = Variable<double>(altitude);
    }
    if (!nullToAbsent || accuracy != null) {
      map['accuracy'] = Variable<double>(accuracy);
    }
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['synced'] = Variable<bool>(synced);
    return map;
  }

  TrackPointsCompanion toCompanion(bool nullToAbsent) {
    return TrackPointsCompanion(
      id: Value(id),
      tripId: Value(tripId),
      segmentIndex: Value(segmentIndex),
      latitude: Value(latitude),
      longitude: Value(longitude),
      altitude: altitude == null && nullToAbsent
          ? const Value.absent()
          : Value(altitude),
      accuracy: accuracy == null && nullToAbsent
          ? const Value.absent()
          : Value(accuracy),
      recordedAt: Value(recordedAt),
      synced: Value(synced),
    );
  }

  factory TrackPoint.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackPoint(
      id: serializer.fromJson<String>(json['id']),
      tripId: serializer.fromJson<String>(json['tripId']),
      segmentIndex: serializer.fromJson<int>(json['segmentIndex']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      altitude: serializer.fromJson<double?>(json['altitude']),
      accuracy: serializer.fromJson<double?>(json['accuracy']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      synced: serializer.fromJson<bool>(json['synced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tripId': serializer.toJson<String>(tripId),
      'segmentIndex': serializer.toJson<int>(segmentIndex),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'altitude': serializer.toJson<double?>(altitude),
      'accuracy': serializer.toJson<double?>(accuracy),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'synced': serializer.toJson<bool>(synced),
    };
  }

  TrackPoint copyWith(
          {String? id,
          String? tripId,
          int? segmentIndex,
          double? latitude,
          double? longitude,
          Value<double?> altitude = const Value.absent(),
          Value<double?> accuracy = const Value.absent(),
          DateTime? recordedAt,
          bool? synced}) =>
      TrackPoint(
        id: id ?? this.id,
        tripId: tripId ?? this.tripId,
        segmentIndex: segmentIndex ?? this.segmentIndex,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        altitude: altitude.present ? altitude.value : this.altitude,
        accuracy: accuracy.present ? accuracy.value : this.accuracy,
        recordedAt: recordedAt ?? this.recordedAt,
        synced: synced ?? this.synced,
      );
  TrackPoint copyWithCompanion(TrackPointsCompanion data) {
    return TrackPoint(
      id: data.id.present ? data.id.value : this.id,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      segmentIndex: data.segmentIndex.present
          ? data.segmentIndex.value
          : this.segmentIndex,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      altitude: data.altitude.present ? data.altitude.value : this.altitude,
      accuracy: data.accuracy.present ? data.accuracy.value : this.accuracy,
      recordedAt:
          data.recordedAt.present ? data.recordedAt.value : this.recordedAt,
      synced: data.synced.present ? data.synced.value : this.synced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackPoint(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('segmentIndex: $segmentIndex, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('altitude: $altitude, ')
          ..write('accuracy: $accuracy, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('synced: $synced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, tripId, segmentIndex, latitude, longitude,
      altitude, accuracy, recordedAt, synced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackPoint &&
          other.id == this.id &&
          other.tripId == this.tripId &&
          other.segmentIndex == this.segmentIndex &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.altitude == this.altitude &&
          other.accuracy == this.accuracy &&
          other.recordedAt == this.recordedAt &&
          other.synced == this.synced);
}

class TrackPointsCompanion extends UpdateCompanion<TrackPoint> {
  final Value<String> id;
  final Value<String> tripId;
  final Value<int> segmentIndex;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<double?> altitude;
  final Value<double?> accuracy;
  final Value<DateTime> recordedAt;
  final Value<bool> synced;
  final Value<int> rowid;
  const TrackPointsCompanion({
    this.id = const Value.absent(),
    this.tripId = const Value.absent(),
    this.segmentIndex = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.altitude = const Value.absent(),
    this.accuracy = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackPointsCompanion.insert({
    required String id,
    required String tripId,
    this.segmentIndex = const Value.absent(),
    required double latitude,
    required double longitude,
    this.altitude = const Value.absent(),
    this.accuracy = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        tripId = Value(tripId),
        latitude = Value(latitude),
        longitude = Value(longitude);
  static Insertable<TrackPoint> custom({
    Expression<String>? id,
    Expression<String>? tripId,
    Expression<int>? segmentIndex,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? altitude,
    Expression<double>? accuracy,
    Expression<DateTime>? recordedAt,
    Expression<bool>? synced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tripId != null) 'trip_id': tripId,
      if (segmentIndex != null) 'segment_index': segmentIndex,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (altitude != null) 'altitude': altitude,
      if (accuracy != null) 'accuracy': accuracy,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (synced != null) 'synced': synced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackPointsCompanion copyWith(
      {Value<String>? id,
      Value<String>? tripId,
      Value<int>? segmentIndex,
      Value<double>? latitude,
      Value<double>? longitude,
      Value<double?>? altitude,
      Value<double?>? accuracy,
      Value<DateTime>? recordedAt,
      Value<bool>? synced,
      Value<int>? rowid}) {
    return TrackPointsCompanion(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      segmentIndex: segmentIndex ?? this.segmentIndex,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      accuracy: accuracy ?? this.accuracy,
      recordedAt: recordedAt ?? this.recordedAt,
      synced: synced ?? this.synced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (segmentIndex.present) {
      map['segment_index'] = Variable<int>(segmentIndex.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (altitude.present) {
      map['altitude'] = Variable<double>(altitude.value);
    }
    if (accuracy.present) {
      map['accuracy'] = Variable<double>(accuracy.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackPointsCompanion(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('segmentIndex: $segmentIndex, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('altitude: $altitude, ')
          ..write('accuracy: $accuracy, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('synced: $synced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WaypointsTable extends Waypoints
    with TableInfo<$WaypointsTable, Waypoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaypointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
      'trip_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _latitudeMeta =
      const VerificationMeta('latitude');
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
      'latitude', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _longitudeMeta =
      const VerificationMeta('longitude');
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
      'longitude', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _altitudeMeta =
      const VerificationMeta('altitude');
  @override
  late final GeneratedColumn<double> altitude = GeneratedColumn<double>(
      'altitude', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('general'));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _capturedAtMeta =
      const VerificationMeta('capturedAt');
  @override
  late final GeneratedColumn<DateTime> capturedAt = GeneratedColumn<DateTime>(
      'captured_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _distanceKmAtCaptureMeta =
      const VerificationMeta('distanceKmAtCapture');
  @override
  late final GeneratedColumn<double> distanceKmAtCapture =
      GeneratedColumn<double>('distance_km_at_capture', aliasedName, true,
          type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _elapsedSecondsAtCaptureMeta =
      const VerificationMeta('elapsedSecondsAtCapture');
  @override
  late final GeneratedColumn<int> elapsedSecondsAtCapture =
      GeneratedColumn<int>('elapsed_seconds_at_capture', aliasedName, true,
          type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _speedMpsAtCaptureMeta =
      const VerificationMeta('speedMpsAtCapture');
  @override
  late final GeneratedColumn<double> speedMpsAtCapture =
      GeneratedColumn<double>('speed_mps_at_capture', aliasedName, true,
          type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
      'synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        tripId,
        name,
        note,
        latitude,
        longitude,
        altitude,
        category,
        photoPath,
        capturedAt,
        distanceKmAtCapture,
        elapsedSecondsAtCapture,
        speedMpsAtCapture,
        createdAt,
        updatedAt,
        deletedAt,
        synced
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'waypoints';
  @override
  VerificationContext validateIntegrity(Insertable<Waypoint> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta,
          tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('latitude')) {
      context.handle(_latitudeMeta,
          latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta));
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(_longitudeMeta,
          longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta));
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('altitude')) {
      context.handle(_altitudeMeta,
          altitude.isAcceptableOrUnknown(data['altitude']!, _altitudeMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('captured_at')) {
      context.handle(
          _capturedAtMeta,
          capturedAt.isAcceptableOrUnknown(
              data['captured_at']!, _capturedAtMeta));
    }
    if (data.containsKey('distance_km_at_capture')) {
      context.handle(
          _distanceKmAtCaptureMeta,
          distanceKmAtCapture.isAcceptableOrUnknown(
              data['distance_km_at_capture']!, _distanceKmAtCaptureMeta));
    }
    if (data.containsKey('elapsed_seconds_at_capture')) {
      context.handle(
          _elapsedSecondsAtCaptureMeta,
          elapsedSecondsAtCapture.isAcceptableOrUnknown(
              data['elapsed_seconds_at_capture']!,
              _elapsedSecondsAtCaptureMeta));
    }
    if (data.containsKey('speed_mps_at_capture')) {
      context.handle(
          _speedMpsAtCaptureMeta,
          speedMpsAtCapture.isAcceptableOrUnknown(
              data['speed_mps_at_capture']!, _speedMpsAtCaptureMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('synced')) {
      context.handle(_syncedMeta,
          synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Waypoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Waypoint(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      tripId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trip_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      latitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}latitude'])!,
      longitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}longitude'])!,
      altitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}altitude']),
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      capturedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}captured_at']),
      distanceKmAtCapture: attachedDatabase.typeMapping.read(
          DriftSqlType.double,
          data['${effectivePrefix}distance_km_at_capture']),
      elapsedSecondsAtCapture: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}elapsed_seconds_at_capture']),
      speedMpsAtCapture: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}speed_mps_at_capture']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      synced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}synced'])!,
    );
  }

  @override
  $WaypointsTable createAlias(String alias) {
    return $WaypointsTable(attachedDatabase, alias);
  }
}

class Waypoint extends DataClass implements Insertable<Waypoint> {
  final String id;
  final String tripId;
  final String name;
  final String? note;
  final double latitude;
  final double longitude;
  final double? altitude;

  /// Loại điểm mốc: water/camp/danger/viewpoint/shelter/summit/memory/general
  final String category;

  /// Đường dẫn ảnh kỷ niệm (nullable)
  final String? photoPath;
  final DateTime? capturedAt;
  final double? distanceKmAtCapture;
  final int? elapsedSecondsAtCapture;
  final double? speedMpsAtCapture;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool synced;
  const Waypoint(
      {required this.id,
      required this.tripId,
      required this.name,
      this.note,
      required this.latitude,
      required this.longitude,
      this.altitude,
      required this.category,
      this.photoPath,
      this.capturedAt,
      this.distanceKmAtCapture,
      this.elapsedSecondsAtCapture,
      this.speedMpsAtCapture,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt,
      required this.synced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['trip_id'] = Variable<String>(tripId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    if (!nullToAbsent || altitude != null) {
      map['altitude'] = Variable<double>(altitude);
    }
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || capturedAt != null) {
      map['captured_at'] = Variable<DateTime>(capturedAt);
    }
    if (!nullToAbsent || distanceKmAtCapture != null) {
      map['distance_km_at_capture'] = Variable<double>(distanceKmAtCapture);
    }
    if (!nullToAbsent || elapsedSecondsAtCapture != null) {
      map['elapsed_seconds_at_capture'] =
          Variable<int>(elapsedSecondsAtCapture);
    }
    if (!nullToAbsent || speedMpsAtCapture != null) {
      map['speed_mps_at_capture'] = Variable<double>(speedMpsAtCapture);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['synced'] = Variable<bool>(synced);
    return map;
  }

  WaypointsCompanion toCompanion(bool nullToAbsent) {
    return WaypointsCompanion(
      id: Value(id),
      tripId: Value(tripId),
      name: Value(name),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      latitude: Value(latitude),
      longitude: Value(longitude),
      altitude: altitude == null && nullToAbsent
          ? const Value.absent()
          : Value(altitude),
      category: Value(category),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      capturedAt: capturedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(capturedAt),
      distanceKmAtCapture: distanceKmAtCapture == null && nullToAbsent
          ? const Value.absent()
          : Value(distanceKmAtCapture),
      elapsedSecondsAtCapture: elapsedSecondsAtCapture == null && nullToAbsent
          ? const Value.absent()
          : Value(elapsedSecondsAtCapture),
      speedMpsAtCapture: speedMpsAtCapture == null && nullToAbsent
          ? const Value.absent()
          : Value(speedMpsAtCapture),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      synced: Value(synced),
    );
  }

  factory Waypoint.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Waypoint(
      id: serializer.fromJson<String>(json['id']),
      tripId: serializer.fromJson<String>(json['tripId']),
      name: serializer.fromJson<String>(json['name']),
      note: serializer.fromJson<String?>(json['note']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      altitude: serializer.fromJson<double?>(json['altitude']),
      category: serializer.fromJson<String>(json['category']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      capturedAt: serializer.fromJson<DateTime?>(json['capturedAt']),
      distanceKmAtCapture:
          serializer.fromJson<double?>(json['distanceKmAtCapture']),
      elapsedSecondsAtCapture:
          serializer.fromJson<int?>(json['elapsedSecondsAtCapture']),
      speedMpsAtCapture:
          serializer.fromJson<double?>(json['speedMpsAtCapture']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      synced: serializer.fromJson<bool>(json['synced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tripId': serializer.toJson<String>(tripId),
      'name': serializer.toJson<String>(name),
      'note': serializer.toJson<String?>(note),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'altitude': serializer.toJson<double?>(altitude),
      'category': serializer.toJson<String>(category),
      'photoPath': serializer.toJson<String?>(photoPath),
      'capturedAt': serializer.toJson<DateTime?>(capturedAt),
      'distanceKmAtCapture': serializer.toJson<double?>(distanceKmAtCapture),
      'elapsedSecondsAtCapture':
          serializer.toJson<int?>(elapsedSecondsAtCapture),
      'speedMpsAtCapture': serializer.toJson<double?>(speedMpsAtCapture),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'synced': serializer.toJson<bool>(synced),
    };
  }

  Waypoint copyWith(
          {String? id,
          String? tripId,
          String? name,
          Value<String?> note = const Value.absent(),
          double? latitude,
          double? longitude,
          Value<double?> altitude = const Value.absent(),
          String? category,
          Value<String?> photoPath = const Value.absent(),
          Value<DateTime?> capturedAt = const Value.absent(),
          Value<double?> distanceKmAtCapture = const Value.absent(),
          Value<int?> elapsedSecondsAtCapture = const Value.absent(),
          Value<double?> speedMpsAtCapture = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> deletedAt = const Value.absent(),
          bool? synced}) =>
      Waypoint(
        id: id ?? this.id,
        tripId: tripId ?? this.tripId,
        name: name ?? this.name,
        note: note.present ? note.value : this.note,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        altitude: altitude.present ? altitude.value : this.altitude,
        category: category ?? this.category,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        capturedAt: capturedAt.present ? capturedAt.value : this.capturedAt,
        distanceKmAtCapture: distanceKmAtCapture.present
            ? distanceKmAtCapture.value
            : this.distanceKmAtCapture,
        elapsedSecondsAtCapture: elapsedSecondsAtCapture.present
            ? elapsedSecondsAtCapture.value
            : this.elapsedSecondsAtCapture,
        speedMpsAtCapture: speedMpsAtCapture.present
            ? speedMpsAtCapture.value
            : this.speedMpsAtCapture,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        synced: synced ?? this.synced,
      );
  Waypoint copyWithCompanion(WaypointsCompanion data) {
    return Waypoint(
      id: data.id.present ? data.id.value : this.id,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      name: data.name.present ? data.name.value : this.name,
      note: data.note.present ? data.note.value : this.note,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      altitude: data.altitude.present ? data.altitude.value : this.altitude,
      category: data.category.present ? data.category.value : this.category,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      capturedAt:
          data.capturedAt.present ? data.capturedAt.value : this.capturedAt,
      distanceKmAtCapture: data.distanceKmAtCapture.present
          ? data.distanceKmAtCapture.value
          : this.distanceKmAtCapture,
      elapsedSecondsAtCapture: data.elapsedSecondsAtCapture.present
          ? data.elapsedSecondsAtCapture.value
          : this.elapsedSecondsAtCapture,
      speedMpsAtCapture: data.speedMpsAtCapture.present
          ? data.speedMpsAtCapture.value
          : this.speedMpsAtCapture,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      synced: data.synced.present ? data.synced.value : this.synced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Waypoint(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('name: $name, ')
          ..write('note: $note, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('altitude: $altitude, ')
          ..write('category: $category, ')
          ..write('photoPath: $photoPath, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('distanceKmAtCapture: $distanceKmAtCapture, ')
          ..write('elapsedSecondsAtCapture: $elapsedSecondsAtCapture, ')
          ..write('speedMpsAtCapture: $speedMpsAtCapture, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('synced: $synced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      tripId,
      name,
      note,
      latitude,
      longitude,
      altitude,
      category,
      photoPath,
      capturedAt,
      distanceKmAtCapture,
      elapsedSecondsAtCapture,
      speedMpsAtCapture,
      createdAt,
      updatedAt,
      deletedAt,
      synced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Waypoint &&
          other.id == this.id &&
          other.tripId == this.tripId &&
          other.name == this.name &&
          other.note == this.note &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.altitude == this.altitude &&
          other.category == this.category &&
          other.photoPath == this.photoPath &&
          other.capturedAt == this.capturedAt &&
          other.distanceKmAtCapture == this.distanceKmAtCapture &&
          other.elapsedSecondsAtCapture == this.elapsedSecondsAtCapture &&
          other.speedMpsAtCapture == this.speedMpsAtCapture &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.synced == this.synced);
}

class WaypointsCompanion extends UpdateCompanion<Waypoint> {
  final Value<String> id;
  final Value<String> tripId;
  final Value<String> name;
  final Value<String?> note;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<double?> altitude;
  final Value<String> category;
  final Value<String?> photoPath;
  final Value<DateTime?> capturedAt;
  final Value<double?> distanceKmAtCapture;
  final Value<int?> elapsedSecondsAtCapture;
  final Value<double?> speedMpsAtCapture;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> synced;
  final Value<int> rowid;
  const WaypointsCompanion({
    this.id = const Value.absent(),
    this.tripId = const Value.absent(),
    this.name = const Value.absent(),
    this.note = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.altitude = const Value.absent(),
    this.category = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.distanceKmAtCapture = const Value.absent(),
    this.elapsedSecondsAtCapture = const Value.absent(),
    this.speedMpsAtCapture = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WaypointsCompanion.insert({
    required String id,
    required String tripId,
    required String name,
    this.note = const Value.absent(),
    required double latitude,
    required double longitude,
    this.altitude = const Value.absent(),
    this.category = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.distanceKmAtCapture = const Value.absent(),
    this.elapsedSecondsAtCapture = const Value.absent(),
    this.speedMpsAtCapture = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        tripId = Value(tripId),
        name = Value(name),
        latitude = Value(latitude),
        longitude = Value(longitude);
  static Insertable<Waypoint> custom({
    Expression<String>? id,
    Expression<String>? tripId,
    Expression<String>? name,
    Expression<String>? note,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? altitude,
    Expression<String>? category,
    Expression<String>? photoPath,
    Expression<DateTime>? capturedAt,
    Expression<double>? distanceKmAtCapture,
    Expression<int>? elapsedSecondsAtCapture,
    Expression<double>? speedMpsAtCapture,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? synced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tripId != null) 'trip_id': tripId,
      if (name != null) 'name': name,
      if (note != null) 'note': note,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (altitude != null) 'altitude': altitude,
      if (category != null) 'category': category,
      if (photoPath != null) 'photo_path': photoPath,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (distanceKmAtCapture != null)
        'distance_km_at_capture': distanceKmAtCapture,
      if (elapsedSecondsAtCapture != null)
        'elapsed_seconds_at_capture': elapsedSecondsAtCapture,
      if (speedMpsAtCapture != null) 'speed_mps_at_capture': speedMpsAtCapture,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (synced != null) 'synced': synced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WaypointsCompanion copyWith(
      {Value<String>? id,
      Value<String>? tripId,
      Value<String>? name,
      Value<String?>? note,
      Value<double>? latitude,
      Value<double>? longitude,
      Value<double?>? altitude,
      Value<String>? category,
      Value<String?>? photoPath,
      Value<DateTime?>? capturedAt,
      Value<double?>? distanceKmAtCapture,
      Value<int?>? elapsedSecondsAtCapture,
      Value<double?>? speedMpsAtCapture,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<bool>? synced,
      Value<int>? rowid}) {
    return WaypointsCompanion(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      name: name ?? this.name,
      note: note ?? this.note,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      category: category ?? this.category,
      photoPath: photoPath ?? this.photoPath,
      capturedAt: capturedAt ?? this.capturedAt,
      distanceKmAtCapture: distanceKmAtCapture ?? this.distanceKmAtCapture,
      elapsedSecondsAtCapture:
          elapsedSecondsAtCapture ?? this.elapsedSecondsAtCapture,
      speedMpsAtCapture: speedMpsAtCapture ?? this.speedMpsAtCapture,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      synced: synced ?? this.synced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (altitude.present) {
      map['altitude'] = Variable<double>(altitude.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<DateTime>(capturedAt.value);
    }
    if (distanceKmAtCapture.present) {
      map['distance_km_at_capture'] =
          Variable<double>(distanceKmAtCapture.value);
    }
    if (elapsedSecondsAtCapture.present) {
      map['elapsed_seconds_at_capture'] =
          Variable<int>(elapsedSecondsAtCapture.value);
    }
    if (speedMpsAtCapture.present) {
      map['speed_mps_at_capture'] = Variable<double>(speedMpsAtCapture.value);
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
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaypointsCompanion(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('name: $name, ')
          ..write('note: $note, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('altitude: $altitude, ')
          ..write('category: $category, ')
          ..write('photoPath: $photoPath, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('distanceKmAtCapture: $distanceKmAtCapture, ')
          ..write('elapsedSecondsAtCapture: $elapsedSecondsAtCapture, ')
          ..write('speedMpsAtCapture: $speedMpsAtCapture, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('synced: $synced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TripsTable extends Trips with TableInfo<$TripsTable, Trip> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
      'ended_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _totalDistanceKmMeta =
      const VerificationMeta('totalDistanceKm');
  @override
  late final GeneratedColumn<double> totalDistanceKm = GeneratedColumn<double>(
      'total_distance_km', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _elapsedSecondsMeta =
      const VerificationMeta('elapsedSeconds');
  @override
  late final GeneratedColumn<int> elapsedSeconds = GeneratedColumn<int>(
      'elapsed_seconds', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _maxAltitudeMeta =
      const VerificationMeta('maxAltitude');
  @override
  late final GeneratedColumn<double> maxAltitude = GeneratedColumn<double>(
      'max_altitude', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
      'synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        notes,
        startedAt,
        endedAt,
        totalDistanceKm,
        elapsedSeconds,
        maxAltitude,
        createdAt,
        updatedAt,
        deletedAt,
        synced
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(Insertable<Trip> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('total_distance_km')) {
      context.handle(
          _totalDistanceKmMeta,
          totalDistanceKm.isAcceptableOrUnknown(
              data['total_distance_km']!, _totalDistanceKmMeta));
    }
    if (data.containsKey('elapsed_seconds')) {
      context.handle(
          _elapsedSecondsMeta,
          elapsedSeconds.isAcceptableOrUnknown(
              data['elapsed_seconds']!, _elapsedSecondsMeta));
    }
    if (data.containsKey('max_altitude')) {
      context.handle(
          _maxAltitudeMeta,
          maxAltitude.isAcceptableOrUnknown(
              data['max_altitude']!, _maxAltitudeMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('synced')) {
      context.handle(_syncedMeta,
          synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Trip map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Trip(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at']),
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}ended_at']),
      totalDistanceKm: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}total_distance_km'])!,
      elapsedSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}elapsed_seconds'])!,
      maxAltitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}max_altitude']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      synced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}synced'])!,
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }
}

class Trip extends DataClass implements Insertable<Trip> {
  final String id;
  final String name;
  final String? notes;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final double totalDistanceKm;
  final int elapsedSeconds;
  final double? maxAltitude;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool synced;
  const Trip(
      {required this.id,
      required this.name,
      this.notes,
      this.startedAt,
      this.endedAt,
      required this.totalDistanceKm,
      required this.elapsedSeconds,
      this.maxAltitude,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt,
      required this.synced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<DateTime>(startedAt);
    }
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['total_distance_km'] = Variable<double>(totalDistanceKm);
    map['elapsed_seconds'] = Variable<int>(elapsedSeconds);
    if (!nullToAbsent || maxAltitude != null) {
      map['max_altitude'] = Variable<double>(maxAltitude);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['synced'] = Variable<bool>(synced);
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      name: Value(name),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      totalDistanceKm: Value(totalDistanceKm),
      elapsedSeconds: Value(elapsedSeconds),
      maxAltitude: maxAltitude == null && nullToAbsent
          ? const Value.absent()
          : Value(maxAltitude),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      synced: Value(synced),
    );
  }

  factory Trip.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Trip(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      notes: serializer.fromJson<String?>(json['notes']),
      startedAt: serializer.fromJson<DateTime?>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      totalDistanceKm: serializer.fromJson<double>(json['totalDistanceKm']),
      elapsedSeconds: serializer.fromJson<int>(json['elapsedSeconds']),
      maxAltitude: serializer.fromJson<double?>(json['maxAltitude']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      synced: serializer.fromJson<bool>(json['synced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'notes': serializer.toJson<String?>(notes),
      'startedAt': serializer.toJson<DateTime?>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'totalDistanceKm': serializer.toJson<double>(totalDistanceKm),
      'elapsedSeconds': serializer.toJson<int>(elapsedSeconds),
      'maxAltitude': serializer.toJson<double?>(maxAltitude),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'synced': serializer.toJson<bool>(synced),
    };
  }

  Trip copyWith(
          {String? id,
          String? name,
          Value<String?> notes = const Value.absent(),
          Value<DateTime?> startedAt = const Value.absent(),
          Value<DateTime?> endedAt = const Value.absent(),
          double? totalDistanceKm,
          int? elapsedSeconds,
          Value<double?> maxAltitude = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> deletedAt = const Value.absent(),
          bool? synced}) =>
      Trip(
        id: id ?? this.id,
        name: name ?? this.name,
        notes: notes.present ? notes.value : this.notes,
        startedAt: startedAt.present ? startedAt.value : this.startedAt,
        endedAt: endedAt.present ? endedAt.value : this.endedAt,
        totalDistanceKm: totalDistanceKm ?? this.totalDistanceKm,
        elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
        maxAltitude: maxAltitude.present ? maxAltitude.value : this.maxAltitude,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        synced: synced ?? this.synced,
      );
  Trip copyWithCompanion(TripsCompanion data) {
    return Trip(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      notes: data.notes.present ? data.notes.value : this.notes,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      totalDistanceKm: data.totalDistanceKm.present
          ? data.totalDistanceKm.value
          : this.totalDistanceKm,
      elapsedSeconds: data.elapsedSeconds.present
          ? data.elapsedSeconds.value
          : this.elapsedSeconds,
      maxAltitude:
          data.maxAltitude.present ? data.maxAltitude.value : this.maxAltitude,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      synced: data.synced.present ? data.synced.value : this.synced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Trip(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('totalDistanceKm: $totalDistanceKm, ')
          ..write('elapsedSeconds: $elapsedSeconds, ')
          ..write('maxAltitude: $maxAltitude, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('synced: $synced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      notes,
      startedAt,
      endedAt,
      totalDistanceKm,
      elapsedSeconds,
      maxAltitude,
      createdAt,
      updatedAt,
      deletedAt,
      synced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Trip &&
          other.id == this.id &&
          other.name == this.name &&
          other.notes == this.notes &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.totalDistanceKm == this.totalDistanceKm &&
          other.elapsedSeconds == this.elapsedSeconds &&
          other.maxAltitude == this.maxAltitude &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.synced == this.synced);
}

class TripsCompanion extends UpdateCompanion<Trip> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> notes;
  final Value<DateTime?> startedAt;
  final Value<DateTime?> endedAt;
  final Value<double> totalDistanceKm;
  final Value<int> elapsedSeconds;
  final Value<double?> maxAltitude;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> synced;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.notes = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.totalDistanceKm = const Value.absent(),
    this.elapsedSeconds = const Value.absent(),
    this.maxAltitude = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String name,
    this.notes = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.totalDistanceKm = const Value.absent(),
    this.elapsedSeconds = const Value.absent(),
    this.maxAltitude = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name);
  static Insertable<Trip> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? notes,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<double>? totalDistanceKm,
    Expression<int>? elapsedSeconds,
    Expression<double>? maxAltitude,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? synced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (notes != null) 'notes': notes,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (totalDistanceKm != null) 'total_distance_km': totalDistanceKm,
      if (elapsedSeconds != null) 'elapsed_seconds': elapsedSeconds,
      if (maxAltitude != null) 'max_altitude': maxAltitude,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (synced != null) 'synced': synced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String?>? notes,
      Value<DateTime?>? startedAt,
      Value<DateTime?>? endedAt,
      Value<double>? totalDistanceKm,
      Value<int>? elapsedSeconds,
      Value<double?>? maxAltitude,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<bool>? synced,
      Value<int>? rowid}) {
    return TripsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      totalDistanceKm: totalDistanceKm ?? this.totalDistanceKm,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      maxAltitude: maxAltitude ?? this.maxAltitude,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      synced: synced ?? this.synced,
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
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (totalDistanceKm.present) {
      map['total_distance_km'] = Variable<double>(totalDistanceKm.value);
    }
    if (elapsedSeconds.present) {
      map['elapsed_seconds'] = Variable<int>(elapsedSeconds.value);
    }
    if (maxAltitude.present) {
      map['max_altitude'] = Variable<double>(maxAltitude.value);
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
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('totalDistanceKm: $totalDistanceKm, ')
          ..write('elapsedSeconds: $elapsedSeconds, ')
          ..write('maxAltitude: $maxAltitude, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('synced: $synced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SosEventsTable extends SosEvents
    with TableInfo<$SosEventsTable, SosEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SosEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _latitudeMeta =
      const VerificationMeta('latitude');
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
      'latitude', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _longitudeMeta =
      const VerificationMeta('longitude');
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
      'longitude', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _locationTimeMeta =
      const VerificationMeta('locationTime');
  @override
  late final GeneratedColumn<DateTime> locationTime = GeneratedColumn<DateTime>(
      'location_time', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _messageMeta =
      const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
      'message', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
      'synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns =>
      [id, latitude, longitude, locationTime, message, createdAt, synced];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sos_events';
  @override
  VerificationContext validateIntegrity(Insertable<SosEvent> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(_latitudeMeta,
          latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta));
    }
    if (data.containsKey('longitude')) {
      context.handle(_longitudeMeta,
          longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta));
    }
    if (data.containsKey('location_time')) {
      context.handle(
          _locationTimeMeta,
          locationTime.isAcceptableOrUnknown(
              data['location_time']!, _locationTimeMeta));
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta,
          message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('synced')) {
      context.handle(_syncedMeta,
          synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SosEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SosEvent(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      latitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}latitude']),
      longitude: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}longitude']),
      locationTime: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}location_time']),
      message: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}message']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      synced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}synced'])!,
    );
  }

  @override
  $SosEventsTable createAlias(String alias) {
    return $SosEventsTable(attachedDatabase, alias);
  }
}

class SosEvent extends DataClass implements Insertable<SosEvent> {
  final String id;
  final double? latitude;
  final double? longitude;

  /// Thời điểm ghi nhận vị trí (có thể cũ hơn createdAt nếu chưa có GPS fix).
  final DateTime? locationTime;
  final String? message;
  final DateTime createdAt;
  final bool synced;
  const SosEvent(
      {required this.id,
      this.latitude,
      this.longitude,
      this.locationTime,
      this.message,
      required this.createdAt,
      required this.synced});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || locationTime != null) {
      map['location_time'] = Variable<DateTime>(locationTime);
    }
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['synced'] = Variable<bool>(synced);
    return map;
  }

  SosEventsCompanion toCompanion(bool nullToAbsent) {
    return SosEventsCompanion(
      id: Value(id),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      locationTime: locationTime == null && nullToAbsent
          ? const Value.absent()
          : Value(locationTime),
      message: message == null && nullToAbsent
          ? const Value.absent()
          : Value(message),
      createdAt: Value(createdAt),
      synced: Value(synced),
    );
  }

  factory SosEvent.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SosEvent(
      id: serializer.fromJson<String>(json['id']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      locationTime: serializer.fromJson<DateTime?>(json['locationTime']),
      message: serializer.fromJson<String?>(json['message']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      synced: serializer.fromJson<bool>(json['synced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'locationTime': serializer.toJson<DateTime?>(locationTime),
      'message': serializer.toJson<String?>(message),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'synced': serializer.toJson<bool>(synced),
    };
  }

  SosEvent copyWith(
          {String? id,
          Value<double?> latitude = const Value.absent(),
          Value<double?> longitude = const Value.absent(),
          Value<DateTime?> locationTime = const Value.absent(),
          Value<String?> message = const Value.absent(),
          DateTime? createdAt,
          bool? synced}) =>
      SosEvent(
        id: id ?? this.id,
        latitude: latitude.present ? latitude.value : this.latitude,
        longitude: longitude.present ? longitude.value : this.longitude,
        locationTime:
            locationTime.present ? locationTime.value : this.locationTime,
        message: message.present ? message.value : this.message,
        createdAt: createdAt ?? this.createdAt,
        synced: synced ?? this.synced,
      );
  SosEvent copyWithCompanion(SosEventsCompanion data) {
    return SosEvent(
      id: data.id.present ? data.id.value : this.id,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      locationTime: data.locationTime.present
          ? data.locationTime.value
          : this.locationTime,
      message: data.message.present ? data.message.value : this.message,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      synced: data.synced.present ? data.synced.value : this.synced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SosEvent(')
          ..write('id: $id, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('locationTime: $locationTime, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt, ')
          ..write('synced: $synced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, latitude, longitude, locationTime, message, createdAt, synced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SosEvent &&
          other.id == this.id &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.locationTime == this.locationTime &&
          other.message == this.message &&
          other.createdAt == this.createdAt &&
          other.synced == this.synced);
}

class SosEventsCompanion extends UpdateCompanion<SosEvent> {
  final Value<String> id;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<DateTime?> locationTime;
  final Value<String?> message;
  final Value<DateTime> createdAt;
  final Value<bool> synced;
  final Value<int> rowid;
  const SosEventsCompanion({
    this.id = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.locationTime = const Value.absent(),
    this.message = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SosEventsCompanion.insert({
    required String id,
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.locationTime = const Value.absent(),
    this.message = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<SosEvent> custom({
    Expression<String>? id,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<DateTime>? locationTime,
    Expression<String>? message,
    Expression<DateTime>? createdAt,
    Expression<bool>? synced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (locationTime != null) 'location_time': locationTime,
      if (message != null) 'message': message,
      if (createdAt != null) 'created_at': createdAt,
      if (synced != null) 'synced': synced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SosEventsCompanion copyWith(
      {Value<String>? id,
      Value<double?>? latitude,
      Value<double?>? longitude,
      Value<DateTime?>? locationTime,
      Value<String?>? message,
      Value<DateTime>? createdAt,
      Value<bool>? synced,
      Value<int>? rowid}) {
    return SosEventsCompanion(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationTime: locationTime ?? this.locationTime,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      synced: synced ?? this.synced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (locationTime.present) {
      map['location_time'] = Variable<DateTime>(locationTime.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SosEventsCompanion(')
          ..write('id: $id, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('locationTime: $locationTime, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt, ')
          ..write('synced: $synced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $FirstAidGuidesTable firstAidGuides = $FirstAidGuidesTable(this);
  late final $TrackPointsTable trackPoints = $TrackPointsTable(this);
  late final $WaypointsTable waypoints = $WaypointsTable(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $SosEventsTable sosEvents = $SosEventsTable(this);
  late final Index idxTrackPointsTrip = Index('idx_track_points_trip',
      'CREATE INDEX idx_track_points_trip ON track_points (trip_id, recorded_at)');
  late final Index idxTrackPointsSynced = Index('idx_track_points_synced',
      'CREATE INDEX idx_track_points_synced ON track_points (synced)');
  late final Index idxWaypointsTrip = Index('idx_waypoints_trip',
      'CREATE INDEX idx_waypoints_trip ON waypoints (trip_id)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        firstAidGuides,
        trackPoints,
        waypoints,
        trips,
        sosEvents,
        idxTrackPointsTrip,
        idxTrackPointsSynced,
        idxWaypointsTrip
      ];
}

typedef $$FirstAidGuidesTableCreateCompanionBuilder = FirstAidGuidesCompanion
    Function({
  required String id,
  required String conditionName,
  required String conditionNameVi,
  required String severity,
  required String description,
  required String descriptionVi,
  required String stepsJson,
  required String doNotsJson,
  required String doNotsViJson,
  required String tagsJson,
  Value<String?> whenToEvacuate,
  Value<String?> whenToEvacuateVi,
  Value<int> version,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$FirstAidGuidesTableUpdateCompanionBuilder = FirstAidGuidesCompanion
    Function({
  Value<String> id,
  Value<String> conditionName,
  Value<String> conditionNameVi,
  Value<String> severity,
  Value<String> description,
  Value<String> descriptionVi,
  Value<String> stepsJson,
  Value<String> doNotsJson,
  Value<String> doNotsViJson,
  Value<String> tagsJson,
  Value<String?> whenToEvacuate,
  Value<String?> whenToEvacuateVi,
  Value<int> version,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$FirstAidGuidesTableFilterComposer
    extends Composer<_$AppDatabase, $FirstAidGuidesTable> {
  $$FirstAidGuidesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conditionName => $composableBuilder(
      column: $table.conditionName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conditionNameVi => $composableBuilder(
      column: $table.conditionNameVi,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get severity => $composableBuilder(
      column: $table.severity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get descriptionVi => $composableBuilder(
      column: $table.descriptionVi, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stepsJson => $composableBuilder(
      column: $table.stepsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get doNotsJson => $composableBuilder(
      column: $table.doNotsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get doNotsViJson => $composableBuilder(
      column: $table.doNotsViJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tagsJson => $composableBuilder(
      column: $table.tagsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get whenToEvacuate => $composableBuilder(
      column: $table.whenToEvacuate,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get whenToEvacuateVi => $composableBuilder(
      column: $table.whenToEvacuateVi,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$FirstAidGuidesTableOrderingComposer
    extends Composer<_$AppDatabase, $FirstAidGuidesTable> {
  $$FirstAidGuidesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conditionName => $composableBuilder(
      column: $table.conditionName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conditionNameVi => $composableBuilder(
      column: $table.conditionNameVi,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get severity => $composableBuilder(
      column: $table.severity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get descriptionVi => $composableBuilder(
      column: $table.descriptionVi,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stepsJson => $composableBuilder(
      column: $table.stepsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get doNotsJson => $composableBuilder(
      column: $table.doNotsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get doNotsViJson => $composableBuilder(
      column: $table.doNotsViJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tagsJson => $composableBuilder(
      column: $table.tagsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get whenToEvacuate => $composableBuilder(
      column: $table.whenToEvacuate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get whenToEvacuateVi => $composableBuilder(
      column: $table.whenToEvacuateVi,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$FirstAidGuidesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FirstAidGuidesTable> {
  $$FirstAidGuidesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get conditionName => $composableBuilder(
      column: $table.conditionName, builder: (column) => column);

  GeneratedColumn<String> get conditionNameVi => $composableBuilder(
      column: $table.conditionNameVi, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get descriptionVi => $composableBuilder(
      column: $table.descriptionVi, builder: (column) => column);

  GeneratedColumn<String> get stepsJson =>
      $composableBuilder(column: $table.stepsJson, builder: (column) => column);

  GeneratedColumn<String> get doNotsJson => $composableBuilder(
      column: $table.doNotsJson, builder: (column) => column);

  GeneratedColumn<String> get doNotsViJson => $composableBuilder(
      column: $table.doNotsViJson, builder: (column) => column);

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get whenToEvacuate => $composableBuilder(
      column: $table.whenToEvacuate, builder: (column) => column);

  GeneratedColumn<String> get whenToEvacuateVi => $composableBuilder(
      column: $table.whenToEvacuateVi, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FirstAidGuidesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FirstAidGuidesTable,
    FirstAidGuideData,
    $$FirstAidGuidesTableFilterComposer,
    $$FirstAidGuidesTableOrderingComposer,
    $$FirstAidGuidesTableAnnotationComposer,
    $$FirstAidGuidesTableCreateCompanionBuilder,
    $$FirstAidGuidesTableUpdateCompanionBuilder,
    (
      FirstAidGuideData,
      BaseReferences<_$AppDatabase, $FirstAidGuidesTable, FirstAidGuideData>
    ),
    FirstAidGuideData,
    PrefetchHooks Function()> {
  $$FirstAidGuidesTableTableManager(
      _$AppDatabase db, $FirstAidGuidesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FirstAidGuidesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FirstAidGuidesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FirstAidGuidesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> conditionName = const Value.absent(),
            Value<String> conditionNameVi = const Value.absent(),
            Value<String> severity = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> descriptionVi = const Value.absent(),
            Value<String> stepsJson = const Value.absent(),
            Value<String> doNotsJson = const Value.absent(),
            Value<String> doNotsViJson = const Value.absent(),
            Value<String> tagsJson = const Value.absent(),
            Value<String?> whenToEvacuate = const Value.absent(),
            Value<String?> whenToEvacuateVi = const Value.absent(),
            Value<int> version = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FirstAidGuidesCompanion(
            id: id,
            conditionName: conditionName,
            conditionNameVi: conditionNameVi,
            severity: severity,
            description: description,
            descriptionVi: descriptionVi,
            stepsJson: stepsJson,
            doNotsJson: doNotsJson,
            doNotsViJson: doNotsViJson,
            tagsJson: tagsJson,
            whenToEvacuate: whenToEvacuate,
            whenToEvacuateVi: whenToEvacuateVi,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String conditionName,
            required String conditionNameVi,
            required String severity,
            required String description,
            required String descriptionVi,
            required String stepsJson,
            required String doNotsJson,
            required String doNotsViJson,
            required String tagsJson,
            Value<String?> whenToEvacuate = const Value.absent(),
            Value<String?> whenToEvacuateVi = const Value.absent(),
            Value<int> version = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FirstAidGuidesCompanion.insert(
            id: id,
            conditionName: conditionName,
            conditionNameVi: conditionNameVi,
            severity: severity,
            description: description,
            descriptionVi: descriptionVi,
            stepsJson: stepsJson,
            doNotsJson: doNotsJson,
            doNotsViJson: doNotsViJson,
            tagsJson: tagsJson,
            whenToEvacuate: whenToEvacuate,
            whenToEvacuateVi: whenToEvacuateVi,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$FirstAidGuidesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FirstAidGuidesTable,
    FirstAidGuideData,
    $$FirstAidGuidesTableFilterComposer,
    $$FirstAidGuidesTableOrderingComposer,
    $$FirstAidGuidesTableAnnotationComposer,
    $$FirstAidGuidesTableCreateCompanionBuilder,
    $$FirstAidGuidesTableUpdateCompanionBuilder,
    (
      FirstAidGuideData,
      BaseReferences<_$AppDatabase, $FirstAidGuidesTable, FirstAidGuideData>
    ),
    FirstAidGuideData,
    PrefetchHooks Function()>;
typedef $$TrackPointsTableCreateCompanionBuilder = TrackPointsCompanion
    Function({
  required String id,
  required String tripId,
  Value<int> segmentIndex,
  required double latitude,
  required double longitude,
  Value<double?> altitude,
  Value<double?> accuracy,
  Value<DateTime> recordedAt,
  Value<bool> synced,
  Value<int> rowid,
});
typedef $$TrackPointsTableUpdateCompanionBuilder = TrackPointsCompanion
    Function({
  Value<String> id,
  Value<String> tripId,
  Value<int> segmentIndex,
  Value<double> latitude,
  Value<double> longitude,
  Value<double?> altitude,
  Value<double?> accuracy,
  Value<DateTime> recordedAt,
  Value<bool> synced,
  Value<int> rowid,
});

class $$TrackPointsTableFilterComposer
    extends Composer<_$AppDatabase, $TrackPointsTable> {
  $$TrackPointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get segmentIndex => $composableBuilder(
      column: $table.segmentIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get altitude => $composableBuilder(
      column: $table.altitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get accuracy => $composableBuilder(
      column: $table.accuracy, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnFilters(column));
}

class $$TrackPointsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackPointsTable> {
  $$TrackPointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get segmentIndex => $composableBuilder(
      column: $table.segmentIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get altitude => $composableBuilder(
      column: $table.altitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get accuracy => $composableBuilder(
      column: $table.accuracy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnOrderings(column));
}

class $$TrackPointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackPointsTable> {
  $$TrackPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<int> get segmentIndex => $composableBuilder(
      column: $table.segmentIndex, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get altitude =>
      $composableBuilder(column: $table.altitude, builder: (column) => column);

  GeneratedColumn<double> get accuracy =>
      $composableBuilder(column: $table.accuracy, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);
}

class $$TrackPointsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TrackPointsTable,
    TrackPoint,
    $$TrackPointsTableFilterComposer,
    $$TrackPointsTableOrderingComposer,
    $$TrackPointsTableAnnotationComposer,
    $$TrackPointsTableCreateCompanionBuilder,
    $$TrackPointsTableUpdateCompanionBuilder,
    (TrackPoint, BaseReferences<_$AppDatabase, $TrackPointsTable, TrackPoint>),
    TrackPoint,
    PrefetchHooks Function()> {
  $$TrackPointsTableTableManager(_$AppDatabase db, $TrackPointsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> tripId = const Value.absent(),
            Value<int> segmentIndex = const Value.absent(),
            Value<double> latitude = const Value.absent(),
            Value<double> longitude = const Value.absent(),
            Value<double?> altitude = const Value.absent(),
            Value<double?> accuracy = const Value.absent(),
            Value<DateTime> recordedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TrackPointsCompanion(
            id: id,
            tripId: tripId,
            segmentIndex: segmentIndex,
            latitude: latitude,
            longitude: longitude,
            altitude: altitude,
            accuracy: accuracy,
            recordedAt: recordedAt,
            synced: synced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String tripId,
            Value<int> segmentIndex = const Value.absent(),
            required double latitude,
            required double longitude,
            Value<double?> altitude = const Value.absent(),
            Value<double?> accuracy = const Value.absent(),
            Value<DateTime> recordedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TrackPointsCompanion.insert(
            id: id,
            tripId: tripId,
            segmentIndex: segmentIndex,
            latitude: latitude,
            longitude: longitude,
            altitude: altitude,
            accuracy: accuracy,
            recordedAt: recordedAt,
            synced: synced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TrackPointsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TrackPointsTable,
    TrackPoint,
    $$TrackPointsTableFilterComposer,
    $$TrackPointsTableOrderingComposer,
    $$TrackPointsTableAnnotationComposer,
    $$TrackPointsTableCreateCompanionBuilder,
    $$TrackPointsTableUpdateCompanionBuilder,
    (TrackPoint, BaseReferences<_$AppDatabase, $TrackPointsTable, TrackPoint>),
    TrackPoint,
    PrefetchHooks Function()>;
typedef $$WaypointsTableCreateCompanionBuilder = WaypointsCompanion Function({
  required String id,
  required String tripId,
  required String name,
  Value<String?> note,
  required double latitude,
  required double longitude,
  Value<double?> altitude,
  Value<String> category,
  Value<String?> photoPath,
  Value<DateTime?> capturedAt,
  Value<double?> distanceKmAtCapture,
  Value<int?> elapsedSecondsAtCapture,
  Value<double?> speedMpsAtCapture,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> synced,
  Value<int> rowid,
});
typedef $$WaypointsTableUpdateCompanionBuilder = WaypointsCompanion Function({
  Value<String> id,
  Value<String> tripId,
  Value<String> name,
  Value<String?> note,
  Value<double> latitude,
  Value<double> longitude,
  Value<double?> altitude,
  Value<String> category,
  Value<String?> photoPath,
  Value<DateTime?> capturedAt,
  Value<double?> distanceKmAtCapture,
  Value<int?> elapsedSecondsAtCapture,
  Value<double?> speedMpsAtCapture,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> synced,
  Value<int> rowid,
});

class $$WaypointsTableFilterComposer
    extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get altitude => $composableBuilder(
      column: $table.altitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get photoPath => $composableBuilder(
      column: $table.photoPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get distanceKmAtCapture => $composableBuilder(
      column: $table.distanceKmAtCapture,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get elapsedSecondsAtCapture => $composableBuilder(
      column: $table.elapsedSecondsAtCapture,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get speedMpsAtCapture => $composableBuilder(
      column: $table.speedMpsAtCapture,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnFilters(column));
}

class $$WaypointsTableOrderingComposer
    extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get altitude => $composableBuilder(
      column: $table.altitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get photoPath => $composableBuilder(
      column: $table.photoPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get distanceKmAtCapture => $composableBuilder(
      column: $table.distanceKmAtCapture,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get elapsedSecondsAtCapture => $composableBuilder(
      column: $table.elapsedSecondsAtCapture,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get speedMpsAtCapture => $composableBuilder(
      column: $table.speedMpsAtCapture,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnOrderings(column));
}

class $$WaypointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get altitude =>
      $composableBuilder(column: $table.altitude, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<DateTime> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => column);

  GeneratedColumn<double> get distanceKmAtCapture => $composableBuilder(
      column: $table.distanceKmAtCapture, builder: (column) => column);

  GeneratedColumn<int> get elapsedSecondsAtCapture => $composableBuilder(
      column: $table.elapsedSecondsAtCapture, builder: (column) => column);

  GeneratedColumn<double> get speedMpsAtCapture => $composableBuilder(
      column: $table.speedMpsAtCapture, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);
}

class $$WaypointsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WaypointsTable,
    Waypoint,
    $$WaypointsTableFilterComposer,
    $$WaypointsTableOrderingComposer,
    $$WaypointsTableAnnotationComposer,
    $$WaypointsTableCreateCompanionBuilder,
    $$WaypointsTableUpdateCompanionBuilder,
    (Waypoint, BaseReferences<_$AppDatabase, $WaypointsTable, Waypoint>),
    Waypoint,
    PrefetchHooks Function()> {
  $$WaypointsTableTableManager(_$AppDatabase db, $WaypointsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WaypointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WaypointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WaypointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> tripId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<double> latitude = const Value.absent(),
            Value<double> longitude = const Value.absent(),
            Value<double?> altitude = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<String?> photoPath = const Value.absent(),
            Value<DateTime?> capturedAt = const Value.absent(),
            Value<double?> distanceKmAtCapture = const Value.absent(),
            Value<int?> elapsedSecondsAtCapture = const Value.absent(),
            Value<double?> speedMpsAtCapture = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WaypointsCompanion(
            id: id,
            tripId: tripId,
            name: name,
            note: note,
            latitude: latitude,
            longitude: longitude,
            altitude: altitude,
            category: category,
            photoPath: photoPath,
            capturedAt: capturedAt,
            distanceKmAtCapture: distanceKmAtCapture,
            elapsedSecondsAtCapture: elapsedSecondsAtCapture,
            speedMpsAtCapture: speedMpsAtCapture,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            synced: synced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String tripId,
            required String name,
            Value<String?> note = const Value.absent(),
            required double latitude,
            required double longitude,
            Value<double?> altitude = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<String?> photoPath = const Value.absent(),
            Value<DateTime?> capturedAt = const Value.absent(),
            Value<double?> distanceKmAtCapture = const Value.absent(),
            Value<int?> elapsedSecondsAtCapture = const Value.absent(),
            Value<double?> speedMpsAtCapture = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WaypointsCompanion.insert(
            id: id,
            tripId: tripId,
            name: name,
            note: note,
            latitude: latitude,
            longitude: longitude,
            altitude: altitude,
            category: category,
            photoPath: photoPath,
            capturedAt: capturedAt,
            distanceKmAtCapture: distanceKmAtCapture,
            elapsedSecondsAtCapture: elapsedSecondsAtCapture,
            speedMpsAtCapture: speedMpsAtCapture,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            synced: synced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$WaypointsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WaypointsTable,
    Waypoint,
    $$WaypointsTableFilterComposer,
    $$WaypointsTableOrderingComposer,
    $$WaypointsTableAnnotationComposer,
    $$WaypointsTableCreateCompanionBuilder,
    $$WaypointsTableUpdateCompanionBuilder,
    (Waypoint, BaseReferences<_$AppDatabase, $WaypointsTable, Waypoint>),
    Waypoint,
    PrefetchHooks Function()>;
typedef $$TripsTableCreateCompanionBuilder = TripsCompanion Function({
  required String id,
  required String name,
  Value<String?> notes,
  Value<DateTime?> startedAt,
  Value<DateTime?> endedAt,
  Value<double> totalDistanceKm,
  Value<int> elapsedSeconds,
  Value<double?> maxAltitude,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> synced,
  Value<int> rowid,
});
typedef $$TripsTableUpdateCompanionBuilder = TripsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> notes,
  Value<DateTime?> startedAt,
  Value<DateTime?> endedAt,
  Value<double> totalDistanceKm,
  Value<int> elapsedSeconds,
  Value<double?> maxAltitude,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> synced,
  Value<int> rowid,
});

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get totalDistanceKm => $composableBuilder(
      column: $table.totalDistanceKm,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get elapsedSeconds => $composableBuilder(
      column: $table.elapsedSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get maxAltitude => $composableBuilder(
      column: $table.maxAltitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnFilters(column));
}

class $$TripsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get totalDistanceKm => $composableBuilder(
      column: $table.totalDistanceKm,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get elapsedSeconds => $composableBuilder(
      column: $table.elapsedSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get maxAltitude => $composableBuilder(
      column: $table.maxAltitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnOrderings(column));
}

class $$TripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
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

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<double> get totalDistanceKm => $composableBuilder(
      column: $table.totalDistanceKm, builder: (column) => column);

  GeneratedColumn<int> get elapsedSeconds => $composableBuilder(
      column: $table.elapsedSeconds, builder: (column) => column);

  GeneratedColumn<double> get maxAltitude => $composableBuilder(
      column: $table.maxAltitude, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);
}

class $$TripsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TripsTable,
    Trip,
    $$TripsTableFilterComposer,
    $$TripsTableOrderingComposer,
    $$TripsTableAnnotationComposer,
    $$TripsTableCreateCompanionBuilder,
    $$TripsTableUpdateCompanionBuilder,
    (Trip, BaseReferences<_$AppDatabase, $TripsTable, Trip>),
    Trip,
    PrefetchHooks Function()> {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<DateTime?> startedAt = const Value.absent(),
            Value<DateTime?> endedAt = const Value.absent(),
            Value<double> totalDistanceKm = const Value.absent(),
            Value<int> elapsedSeconds = const Value.absent(),
            Value<double?> maxAltitude = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TripsCompanion(
            id: id,
            name: name,
            notes: notes,
            startedAt: startedAt,
            endedAt: endedAt,
            totalDistanceKm: totalDistanceKm,
            elapsedSeconds: elapsedSeconds,
            maxAltitude: maxAltitude,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            synced: synced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String?> notes = const Value.absent(),
            Value<DateTime?> startedAt = const Value.absent(),
            Value<DateTime?> endedAt = const Value.absent(),
            Value<double> totalDistanceKm = const Value.absent(),
            Value<int> elapsedSeconds = const Value.absent(),
            Value<double?> maxAltitude = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TripsCompanion.insert(
            id: id,
            name: name,
            notes: notes,
            startedAt: startedAt,
            endedAt: endedAt,
            totalDistanceKm: totalDistanceKm,
            elapsedSeconds: elapsedSeconds,
            maxAltitude: maxAltitude,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            synced: synced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TripsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TripsTable,
    Trip,
    $$TripsTableFilterComposer,
    $$TripsTableOrderingComposer,
    $$TripsTableAnnotationComposer,
    $$TripsTableCreateCompanionBuilder,
    $$TripsTableUpdateCompanionBuilder,
    (Trip, BaseReferences<_$AppDatabase, $TripsTable, Trip>),
    Trip,
    PrefetchHooks Function()>;
typedef $$SosEventsTableCreateCompanionBuilder = SosEventsCompanion Function({
  required String id,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<DateTime?> locationTime,
  Value<String?> message,
  Value<DateTime> createdAt,
  Value<bool> synced,
  Value<int> rowid,
});
typedef $$SosEventsTableUpdateCompanionBuilder = SosEventsCompanion Function({
  Value<String> id,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<DateTime?> locationTime,
  Value<String?> message,
  Value<DateTime> createdAt,
  Value<bool> synced,
  Value<int> rowid,
});

class $$SosEventsTableFilterComposer
    extends Composer<_$AppDatabase, $SosEventsTable> {
  $$SosEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get locationTime => $composableBuilder(
      column: $table.locationTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get message => $composableBuilder(
      column: $table.message, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnFilters(column));
}

class $$SosEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $SosEventsTable> {
  $$SosEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get latitude => $composableBuilder(
      column: $table.latitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get longitude => $composableBuilder(
      column: $table.longitude, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get locationTime => $composableBuilder(
      column: $table.locationTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get message => $composableBuilder(
      column: $table.message, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get synced => $composableBuilder(
      column: $table.synced, builder: (column) => ColumnOrderings(column));
}

class $$SosEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SosEventsTable> {
  $$SosEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<DateTime> get locationTime => $composableBuilder(
      column: $table.locationTime, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);
}

class $$SosEventsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SosEventsTable,
    SosEvent,
    $$SosEventsTableFilterComposer,
    $$SosEventsTableOrderingComposer,
    $$SosEventsTableAnnotationComposer,
    $$SosEventsTableCreateCompanionBuilder,
    $$SosEventsTableUpdateCompanionBuilder,
    (SosEvent, BaseReferences<_$AppDatabase, $SosEventsTable, SosEvent>),
    SosEvent,
    PrefetchHooks Function()> {
  $$SosEventsTableTableManager(_$AppDatabase db, $SosEventsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SosEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SosEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SosEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<double?> latitude = const Value.absent(),
            Value<double?> longitude = const Value.absent(),
            Value<DateTime?> locationTime = const Value.absent(),
            Value<String?> message = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SosEventsCompanion(
            id: id,
            latitude: latitude,
            longitude: longitude,
            locationTime: locationTime,
            message: message,
            createdAt: createdAt,
            synced: synced,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<double?> latitude = const Value.absent(),
            Value<double?> longitude = const Value.absent(),
            Value<DateTime?> locationTime = const Value.absent(),
            Value<String?> message = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<bool> synced = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SosEventsCompanion.insert(
            id: id,
            latitude: latitude,
            longitude: longitude,
            locationTime: locationTime,
            message: message,
            createdAt: createdAt,
            synced: synced,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SosEventsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SosEventsTable,
    SosEvent,
    $$SosEventsTableFilterComposer,
    $$SosEventsTableOrderingComposer,
    $$SosEventsTableAnnotationComposer,
    $$SosEventsTableCreateCompanionBuilder,
    $$SosEventsTableUpdateCompanionBuilder,
    (SosEvent, BaseReferences<_$AppDatabase, $SosEventsTable, SosEvent>),
    SosEvent,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$FirstAidGuidesTableTableManager get firstAidGuides =>
      $$FirstAidGuidesTableTableManager(_db, _db.firstAidGuides);
  $$TrackPointsTableTableManager get trackPoints =>
      $$TrackPointsTableTableManager(_db, _db.trackPoints);
  $$WaypointsTableTableManager get waypoints =>
      $$WaypointsTableTableManager(_db, _db.waypoints);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db, _db.trips);
  $$SosEventsTableTableManager get sosEvents =>
      $$SosEventsTableTableManager(_db, _db.sosEvents);
}
