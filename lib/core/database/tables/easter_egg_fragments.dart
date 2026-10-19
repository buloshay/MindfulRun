import 'package:drift/drift.dart';

/// 天时彩蛋声音碎片图鉴表
class EasterEggFragments extends Table {
  TextColumn get eggId => text()();
  TextColumn get title => text()();
  TextColumn get triggerCondition => text()();
  TextColumn get soundDescription => text()();
  BoolColumn get isUnlocked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get unlockedAt => dateTime().nullable()();
  TextColumn get equippedThemeId => text().nullable()();

  @override
  Set<Column> get primaryKey => {eggId};
}
