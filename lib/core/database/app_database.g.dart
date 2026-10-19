// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RunSessionRecordsTable extends RunSessionRecords
    with TableInfo<$RunSessionRecordsTable, RunSessionRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RunSessionRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _sessionDateMeta =
      const VerificationMeta('sessionDate');
  @override
  late final GeneratedColumn<DateTime> sessionDate = GeneratedColumn<DateTime>(
      'session_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _durationSecondsMeta =
      const VerificationMeta('durationSeconds');
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
      'duration_seconds', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _preMoodMeta =
      const VerificationMeta('preMood');
  @override
  late final GeneratedColumn<String> preMood = GeneratedColumn<String>(
      'pre_mood', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _postMoodMeta =
      const VerificationMeta('postMood');
  @override
  late final GeneratedColumn<String> postMood = GeneratedColumn<String>(
      'post_mood', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _resonanceSpmMeta =
      const VerificationMeta('resonanceSpm');
  @override
  late final GeneratedColumn<double> resonanceSpm = GeneratedColumn<double>(
      'resonance_spm', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _flowPercentageMeta =
      const VerificationMeta('flowPercentage');
  @override
  late final GeneratedColumn<double> flowPercentage = GeneratedColumn<double>(
      'flow_percentage', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _soundscapeThemeIdMeta =
      const VerificationMeta('soundscapeThemeId');
  @override
  late final GeneratedColumn<String> soundscapeThemeId =
      GeneratedColumn<String>('soundscape_theme_id', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _soundscapeStageMeta =
      const VerificationMeta('soundscapeStage');
  @override
  late final GeneratedColumn<int> soundscapeStage = GeneratedColumn<int>(
      'soundscape_stage', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _mixBalanceMeta =
      const VerificationMeta('mixBalance');
  @override
  late final GeneratedColumn<double> mixBalance = GeneratedColumn<double>(
      'mix_balance', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _hasGpsRouteMeta =
      const VerificationMeta('hasGpsRoute');
  @override
  late final GeneratedColumn<bool> hasGpsRoute = GeneratedColumn<bool>(
      'has_gps_route', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("has_gps_route" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _highlightSnippetDurationSecMeta =
      const VerificationMeta('highlightSnippetDurationSec');
  @override
  late final GeneratedColumn<int> highlightSnippetDurationSec =
      GeneratedColumn<int>('highlight_snippet_duration_sec', aliasedName, false,
          type: DriftSqlType.int,
          requiredDuringInsert: false,
          defaultValue: const Constant(15));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sessionDate,
        durationSeconds,
        preMood,
        postMood,
        resonanceSpm,
        flowPercentage,
        soundscapeThemeId,
        soundscapeStage,
        mixBalance,
        hasGpsRoute,
        note,
        highlightSnippetDurationSec,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'run_session_records';
  @override
  VerificationContext validateIntegrity(Insertable<RunSessionRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_date')) {
      context.handle(
          _sessionDateMeta,
          sessionDate.isAcceptableOrUnknown(
              data['session_date']!, _sessionDateMeta));
    } else if (isInserting) {
      context.missing(_sessionDateMeta);
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
          _durationSecondsMeta,
          durationSeconds.isAcceptableOrUnknown(
              data['duration_seconds']!, _durationSecondsMeta));
    } else if (isInserting) {
      context.missing(_durationSecondsMeta);
    }
    if (data.containsKey('pre_mood')) {
      context.handle(_preMoodMeta,
          preMood.isAcceptableOrUnknown(data['pre_mood']!, _preMoodMeta));
    } else if (isInserting) {
      context.missing(_preMoodMeta);
    }
    if (data.containsKey('post_mood')) {
      context.handle(_postMoodMeta,
          postMood.isAcceptableOrUnknown(data['post_mood']!, _postMoodMeta));
    } else if (isInserting) {
      context.missing(_postMoodMeta);
    }
    if (data.containsKey('resonance_spm')) {
      context.handle(
          _resonanceSpmMeta,
          resonanceSpm.isAcceptableOrUnknown(
              data['resonance_spm']!, _resonanceSpmMeta));
    } else if (isInserting) {
      context.missing(_resonanceSpmMeta);
    }
    if (data.containsKey('flow_percentage')) {
      context.handle(
          _flowPercentageMeta,
          flowPercentage.isAcceptableOrUnknown(
              data['flow_percentage']!, _flowPercentageMeta));
    } else if (isInserting) {
      context.missing(_flowPercentageMeta);
    }
    if (data.containsKey('soundscape_theme_id')) {
      context.handle(
          _soundscapeThemeIdMeta,
          soundscapeThemeId.isAcceptableOrUnknown(
              data['soundscape_theme_id']!, _soundscapeThemeIdMeta));
    } else if (isInserting) {
      context.missing(_soundscapeThemeIdMeta);
    }
    if (data.containsKey('soundscape_stage')) {
      context.handle(
          _soundscapeStageMeta,
          soundscapeStage.isAcceptableOrUnknown(
              data['soundscape_stage']!, _soundscapeStageMeta));
    } else if (isInserting) {
      context.missing(_soundscapeStageMeta);
    }
    if (data.containsKey('mix_balance')) {
      context.handle(
          _mixBalanceMeta,
          mixBalance.isAcceptableOrUnknown(
              data['mix_balance']!, _mixBalanceMeta));
    }
    if (data.containsKey('has_gps_route')) {
      context.handle(
          _hasGpsRouteMeta,
          hasGpsRoute.isAcceptableOrUnknown(
              data['has_gps_route']!, _hasGpsRouteMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('highlight_snippet_duration_sec')) {
      context.handle(
          _highlightSnippetDurationSecMeta,
          highlightSnippetDurationSec.isAcceptableOrUnknown(
              data['highlight_snippet_duration_sec']!,
              _highlightSnippetDurationSecMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RunSessionRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunSessionRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}session_date'])!,
      durationSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_seconds'])!,
      preMood: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pre_mood'])!,
      postMood: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}post_mood'])!,
      resonanceSpm: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}resonance_spm'])!,
      flowPercentage: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}flow_percentage'])!,
      soundscapeThemeId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}soundscape_theme_id'])!,
      soundscapeStage: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}soundscape_stage'])!,
      mixBalance: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}mix_balance'])!,
      hasGpsRoute: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}has_gps_route'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      highlightSnippetDurationSec: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}highlight_snippet_duration_sec'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $RunSessionRecordsTable createAlias(String alias) {
    return $RunSessionRecordsTable(attachedDatabase, alias);
  }
}

class RunSessionRecord extends DataClass
    implements Insertable<RunSessionRecord> {
  final int id;
  final DateTime sessionDate;
  final int durationSeconds;
  final String preMood;
  final String postMood;
  final double resonanceSpm;
  final double flowPercentage;
  final String soundscapeThemeId;
  final int soundscapeStage;
  final double mixBalance;
  final bool hasGpsRoute;
  final String? note;
  final int highlightSnippetDurationSec;
  final DateTime createdAt;
  const RunSessionRecord(
      {required this.id,
      required this.sessionDate,
      required this.durationSeconds,
      required this.preMood,
      required this.postMood,
      required this.resonanceSpm,
      required this.flowPercentage,
      required this.soundscapeThemeId,
      required this.soundscapeStage,
      required this.mixBalance,
      required this.hasGpsRoute,
      this.note,
      required this.highlightSnippetDurationSec,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_date'] = Variable<DateTime>(sessionDate);
    map['duration_seconds'] = Variable<int>(durationSeconds);
    map['pre_mood'] = Variable<String>(preMood);
    map['post_mood'] = Variable<String>(postMood);
    map['resonance_spm'] = Variable<double>(resonanceSpm);
    map['flow_percentage'] = Variable<double>(flowPercentage);
    map['soundscape_theme_id'] = Variable<String>(soundscapeThemeId);
    map['soundscape_stage'] = Variable<int>(soundscapeStage);
    map['mix_balance'] = Variable<double>(mixBalance);
    map['has_gps_route'] = Variable<bool>(hasGpsRoute);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['highlight_snippet_duration_sec'] =
        Variable<int>(highlightSnippetDurationSec);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RunSessionRecordsCompanion toCompanion(bool nullToAbsent) {
    return RunSessionRecordsCompanion(
      id: Value(id),
      sessionDate: Value(sessionDate),
      durationSeconds: Value(durationSeconds),
      preMood: Value(preMood),
      postMood: Value(postMood),
      resonanceSpm: Value(resonanceSpm),
      flowPercentage: Value(flowPercentage),
      soundscapeThemeId: Value(soundscapeThemeId),
      soundscapeStage: Value(soundscapeStage),
      mixBalance: Value(mixBalance),
      hasGpsRoute: Value(hasGpsRoute),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      highlightSnippetDurationSec: Value(highlightSnippetDurationSec),
      createdAt: Value(createdAt),
    );
  }

  factory RunSessionRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunSessionRecord(
      id: serializer.fromJson<int>(json['id']),
      sessionDate: serializer.fromJson<DateTime>(json['sessionDate']),
      durationSeconds: serializer.fromJson<int>(json['durationSeconds']),
      preMood: serializer.fromJson<String>(json['preMood']),
      postMood: serializer.fromJson<String>(json['postMood']),
      resonanceSpm: serializer.fromJson<double>(json['resonanceSpm']),
      flowPercentage: serializer.fromJson<double>(json['flowPercentage']),
      soundscapeThemeId: serializer.fromJson<String>(json['soundscapeThemeId']),
      soundscapeStage: serializer.fromJson<int>(json['soundscapeStage']),
      mixBalance: serializer.fromJson<double>(json['mixBalance']),
      hasGpsRoute: serializer.fromJson<bool>(json['hasGpsRoute']),
      note: serializer.fromJson<String?>(json['note']),
      highlightSnippetDurationSec:
          serializer.fromJson<int>(json['highlightSnippetDurationSec']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionDate': serializer.toJson<DateTime>(sessionDate),
      'durationSeconds': serializer.toJson<int>(durationSeconds),
      'preMood': serializer.toJson<String>(preMood),
      'postMood': serializer.toJson<String>(postMood),
      'resonanceSpm': serializer.toJson<double>(resonanceSpm),
      'flowPercentage': serializer.toJson<double>(flowPercentage),
      'soundscapeThemeId': serializer.toJson<String>(soundscapeThemeId),
      'soundscapeStage': serializer.toJson<int>(soundscapeStage),
      'mixBalance': serializer.toJson<double>(mixBalance),
      'hasGpsRoute': serializer.toJson<bool>(hasGpsRoute),
      'note': serializer.toJson<String?>(note),
      'highlightSnippetDurationSec':
          serializer.toJson<int>(highlightSnippetDurationSec),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RunSessionRecord copyWith(
          {int? id,
          DateTime? sessionDate,
          int? durationSeconds,
          String? preMood,
          String? postMood,
          double? resonanceSpm,
          double? flowPercentage,
          String? soundscapeThemeId,
          int? soundscapeStage,
          double? mixBalance,
          bool? hasGpsRoute,
          Value<String?> note = const Value.absent(),
          int? highlightSnippetDurationSec,
          DateTime? createdAt}) =>
      RunSessionRecord(
        id: id ?? this.id,
        sessionDate: sessionDate ?? this.sessionDate,
        durationSeconds: durationSeconds ?? this.durationSeconds,
        preMood: preMood ?? this.preMood,
        postMood: postMood ?? this.postMood,
        resonanceSpm: resonanceSpm ?? this.resonanceSpm,
        flowPercentage: flowPercentage ?? this.flowPercentage,
        soundscapeThemeId: soundscapeThemeId ?? this.soundscapeThemeId,
        soundscapeStage: soundscapeStage ?? this.soundscapeStage,
        mixBalance: mixBalance ?? this.mixBalance,
        hasGpsRoute: hasGpsRoute ?? this.hasGpsRoute,
        note: note.present ? note.value : this.note,
        highlightSnippetDurationSec:
            highlightSnippetDurationSec ?? this.highlightSnippetDurationSec,
        createdAt: createdAt ?? this.createdAt,
      );
  RunSessionRecord copyWithCompanion(RunSessionRecordsCompanion data) {
    return RunSessionRecord(
      id: data.id.present ? data.id.value : this.id,
      sessionDate:
          data.sessionDate.present ? data.sessionDate.value : this.sessionDate,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      preMood: data.preMood.present ? data.preMood.value : this.preMood,
      postMood: data.postMood.present ? data.postMood.value : this.postMood,
      resonanceSpm: data.resonanceSpm.present
          ? data.resonanceSpm.value
          : this.resonanceSpm,
      flowPercentage: data.flowPercentage.present
          ? data.flowPercentage.value
          : this.flowPercentage,
      soundscapeThemeId: data.soundscapeThemeId.present
          ? data.soundscapeThemeId.value
          : this.soundscapeThemeId,
      soundscapeStage: data.soundscapeStage.present
          ? data.soundscapeStage.value
          : this.soundscapeStage,
      mixBalance:
          data.mixBalance.present ? data.mixBalance.value : this.mixBalance,
      hasGpsRoute:
          data.hasGpsRoute.present ? data.hasGpsRoute.value : this.hasGpsRoute,
      note: data.note.present ? data.note.value : this.note,
      highlightSnippetDurationSec: data.highlightSnippetDurationSec.present
          ? data.highlightSnippetDurationSec.value
          : this.highlightSnippetDurationSec,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunSessionRecord(')
          ..write('id: $id, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('preMood: $preMood, ')
          ..write('postMood: $postMood, ')
          ..write('resonanceSpm: $resonanceSpm, ')
          ..write('flowPercentage: $flowPercentage, ')
          ..write('soundscapeThemeId: $soundscapeThemeId, ')
          ..write('soundscapeStage: $soundscapeStage, ')
          ..write('mixBalance: $mixBalance, ')
          ..write('hasGpsRoute: $hasGpsRoute, ')
          ..write('note: $note, ')
          ..write('highlightSnippetDurationSec: $highlightSnippetDurationSec, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      sessionDate,
      durationSeconds,
      preMood,
      postMood,
      resonanceSpm,
      flowPercentage,
      soundscapeThemeId,
      soundscapeStage,
      mixBalance,
      hasGpsRoute,
      note,
      highlightSnippetDurationSec,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunSessionRecord &&
          other.id == this.id &&
          other.sessionDate == this.sessionDate &&
          other.durationSeconds == this.durationSeconds &&
          other.preMood == this.preMood &&
          other.postMood == this.postMood &&
          other.resonanceSpm == this.resonanceSpm &&
          other.flowPercentage == this.flowPercentage &&
          other.soundscapeThemeId == this.soundscapeThemeId &&
          other.soundscapeStage == this.soundscapeStage &&
          other.mixBalance == this.mixBalance &&
          other.hasGpsRoute == this.hasGpsRoute &&
          other.note == this.note &&
          other.highlightSnippetDurationSec ==
              this.highlightSnippetDurationSec &&
          other.createdAt == this.createdAt);
}

class RunSessionRecordsCompanion extends UpdateCompanion<RunSessionRecord> {
  final Value<int> id;
  final Value<DateTime> sessionDate;
  final Value<int> durationSeconds;
  final Value<String> preMood;
  final Value<String> postMood;
  final Value<double> resonanceSpm;
  final Value<double> flowPercentage;
  final Value<String> soundscapeThemeId;
  final Value<int> soundscapeStage;
  final Value<double> mixBalance;
  final Value<bool> hasGpsRoute;
  final Value<String?> note;
  final Value<int> highlightSnippetDurationSec;
  final Value<DateTime> createdAt;
  const RunSessionRecordsCompanion({
    this.id = const Value.absent(),
    this.sessionDate = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.preMood = const Value.absent(),
    this.postMood = const Value.absent(),
    this.resonanceSpm = const Value.absent(),
    this.flowPercentage = const Value.absent(),
    this.soundscapeThemeId = const Value.absent(),
    this.soundscapeStage = const Value.absent(),
    this.mixBalance = const Value.absent(),
    this.hasGpsRoute = const Value.absent(),
    this.note = const Value.absent(),
    this.highlightSnippetDurationSec = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RunSessionRecordsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime sessionDate,
    required int durationSeconds,
    required String preMood,
    required String postMood,
    required double resonanceSpm,
    required double flowPercentage,
    required String soundscapeThemeId,
    required int soundscapeStage,
    this.mixBalance = const Value.absent(),
    this.hasGpsRoute = const Value.absent(),
    this.note = const Value.absent(),
    this.highlightSnippetDurationSec = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : sessionDate = Value(sessionDate),
        durationSeconds = Value(durationSeconds),
        preMood = Value(preMood),
        postMood = Value(postMood),
        resonanceSpm = Value(resonanceSpm),
        flowPercentage = Value(flowPercentage),
        soundscapeThemeId = Value(soundscapeThemeId),
        soundscapeStage = Value(soundscapeStage);
  static Insertable<RunSessionRecord> custom({
    Expression<int>? id,
    Expression<DateTime>? sessionDate,
    Expression<int>? durationSeconds,
    Expression<String>? preMood,
    Expression<String>? postMood,
    Expression<double>? resonanceSpm,
    Expression<double>? flowPercentage,
    Expression<String>? soundscapeThemeId,
    Expression<int>? soundscapeStage,
    Expression<double>? mixBalance,
    Expression<bool>? hasGpsRoute,
    Expression<String>? note,
    Expression<int>? highlightSnippetDurationSec,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionDate != null) 'session_date': sessionDate,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (preMood != null) 'pre_mood': preMood,
      if (postMood != null) 'post_mood': postMood,
      if (resonanceSpm != null) 'resonance_spm': resonanceSpm,
      if (flowPercentage != null) 'flow_percentage': flowPercentage,
      if (soundscapeThemeId != null) 'soundscape_theme_id': soundscapeThemeId,
      if (soundscapeStage != null) 'soundscape_stage': soundscapeStage,
      if (mixBalance != null) 'mix_balance': mixBalance,
      if (hasGpsRoute != null) 'has_gps_route': hasGpsRoute,
      if (note != null) 'note': note,
      if (highlightSnippetDurationSec != null)
        'highlight_snippet_duration_sec': highlightSnippetDurationSec,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RunSessionRecordsCompanion copyWith(
      {Value<int>? id,
      Value<DateTime>? sessionDate,
      Value<int>? durationSeconds,
      Value<String>? preMood,
      Value<String>? postMood,
      Value<double>? resonanceSpm,
      Value<double>? flowPercentage,
      Value<String>? soundscapeThemeId,
      Value<int>? soundscapeStage,
      Value<double>? mixBalance,
      Value<bool>? hasGpsRoute,
      Value<String?>? note,
      Value<int>? highlightSnippetDurationSec,
      Value<DateTime>? createdAt}) {
    return RunSessionRecordsCompanion(
      id: id ?? this.id,
      sessionDate: sessionDate ?? this.sessionDate,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      preMood: preMood ?? this.preMood,
      postMood: postMood ?? this.postMood,
      resonanceSpm: resonanceSpm ?? this.resonanceSpm,
      flowPercentage: flowPercentage ?? this.flowPercentage,
      soundscapeThemeId: soundscapeThemeId ?? this.soundscapeThemeId,
      soundscapeStage: soundscapeStage ?? this.soundscapeStage,
      mixBalance: mixBalance ?? this.mixBalance,
      hasGpsRoute: hasGpsRoute ?? this.hasGpsRoute,
      note: note ?? this.note,
      highlightSnippetDurationSec:
          highlightSnippetDurationSec ?? this.highlightSnippetDurationSec,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionDate.present) {
      map['session_date'] = Variable<DateTime>(sessionDate.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (preMood.present) {
      map['pre_mood'] = Variable<String>(preMood.value);
    }
    if (postMood.present) {
      map['post_mood'] = Variable<String>(postMood.value);
    }
    if (resonanceSpm.present) {
      map['resonance_spm'] = Variable<double>(resonanceSpm.value);
    }
    if (flowPercentage.present) {
      map['flow_percentage'] = Variable<double>(flowPercentage.value);
    }
    if (soundscapeThemeId.present) {
      map['soundscape_theme_id'] = Variable<String>(soundscapeThemeId.value);
    }
    if (soundscapeStage.present) {
      map['soundscape_stage'] = Variable<int>(soundscapeStage.value);
    }
    if (mixBalance.present) {
      map['mix_balance'] = Variable<double>(mixBalance.value);
    }
    if (hasGpsRoute.present) {
      map['has_gps_route'] = Variable<bool>(hasGpsRoute.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (highlightSnippetDurationSec.present) {
      map['highlight_snippet_duration_sec'] =
          Variable<int>(highlightSnippetDurationSec.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RunSessionRecordsCompanion(')
          ..write('id: $id, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('preMood: $preMood, ')
          ..write('postMood: $postMood, ')
          ..write('resonanceSpm: $resonanceSpm, ')
          ..write('flowPercentage: $flowPercentage, ')
          ..write('soundscapeThemeId: $soundscapeThemeId, ')
          ..write('soundscapeStage: $soundscapeStage, ')
          ..write('mixBalance: $mixBalance, ')
          ..write('hasGpsRoute: $hasGpsRoute, ')
          ..write('note: $note, ')
          ..write('highlightSnippetDurationSec: $highlightSnippetDurationSec, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SoundscapeProgressesTable extends SoundscapeProgresses
    with TableInfo<$SoundscapeProgressesTable, SoundscapeProgress> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SoundscapeProgressesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _themeIdMeta =
      const VerificationMeta('themeId');
  @override
  late final GeneratedColumn<String> themeId = GeneratedColumn<String>(
      'theme_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _totalSessionCountMeta =
      const VerificationMeta('totalSessionCount');
  @override
  late final GeneratedColumn<int> totalSessionCount = GeneratedColumn<int>(
      'total_session_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _currentStageMeta =
      const VerificationMeta('currentStage');
  @override
  late final GeneratedColumn<int> currentStage = GeneratedColumn<int>(
      'current_stage', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _unlockedLayersMeta =
      const VerificationMeta('unlockedLayers');
  @override
  late final GeneratedColumn<String> unlockedLayers = GeneratedColumn<String>(
      'unlocked_layers', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _isCustomMixUnlockedMeta =
      const VerificationMeta('isCustomMixUnlocked');
  @override
  late final GeneratedColumn<bool> isCustomMixUnlocked = GeneratedColumn<bool>(
      'is_custom_mix_unlocked', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_custom_mix_unlocked" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _lastPlayedAtMeta =
      const VerificationMeta('lastPlayedAt');
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
      'last_played_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        themeId,
        totalSessionCount,
        currentStage,
        unlockedLayers,
        isCustomMixUnlocked,
        lastPlayedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'soundscape_progresses';
  @override
  VerificationContext validateIntegrity(Insertable<SoundscapeProgress> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('theme_id')) {
      context.handle(_themeIdMeta,
          themeId.isAcceptableOrUnknown(data['theme_id']!, _themeIdMeta));
    } else if (isInserting) {
      context.missing(_themeIdMeta);
    }
    if (data.containsKey('total_session_count')) {
      context.handle(
          _totalSessionCountMeta,
          totalSessionCount.isAcceptableOrUnknown(
              data['total_session_count']!, _totalSessionCountMeta));
    }
    if (data.containsKey('current_stage')) {
      context.handle(
          _currentStageMeta,
          currentStage.isAcceptableOrUnknown(
              data['current_stage']!, _currentStageMeta));
    }
    if (data.containsKey('unlocked_layers')) {
      context.handle(
          _unlockedLayersMeta,
          unlockedLayers.isAcceptableOrUnknown(
              data['unlocked_layers']!, _unlockedLayersMeta));
    }
    if (data.containsKey('is_custom_mix_unlocked')) {
      context.handle(
          _isCustomMixUnlockedMeta,
          isCustomMixUnlocked.isAcceptableOrUnknown(
              data['is_custom_mix_unlocked']!, _isCustomMixUnlockedMeta));
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
          _lastPlayedAtMeta,
          lastPlayedAt.isAcceptableOrUnknown(
              data['last_played_at']!, _lastPlayedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {themeId};
  @override
  SoundscapeProgress map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SoundscapeProgress(
      themeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}theme_id'])!,
      totalSessionCount: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}total_session_count'])!,
      currentStage: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}current_stage'])!,
      unlockedLayers: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}unlocked_layers'])!,
      isCustomMixUnlocked: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}is_custom_mix_unlocked'])!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_played_at']),
    );
  }

  @override
  $SoundscapeProgressesTable createAlias(String alias) {
    return $SoundscapeProgressesTable(attachedDatabase, alias);
  }
}

class SoundscapeProgress extends DataClass
    implements Insertable<SoundscapeProgress> {
  final String themeId;
  final int totalSessionCount;
  final int currentStage;
  final String unlockedLayers;
  final bool isCustomMixUnlocked;
  final DateTime? lastPlayedAt;
  const SoundscapeProgress(
      {required this.themeId,
      required this.totalSessionCount,
      required this.currentStage,
      required this.unlockedLayers,
      required this.isCustomMixUnlocked,
      this.lastPlayedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['theme_id'] = Variable<String>(themeId);
    map['total_session_count'] = Variable<int>(totalSessionCount);
    map['current_stage'] = Variable<int>(currentStage);
    map['unlocked_layers'] = Variable<String>(unlockedLayers);
    map['is_custom_mix_unlocked'] = Variable<bool>(isCustomMixUnlocked);
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    }
    return map;
  }

  SoundscapeProgressesCompanion toCompanion(bool nullToAbsent) {
    return SoundscapeProgressesCompanion(
      themeId: Value(themeId),
      totalSessionCount: Value(totalSessionCount),
      currentStage: Value(currentStage),
      unlockedLayers: Value(unlockedLayers),
      isCustomMixUnlocked: Value(isCustomMixUnlocked),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
    );
  }

  factory SoundscapeProgress.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SoundscapeProgress(
      themeId: serializer.fromJson<String>(json['themeId']),
      totalSessionCount: serializer.fromJson<int>(json['totalSessionCount']),
      currentStage: serializer.fromJson<int>(json['currentStage']),
      unlockedLayers: serializer.fromJson<String>(json['unlockedLayers']),
      isCustomMixUnlocked:
          serializer.fromJson<bool>(json['isCustomMixUnlocked']),
      lastPlayedAt: serializer.fromJson<DateTime?>(json['lastPlayedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'themeId': serializer.toJson<String>(themeId),
      'totalSessionCount': serializer.toJson<int>(totalSessionCount),
      'currentStage': serializer.toJson<int>(currentStage),
      'unlockedLayers': serializer.toJson<String>(unlockedLayers),
      'isCustomMixUnlocked': serializer.toJson<bool>(isCustomMixUnlocked),
      'lastPlayedAt': serializer.toJson<DateTime?>(lastPlayedAt),
    };
  }

  SoundscapeProgress copyWith(
          {String? themeId,
          int? totalSessionCount,
          int? currentStage,
          String? unlockedLayers,
          bool? isCustomMixUnlocked,
          Value<DateTime?> lastPlayedAt = const Value.absent()}) =>
      SoundscapeProgress(
        themeId: themeId ?? this.themeId,
        totalSessionCount: totalSessionCount ?? this.totalSessionCount,
        currentStage: currentStage ?? this.currentStage,
        unlockedLayers: unlockedLayers ?? this.unlockedLayers,
        isCustomMixUnlocked: isCustomMixUnlocked ?? this.isCustomMixUnlocked,
        lastPlayedAt:
            lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
      );
  SoundscapeProgress copyWithCompanion(SoundscapeProgressesCompanion data) {
    return SoundscapeProgress(
      themeId: data.themeId.present ? data.themeId.value : this.themeId,
      totalSessionCount: data.totalSessionCount.present
          ? data.totalSessionCount.value
          : this.totalSessionCount,
      currentStage: data.currentStage.present
          ? data.currentStage.value
          : this.currentStage,
      unlockedLayers: data.unlockedLayers.present
          ? data.unlockedLayers.value
          : this.unlockedLayers,
      isCustomMixUnlocked: data.isCustomMixUnlocked.present
          ? data.isCustomMixUnlocked.value
          : this.isCustomMixUnlocked,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SoundscapeProgress(')
          ..write('themeId: $themeId, ')
          ..write('totalSessionCount: $totalSessionCount, ')
          ..write('currentStage: $currentStage, ')
          ..write('unlockedLayers: $unlockedLayers, ')
          ..write('isCustomMixUnlocked: $isCustomMixUnlocked, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(themeId, totalSessionCount, currentStage,
      unlockedLayers, isCustomMixUnlocked, lastPlayedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SoundscapeProgress &&
          other.themeId == this.themeId &&
          other.totalSessionCount == this.totalSessionCount &&
          other.currentStage == this.currentStage &&
          other.unlockedLayers == this.unlockedLayers &&
          other.isCustomMixUnlocked == this.isCustomMixUnlocked &&
          other.lastPlayedAt == this.lastPlayedAt);
}

class SoundscapeProgressesCompanion
    extends UpdateCompanion<SoundscapeProgress> {
  final Value<String> themeId;
  final Value<int> totalSessionCount;
  final Value<int> currentStage;
  final Value<String> unlockedLayers;
  final Value<bool> isCustomMixUnlocked;
  final Value<DateTime?> lastPlayedAt;
  final Value<int> rowid;
  const SoundscapeProgressesCompanion({
    this.themeId = const Value.absent(),
    this.totalSessionCount = const Value.absent(),
    this.currentStage = const Value.absent(),
    this.unlockedLayers = const Value.absent(),
    this.isCustomMixUnlocked = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SoundscapeProgressesCompanion.insert({
    required String themeId,
    this.totalSessionCount = const Value.absent(),
    this.currentStage = const Value.absent(),
    this.unlockedLayers = const Value.absent(),
    this.isCustomMixUnlocked = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : themeId = Value(themeId);
  static Insertable<SoundscapeProgress> custom({
    Expression<String>? themeId,
    Expression<int>? totalSessionCount,
    Expression<int>? currentStage,
    Expression<String>? unlockedLayers,
    Expression<bool>? isCustomMixUnlocked,
    Expression<DateTime>? lastPlayedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (themeId != null) 'theme_id': themeId,
      if (totalSessionCount != null) 'total_session_count': totalSessionCount,
      if (currentStage != null) 'current_stage': currentStage,
      if (unlockedLayers != null) 'unlocked_layers': unlockedLayers,
      if (isCustomMixUnlocked != null)
        'is_custom_mix_unlocked': isCustomMixUnlocked,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SoundscapeProgressesCompanion copyWith(
      {Value<String>? themeId,
      Value<int>? totalSessionCount,
      Value<int>? currentStage,
      Value<String>? unlockedLayers,
      Value<bool>? isCustomMixUnlocked,
      Value<DateTime?>? lastPlayedAt,
      Value<int>? rowid}) {
    return SoundscapeProgressesCompanion(
      themeId: themeId ?? this.themeId,
      totalSessionCount: totalSessionCount ?? this.totalSessionCount,
      currentStage: currentStage ?? this.currentStage,
      unlockedLayers: unlockedLayers ?? this.unlockedLayers,
      isCustomMixUnlocked: isCustomMixUnlocked ?? this.isCustomMixUnlocked,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (themeId.present) {
      map['theme_id'] = Variable<String>(themeId.value);
    }
    if (totalSessionCount.present) {
      map['total_session_count'] = Variable<int>(totalSessionCount.value);
    }
    if (currentStage.present) {
      map['current_stage'] = Variable<int>(currentStage.value);
    }
    if (unlockedLayers.present) {
      map['unlocked_layers'] = Variable<String>(unlockedLayers.value);
    }
    if (isCustomMixUnlocked.present) {
      map['is_custom_mix_unlocked'] = Variable<bool>(isCustomMixUnlocked.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SoundscapeProgressesCompanion(')
          ..write('themeId: $themeId, ')
          ..write('totalSessionCount: $totalSessionCount, ')
          ..write('currentStage: $currentStage, ')
          ..write('unlockedLayers: $unlockedLayers, ')
          ..write('isCustomMixUnlocked: $isCustomMixUnlocked, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EasterEggFragmentsTable extends EasterEggFragments
    with TableInfo<$EasterEggFragmentsTable, EasterEggFragment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EasterEggFragmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eggIdMeta = const VerificationMeta('eggId');
  @override
  late final GeneratedColumn<String> eggId = GeneratedColumn<String>(
      'egg_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _triggerConditionMeta =
      const VerificationMeta('triggerCondition');
  @override
  late final GeneratedColumn<String> triggerCondition = GeneratedColumn<String>(
      'trigger_condition', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _soundDescriptionMeta =
      const VerificationMeta('soundDescription');
  @override
  late final GeneratedColumn<String> soundDescription = GeneratedColumn<String>(
      'sound_description', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isUnlockedMeta =
      const VerificationMeta('isUnlocked');
  @override
  late final GeneratedColumn<bool> isUnlocked = GeneratedColumn<bool>(
      'is_unlocked', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_unlocked" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _unlockedAtMeta =
      const VerificationMeta('unlockedAt');
  @override
  late final GeneratedColumn<DateTime> unlockedAt = GeneratedColumn<DateTime>(
      'unlocked_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _equippedThemeIdMeta =
      const VerificationMeta('equippedThemeId');
  @override
  late final GeneratedColumn<String> equippedThemeId = GeneratedColumn<String>(
      'equipped_theme_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        eggId,
        title,
        triggerCondition,
        soundDescription,
        isUnlocked,
        unlockedAt,
        equippedThemeId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'easter_egg_fragments';
  @override
  VerificationContext validateIntegrity(Insertable<EasterEggFragment> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('egg_id')) {
      context.handle(
          _eggIdMeta, eggId.isAcceptableOrUnknown(data['egg_id']!, _eggIdMeta));
    } else if (isInserting) {
      context.missing(_eggIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('trigger_condition')) {
      context.handle(
          _triggerConditionMeta,
          triggerCondition.isAcceptableOrUnknown(
              data['trigger_condition']!, _triggerConditionMeta));
    } else if (isInserting) {
      context.missing(_triggerConditionMeta);
    }
    if (data.containsKey('sound_description')) {
      context.handle(
          _soundDescriptionMeta,
          soundDescription.isAcceptableOrUnknown(
              data['sound_description']!, _soundDescriptionMeta));
    } else if (isInserting) {
      context.missing(_soundDescriptionMeta);
    }
    if (data.containsKey('is_unlocked')) {
      context.handle(
          _isUnlockedMeta,
          isUnlocked.isAcceptableOrUnknown(
              data['is_unlocked']!, _isUnlockedMeta));
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
          _unlockedAtMeta,
          unlockedAt.isAcceptableOrUnknown(
              data['unlocked_at']!, _unlockedAtMeta));
    }
    if (data.containsKey('equipped_theme_id')) {
      context.handle(
          _equippedThemeIdMeta,
          equippedThemeId.isAcceptableOrUnknown(
              data['equipped_theme_id']!, _equippedThemeIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eggId};
  @override
  EasterEggFragment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EasterEggFragment(
      eggId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}egg_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      triggerCondition: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}trigger_condition'])!,
      soundDescription: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}sound_description'])!,
      isUnlocked: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_unlocked'])!,
      unlockedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}unlocked_at']),
      equippedThemeId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}equipped_theme_id']),
    );
  }

  @override
  $EasterEggFragmentsTable createAlias(String alias) {
    return $EasterEggFragmentsTable(attachedDatabase, alias);
  }
}

class EasterEggFragment extends DataClass
    implements Insertable<EasterEggFragment> {
  final String eggId;
  final String title;
  final String triggerCondition;
  final String soundDescription;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final String? equippedThemeId;
  const EasterEggFragment(
      {required this.eggId,
      required this.title,
      required this.triggerCondition,
      required this.soundDescription,
      required this.isUnlocked,
      this.unlockedAt,
      this.equippedThemeId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['egg_id'] = Variable<String>(eggId);
    map['title'] = Variable<String>(title);
    map['trigger_condition'] = Variable<String>(triggerCondition);
    map['sound_description'] = Variable<String>(soundDescription);
    map['is_unlocked'] = Variable<bool>(isUnlocked);
    if (!nullToAbsent || unlockedAt != null) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt);
    }
    if (!nullToAbsent || equippedThemeId != null) {
      map['equipped_theme_id'] = Variable<String>(equippedThemeId);
    }
    return map;
  }

  EasterEggFragmentsCompanion toCompanion(bool nullToAbsent) {
    return EasterEggFragmentsCompanion(
      eggId: Value(eggId),
      title: Value(title),
      triggerCondition: Value(triggerCondition),
      soundDescription: Value(soundDescription),
      isUnlocked: Value(isUnlocked),
      unlockedAt: unlockedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(unlockedAt),
      equippedThemeId: equippedThemeId == null && nullToAbsent
          ? const Value.absent()
          : Value(equippedThemeId),
    );
  }

  factory EasterEggFragment.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EasterEggFragment(
      eggId: serializer.fromJson<String>(json['eggId']),
      title: serializer.fromJson<String>(json['title']),
      triggerCondition: serializer.fromJson<String>(json['triggerCondition']),
      soundDescription: serializer.fromJson<String>(json['soundDescription']),
      isUnlocked: serializer.fromJson<bool>(json['isUnlocked']),
      unlockedAt: serializer.fromJson<DateTime?>(json['unlockedAt']),
      equippedThemeId: serializer.fromJson<String?>(json['equippedThemeId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eggId': serializer.toJson<String>(eggId),
      'title': serializer.toJson<String>(title),
      'triggerCondition': serializer.toJson<String>(triggerCondition),
      'soundDescription': serializer.toJson<String>(soundDescription),
      'isUnlocked': serializer.toJson<bool>(isUnlocked),
      'unlockedAt': serializer.toJson<DateTime?>(unlockedAt),
      'equippedThemeId': serializer.toJson<String?>(equippedThemeId),
    };
  }

  EasterEggFragment copyWith(
          {String? eggId,
          String? title,
          String? triggerCondition,
          String? soundDescription,
          bool? isUnlocked,
          Value<DateTime?> unlockedAt = const Value.absent(),
          Value<String?> equippedThemeId = const Value.absent()}) =>
      EasterEggFragment(
        eggId: eggId ?? this.eggId,
        title: title ?? this.title,
        triggerCondition: triggerCondition ?? this.triggerCondition,
        soundDescription: soundDescription ?? this.soundDescription,
        isUnlocked: isUnlocked ?? this.isUnlocked,
        unlockedAt: unlockedAt.present ? unlockedAt.value : this.unlockedAt,
        equippedThemeId: equippedThemeId.present
            ? equippedThemeId.value
            : this.equippedThemeId,
      );
  EasterEggFragment copyWithCompanion(EasterEggFragmentsCompanion data) {
    return EasterEggFragment(
      eggId: data.eggId.present ? data.eggId.value : this.eggId,
      title: data.title.present ? data.title.value : this.title,
      triggerCondition: data.triggerCondition.present
          ? data.triggerCondition.value
          : this.triggerCondition,
      soundDescription: data.soundDescription.present
          ? data.soundDescription.value
          : this.soundDescription,
      isUnlocked:
          data.isUnlocked.present ? data.isUnlocked.value : this.isUnlocked,
      unlockedAt:
          data.unlockedAt.present ? data.unlockedAt.value : this.unlockedAt,
      equippedThemeId: data.equippedThemeId.present
          ? data.equippedThemeId.value
          : this.equippedThemeId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EasterEggFragment(')
          ..write('eggId: $eggId, ')
          ..write('title: $title, ')
          ..write('triggerCondition: $triggerCondition, ')
          ..write('soundDescription: $soundDescription, ')
          ..write('isUnlocked: $isUnlocked, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('equippedThemeId: $equippedThemeId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(eggId, title, triggerCondition,
      soundDescription, isUnlocked, unlockedAt, equippedThemeId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EasterEggFragment &&
          other.eggId == this.eggId &&
          other.title == this.title &&
          other.triggerCondition == this.triggerCondition &&
          other.soundDescription == this.soundDescription &&
          other.isUnlocked == this.isUnlocked &&
          other.unlockedAt == this.unlockedAt &&
          other.equippedThemeId == this.equippedThemeId);
}

class EasterEggFragmentsCompanion extends UpdateCompanion<EasterEggFragment> {
  final Value<String> eggId;
  final Value<String> title;
  final Value<String> triggerCondition;
  final Value<String> soundDescription;
  final Value<bool> isUnlocked;
  final Value<DateTime?> unlockedAt;
  final Value<String?> equippedThemeId;
  final Value<int> rowid;
  const EasterEggFragmentsCompanion({
    this.eggId = const Value.absent(),
    this.title = const Value.absent(),
    this.triggerCondition = const Value.absent(),
    this.soundDescription = const Value.absent(),
    this.isUnlocked = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.equippedThemeId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EasterEggFragmentsCompanion.insert({
    required String eggId,
    required String title,
    required String triggerCondition,
    required String soundDescription,
    this.isUnlocked = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.equippedThemeId = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : eggId = Value(eggId),
        title = Value(title),
        triggerCondition = Value(triggerCondition),
        soundDescription = Value(soundDescription);
  static Insertable<EasterEggFragment> custom({
    Expression<String>? eggId,
    Expression<String>? title,
    Expression<String>? triggerCondition,
    Expression<String>? soundDescription,
    Expression<bool>? isUnlocked,
    Expression<DateTime>? unlockedAt,
    Expression<String>? equippedThemeId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eggId != null) 'egg_id': eggId,
      if (title != null) 'title': title,
      if (triggerCondition != null) 'trigger_condition': triggerCondition,
      if (soundDescription != null) 'sound_description': soundDescription,
      if (isUnlocked != null) 'is_unlocked': isUnlocked,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (equippedThemeId != null) 'equipped_theme_id': equippedThemeId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EasterEggFragmentsCompanion copyWith(
      {Value<String>? eggId,
      Value<String>? title,
      Value<String>? triggerCondition,
      Value<String>? soundDescription,
      Value<bool>? isUnlocked,
      Value<DateTime?>? unlockedAt,
      Value<String?>? equippedThemeId,
      Value<int>? rowid}) {
    return EasterEggFragmentsCompanion(
      eggId: eggId ?? this.eggId,
      title: title ?? this.title,
      triggerCondition: triggerCondition ?? this.triggerCondition,
      soundDescription: soundDescription ?? this.soundDescription,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      equippedThemeId: equippedThemeId ?? this.equippedThemeId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eggId.present) {
      map['egg_id'] = Variable<String>(eggId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (triggerCondition.present) {
      map['trigger_condition'] = Variable<String>(triggerCondition.value);
    }
    if (soundDescription.present) {
      map['sound_description'] = Variable<String>(soundDescription.value);
    }
    if (isUnlocked.present) {
      map['is_unlocked'] = Variable<bool>(isUnlocked.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt.value);
    }
    if (equippedThemeId.present) {
      map['equipped_theme_id'] = Variable<String>(equippedThemeId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EasterEggFragmentsCompanion(')
          ..write('eggId: $eggId, ')
          ..write('title: $title, ')
          ..write('triggerCondition: $triggerCondition, ')
          ..write('soundDescription: $soundDescription, ')
          ..write('isUnlocked: $isUnlocked, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('equippedThemeId: $equippedThemeId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RunSessionRecordsTable runSessionRecords =
      $RunSessionRecordsTable(this);
  late final $SoundscapeProgressesTable soundscapeProgresses =
      $SoundscapeProgressesTable(this);
  late final $EasterEggFragmentsTable easterEggFragments =
      $EasterEggFragmentsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [runSessionRecords, soundscapeProgresses, easterEggFragments];
}

typedef $$RunSessionRecordsTableCreateCompanionBuilder
    = RunSessionRecordsCompanion Function({
  Value<int> id,
  required DateTime sessionDate,
  required int durationSeconds,
  required String preMood,
  required String postMood,
  required double resonanceSpm,
  required double flowPercentage,
  required String soundscapeThemeId,
  required int soundscapeStage,
  Value<double> mixBalance,
  Value<bool> hasGpsRoute,
  Value<String?> note,
  Value<int> highlightSnippetDurationSec,
  Value<DateTime> createdAt,
});
typedef $$RunSessionRecordsTableUpdateCompanionBuilder
    = RunSessionRecordsCompanion Function({
  Value<int> id,
  Value<DateTime> sessionDate,
  Value<int> durationSeconds,
  Value<String> preMood,
  Value<String> postMood,
  Value<double> resonanceSpm,
  Value<double> flowPercentage,
  Value<String> soundscapeThemeId,
  Value<int> soundscapeStage,
  Value<double> mixBalance,
  Value<bool> hasGpsRoute,
  Value<String?> note,
  Value<int> highlightSnippetDurationSec,
  Value<DateTime> createdAt,
});

class $$RunSessionRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $RunSessionRecordsTable> {
  $$RunSessionRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get preMood => $composableBuilder(
      column: $table.preMood, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get postMood => $composableBuilder(
      column: $table.postMood, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get resonanceSpm => $composableBuilder(
      column: $table.resonanceSpm, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get flowPercentage => $composableBuilder(
      column: $table.flowPercentage,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get soundscapeThemeId => $composableBuilder(
      column: $table.soundscapeThemeId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get soundscapeStage => $composableBuilder(
      column: $table.soundscapeStage,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get mixBalance => $composableBuilder(
      column: $table.mixBalance, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasGpsRoute => $composableBuilder(
      column: $table.hasGpsRoute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get highlightSnippetDurationSec => $composableBuilder(
      column: $table.highlightSnippetDurationSec,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$RunSessionRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $RunSessionRecordsTable> {
  $$RunSessionRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get preMood => $composableBuilder(
      column: $table.preMood, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get postMood => $composableBuilder(
      column: $table.postMood, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get resonanceSpm => $composableBuilder(
      column: $table.resonanceSpm,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get flowPercentage => $composableBuilder(
      column: $table.flowPercentage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get soundscapeThemeId => $composableBuilder(
      column: $table.soundscapeThemeId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get soundscapeStage => $composableBuilder(
      column: $table.soundscapeStage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get mixBalance => $composableBuilder(
      column: $table.mixBalance, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasGpsRoute => $composableBuilder(
      column: $table.hasGpsRoute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get highlightSnippetDurationSec => $composableBuilder(
      column: $table.highlightSnippetDurationSec,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$RunSessionRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RunSessionRecordsTable> {
  $$RunSessionRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds, builder: (column) => column);

  GeneratedColumn<String> get preMood =>
      $composableBuilder(column: $table.preMood, builder: (column) => column);

  GeneratedColumn<String> get postMood =>
      $composableBuilder(column: $table.postMood, builder: (column) => column);

  GeneratedColumn<double> get resonanceSpm => $composableBuilder(
      column: $table.resonanceSpm, builder: (column) => column);

  GeneratedColumn<double> get flowPercentage => $composableBuilder(
      column: $table.flowPercentage, builder: (column) => column);

  GeneratedColumn<String> get soundscapeThemeId => $composableBuilder(
      column: $table.soundscapeThemeId, builder: (column) => column);

  GeneratedColumn<int> get soundscapeStage => $composableBuilder(
      column: $table.soundscapeStage, builder: (column) => column);

  GeneratedColumn<double> get mixBalance => $composableBuilder(
      column: $table.mixBalance, builder: (column) => column);

  GeneratedColumn<bool> get hasGpsRoute => $composableBuilder(
      column: $table.hasGpsRoute, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get highlightSnippetDurationSec => $composableBuilder(
      column: $table.highlightSnippetDurationSec, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$RunSessionRecordsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RunSessionRecordsTable,
    RunSessionRecord,
    $$RunSessionRecordsTableFilterComposer,
    $$RunSessionRecordsTableOrderingComposer,
    $$RunSessionRecordsTableAnnotationComposer,
    $$RunSessionRecordsTableCreateCompanionBuilder,
    $$RunSessionRecordsTableUpdateCompanionBuilder,
    (
      RunSessionRecord,
      BaseReferences<_$AppDatabase, $RunSessionRecordsTable, RunSessionRecord>
    ),
    RunSessionRecord,
    PrefetchHooks Function()> {
  $$RunSessionRecordsTableTableManager(
      _$AppDatabase db, $RunSessionRecordsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RunSessionRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RunSessionRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RunSessionRecordsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime> sessionDate = const Value.absent(),
            Value<int> durationSeconds = const Value.absent(),
            Value<String> preMood = const Value.absent(),
            Value<String> postMood = const Value.absent(),
            Value<double> resonanceSpm = const Value.absent(),
            Value<double> flowPercentage = const Value.absent(),
            Value<String> soundscapeThemeId = const Value.absent(),
            Value<int> soundscapeStage = const Value.absent(),
            Value<double> mixBalance = const Value.absent(),
            Value<bool> hasGpsRoute = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> highlightSnippetDurationSec = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              RunSessionRecordsCompanion(
            id: id,
            sessionDate: sessionDate,
            durationSeconds: durationSeconds,
            preMood: preMood,
            postMood: postMood,
            resonanceSpm: resonanceSpm,
            flowPercentage: flowPercentage,
            soundscapeThemeId: soundscapeThemeId,
            soundscapeStage: soundscapeStage,
            mixBalance: mixBalance,
            hasGpsRoute: hasGpsRoute,
            note: note,
            highlightSnippetDurationSec: highlightSnippetDurationSec,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required DateTime sessionDate,
            required int durationSeconds,
            required String preMood,
            required String postMood,
            required double resonanceSpm,
            required double flowPercentage,
            required String soundscapeThemeId,
            required int soundscapeStage,
            Value<double> mixBalance = const Value.absent(),
            Value<bool> hasGpsRoute = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> highlightSnippetDurationSec = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              RunSessionRecordsCompanion.insert(
            id: id,
            sessionDate: sessionDate,
            durationSeconds: durationSeconds,
            preMood: preMood,
            postMood: postMood,
            resonanceSpm: resonanceSpm,
            flowPercentage: flowPercentage,
            soundscapeThemeId: soundscapeThemeId,
            soundscapeStage: soundscapeStage,
            mixBalance: mixBalance,
            hasGpsRoute: hasGpsRoute,
            note: note,
            highlightSnippetDurationSec: highlightSnippetDurationSec,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RunSessionRecordsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RunSessionRecordsTable,
    RunSessionRecord,
    $$RunSessionRecordsTableFilterComposer,
    $$RunSessionRecordsTableOrderingComposer,
    $$RunSessionRecordsTableAnnotationComposer,
    $$RunSessionRecordsTableCreateCompanionBuilder,
    $$RunSessionRecordsTableUpdateCompanionBuilder,
    (
      RunSessionRecord,
      BaseReferences<_$AppDatabase, $RunSessionRecordsTable, RunSessionRecord>
    ),
    RunSessionRecord,
    PrefetchHooks Function()>;
typedef $$SoundscapeProgressesTableCreateCompanionBuilder
    = SoundscapeProgressesCompanion Function({
  required String themeId,
  Value<int> totalSessionCount,
  Value<int> currentStage,
  Value<String> unlockedLayers,
  Value<bool> isCustomMixUnlocked,
  Value<DateTime?> lastPlayedAt,
  Value<int> rowid,
});
typedef $$SoundscapeProgressesTableUpdateCompanionBuilder
    = SoundscapeProgressesCompanion Function({
  Value<String> themeId,
  Value<int> totalSessionCount,
  Value<int> currentStage,
  Value<String> unlockedLayers,
  Value<bool> isCustomMixUnlocked,
  Value<DateTime?> lastPlayedAt,
  Value<int> rowid,
});

class $$SoundscapeProgressesTableFilterComposer
    extends Composer<_$AppDatabase, $SoundscapeProgressesTable> {
  $$SoundscapeProgressesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get themeId => $composableBuilder(
      column: $table.themeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalSessionCount => $composableBuilder(
      column: $table.totalSessionCount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentStage => $composableBuilder(
      column: $table.currentStage, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unlockedLayers => $composableBuilder(
      column: $table.unlockedLayers,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isCustomMixUnlocked => $composableBuilder(
      column: $table.isCustomMixUnlocked,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt, builder: (column) => ColumnFilters(column));
}

class $$SoundscapeProgressesTableOrderingComposer
    extends Composer<_$AppDatabase, $SoundscapeProgressesTable> {
  $$SoundscapeProgressesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get themeId => $composableBuilder(
      column: $table.themeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalSessionCount => $composableBuilder(
      column: $table.totalSessionCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentStage => $composableBuilder(
      column: $table.currentStage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unlockedLayers => $composableBuilder(
      column: $table.unlockedLayers,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isCustomMixUnlocked => $composableBuilder(
      column: $table.isCustomMixUnlocked,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt,
      builder: (column) => ColumnOrderings(column));
}

class $$SoundscapeProgressesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SoundscapeProgressesTable> {
  $$SoundscapeProgressesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get themeId =>
      $composableBuilder(column: $table.themeId, builder: (column) => column);

  GeneratedColumn<int> get totalSessionCount => $composableBuilder(
      column: $table.totalSessionCount, builder: (column) => column);

  GeneratedColumn<int> get currentStage => $composableBuilder(
      column: $table.currentStage, builder: (column) => column);

  GeneratedColumn<String> get unlockedLayers => $composableBuilder(
      column: $table.unlockedLayers, builder: (column) => column);

  GeneratedColumn<bool> get isCustomMixUnlocked => $composableBuilder(
      column: $table.isCustomMixUnlocked, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt, builder: (column) => column);
}

class $$SoundscapeProgressesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SoundscapeProgressesTable,
    SoundscapeProgress,
    $$SoundscapeProgressesTableFilterComposer,
    $$SoundscapeProgressesTableOrderingComposer,
    $$SoundscapeProgressesTableAnnotationComposer,
    $$SoundscapeProgressesTableCreateCompanionBuilder,
    $$SoundscapeProgressesTableUpdateCompanionBuilder,
    (
      SoundscapeProgress,
      BaseReferences<_$AppDatabase, $SoundscapeProgressesTable,
          SoundscapeProgress>
    ),
    SoundscapeProgress,
    PrefetchHooks Function()> {
  $$SoundscapeProgressesTableTableManager(
      _$AppDatabase db, $SoundscapeProgressesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SoundscapeProgressesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SoundscapeProgressesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SoundscapeProgressesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> themeId = const Value.absent(),
            Value<int> totalSessionCount = const Value.absent(),
            Value<int> currentStage = const Value.absent(),
            Value<String> unlockedLayers = const Value.absent(),
            Value<bool> isCustomMixUnlocked = const Value.absent(),
            Value<DateTime?> lastPlayedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SoundscapeProgressesCompanion(
            themeId: themeId,
            totalSessionCount: totalSessionCount,
            currentStage: currentStage,
            unlockedLayers: unlockedLayers,
            isCustomMixUnlocked: isCustomMixUnlocked,
            lastPlayedAt: lastPlayedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String themeId,
            Value<int> totalSessionCount = const Value.absent(),
            Value<int> currentStage = const Value.absent(),
            Value<String> unlockedLayers = const Value.absent(),
            Value<bool> isCustomMixUnlocked = const Value.absent(),
            Value<DateTime?> lastPlayedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SoundscapeProgressesCompanion.insert(
            themeId: themeId,
            totalSessionCount: totalSessionCount,
            currentStage: currentStage,
            unlockedLayers: unlockedLayers,
            isCustomMixUnlocked: isCustomMixUnlocked,
            lastPlayedAt: lastPlayedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SoundscapeProgressesTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $SoundscapeProgressesTable,
        SoundscapeProgress,
        $$SoundscapeProgressesTableFilterComposer,
        $$SoundscapeProgressesTableOrderingComposer,
        $$SoundscapeProgressesTableAnnotationComposer,
        $$SoundscapeProgressesTableCreateCompanionBuilder,
        $$SoundscapeProgressesTableUpdateCompanionBuilder,
        (
          SoundscapeProgress,
          BaseReferences<_$AppDatabase, $SoundscapeProgressesTable,
              SoundscapeProgress>
        ),
        SoundscapeProgress,
        PrefetchHooks Function()>;
typedef $$EasterEggFragmentsTableCreateCompanionBuilder
    = EasterEggFragmentsCompanion Function({
  required String eggId,
  required String title,
  required String triggerCondition,
  required String soundDescription,
  Value<bool> isUnlocked,
  Value<DateTime?> unlockedAt,
  Value<String?> equippedThemeId,
  Value<int> rowid,
});
typedef $$EasterEggFragmentsTableUpdateCompanionBuilder
    = EasterEggFragmentsCompanion Function({
  Value<String> eggId,
  Value<String> title,
  Value<String> triggerCondition,
  Value<String> soundDescription,
  Value<bool> isUnlocked,
  Value<DateTime?> unlockedAt,
  Value<String?> equippedThemeId,
  Value<int> rowid,
});

class $$EasterEggFragmentsTableFilterComposer
    extends Composer<_$AppDatabase, $EasterEggFragmentsTable> {
  $$EasterEggFragmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get eggId => $composableBuilder(
      column: $table.eggId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get triggerCondition => $composableBuilder(
      column: $table.triggerCondition,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get soundDescription => $composableBuilder(
      column: $table.soundDescription,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isUnlocked => $composableBuilder(
      column: $table.isUnlocked, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get equippedThemeId => $composableBuilder(
      column: $table.equippedThemeId,
      builder: (column) => ColumnFilters(column));
}

class $$EasterEggFragmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $EasterEggFragmentsTable> {
  $$EasterEggFragmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get eggId => $composableBuilder(
      column: $table.eggId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get triggerCondition => $composableBuilder(
      column: $table.triggerCondition,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get soundDescription => $composableBuilder(
      column: $table.soundDescription,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isUnlocked => $composableBuilder(
      column: $table.isUnlocked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equippedThemeId => $composableBuilder(
      column: $table.equippedThemeId,
      builder: (column) => ColumnOrderings(column));
}

class $$EasterEggFragmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EasterEggFragmentsTable> {
  $$EasterEggFragmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get eggId =>
      $composableBuilder(column: $table.eggId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get triggerCondition => $composableBuilder(
      column: $table.triggerCondition, builder: (column) => column);

  GeneratedColumn<String> get soundDescription => $composableBuilder(
      column: $table.soundDescription, builder: (column) => column);

  GeneratedColumn<bool> get isUnlocked => $composableBuilder(
      column: $table.isUnlocked, builder: (column) => column);

  GeneratedColumn<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => column);

  GeneratedColumn<String> get equippedThemeId => $composableBuilder(
      column: $table.equippedThemeId, builder: (column) => column);
}

class $$EasterEggFragmentsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $EasterEggFragmentsTable,
    EasterEggFragment,
    $$EasterEggFragmentsTableFilterComposer,
    $$EasterEggFragmentsTableOrderingComposer,
    $$EasterEggFragmentsTableAnnotationComposer,
    $$EasterEggFragmentsTableCreateCompanionBuilder,
    $$EasterEggFragmentsTableUpdateCompanionBuilder,
    (
      EasterEggFragment,
      BaseReferences<_$AppDatabase, $EasterEggFragmentsTable, EasterEggFragment>
    ),
    EasterEggFragment,
    PrefetchHooks Function()> {
  $$EasterEggFragmentsTableTableManager(
      _$AppDatabase db, $EasterEggFragmentsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EasterEggFragmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EasterEggFragmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EasterEggFragmentsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> eggId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> triggerCondition = const Value.absent(),
            Value<String> soundDescription = const Value.absent(),
            Value<bool> isUnlocked = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<String?> equippedThemeId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              EasterEggFragmentsCompanion(
            eggId: eggId,
            title: title,
            triggerCondition: triggerCondition,
            soundDescription: soundDescription,
            isUnlocked: isUnlocked,
            unlockedAt: unlockedAt,
            equippedThemeId: equippedThemeId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String eggId,
            required String title,
            required String triggerCondition,
            required String soundDescription,
            Value<bool> isUnlocked = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<String?> equippedThemeId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              EasterEggFragmentsCompanion.insert(
            eggId: eggId,
            title: title,
            triggerCondition: triggerCondition,
            soundDescription: soundDescription,
            isUnlocked: isUnlocked,
            unlockedAt: unlockedAt,
            equippedThemeId: equippedThemeId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$EasterEggFragmentsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $EasterEggFragmentsTable,
    EasterEggFragment,
    $$EasterEggFragmentsTableFilterComposer,
    $$EasterEggFragmentsTableOrderingComposer,
    $$EasterEggFragmentsTableAnnotationComposer,
    $$EasterEggFragmentsTableCreateCompanionBuilder,
    $$EasterEggFragmentsTableUpdateCompanionBuilder,
    (
      EasterEggFragment,
      BaseReferences<_$AppDatabase, $EasterEggFragmentsTable, EasterEggFragment>
    ),
    EasterEggFragment,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RunSessionRecordsTableTableManager get runSessionRecords =>
      $$RunSessionRecordsTableTableManager(_db, _db.runSessionRecords);
  $$SoundscapeProgressesTableTableManager get soundscapeProgresses =>
      $$SoundscapeProgressesTableTableManager(_db, _db.soundscapeProgresses);
  $$EasterEggFragmentsTableTableManager get easterEggFragments =>
      $$EasterEggFragmentsTableTableManager(_db, _db.easterEggFragments);
}
