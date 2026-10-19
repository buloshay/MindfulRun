import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/easter_egg_fragments.dart';
import 'tables/run_session_records.dart';
import 'tables/soundscape_progresses.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  RunSessionRecords,
  SoundscapeProgresses,
  EasterEggFragments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();

        // 1. 初始化 MVP 首发 3 大核心音景进度
        await batch((batch) {
          batch.insertAll(
            soundscapeProgresses,
            [
              const SoundscapeProgressesCompanion(
                themeId: Value('moss_mist'),
                totalSessionCount: Value(0),
                currentStage: Value(1),
                unlockedLayers: Value('moss_ambience'),
                isCustomMixUnlocked: Value(false),
              ),
              const SoundscapeProgressesCompanion(
                themeId: Value('golden_dune'),
                totalSessionCount: Value(0),
                currentStage: Value(1),
                unlockedLayers: Value('dune_ambience'),
                isCustomMixUnlocked: Value(false),
              ),
              const SoundscapeProgressesCompanion(
                themeId: Value('abyssal_calm'),
                totalSessionCount: Value(0),
                currentStage: Value(1),
                unlockedLayers: Value('sea_ambience'),
                isCustomMixUnlocked: Value(false),
              ),
            ],
          );
        });

        // 2. 初始化 6 大天时彩蛋声音碎片图鉴
        await batch((batch) {
          batch.insertAll(
            easterEggFragments,
            [
              const EasterEggFragmentsCompanion(
                eggId: Value('dawn_chorus'),
                title: Value('《破晓初啼》'),
                triggerCondition: Value('本地时间 05:00 - 06:59 期间起跑'),
                soundDescription: Value('清晨露珠滴落声 + 远林第一声知更鸟鸣，卡片带晨曦金边'),
                isUnlocked: Value(false),
              ),
              const EasterEggFragmentsCompanion(
                eggId: Value('rain_on_banana'),
                title: Value('《雨落芭蕉》'),
                triggerCondition: Value('实时天气为小雨 / 阵雨 / 雷阵雨或雨后 1 小时内'),
                soundDescription: Value('极具包裹感的屋檐落雨声与湿润泥土气息高频泛音'),
                isUnlocked: Value(false),
              ),
              const EasterEggFragmentsCompanion(
                eggId: Value('golden_sunset'),
                title: Value('《落日熔金》'),
                triggerCondition: Value('本地日落前后 30 分钟黄金时刻（Golden Hour）起跑'),
                soundDescription: Value('温暖复古黑胶底噪 + 大调九和弦金色余晖铺底'),
                isUnlocked: Value(false),
              ),
              const EasterEggFragmentsCompanion(
                eggId: Value('midnight_radio'),
                title: Value('《午夜电台》'),
                triggerCondition: Value('本地时间 21:30 - 02:00 期间夜间漫步'),
                soundDescription: Value('Lo-Fi 暖绒电台微弱电流声 + 深夜城市远方列车低频共鸣'),
                isUnlocked: Value(false),
              ),
              const EasterEggFragmentsCompanion(
                eggId: Value('wind_rises'),
                title: Value('《微风起时》'),
                triggerCondition: Value('实时风速 ≥ 15 km/h 的有风天气'),
                soundDescription: Value('竹林沙沙作响与空灵木质风铃随步频摆动声'),
                isUnlocked: Value(false),
              ),
              const EasterEggFragmentsCompanion(
                eggId: Value('full_moon_tide'),
                title: Value('《满月潮汐》'),
                triggerCondition: Value('农历十五/十六（满月夜）晚间出门'),
                soundDescription: Value('引力共鸣般的 432Hz 颂钵泛音与温柔海浪涨落'),
                isUnlocked: Value(false),
              ),
            ],
          );
        });
      },
    );
  }

  static QueryExecutor _openConnection() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return NativeDatabase.memory();
    }
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'mindful_run.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
