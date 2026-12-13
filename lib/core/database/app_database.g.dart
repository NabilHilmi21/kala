// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CoursesTable extends Courses with TableInfo<$CoursesTable, Course> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoursesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fullnameMeta = const VerificationMeta(
    'fullname',
  );
  @override
  late final GeneratedColumn<String> fullname = GeneratedColumn<String>(
    'fullname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shortnameMeta = const VerificationMeta(
    'shortname',
  );
  @override
  late final GeneratedColumn<String> shortname = GeneratedColumn<String>(
    'shortname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    courseId,
    fullname,
    shortname,
    endDate,
    isHidden,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'courses';
  @override
  VerificationContext validateIntegrity(
    Insertable<Course> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    }
    if (data.containsKey('fullname')) {
      context.handle(
        _fullnameMeta,
        fullname.isAcceptableOrUnknown(data['fullname']!, _fullnameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullnameMeta);
    }
    if (data.containsKey('shortname')) {
      context.handle(
        _shortnameMeta,
        shortname.isAcceptableOrUnknown(data['shortname']!, _shortnameMeta),
      );
    } else if (isInserting) {
      context.missing(_shortnameMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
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
  Set<GeneratedColumn> get $primaryKey => {courseId};
  @override
  Course map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Course(
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      fullname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fullname'],
      )!,
      shortname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shortname'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CoursesTable createAlias(String alias) {
    return $CoursesTable(attachedDatabase, alias);
  }
}

class Course extends DataClass implements Insertable<Course> {
  final int courseId;
  final String fullname;
  final String shortname;
  final DateTime? endDate;
  final bool isHidden;
  final DateTime updatedAt;
  const Course({
    required this.courseId,
    required this.fullname,
    required this.shortname,
    this.endDate,
    required this.isHidden,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['course_id'] = Variable<int>(courseId);
    map['fullname'] = Variable<String>(fullname);
    map['shortname'] = Variable<String>(shortname);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    map['is_hidden'] = Variable<bool>(isHidden);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CoursesCompanion toCompanion(bool nullToAbsent) {
    return CoursesCompanion(
      courseId: Value(courseId),
      fullname: Value(fullname),
      shortname: Value(shortname),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      isHidden: Value(isHidden),
      updatedAt: Value(updatedAt),
    );
  }

  factory Course.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Course(
      courseId: serializer.fromJson<int>(json['courseId']),
      fullname: serializer.fromJson<String>(json['fullname']),
      shortname: serializer.fromJson<String>(json['shortname']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'courseId': serializer.toJson<int>(courseId),
      'fullname': serializer.toJson<String>(fullname),
      'shortname': serializer.toJson<String>(shortname),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'isHidden': serializer.toJson<bool>(isHidden),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Course copyWith({
    int? courseId,
    String? fullname,
    String? shortname,
    Value<DateTime?> endDate = const Value.absent(),
    bool? isHidden,
    DateTime? updatedAt,
  }) => Course(
    courseId: courseId ?? this.courseId,
    fullname: fullname ?? this.fullname,
    shortname: shortname ?? this.shortname,
    endDate: endDate.present ? endDate.value : this.endDate,
    isHidden: isHidden ?? this.isHidden,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Course copyWithCompanion(CoursesCompanion data) {
    return Course(
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      fullname: data.fullname.present ? data.fullname.value : this.fullname,
      shortname: data.shortname.present ? data.shortname.value : this.shortname,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Course(')
          ..write('courseId: $courseId, ')
          ..write('fullname: $fullname, ')
          ..write('shortname: $shortname, ')
          ..write('endDate: $endDate, ')
          ..write('isHidden: $isHidden, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(courseId, fullname, shortname, endDate, isHidden, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Course &&
          other.courseId == this.courseId &&
          other.fullname == this.fullname &&
          other.shortname == this.shortname &&
          other.endDate == this.endDate &&
          other.isHidden == this.isHidden &&
          other.updatedAt == this.updatedAt);
}

class CoursesCompanion extends UpdateCompanion<Course> {
  final Value<int> courseId;
  final Value<String> fullname;
  final Value<String> shortname;
  final Value<DateTime?> endDate;
  final Value<bool> isHidden;
  final Value<DateTime> updatedAt;
  const CoursesCompanion({
    this.courseId = const Value.absent(),
    this.fullname = const Value.absent(),
    this.shortname = const Value.absent(),
    this.endDate = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  CoursesCompanion.insert({
    this.courseId = const Value.absent(),
    required String fullname,
    required String shortname,
    this.endDate = const Value.absent(),
    this.isHidden = const Value.absent(),
    required DateTime updatedAt,
  }) : fullname = Value(fullname),
       shortname = Value(shortname),
       updatedAt = Value(updatedAt);
  static Insertable<Course> custom({
    Expression<int>? courseId,
    Expression<String>? fullname,
    Expression<String>? shortname,
    Expression<DateTime>? endDate,
    Expression<bool>? isHidden,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (courseId != null) 'course_id': courseId,
      if (fullname != null) 'fullname': fullname,
      if (shortname != null) 'shortname': shortname,
      if (endDate != null) 'end_date': endDate,
      if (isHidden != null) 'is_hidden': isHidden,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  CoursesCompanion copyWith({
    Value<int>? courseId,
    Value<String>? fullname,
    Value<String>? shortname,
    Value<DateTime?>? endDate,
    Value<bool>? isHidden,
    Value<DateTime>? updatedAt,
  }) {
    return CoursesCompanion(
      courseId: courseId ?? this.courseId,
      fullname: fullname ?? this.fullname,
      shortname: shortname ?? this.shortname,
      endDate: endDate ?? this.endDate,
      isHidden: isHidden ?? this.isHidden,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (fullname.present) {
      map['fullname'] = Variable<String>(fullname.value);
    }
    if (shortname.present) {
      map['shortname'] = Variable<String>(shortname.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoursesCompanion(')
          ..write('courseId: $courseId, ')
          ..write('fullname: $fullname, ')
          ..write('shortname: $shortname, ')
          ..write('endDate: $endDate, ')
          ..write('isHidden: $isHidden, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $TasksTable extends Tasks with TableInfo<$TasksTable, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _externalUidMeta = const VerificationMeta(
    'externalUid',
  );
  @override
  late final GeneratedColumn<String> externalUid = GeneratedColumn<String>(
    'external_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cmidMeta = const VerificationMeta('cmid');
  @override
  late final GeneratedColumn<int> cmid = GeneratedColumn<int>(
    'cmid',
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
  static const VerificationMeta _courseNameMeta = const VerificationMeta(
    'courseName',
  );
  @override
  late final GeneratedColumn<String> courseName = GeneratedColumn<String>(
    'course_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moduleTypeMeta = const VerificationMeta(
    'moduleType',
  );
  @override
  late final GeneratedColumn<String> moduleType = GeneratedColumn<String>(
    'module_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activityUrlMeta = const VerificationMeta(
    'activityUrl',
  );
  @override
  late final GeneratedColumn<String> activityUrl = GeneratedColumn<String>(
    'activity_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deadlineMeta = const VerificationMeta(
    'deadline',
  );
  @override
  late final GeneratedColumn<DateTime> deadline = GeneratedColumn<DateTime>(
    'deadline',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localTargetDeadlineMeta =
      const VerificationMeta('localTargetDeadline');
  @override
  late final GeneratedColumn<DateTime> localTargetDeadline =
      GeneratedColumn<DateTime>(
        'local_target_deadline',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
  static const VerificationMeta _isGradedMeta = const VerificationMeta(
    'isGraded',
  );
  @override
  late final GeneratedColumn<bool> isGraded = GeneratedColumn<bool>(
    'is_graded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_graded" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _gradeMaxMeta = const VerificationMeta(
    'gradeMax',
  );
  @override
  late final GeneratedColumn<double> gradeMax = GeneratedColumn<double>(
    'grade_max',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradeRawMeta = const VerificationMeta(
    'gradeRaw',
  );
  @override
  late final GeneratedColumn<double> gradeRaw = GeneratedColumn<double>(
    'grade_raw',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lmsStatusMeta = const VerificationMeta(
    'lmsStatus',
  );
  @override
  late final GeneratedColumn<String> lmsStatus = GeneratedColumn<String>(
    'lms_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockReasonMeta = const VerificationMeta(
    'lockReason',
  );
  @override
  late final GeneratedColumn<String> lockReason = GeneratedColumn<String>(
    'lock_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customReminderOffsetsMeta =
      const VerificationMeta('customReminderOffsets');
  @override
  late final GeneratedColumn<String> customReminderOffsets =
      GeneratedColumn<String>(
        'custom_reminder_offsets',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isCompletedMeta = const VerificationMeta(
    'isCompleted',
  );
  @override
  late final GeneratedColumn<bool> isCompleted = GeneratedColumn<bool>(
    'is_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isMutedMeta = const VerificationMeta(
    'isMuted',
  );
  @override
  late final GeneratedColumn<bool> isMuted = GeneratedColumn<bool>(
    'is_muted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_muted" IN (0, 1))',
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
    externalUid,
    courseId,
    cmid,
    title,
    courseName,
    moduleType,
    description,
    activityUrl,
    deadline,
    localTargetDeadline,
    source,
    isGraded,
    gradeMax,
    gradeRaw,
    lmsStatus,
    lockReason,
    customReminderOffsets,
    isCompleted,
    isMuted,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('external_uid')) {
      context.handle(
        _externalUidMeta,
        externalUid.isAcceptableOrUnknown(
          data['external_uid']!,
          _externalUidMeta,
        ),
      );
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    }
    if (data.containsKey('cmid')) {
      context.handle(
        _cmidMeta,
        cmid.isAcceptableOrUnknown(data['cmid']!, _cmidMeta),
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
    if (data.containsKey('course_name')) {
      context.handle(
        _courseNameMeta,
        courseName.isAcceptableOrUnknown(data['course_name']!, _courseNameMeta),
      );
    } else if (isInserting) {
      context.missing(_courseNameMeta);
    }
    if (data.containsKey('module_type')) {
      context.handle(
        _moduleTypeMeta,
        moduleType.isAcceptableOrUnknown(data['module_type']!, _moduleTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleTypeMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('activity_url')) {
      context.handle(
        _activityUrlMeta,
        activityUrl.isAcceptableOrUnknown(
          data['activity_url']!,
          _activityUrlMeta,
        ),
      );
    }
    if (data.containsKey('deadline')) {
      context.handle(
        _deadlineMeta,
        deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta),
      );
    }
    if (data.containsKey('local_target_deadline')) {
      context.handle(
        _localTargetDeadlineMeta,
        localTargetDeadline.isAcceptableOrUnknown(
          data['local_target_deadline']!,
          _localTargetDeadlineMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('is_graded')) {
      context.handle(
        _isGradedMeta,
        isGraded.isAcceptableOrUnknown(data['is_graded']!, _isGradedMeta),
      );
    }
    if (data.containsKey('grade_max')) {
      context.handle(
        _gradeMaxMeta,
        gradeMax.isAcceptableOrUnknown(data['grade_max']!, _gradeMaxMeta),
      );
    }
    if (data.containsKey('grade_raw')) {
      context.handle(
        _gradeRawMeta,
        gradeRaw.isAcceptableOrUnknown(data['grade_raw']!, _gradeRawMeta),
      );
    }
    if (data.containsKey('lms_status')) {
      context.handle(
        _lmsStatusMeta,
        lmsStatus.isAcceptableOrUnknown(data['lms_status']!, _lmsStatusMeta),
      );
    }
    if (data.containsKey('lock_reason')) {
      context.handle(
        _lockReasonMeta,
        lockReason.isAcceptableOrUnknown(data['lock_reason']!, _lockReasonMeta),
      );
    }
    if (data.containsKey('custom_reminder_offsets')) {
      context.handle(
        _customReminderOffsetsMeta,
        customReminderOffsets.isAcceptableOrUnknown(
          data['custom_reminder_offsets']!,
          _customReminderOffsetsMeta,
        ),
      );
    }
    if (data.containsKey('is_completed')) {
      context.handle(
        _isCompletedMeta,
        isCompleted.isAcceptableOrUnknown(
          data['is_completed']!,
          _isCompletedMeta,
        ),
      );
    }
    if (data.containsKey('is_muted')) {
      context.handle(
        _isMutedMeta,
        isMuted.isAcceptableOrUnknown(data['is_muted']!, _isMutedMeta),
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
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      externalUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_uid'],
      ),
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      ),
      cmid: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cmid'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      courseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}course_name'],
      )!,
      moduleType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module_type'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      activityUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_url'],
      ),
      deadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deadline'],
      ),
      localTargetDeadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}local_target_deadline'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      isGraded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_graded'],
      )!,
      gradeMax: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}grade_max'],
      ),
      gradeRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}grade_raw'],
      ),
      lmsStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lms_status'],
      ),
      lockReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lock_reason'],
      ),
      customReminderOffsets: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_reminder_offsets'],
      ),
      isCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_completed'],
      )!,
      isMuted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_muted'],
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
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }
}

class Task extends DataClass implements Insertable<Task> {
  final int id;
  final String? externalUid;
  final int? courseId;
  final int? cmid;
  final String title;
  final String courseName;
  final String moduleType;
  final String? description;
  final String? activityUrl;
  final DateTime? deadline;
  final DateTime? localTargetDeadline;
  final String source;
  final bool isGraded;
  final double? gradeMax;
  final double? gradeRaw;
  final String? lmsStatus;
  final String? lockReason;
  final String? customReminderOffsets;
  final bool isCompleted;
  final bool isMuted;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Task({
    required this.id,
    this.externalUid,
    this.courseId,
    this.cmid,
    required this.title,
    required this.courseName,
    required this.moduleType,
    this.description,
    this.activityUrl,
    this.deadline,
    this.localTargetDeadline,
    required this.source,
    required this.isGraded,
    this.gradeMax,
    this.gradeRaw,
    this.lmsStatus,
    this.lockReason,
    this.customReminderOffsets,
    required this.isCompleted,
    required this.isMuted,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || externalUid != null) {
      map['external_uid'] = Variable<String>(externalUid);
    }
    if (!nullToAbsent || courseId != null) {
      map['course_id'] = Variable<int>(courseId);
    }
    if (!nullToAbsent || cmid != null) {
      map['cmid'] = Variable<int>(cmid);
    }
    map['title'] = Variable<String>(title);
    map['course_name'] = Variable<String>(courseName);
    map['module_type'] = Variable<String>(moduleType);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || activityUrl != null) {
      map['activity_url'] = Variable<String>(activityUrl);
    }
    if (!nullToAbsent || deadline != null) {
      map['deadline'] = Variable<DateTime>(deadline);
    }
    if (!nullToAbsent || localTargetDeadline != null) {
      map['local_target_deadline'] = Variable<DateTime>(localTargetDeadline);
    }
    map['source'] = Variable<String>(source);
    map['is_graded'] = Variable<bool>(isGraded);
    if (!nullToAbsent || gradeMax != null) {
      map['grade_max'] = Variable<double>(gradeMax);
    }
    if (!nullToAbsent || gradeRaw != null) {
      map['grade_raw'] = Variable<double>(gradeRaw);
    }
    if (!nullToAbsent || lmsStatus != null) {
      map['lms_status'] = Variable<String>(lmsStatus);
    }
    if (!nullToAbsent || lockReason != null) {
      map['lock_reason'] = Variable<String>(lockReason);
    }
    if (!nullToAbsent || customReminderOffsets != null) {
      map['custom_reminder_offsets'] = Variable<String>(customReminderOffsets);
    }
    map['is_completed'] = Variable<bool>(isCompleted);
    map['is_muted'] = Variable<bool>(isMuted);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      externalUid: externalUid == null && nullToAbsent
          ? const Value.absent()
          : Value(externalUid),
      courseId: courseId == null && nullToAbsent
          ? const Value.absent()
          : Value(courseId),
      cmid: cmid == null && nullToAbsent ? const Value.absent() : Value(cmid),
      title: Value(title),
      courseName: Value(courseName),
      moduleType: Value(moduleType),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      activityUrl: activityUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(activityUrl),
      deadline: deadline == null && nullToAbsent
          ? const Value.absent()
          : Value(deadline),
      localTargetDeadline: localTargetDeadline == null && nullToAbsent
          ? const Value.absent()
          : Value(localTargetDeadline),
      source: Value(source),
      isGraded: Value(isGraded),
      gradeMax: gradeMax == null && nullToAbsent
          ? const Value.absent()
          : Value(gradeMax),
      gradeRaw: gradeRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(gradeRaw),
      lmsStatus: lmsStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(lmsStatus),
      lockReason: lockReason == null && nullToAbsent
          ? const Value.absent()
          : Value(lockReason),
      customReminderOffsets: customReminderOffsets == null && nullToAbsent
          ? const Value.absent()
          : Value(customReminderOffsets),
      isCompleted: Value(isCompleted),
      isMuted: Value(isMuted),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Task.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Task(
      id: serializer.fromJson<int>(json['id']),
      externalUid: serializer.fromJson<String?>(json['externalUid']),
      courseId: serializer.fromJson<int?>(json['courseId']),
      cmid: serializer.fromJson<int?>(json['cmid']),
      title: serializer.fromJson<String>(json['title']),
      courseName: serializer.fromJson<String>(json['courseName']),
      moduleType: serializer.fromJson<String>(json['moduleType']),
      description: serializer.fromJson<String?>(json['description']),
      activityUrl: serializer.fromJson<String?>(json['activityUrl']),
      deadline: serializer.fromJson<DateTime?>(json['deadline']),
      localTargetDeadline: serializer.fromJson<DateTime?>(
        json['localTargetDeadline'],
      ),
      source: serializer.fromJson<String>(json['source']),
      isGraded: serializer.fromJson<bool>(json['isGraded']),
      gradeMax: serializer.fromJson<double?>(json['gradeMax']),
      gradeRaw: serializer.fromJson<double?>(json['gradeRaw']),
      lmsStatus: serializer.fromJson<String?>(json['lmsStatus']),
      lockReason: serializer.fromJson<String?>(json['lockReason']),
      customReminderOffsets: serializer.fromJson<String?>(
        json['customReminderOffsets'],
      ),
      isCompleted: serializer.fromJson<bool>(json['isCompleted']),
      isMuted: serializer.fromJson<bool>(json['isMuted']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'externalUid': serializer.toJson<String?>(externalUid),
      'courseId': serializer.toJson<int?>(courseId),
      'cmid': serializer.toJson<int?>(cmid),
      'title': serializer.toJson<String>(title),
      'courseName': serializer.toJson<String>(courseName),
      'moduleType': serializer.toJson<String>(moduleType),
      'description': serializer.toJson<String?>(description),
      'activityUrl': serializer.toJson<String?>(activityUrl),
      'deadline': serializer.toJson<DateTime?>(deadline),
      'localTargetDeadline': serializer.toJson<DateTime?>(localTargetDeadline),
      'source': serializer.toJson<String>(source),
      'isGraded': serializer.toJson<bool>(isGraded),
      'gradeMax': serializer.toJson<double?>(gradeMax),
      'gradeRaw': serializer.toJson<double?>(gradeRaw),
      'lmsStatus': serializer.toJson<String?>(lmsStatus),
      'lockReason': serializer.toJson<String?>(lockReason),
      'customReminderOffsets': serializer.toJson<String?>(
        customReminderOffsets,
      ),
      'isCompleted': serializer.toJson<bool>(isCompleted),
      'isMuted': serializer.toJson<bool>(isMuted),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Task copyWith({
    int? id,
    Value<String?> externalUid = const Value.absent(),
    Value<int?> courseId = const Value.absent(),
    Value<int?> cmid = const Value.absent(),
    String? title,
    String? courseName,
    String? moduleType,
    Value<String?> description = const Value.absent(),
    Value<String?> activityUrl = const Value.absent(),
    Value<DateTime?> deadline = const Value.absent(),
    Value<DateTime?> localTargetDeadline = const Value.absent(),
    String? source,
    bool? isGraded,
    Value<double?> gradeMax = const Value.absent(),
    Value<double?> gradeRaw = const Value.absent(),
    Value<String?> lmsStatus = const Value.absent(),
    Value<String?> lockReason = const Value.absent(),
    Value<String?> customReminderOffsets = const Value.absent(),
    bool? isCompleted,
    bool? isMuted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Task(
    id: id ?? this.id,
    externalUid: externalUid.present ? externalUid.value : this.externalUid,
    courseId: courseId.present ? courseId.value : this.courseId,
    cmid: cmid.present ? cmid.value : this.cmid,
    title: title ?? this.title,
    courseName: courseName ?? this.courseName,
    moduleType: moduleType ?? this.moduleType,
    description: description.present ? description.value : this.description,
    activityUrl: activityUrl.present ? activityUrl.value : this.activityUrl,
    deadline: deadline.present ? deadline.value : this.deadline,
    localTargetDeadline: localTargetDeadline.present
        ? localTargetDeadline.value
        : this.localTargetDeadline,
    source: source ?? this.source,
    isGraded: isGraded ?? this.isGraded,
    gradeMax: gradeMax.present ? gradeMax.value : this.gradeMax,
    gradeRaw: gradeRaw.present ? gradeRaw.value : this.gradeRaw,
    lmsStatus: lmsStatus.present ? lmsStatus.value : this.lmsStatus,
    lockReason: lockReason.present ? lockReason.value : this.lockReason,
    customReminderOffsets: customReminderOffsets.present
        ? customReminderOffsets.value
        : this.customReminderOffsets,
    isCompleted: isCompleted ?? this.isCompleted,
    isMuted: isMuted ?? this.isMuted,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Task copyWithCompanion(TasksCompanion data) {
    return Task(
      id: data.id.present ? data.id.value : this.id,
      externalUid: data.externalUid.present
          ? data.externalUid.value
          : this.externalUid,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      cmid: data.cmid.present ? data.cmid.value : this.cmid,
      title: data.title.present ? data.title.value : this.title,
      courseName: data.courseName.present
          ? data.courseName.value
          : this.courseName,
      moduleType: data.moduleType.present
          ? data.moduleType.value
          : this.moduleType,
      description: data.description.present
          ? data.description.value
          : this.description,
      activityUrl: data.activityUrl.present
          ? data.activityUrl.value
          : this.activityUrl,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      localTargetDeadline: data.localTargetDeadline.present
          ? data.localTargetDeadline.value
          : this.localTargetDeadline,
      source: data.source.present ? data.source.value : this.source,
      isGraded: data.isGraded.present ? data.isGraded.value : this.isGraded,
      gradeMax: data.gradeMax.present ? data.gradeMax.value : this.gradeMax,
      gradeRaw: data.gradeRaw.present ? data.gradeRaw.value : this.gradeRaw,
      lmsStatus: data.lmsStatus.present ? data.lmsStatus.value : this.lmsStatus,
      lockReason: data.lockReason.present
          ? data.lockReason.value
          : this.lockReason,
      customReminderOffsets: data.customReminderOffsets.present
          ? data.customReminderOffsets.value
          : this.customReminderOffsets,
      isCompleted: data.isCompleted.present
          ? data.isCompleted.value
          : this.isCompleted,
      isMuted: data.isMuted.present ? data.isMuted.value : this.isMuted,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Task(')
          ..write('id: $id, ')
          ..write('externalUid: $externalUid, ')
          ..write('courseId: $courseId, ')
          ..write('cmid: $cmid, ')
          ..write('title: $title, ')
          ..write('courseName: $courseName, ')
          ..write('moduleType: $moduleType, ')
          ..write('description: $description, ')
          ..write('activityUrl: $activityUrl, ')
          ..write('deadline: $deadline, ')
          ..write('localTargetDeadline: $localTargetDeadline, ')
          ..write('source: $source, ')
          ..write('isGraded: $isGraded, ')
          ..write('gradeMax: $gradeMax, ')
          ..write('gradeRaw: $gradeRaw, ')
          ..write('lmsStatus: $lmsStatus, ')
          ..write('lockReason: $lockReason, ')
          ..write('customReminderOffsets: $customReminderOffsets, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('isMuted: $isMuted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    externalUid,
    courseId,
    cmid,
    title,
    courseName,
    moduleType,
    description,
    activityUrl,
    deadline,
    localTargetDeadline,
    source,
    isGraded,
    gradeMax,
    gradeRaw,
    lmsStatus,
    lockReason,
    customReminderOffsets,
    isCompleted,
    isMuted,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Task &&
          other.id == this.id &&
          other.externalUid == this.externalUid &&
          other.courseId == this.courseId &&
          other.cmid == this.cmid &&
          other.title == this.title &&
          other.courseName == this.courseName &&
          other.moduleType == this.moduleType &&
          other.description == this.description &&
          other.activityUrl == this.activityUrl &&
          other.deadline == this.deadline &&
          other.localTargetDeadline == this.localTargetDeadline &&
          other.source == this.source &&
          other.isGraded == this.isGraded &&
          other.gradeMax == this.gradeMax &&
          other.gradeRaw == this.gradeRaw &&
          other.lmsStatus == this.lmsStatus &&
          other.lockReason == this.lockReason &&
          other.customReminderOffsets == this.customReminderOffsets &&
          other.isCompleted == this.isCompleted &&
          other.isMuted == this.isMuted &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<int> id;
  final Value<String?> externalUid;
  final Value<int?> courseId;
  final Value<int?> cmid;
  final Value<String> title;
  final Value<String> courseName;
  final Value<String> moduleType;
  final Value<String?> description;
  final Value<String?> activityUrl;
  final Value<DateTime?> deadline;
  final Value<DateTime?> localTargetDeadline;
  final Value<String> source;
  final Value<bool> isGraded;
  final Value<double?> gradeMax;
  final Value<double?> gradeRaw;
  final Value<String?> lmsStatus;
  final Value<String?> lockReason;
  final Value<String?> customReminderOffsets;
  final Value<bool> isCompleted;
  final Value<bool> isMuted;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.externalUid = const Value.absent(),
    this.courseId = const Value.absent(),
    this.cmid = const Value.absent(),
    this.title = const Value.absent(),
    this.courseName = const Value.absent(),
    this.moduleType = const Value.absent(),
    this.description = const Value.absent(),
    this.activityUrl = const Value.absent(),
    this.deadline = const Value.absent(),
    this.localTargetDeadline = const Value.absent(),
    this.source = const Value.absent(),
    this.isGraded = const Value.absent(),
    this.gradeMax = const Value.absent(),
    this.gradeRaw = const Value.absent(),
    this.lmsStatus = const Value.absent(),
    this.lockReason = const Value.absent(),
    this.customReminderOffsets = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.isMuted = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TasksCompanion.insert({
    this.id = const Value.absent(),
    this.externalUid = const Value.absent(),
    this.courseId = const Value.absent(),
    this.cmid = const Value.absent(),
    required String title,
    required String courseName,
    required String moduleType,
    this.description = const Value.absent(),
    this.activityUrl = const Value.absent(),
    this.deadline = const Value.absent(),
    this.localTargetDeadline = const Value.absent(),
    required String source,
    this.isGraded = const Value.absent(),
    this.gradeMax = const Value.absent(),
    this.gradeRaw = const Value.absent(),
    this.lmsStatus = const Value.absent(),
    this.lockReason = const Value.absent(),
    this.customReminderOffsets = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.isMuted = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : title = Value(title),
       courseName = Value(courseName),
       moduleType = Value(moduleType),
       source = Value(source),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Task> custom({
    Expression<int>? id,
    Expression<String>? externalUid,
    Expression<int>? courseId,
    Expression<int>? cmid,
    Expression<String>? title,
    Expression<String>? courseName,
    Expression<String>? moduleType,
    Expression<String>? description,
    Expression<String>? activityUrl,
    Expression<DateTime>? deadline,
    Expression<DateTime>? localTargetDeadline,
    Expression<String>? source,
    Expression<bool>? isGraded,
    Expression<double>? gradeMax,
    Expression<double>? gradeRaw,
    Expression<String>? lmsStatus,
    Expression<String>? lockReason,
    Expression<String>? customReminderOffsets,
    Expression<bool>? isCompleted,
    Expression<bool>? isMuted,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (externalUid != null) 'external_uid': externalUid,
      if (courseId != null) 'course_id': courseId,
      if (cmid != null) 'cmid': cmid,
      if (title != null) 'title': title,
      if (courseName != null) 'course_name': courseName,
      if (moduleType != null) 'module_type': moduleType,
      if (description != null) 'description': description,
      if (activityUrl != null) 'activity_url': activityUrl,
      if (deadline != null) 'deadline': deadline,
      if (localTargetDeadline != null)
        'local_target_deadline': localTargetDeadline,
      if (source != null) 'source': source,
      if (isGraded != null) 'is_graded': isGraded,
      if (gradeMax != null) 'grade_max': gradeMax,
      if (gradeRaw != null) 'grade_raw': gradeRaw,
      if (lmsStatus != null) 'lms_status': lmsStatus,
      if (lockReason != null) 'lock_reason': lockReason,
      if (customReminderOffsets != null)
        'custom_reminder_offsets': customReminderOffsets,
      if (isCompleted != null) 'is_completed': isCompleted,
      if (isMuted != null) 'is_muted': isMuted,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TasksCompanion copyWith({
    Value<int>? id,
    Value<String?>? externalUid,
    Value<int?>? courseId,
    Value<int?>? cmid,
    Value<String>? title,
    Value<String>? courseName,
    Value<String>? moduleType,
    Value<String?>? description,
    Value<String?>? activityUrl,
    Value<DateTime?>? deadline,
    Value<DateTime?>? localTargetDeadline,
    Value<String>? source,
    Value<bool>? isGraded,
    Value<double?>? gradeMax,
    Value<double?>? gradeRaw,
    Value<String?>? lmsStatus,
    Value<String?>? lockReason,
    Value<String?>? customReminderOffsets,
    Value<bool>? isCompleted,
    Value<bool>? isMuted,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      externalUid: externalUid ?? this.externalUid,
      courseId: courseId ?? this.courseId,
      cmid: cmid ?? this.cmid,
      title: title ?? this.title,
      courseName: courseName ?? this.courseName,
      moduleType: moduleType ?? this.moduleType,
      description: description ?? this.description,
      activityUrl: activityUrl ?? this.activityUrl,
      deadline: deadline ?? this.deadline,
      localTargetDeadline: localTargetDeadline ?? this.localTargetDeadline,
      source: source ?? this.source,
      isGraded: isGraded ?? this.isGraded,
      gradeMax: gradeMax ?? this.gradeMax,
      gradeRaw: gradeRaw ?? this.gradeRaw,
      lmsStatus: lmsStatus ?? this.lmsStatus,
      lockReason: lockReason ?? this.lockReason,
      customReminderOffsets:
          customReminderOffsets ?? this.customReminderOffsets,
      isCompleted: isCompleted ?? this.isCompleted,
      isMuted: isMuted ?? this.isMuted,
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
    if (externalUid.present) {
      map['external_uid'] = Variable<String>(externalUid.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (cmid.present) {
      map['cmid'] = Variable<int>(cmid.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (courseName.present) {
      map['course_name'] = Variable<String>(courseName.value);
    }
    if (moduleType.present) {
      map['module_type'] = Variable<String>(moduleType.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (activityUrl.present) {
      map['activity_url'] = Variable<String>(activityUrl.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<DateTime>(deadline.value);
    }
    if (localTargetDeadline.present) {
      map['local_target_deadline'] = Variable<DateTime>(
        localTargetDeadline.value,
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (isGraded.present) {
      map['is_graded'] = Variable<bool>(isGraded.value);
    }
    if (gradeMax.present) {
      map['grade_max'] = Variable<double>(gradeMax.value);
    }
    if (gradeRaw.present) {
      map['grade_raw'] = Variable<double>(gradeRaw.value);
    }
    if (lmsStatus.present) {
      map['lms_status'] = Variable<String>(lmsStatus.value);
    }
    if (lockReason.present) {
      map['lock_reason'] = Variable<String>(lockReason.value);
    }
    if (customReminderOffsets.present) {
      map['custom_reminder_offsets'] = Variable<String>(
        customReminderOffsets.value,
      );
    }
    if (isCompleted.present) {
      map['is_completed'] = Variable<bool>(isCompleted.value);
    }
    if (isMuted.present) {
      map['is_muted'] = Variable<bool>(isMuted.value);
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
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('externalUid: $externalUid, ')
          ..write('courseId: $courseId, ')
          ..write('cmid: $cmid, ')
          ..write('title: $title, ')
          ..write('courseName: $courseName, ')
          ..write('moduleType: $moduleType, ')
          ..write('description: $description, ')
          ..write('activityUrl: $activityUrl, ')
          ..write('deadline: $deadline, ')
          ..write('localTargetDeadline: $localTargetDeadline, ')
          ..write('source: $source, ')
          ..write('isGraded: $isGraded, ')
          ..write('gradeMax: $gradeMax, ')
          ..write('gradeRaw: $gradeRaw, ')
          ..write('lmsStatus: $lmsStatus, ')
          ..write('lockReason: $lockReason, ')
          ..write('customReminderOffsets: $customReminderOffsets, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('isMuted: $isMuted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ReminderRulesTable extends ReminderRules
    with TableInfo<$ReminderRulesTable, ReminderRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderRulesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _offsetMinutesMeta = const VerificationMeta(
    'offsetMinutes',
  );
  @override
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
    'offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, offsetMinutes, label, isEnabled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
        _offsetMinutesMeta,
        offsetMinutes.isAcceptableOrUnknown(
          data['offset_minutes']!,
          _offsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetMinutesMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      offsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutes'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
    );
  }

  @override
  $ReminderRulesTable createAlias(String alias) {
    return $ReminderRulesTable(attachedDatabase, alias);
  }
}

class ReminderRule extends DataClass implements Insertable<ReminderRule> {
  final int id;
  final int offsetMinutes;
  final String label;
  final bool isEnabled;
  const ReminderRule({
    required this.id,
    required this.offsetMinutes,
    required this.label,
    required this.isEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['offset_minutes'] = Variable<int>(offsetMinutes);
    map['label'] = Variable<String>(label);
    map['is_enabled'] = Variable<bool>(isEnabled);
    return map;
  }

  ReminderRulesCompanion toCompanion(bool nullToAbsent) {
    return ReminderRulesCompanion(
      id: Value(id),
      offsetMinutes: Value(offsetMinutes),
      label: Value(label),
      isEnabled: Value(isEnabled),
    );
  }

  factory ReminderRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRule(
      id: serializer.fromJson<int>(json['id']),
      offsetMinutes: serializer.fromJson<int>(json['offsetMinutes']),
      label: serializer.fromJson<String>(json['label']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'offsetMinutes': serializer.toJson<int>(offsetMinutes),
      'label': serializer.toJson<String>(label),
      'isEnabled': serializer.toJson<bool>(isEnabled),
    };
  }

  ReminderRule copyWith({
    int? id,
    int? offsetMinutes,
    String? label,
    bool? isEnabled,
  }) => ReminderRule(
    id: id ?? this.id,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    label: label ?? this.label,
    isEnabled: isEnabled ?? this.isEnabled,
  );
  ReminderRule copyWithCompanion(ReminderRulesCompanion data) {
    return ReminderRule(
      id: data.id.present ? data.id.value : this.id,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
      label: data.label.present ? data.label.value : this.label,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRule(')
          ..write('id: $id, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('label: $label, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, offsetMinutes, label, isEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRule &&
          other.id == this.id &&
          other.offsetMinutes == this.offsetMinutes &&
          other.label == this.label &&
          other.isEnabled == this.isEnabled);
}

class ReminderRulesCompanion extends UpdateCompanion<ReminderRule> {
  final Value<int> id;
  final Value<int> offsetMinutes;
  final Value<String> label;
  final Value<bool> isEnabled;
  const ReminderRulesCompanion({
    this.id = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.label = const Value.absent(),
    this.isEnabled = const Value.absent(),
  });
  ReminderRulesCompanion.insert({
    this.id = const Value.absent(),
    required int offsetMinutes,
    required String label,
    this.isEnabled = const Value.absent(),
  }) : offsetMinutes = Value(offsetMinutes),
       label = Value(label);
  static Insertable<ReminderRule> custom({
    Expression<int>? id,
    Expression<int>? offsetMinutes,
    Expression<String>? label,
    Expression<bool>? isEnabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
      if (label != null) 'label': label,
      if (isEnabled != null) 'is_enabled': isEnabled,
    });
  }

  ReminderRulesCompanion copyWith({
    Value<int>? id,
    Value<int>? offsetMinutes,
    Value<String>? label,
    Value<bool>? isEnabled,
  }) {
    return ReminderRulesCompanion(
      id: id ?? this.id,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRulesCompanion(')
          ..write('id: $id, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('label: $label, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }
}

class $ScheduledNotificationsTable extends ScheduledNotifications
    with TableInfo<$ScheduledNotificationsTable, ScheduledNotification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledNotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _notificationIdMeta = const VerificationMeta(
    'notificationId',
  );
  @override
  late final GeneratedColumn<int> notificationId = GeneratedColumn<int>(
    'notification_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<int> taskId = GeneratedColumn<int>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tasks (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scheduledTimeMeta = const VerificationMeta(
    'scheduledTime',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledTime =
      GeneratedColumn<DateTime>(
        'scheduled_time',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _offsetMinutesMeta = const VerificationMeta(
    'offsetMinutes',
  );
  @override
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
    'offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    notificationId,
    taskId,
    scheduledTime,
    offsetMinutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledNotification> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('notification_id')) {
      context.handle(
        _notificationIdMeta,
        notificationId.isAcceptableOrUnknown(
          data['notification_id']!,
          _notificationIdMeta,
        ),
      );
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('scheduled_time')) {
      context.handle(
        _scheduledTimeMeta,
        scheduledTime.isAcceptableOrUnknown(
          data['scheduled_time']!,
          _scheduledTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledTimeMeta);
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
        _offsetMinutesMeta,
        offsetMinutes.isAcceptableOrUnknown(
          data['offset_minutes']!,
          _offsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetMinutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {notificationId};
  @override
  ScheduledNotification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledNotification(
      notificationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notification_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}task_id'],
      )!,
      scheduledTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_time'],
      )!,
      offsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutes'],
      )!,
    );
  }

  @override
  $ScheduledNotificationsTable createAlias(String alias) {
    return $ScheduledNotificationsTable(attachedDatabase, alias);
  }
}

class ScheduledNotification extends DataClass
    implements Insertable<ScheduledNotification> {
  final int notificationId;
  final int taskId;
  final DateTime scheduledTime;
  final int offsetMinutes;
  const ScheduledNotification({
    required this.notificationId,
    required this.taskId,
    required this.scheduledTime,
    required this.offsetMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['notification_id'] = Variable<int>(notificationId);
    map['task_id'] = Variable<int>(taskId);
    map['scheduled_time'] = Variable<DateTime>(scheduledTime);
    map['offset_minutes'] = Variable<int>(offsetMinutes);
    return map;
  }

  ScheduledNotificationsCompanion toCompanion(bool nullToAbsent) {
    return ScheduledNotificationsCompanion(
      notificationId: Value(notificationId),
      taskId: Value(taskId),
      scheduledTime: Value(scheduledTime),
      offsetMinutes: Value(offsetMinutes),
    );
  }

  factory ScheduledNotification.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledNotification(
      notificationId: serializer.fromJson<int>(json['notificationId']),
      taskId: serializer.fromJson<int>(json['taskId']),
      scheduledTime: serializer.fromJson<DateTime>(json['scheduledTime']),
      offsetMinutes: serializer.fromJson<int>(json['offsetMinutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'notificationId': serializer.toJson<int>(notificationId),
      'taskId': serializer.toJson<int>(taskId),
      'scheduledTime': serializer.toJson<DateTime>(scheduledTime),
      'offsetMinutes': serializer.toJson<int>(offsetMinutes),
    };
  }

  ScheduledNotification copyWith({
    int? notificationId,
    int? taskId,
    DateTime? scheduledTime,
    int? offsetMinutes,
  }) => ScheduledNotification(
    notificationId: notificationId ?? this.notificationId,
    taskId: taskId ?? this.taskId,
    scheduledTime: scheduledTime ?? this.scheduledTime,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
  );
  ScheduledNotification copyWithCompanion(
    ScheduledNotificationsCompanion data,
  ) {
    return ScheduledNotification(
      notificationId: data.notificationId.present
          ? data.notificationId.value
          : this.notificationId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      scheduledTime: data.scheduledTime.present
          ? data.scheduledTime.value
          : this.scheduledTime,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledNotification(')
          ..write('notificationId: $notificationId, ')
          ..write('taskId: $taskId, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('offsetMinutes: $offsetMinutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(notificationId, taskId, scheduledTime, offsetMinutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledNotification &&
          other.notificationId == this.notificationId &&
          other.taskId == this.taskId &&
          other.scheduledTime == this.scheduledTime &&
          other.offsetMinutes == this.offsetMinutes);
}

class ScheduledNotificationsCompanion
    extends UpdateCompanion<ScheduledNotification> {
  final Value<int> notificationId;
  final Value<int> taskId;
  final Value<DateTime> scheduledTime;
  final Value<int> offsetMinutes;
  const ScheduledNotificationsCompanion({
    this.notificationId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
  });
  ScheduledNotificationsCompanion.insert({
    this.notificationId = const Value.absent(),
    required int taskId,
    required DateTime scheduledTime,
    required int offsetMinutes,
  }) : taskId = Value(taskId),
       scheduledTime = Value(scheduledTime),
       offsetMinutes = Value(offsetMinutes);
  static Insertable<ScheduledNotification> custom({
    Expression<int>? notificationId,
    Expression<int>? taskId,
    Expression<DateTime>? scheduledTime,
    Expression<int>? offsetMinutes,
  }) {
    return RawValuesInsertable({
      if (notificationId != null) 'notification_id': notificationId,
      if (taskId != null) 'task_id': taskId,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
    });
  }

  ScheduledNotificationsCompanion copyWith({
    Value<int>? notificationId,
    Value<int>? taskId,
    Value<DateTime>? scheduledTime,
    Value<int>? offsetMinutes,
  }) {
    return ScheduledNotificationsCompanion(
      notificationId: notificationId ?? this.notificationId,
      taskId: taskId ?? this.taskId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (notificationId.present) {
      map['notification_id'] = Variable<int>(notificationId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<int>(taskId.value);
    }
    if (scheduledTime.present) {
      map['scheduled_time'] = Variable<DateTime>(scheduledTime.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledNotificationsCompanion(')
          ..write('notificationId: $notificationId, ')
          ..write('taskId: $taskId, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('offsetMinutes: $offsetMinutes')
          ..write(')'))
        .toString();
  }
}

class $SyncLogsTable extends SyncLogs with TableInfo<$SyncLogsTable, SyncLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tasksFoundMeta = const VerificationMeta(
    'tasksFound',
  );
  @override
  late final GeneratedColumn<int> tasksFound = GeneratedColumn<int>(
    'tasks_found',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncedAt,
    status,
    tasksFound,
    errorMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('tasks_found')) {
      context.handle(
        _tasksFoundMeta,
        tasksFound.isAcceptableOrUnknown(data['tasks_found']!, _tasksFoundMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      tasksFound: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tasks_found'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
    );
  }

  @override
  $SyncLogsTable createAlias(String alias) {
    return $SyncLogsTable(attachedDatabase, alias);
  }
}

class SyncLog extends DataClass implements Insertable<SyncLog> {
  final int id;
  final DateTime syncedAt;
  final String status;
  final int tasksFound;
  final String? errorMessage;
  const SyncLog({
    required this.id,
    required this.syncedAt,
    required this.status,
    required this.tasksFound,
    this.errorMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    map['status'] = Variable<String>(status);
    map['tasks_found'] = Variable<int>(tasksFound);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    return map;
  }

  SyncLogsCompanion toCompanion(bool nullToAbsent) {
    return SyncLogsCompanion(
      id: Value(id),
      syncedAt: Value(syncedAt),
      status: Value(status),
      tasksFound: Value(tasksFound),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
    );
  }

  factory SyncLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncLog(
      id: serializer.fromJson<int>(json['id']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
      status: serializer.fromJson<String>(json['status']),
      tasksFound: serializer.fromJson<int>(json['tasksFound']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
      'status': serializer.toJson<String>(status),
      'tasksFound': serializer.toJson<int>(tasksFound),
      'errorMessage': serializer.toJson<String?>(errorMessage),
    };
  }

  SyncLog copyWith({
    int? id,
    DateTime? syncedAt,
    String? status,
    int? tasksFound,
    Value<String?> errorMessage = const Value.absent(),
  }) => SyncLog(
    id: id ?? this.id,
    syncedAt: syncedAt ?? this.syncedAt,
    status: status ?? this.status,
    tasksFound: tasksFound ?? this.tasksFound,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
  );
  SyncLog copyWithCompanion(SyncLogsCompanion data) {
    return SyncLog(
      id: data.id.present ? data.id.value : this.id,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      status: data.status.present ? data.status.value : this.status,
      tasksFound: data.tasksFound.present
          ? data.tasksFound.value
          : this.tasksFound,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncLog(')
          ..write('id: $id, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('status: $status, ')
          ..write('tasksFound: $tasksFound, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, syncedAt, status, tasksFound, errorMessage);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncLog &&
          other.id == this.id &&
          other.syncedAt == this.syncedAt &&
          other.status == this.status &&
          other.tasksFound == this.tasksFound &&
          other.errorMessage == this.errorMessage);
}

class SyncLogsCompanion extends UpdateCompanion<SyncLog> {
  final Value<int> id;
  final Value<DateTime> syncedAt;
  final Value<String> status;
  final Value<int> tasksFound;
  final Value<String?> errorMessage;
  const SyncLogsCompanion({
    this.id = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.tasksFound = const Value.absent(),
    this.errorMessage = const Value.absent(),
  });
  SyncLogsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime syncedAt,
    required String status,
    this.tasksFound = const Value.absent(),
    this.errorMessage = const Value.absent(),
  }) : syncedAt = Value(syncedAt),
       status = Value(status);
  static Insertable<SyncLog> custom({
    Expression<int>? id,
    Expression<DateTime>? syncedAt,
    Expression<String>? status,
    Expression<int>? tasksFound,
    Expression<String>? errorMessage,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (status != null) 'status': status,
      if (tasksFound != null) 'tasks_found': tasksFound,
      if (errorMessage != null) 'error_message': errorMessage,
    });
  }

  SyncLogsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? syncedAt,
    Value<String>? status,
    Value<int>? tasksFound,
    Value<String?>? errorMessage,
  }) {
    return SyncLogsCompanion(
      id: id ?? this.id,
      syncedAt: syncedAt ?? this.syncedAt,
      status: status ?? this.status,
      tasksFound: tasksFound ?? this.tasksFound,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (tasksFound.present) {
      map['tasks_found'] = Variable<int>(tasksFound.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogsCompanion(')
          ..write('id: $id, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('status: $status, ')
          ..write('tasksFound: $tasksFound, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CoursesTable courses = $CoursesTable(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $ReminderRulesTable reminderRules = $ReminderRulesTable(this);
  late final $ScheduledNotificationsTable scheduledNotifications =
      $ScheduledNotificationsTable(this);
  late final $SyncLogsTable syncLogs = $SyncLogsTable(this);
  late final CourseDao courseDao = CourseDao(this as AppDatabase);
  late final TaskDao taskDao = TaskDao(this as AppDatabase);
  late final ReminderDao reminderDao = ReminderDao(this as AppDatabase);
  late final SyncLogDao syncLogDao = SyncLogDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    courses,
    tasks,
    reminderRules,
    scheduledNotifications,
    syncLogs,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scheduled_notifications', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$CoursesTableCreateCompanionBuilder = CoursesCompanion Function({
  Value<int> courseId,
  required String fullname,
  required String shortname,
  Value<DateTime?> endDate,
  Value<bool> isHidden,
  required DateTime updatedAt,
});
typedef $$CoursesTableUpdateCompanionBuilder = CoursesCompanion Function({
  Value<int> courseId,
  Value<String> fullname,
  Value<String> shortname,
  Value<DateTime?> endDate,
  Value<bool> isHidden,
  Value<DateTime> updatedAt,
});

class $$CoursesTableFilterComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get courseId => $composableBuilder(
    column: $table.courseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullname => $composableBuilder(
    column: $table.fullname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shortname => $composableBuilder(
    column: $table.shortname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CoursesTableOrderingComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get courseId => $composableBuilder(
    column: $table.courseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullname => $composableBuilder(
    column: $table.fullname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shortname => $composableBuilder(
    column: $table.shortname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoursesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get courseId =>
      $composableBuilder(column: $table.courseId, builder: (column) => column);

  GeneratedColumn<String> get fullname =>
      $composableBuilder(column: $table.fullname, builder: (column) => column);

  GeneratedColumn<String> get shortname =>
      $composableBuilder(column: $table.shortname, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CoursesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoursesTable,
          Course,
          $$CoursesTableFilterComposer,
          $$CoursesTableOrderingComposer,
          $$CoursesTableAnnotationComposer,
          $$CoursesTableCreateCompanionBuilder,
          $$CoursesTableUpdateCompanionBuilder,
          (Course, BaseReferences<_$AppDatabase, $CoursesTable, Course>),
          Course,
          PrefetchHooks Function()
        > {
  $$CoursesTableTableManager(_$AppDatabase db, $CoursesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoursesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoursesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoursesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> courseId = const Value.absent(),
                Value<String> fullname = const Value.absent(),
                Value<String> shortname = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CoursesCompanion(
                courseId: courseId,
                fullname: fullname,
                shortname: shortname,
                endDate: endDate,
                isHidden: isHidden,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> courseId = const Value.absent(),
                required String fullname,
                required String shortname,
                Value<DateTime?> endDate = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                required DateTime updatedAt,
              }) => CoursesCompanion.insert(
                courseId: courseId,
                fullname: fullname,
                shortname: shortname,
                endDate: endDate,
                isHidden: isHidden,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoursesTable, Course>(table),
                  BaseReferences<_$AppDatabase, $CoursesTable, Course>(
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

typedef $$CoursesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoursesTable,
      Course,
      $$CoursesTableFilterComposer,
      $$CoursesTableOrderingComposer,
      $$CoursesTableAnnotationComposer,
      $$CoursesTableCreateCompanionBuilder,
      $$CoursesTableUpdateCompanionBuilder,
      (Course, BaseReferences<_$AppDatabase, $CoursesTable, Course>),
      Course,
      PrefetchHooks Function()
    >;
typedef $$TasksTableCreateCompanionBuilder = TasksCompanion Function({
  Value<int> id,
  Value<String?> externalUid,
  Value<int?> courseId,
  Value<int?> cmid,
  required String title,
  required String courseName,
  required String moduleType,
  Value<String?> description,
  Value<String?> activityUrl,
  Value<DateTime?> deadline,
  Value<DateTime?> localTargetDeadline,
  required String source,
  Value<bool> isGraded,
  Value<double?> gradeMax,
  Value<double?> gradeRaw,
  Value<String?> lmsStatus,
  Value<String?> lockReason,
  Value<String?> customReminderOffsets,
  Value<bool> isCompleted,
  Value<bool> isMuted,
  required DateTime createdAt,
  required DateTime updatedAt,
});
typedef $$TasksTableUpdateCompanionBuilder = TasksCompanion Function({
  Value<int> id,
  Value<String?> externalUid,
  Value<int?> courseId,
  Value<int?> cmid,
  Value<String> title,
  Value<String> courseName,
  Value<String> moduleType,
  Value<String?> description,
  Value<String?> activityUrl,
  Value<DateTime?> deadline,
  Value<DateTime?> localTargetDeadline,
  Value<String> source,
  Value<bool> isGraded,
  Value<double?> gradeMax,
  Value<double?> gradeRaw,
  Value<String?> lmsStatus,
  Value<String?> lockReason,
  Value<String?> customReminderOffsets,
  Value<bool> isCompleted,
  Value<bool> isMuted,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$TasksTableReferences
    extends BaseReferences<_$AppDatabase, $TasksTable, Task> {
  $$TasksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    $ScheduledNotificationsTable,
    List<ScheduledNotification>
  >
  _scheduledNotificationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.scheduledNotifications,
        aliasName: 'tasks__id__scheduled_notifications__task_id',
      );

  $$ScheduledNotificationsTableProcessedTableManager
  get scheduledNotificationsRefs {
    final manager = $$ScheduledNotificationsTableTableManager(
      $_db,
      $_db.scheduledNotifications,
    ).filter((f) => f.taskId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _scheduledNotificationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TasksTableFilterComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableFilterComposer({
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

  ColumnFilters<String> get externalUid => $composableBuilder(
    column: $table.externalUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get courseId => $composableBuilder(
    column: $table.courseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cmid => $composableBuilder(
    column: $table.cmid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moduleType => $composableBuilder(
    column: $table.moduleType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityUrl => $composableBuilder(
    column: $table.activityUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get localTargetDeadline => $composableBuilder(
    column: $table.localTargetDeadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isGraded => $composableBuilder(
    column: $table.isGraded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get gradeMax => $composableBuilder(
    column: $table.gradeMax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get gradeRaw => $composableBuilder(
    column: $table.gradeRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lmsStatus => $composableBuilder(
    column: $table.lmsStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockReason => $composableBuilder(
    column: $table.lockReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customReminderOffsets => $composableBuilder(
    column: $table.customReminderOffsets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMuted => $composableBuilder(
    column: $table.isMuted,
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

  Expression<bool> scheduledNotificationsRefs(
    Expression<bool> Function($$ScheduledNotificationsTableFilterComposer f) f,
  ) {
    final $$ScheduledNotificationsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.scheduledNotifications,
          getReferencedColumn: (t) => t.taskId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ScheduledNotificationsTableFilterComposer(
                $db: $db,
                $table: $db.scheduledNotifications,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TasksTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableOrderingComposer({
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

  ColumnOrderings<String> get externalUid => $composableBuilder(
    column: $table.externalUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get courseId => $composableBuilder(
    column: $table.courseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cmid => $composableBuilder(
    column: $table.cmid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moduleType => $composableBuilder(
    column: $table.moduleType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityUrl => $composableBuilder(
    column: $table.activityUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get localTargetDeadline => $composableBuilder(
    column: $table.localTargetDeadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isGraded => $composableBuilder(
    column: $table.isGraded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get gradeMax => $composableBuilder(
    column: $table.gradeMax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get gradeRaw => $composableBuilder(
    column: $table.gradeRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lmsStatus => $composableBuilder(
    column: $table.lmsStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockReason => $composableBuilder(
    column: $table.lockReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customReminderOffsets => $composableBuilder(
    column: $table.customReminderOffsets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMuted => $composableBuilder(
    column: $table.isMuted,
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

class $$TasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get externalUid => $composableBuilder(
    column: $table.externalUid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get courseId =>
      $composableBuilder(column: $table.courseId, builder: (column) => column);

  GeneratedColumn<int> get cmid =>
      $composableBuilder(column: $table.cmid, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get moduleType => $composableBuilder(
    column: $table.moduleType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activityUrl => $composableBuilder(
    column: $table.activityUrl,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<DateTime> get localTargetDeadline => $composableBuilder(
    column: $table.localTargetDeadline,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get isGraded =>
      $composableBuilder(column: $table.isGraded, builder: (column) => column);

  GeneratedColumn<double> get gradeMax =>
      $composableBuilder(column: $table.gradeMax, builder: (column) => column);

  GeneratedColumn<double> get gradeRaw =>
      $composableBuilder(column: $table.gradeRaw, builder: (column) => column);

  GeneratedColumn<String> get lmsStatus =>
      $composableBuilder(column: $table.lmsStatus, builder: (column) => column);

  GeneratedColumn<String> get lockReason => $composableBuilder(
    column: $table.lockReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customReminderOffsets => $composableBuilder(
    column: $table.customReminderOffsets,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMuted =>
      $composableBuilder(column: $table.isMuted, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> scheduledNotificationsRefs<T extends Object>(
    Expression<T> Function($$ScheduledNotificationsTableAnnotationComposer a) f,
  ) {
    final $$ScheduledNotificationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.scheduledNotifications,
          getReferencedColumn: (t) => t.taskId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ScheduledNotificationsTableAnnotationComposer(
                $db: $db,
                $table: $db.scheduledNotifications,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTable,
          Task,
          $$TasksTableFilterComposer,
          $$TasksTableOrderingComposer,
          $$TasksTableAnnotationComposer,
          $$TasksTableCreateCompanionBuilder,
          $$TasksTableUpdateCompanionBuilder,
          (Task, $$TasksTableReferences),
          Task,
          PrefetchHooks Function({bool scheduledNotificationsRefs})
        > {
  $$TasksTableTableManager(_$AppDatabase db, $TasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> externalUid = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                Value<int?> cmid = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> courseName = const Value.absent(),
                Value<String> moduleType = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> activityUrl = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<DateTime?> localTargetDeadline = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool> isGraded = const Value.absent(),
                Value<double?> gradeMax = const Value.absent(),
                Value<double?> gradeRaw = const Value.absent(),
                Value<String?> lmsStatus = const Value.absent(),
                Value<String?> lockReason = const Value.absent(),
                Value<String?> customReminderOffsets = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<bool> isMuted = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                externalUid: externalUid,
                courseId: courseId,
                cmid: cmid,
                title: title,
                courseName: courseName,
                moduleType: moduleType,
                description: description,
                activityUrl: activityUrl,
                deadline: deadline,
                localTargetDeadline: localTargetDeadline,
                source: source,
                isGraded: isGraded,
                gradeMax: gradeMax,
                gradeRaw: gradeRaw,
                lmsStatus: lmsStatus,
                lockReason: lockReason,
                customReminderOffsets: customReminderOffsets,
                isCompleted: isCompleted,
                isMuted: isMuted,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> externalUid = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                Value<int?> cmid = const Value.absent(),
                required String title,
                required String courseName,
                required String moduleType,
                Value<String?> description = const Value.absent(),
                Value<String?> activityUrl = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<DateTime?> localTargetDeadline = const Value.absent(),
                required String source,
                Value<bool> isGraded = const Value.absent(),
                Value<double?> gradeMax = const Value.absent(),
                Value<double?> gradeRaw = const Value.absent(),
                Value<String?> lmsStatus = const Value.absent(),
                Value<String?> lockReason = const Value.absent(),
                Value<String?> customReminderOffsets = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<bool> isMuted = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => TasksCompanion.insert(
                id: id,
                externalUid: externalUid,
                courseId: courseId,
                cmid: cmid,
                title: title,
                courseName: courseName,
                moduleType: moduleType,
                description: description,
                activityUrl: activityUrl,
                deadline: deadline,
                localTargetDeadline: localTargetDeadline,
                source: source,
                isGraded: isGraded,
                gradeMax: gradeMax,
                gradeRaw: gradeRaw,
                lmsStatus: lmsStatus,
                lockReason: lockReason,
                customReminderOffsets: customReminderOffsets,
                isCompleted: isCompleted,
                isMuted: isMuted,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TasksTable, Task>(table),
                  $$TasksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scheduledNotificationsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (scheduledNotificationsRefs) db.scheduledNotifications,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (scheduledNotificationsRefs)
                    await $_getPrefetchedDataByColumns<
                      Task,
                      $TasksTable,
                      ScheduledNotification,
                      $ScheduledNotificationsTable
                    >(
                      currentTable: table,
                      referencedTable: $$TasksTableReferences
                          ._scheduledNotificationsRefsTable(db),
                      managerFromTypedResult: (p0) => $$TasksTableReferences(
                        db,
                        table,
                        p0,
                      ).scheduledNotificationsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'task_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTable,
      Task,
      $$TasksTableFilterComposer,
      $$TasksTableOrderingComposer,
      $$TasksTableAnnotationComposer,
      $$TasksTableCreateCompanionBuilder,
      $$TasksTableUpdateCompanionBuilder,
      (Task, $$TasksTableReferences),
      Task,
      PrefetchHooks Function({bool scheduledNotificationsRefs})
    >;
typedef $$ReminderRulesTableCreateCompanionBuilder =
    ReminderRulesCompanion Function({
      Value<int> id,
      required int offsetMinutes,
      required String label,
      Value<bool> isEnabled,
    });
typedef $$ReminderRulesTableUpdateCompanionBuilder =
    ReminderRulesCompanion Function({
      Value<int> id,
      Value<int> offsetMinutes,
      Value<String> label,
      Value<bool> isEnabled,
    });

class $$ReminderRulesTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableFilterComposer({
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

  ColumnFilters<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableOrderingComposer({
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

  ColumnOrderings<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);
}

class $$ReminderRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderRulesTable,
          ReminderRule,
          $$ReminderRulesTableFilterComposer,
          $$ReminderRulesTableOrderingComposer,
          $$ReminderRulesTableAnnotationComposer,
          $$ReminderRulesTableCreateCompanionBuilder,
          $$ReminderRulesTableUpdateCompanionBuilder,
          (
            ReminderRule,
            BaseReferences<_$AppDatabase, $ReminderRulesTable, ReminderRule>,
          ),
          ReminderRule,
          PrefetchHooks Function()
        > {
  $$ReminderRulesTableTableManager(_$AppDatabase db, $ReminderRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> offsetMinutes = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
              }) => ReminderRulesCompanion(
                id: id,
                offsetMinutes: offsetMinutes,
                label: label,
                isEnabled: isEnabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int offsetMinutes,
                required String label,
                Value<bool> isEnabled = const Value.absent(),
              }) => ReminderRulesCompanion.insert(
                id: id,
                offsetMinutes: offsetMinutes,
                label: label,
                isEnabled: isEnabled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReminderRulesTable, ReminderRule>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ReminderRulesTable,
                    ReminderRule
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderRulesTable,
      ReminderRule,
      $$ReminderRulesTableFilterComposer,
      $$ReminderRulesTableOrderingComposer,
      $$ReminderRulesTableAnnotationComposer,
      $$ReminderRulesTableCreateCompanionBuilder,
      $$ReminderRulesTableUpdateCompanionBuilder,
      (
        ReminderRule,
        BaseReferences<_$AppDatabase, $ReminderRulesTable, ReminderRule>,
      ),
      ReminderRule,
      PrefetchHooks Function()
    >;
typedef $$ScheduledNotificationsTableCreateCompanionBuilder =
    ScheduledNotificationsCompanion Function({
      Value<int> notificationId,
      required int taskId,
      required DateTime scheduledTime,
      required int offsetMinutes,
    });
typedef $$ScheduledNotificationsTableUpdateCompanionBuilder =
    ScheduledNotificationsCompanion Function({
      Value<int> notificationId,
      Value<int> taskId,
      Value<DateTime> scheduledTime,
      Value<int> offsetMinutes,
    });

final class $$ScheduledNotificationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ScheduledNotificationsTable,
          ScheduledNotification
        > {
  $$ScheduledNotificationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TasksTable _taskIdTable(_$AppDatabase db) =>
      db.tasks.createAlias('scheduled_notifications__task_id__tasks__id');

  $$TasksTableProcessedTableManager get taskId {
    final $_column = $_itemColumn<int>('task_id')!;

    final manager = $$TasksTableTableManager(
      $_db,
      $_db.tasks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScheduledNotificationsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduledNotificationsTable> {
  $$ScheduledNotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  $$TasksTableFilterComposer get taskId {
    final $$TasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledNotificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduledNotificationsTable> {
  $$ScheduledNotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  $$TasksTableOrderingComposer get taskId {
    final $$TasksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableOrderingComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledNotificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduledNotificationsTable> {
  $$ScheduledNotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => column,
  );

  $$TasksTableAnnotationComposer get taskId {
    final $$TasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledNotificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledNotificationsTable,
          ScheduledNotification,
          $$ScheduledNotificationsTableFilterComposer,
          $$ScheduledNotificationsTableOrderingComposer,
          $$ScheduledNotificationsTableAnnotationComposer,
          $$ScheduledNotificationsTableCreateCompanionBuilder,
          $$ScheduledNotificationsTableUpdateCompanionBuilder,
          (ScheduledNotification, $$ScheduledNotificationsTableReferences),
          ScheduledNotification,
          PrefetchHooks Function({bool taskId})
        > {
  $$ScheduledNotificationsTableTableManager(
    _$AppDatabase db,
    $ScheduledNotificationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledNotificationsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ScheduledNotificationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ScheduledNotificationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> notificationId = const Value.absent(),
                Value<int> taskId = const Value.absent(),
                Value<DateTime> scheduledTime = const Value.absent(),
                Value<int> offsetMinutes = const Value.absent(),
              }) => ScheduledNotificationsCompanion(
                notificationId: notificationId,
                taskId: taskId,
                scheduledTime: scheduledTime,
                offsetMinutes: offsetMinutes,
              ),
          createCompanionCallback:
              ({
                Value<int> notificationId = const Value.absent(),
                required int taskId,
                required DateTime scheduledTime,
                required int offsetMinutes,
              }) => ScheduledNotificationsCompanion.insert(
                notificationId: notificationId,
                taskId: taskId,
                scheduledTime: scheduledTime,
                offsetMinutes: offsetMinutes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ScheduledNotificationsTable,
                    ScheduledNotification
                  >(table),
                  $$ScheduledNotificationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({taskId = false}) {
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
                    if (taskId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.taskId,
                        referencedTable: $$ScheduledNotificationsTableReferences
                            ._taskIdTable(db),
                        referencedColumn:
                            $$ScheduledNotificationsTableReferences
                                ._taskIdTable(db)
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

typedef $$ScheduledNotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledNotificationsTable,
      ScheduledNotification,
      $$ScheduledNotificationsTableFilterComposer,
      $$ScheduledNotificationsTableOrderingComposer,
      $$ScheduledNotificationsTableAnnotationComposer,
      $$ScheduledNotificationsTableCreateCompanionBuilder,
      $$ScheduledNotificationsTableUpdateCompanionBuilder,
      (ScheduledNotification, $$ScheduledNotificationsTableReferences),
      ScheduledNotification,
      PrefetchHooks Function({bool taskId})
    >;
typedef $$SyncLogsTableCreateCompanionBuilder = SyncLogsCompanion Function({
  Value<int> id,
  required DateTime syncedAt,
  required String status,
  Value<int> tasksFound,
  Value<String?> errorMessage,
});
typedef $$SyncLogsTableUpdateCompanionBuilder = SyncLogsCompanion Function({
  Value<int> id,
  Value<DateTime> syncedAt,
  Value<String> status,
  Value<int> tasksFound,
  Value<String?> errorMessage,
});

class $$SyncLogsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncLogsTable> {
  $$SyncLogsTableFilterComposer({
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

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tasksFound => $composableBuilder(
    column: $table.tasksFound,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncLogsTable> {
  $$SyncLogsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tasksFound => $composableBuilder(
    column: $table.tasksFound,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncLogsTable> {
  $$SyncLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get tasksFound => $composableBuilder(
    column: $table.tasksFound,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );
}

class $$SyncLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncLogsTable,
          SyncLog,
          $$SyncLogsTableFilterComposer,
          $$SyncLogsTableOrderingComposer,
          $$SyncLogsTableAnnotationComposer,
          $$SyncLogsTableCreateCompanionBuilder,
          $$SyncLogsTableUpdateCompanionBuilder,
          (SyncLog, BaseReferences<_$AppDatabase, $SyncLogsTable, SyncLog>),
          SyncLog,
          PrefetchHooks Function()
        > {
  $$SyncLogsTableTableManager(_$AppDatabase db, $SyncLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> tasksFound = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
              }) => SyncLogsCompanion(
                id: id,
                syncedAt: syncedAt,
                status: status,
                tasksFound: tasksFound,
                errorMessage: errorMessage,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime syncedAt,
                required String status,
                Value<int> tasksFound = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
              }) => SyncLogsCompanion.insert(
                id: id,
                syncedAt: syncedAt,
                status: status,
                tasksFound: tasksFound,
                errorMessage: errorMessage,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncLogsTable, SyncLog>(table),
                  BaseReferences<_$AppDatabase, $SyncLogsTable, SyncLog>(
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

typedef $$SyncLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncLogsTable,
      SyncLog,
      $$SyncLogsTableFilterComposer,
      $$SyncLogsTableOrderingComposer,
      $$SyncLogsTableAnnotationComposer,
      $$SyncLogsTableCreateCompanionBuilder,
      $$SyncLogsTableUpdateCompanionBuilder,
      (SyncLog, BaseReferences<_$AppDatabase, $SyncLogsTable, SyncLog>),
      SyncLog,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CoursesTableTableManager get courses =>
      $$CoursesTableTableManager(_db, _db.courses);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db, _db.tasks);
  $$ReminderRulesTableTableManager get reminderRules =>
      $$ReminderRulesTableTableManager(_db, _db.reminderRules);
  $$ScheduledNotificationsTableTableManager get scheduledNotifications =>
      $$ScheduledNotificationsTableTableManager(
        _db,
        _db.scheduledNotifications,
      );
  $$SyncLogsTableTableManager get syncLogs =>
      $$SyncLogsTableTableManager(_db, _db.syncLogs);
}
