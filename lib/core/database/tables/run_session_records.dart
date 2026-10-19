import 'package:drift/drift.dart';

/// 历史跑步与心流会话持久化数据表
class RunSessionRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get sessionDate => dateTime()();
  IntColumn get durationSeconds => integer()();
  TextColumn get preMood => text()();
  TextColumn get postMood => text()();
  RealColumn get resonanceSpm => real()();
  RealColumn get flowPercentage => real()();
  TextColumn get soundscapeThemeId => text()();
  IntColumn get soundscapeStage => integer()();
  RealColumn get mixBalance => real().withDefault(const Constant(0.0))();
  BoolColumn get hasGpsRoute => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
  IntColumn get highlightSnippetDurationSec => integer().withDefault(const Constant(15))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
