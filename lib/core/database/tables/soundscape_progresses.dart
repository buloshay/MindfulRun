import 'package:drift/drift.dart';

/// 音景生长演化与图层解锁进度表
@DataClassName('SoundscapeProgress')
class SoundscapeProgresses extends Table {
  TextColumn get themeId => text()();
  IntColumn get totalSessionCount => integer().withDefault(const Constant(0))();
  IntColumn get currentStage => integer().withDefault(const Constant(1))();
  TextColumn get unlockedLayers => text().withDefault(const Constant(''))();
  BoolColumn get isCustomMixUnlocked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {themeId};
}
