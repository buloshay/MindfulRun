import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// 保存跑步会话的综合返回结果
class SaveSessionResult {
  final RunSessionRecord savedRecord;
  final SoundscapeProgress progress;
  final bool isStageUpgraded;
  final int newlyUnlockedStage;
  final String? newlyUnlockedLayerTitle;
  final List<EasterEggFragment> newlyUnlockedEasterEggs;

  const SaveSessionResult({
    required this.savedRecord,
    required this.progress,
    required this.isStageUpgraded,
    required this.newlyUnlockedStage,
    this.newlyUnlockedLayerTitle,
    this.newlyUnlockedEasterEggs = const [],
  });
}

/// MindfulRun 本地数据仓储层
class DatabaseRepository {
  final AppDatabase _db;

  DatabaseRepository(this._db);

  AppDatabase get db => _db;

  /// 根据出门次数推导当前音景演化阶级 (1~4 阶)
  static int deriveStageFromCount(int sessionCount) {
    if (sessionCount >= 6) return 4;
    if (sessionCount >= 3) return 3;
    if (sessionCount >= 1) return 2;
    return 1;
  }

  /// 获取对应音景各阶段解锁的图层 ID 列表
  static List<String> getLayersForThemeAndStage(String themeId, int stage) {
    switch (themeId) {
      case 'moss_mist':
        switch (stage) {
          case 1:
            return ['moss_ambience'];
          case 2:
            return ['moss_ambience', 'moss_pulse'];
          case 3:
            return ['moss_ambience', 'moss_pulse', 'moss_pad'];
          case 4:
          default:
            return ['moss_ambience', 'moss_pulse', 'moss_pad', 'moss_sparkles'];
        }
      case 'golden_dune':
        switch (stage) {
          case 1:
            return ['dune_ambience'];
          case 2:
            return ['dune_ambience', 'dune_pad'];
          case 3:
            return ['dune_ambience', 'dune_pad', 'dune_pulse'];
          case 4:
          default:
            return ['dune_ambience', 'dune_pad', 'dune_pulse', 'dune_sparkles'];
        }
      case 'abyssal_calm':
        switch (stage) {
          case 1:
            return ['sea_ambience'];
          case 2:
            return ['sea_ambience', 'sea_pulse'];
          case 3:
            return ['sea_ambience', 'sea_pulse', 'sea_pad'];
          case 4:
          default:
            return ['sea_ambience', 'sea_pulse', 'sea_pad', 'sea_sparkles'];
        }
      default:
        return ['default_ambience'];
    }
  }

  /// 获取阶段对应解锁新声音描述
  static String getStageUnlockTitle(String themeId, int stage) {
    switch (themeId) {
      case 'moss_mist':
        switch (stage) {
          case 2:
            return '林间清澈溪流与木质马林巴律动';
          case 3:
            return '大提琴温暖低音铺底和弦';
          case 4:
            return '远方山谷空灵鲸鸣与泛音风铃';
          default:
            return '松林微风与落叶白噪';
        }
      case 'golden_dune':
        switch (stage) {
          case 2:
            return '模拟磁带质感暖色合成器';
          case 3:
            return '柔和手碟 (Hang Drum) 律动脉冲';
          case 4:
            return '暮色星群竖琴泛音琶音';
          default:
            return '旷野暖风与细沙流动';
        }
      case 'abyssal_calm':
        switch (stage) {
          case 2:
            return '深海声呐质感温柔低频脉冲';
          case 3:
            return '空灵水晶颂钵绵长共鸣';
          case 4:
            return '深海发光水母清脆泛音与鲸歌';
          default:
            return '远洋潮汐呼吸与水下包裹白噪';
        }
      default:
        return '新声音图层';
    }
  }

  /// 1. 保存跑步会话并累加音景演化计数
  Future<SaveSessionResult> saveRunSession({
    required DateTime sessionDate,
    required int durationSeconds,
    required String preMood,
    required String postMood,
    required double resonanceSpm,
    required double flowPercentage,
    required String soundscapeThemeId,
    required int soundscapeStage,
    double mixBalance = 0.0,
    bool hasGpsRoute = false,
    String? note,
    int highlightSnippetDurationSec = 15,
    List<EasterEggFragment> newlyUnlockedEasterEggs = const [],
  }) async {
    return _db.transaction(() async {
      // 1.1 插入会话记录
      final companion = RunSessionRecordsCompanion.insert(
        sessionDate: sessionDate,
        durationSeconds: durationSeconds,
        preMood: preMood,
        postMood: postMood,
        resonanceSpm: resonanceSpm,
        flowPercentage: flowPercentage,
        soundscapeThemeId: soundscapeThemeId,
        soundscapeStage: soundscapeStage,
        mixBalance: Value(mixBalance),
        hasGpsRoute: Value(hasGpsRoute),
        note: Value(note),
        highlightSnippetDurationSec: Value(highlightSnippetDurationSec),
        createdAt: Value(DateTime.now()),
      );

      final recordId = await _db.into(_db.runSessionRecords).insert(companion);
      final savedRecord = await (_db.select(_db.runSessionRecords)
            ..where((tbl) => tbl.id.equals(recordId)))
          .getSingle();

      // 1.2 查询或初始化音景生长进度
      final existingProgress = await (_db.select(_db.soundscapeProgresses)
            ..where((tbl) => tbl.themeId.equals(soundscapeThemeId)))
          .getSingleOrNull();

      final previousCount = existingProgress?.totalSessionCount ?? 0;
      final previousStage = existingProgress?.currentStage ?? 1;

      final newCount = previousCount + 1;
      final derivedStage = deriveStageFromCount(newCount);
      // 永不倒退原则：只增不减
      final newStage = derivedStage > previousStage ? derivedStage : previousStage;
      final isUpgraded = newStage > previousStage;

      final unlockedLayers = getLayersForThemeAndStage(soundscapeThemeId, newStage).join(',');
      final isCustomMixUnlocked = newStage >= 4;

      final updatedProgress = SoundscapeProgress(
        themeId: soundscapeThemeId,
        totalSessionCount: newCount,
        currentStage: newStage,
        unlockedLayers: unlockedLayers,
        isCustomMixUnlocked: isCustomMixUnlocked,
        lastPlayedAt: sessionDate,
      );

      await _db.into(_db.soundscapeProgresses).insertOnConflictUpdate(updatedProgress);

      return SaveSessionResult(
        savedRecord: savedRecord,
        progress: updatedProgress,
        isStageUpgraded: isUpgraded,
        newlyUnlockedStage: newStage,
        newlyUnlockedLayerTitle: isUpgraded ? getStageUnlockTitle(soundscapeThemeId, newStage) : null,
        newlyUnlockedEasterEggs: newlyUnlockedEasterEggs,
      );
    });
  }

  /// 2. 获取所有历史会话（按日期倒序）
  Future<List<RunSessionRecord>> getAllSessions() {
    return (_db.select(_db.runSessionRecords)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.sessionDate)]))
        .get();
  }

  /// 监听历史会话数据流（按日期倒序）
  Stream<List<RunSessionRecord>> watchAllSessions() {
    return (_db.select(_db.runSessionRecords)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.sessionDate)]))
        .watch();
  }

  /// 根据 ID 删除某条会话
  Future<int> deleteSession(int id) {
    return (_db.delete(_db.runSessionRecords)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// 3. 查询单个音景的生长演化进度
  Future<SoundscapeProgress?> getProgress(String themeId) {
    return (_db.select(_db.soundscapeProgresses)
          ..where((tbl) => tbl.themeId.equals(themeId)))
        .getSingleOrNull();
  }

  /// 监听单个音景的演化进度流
  Stream<SoundscapeProgress?> watchProgress(String themeId) {
    return (_db.select(_db.soundscapeProgresses)
          ..where((tbl) => tbl.themeId.equals(themeId)))
        .watchSingleOrNull();
  }

  /// 监听所有音景演化进度流
  Stream<List<SoundscapeProgress>> watchAllProgresses() {
    return _db.select(_db.soundscapeProgresses).watch();
  }

  /// 4. 查询与监听天时彩蛋碎片
  Future<List<EasterEggFragment>> getAllEasterEggs() {
    return _db.select(_db.easterEggFragments).get();
  }

  Stream<List<EasterEggFragment>> watchAllEasterEggs() {
    return _db.select(_db.easterEggFragments).watch();
  }

  /// 手动或条件解锁某枚天时彩蛋
  Future<bool> unlockEasterEgg(String eggId, {DateTime? unlockedAt}) async {
    final egg = await (_db.select(_db.easterEggFragments)
          ..where((tbl) => tbl.eggId.equals(eggId)))
        .getSingleOrNull();

    if (egg == null || egg.isUnlocked) {
      return false;
    }

    final updated = egg.copyWith(
      isUnlocked: true,
      unlockedAt: Value(unlockedAt ?? DateTime.now()),
    );
    await _db.update(_db.easterEggFragments).replace(updated);
    return true;
  }

  /// 根据起跑时的时间、天气自动判定并解锁对应天时彩蛋
  Future<List<EasterEggFragment>> checkAndUnlockContextualEggs({
    required DateTime runTime,
    String? weatherCondition,
    double? windSpeedKmh,
    bool isFullMoon = false,
  }) async {
    final unlockedList = <EasterEggFragment>[];

    // #01 破晓初啼 (05:00 - 06:59)
    if (runTime.hour >= 5 && runTime.hour < 7) {
      final success = await unlockEasterEgg('dawn_chorus', unlockedAt: runTime);
      if (success) {
        final egg = await (_db.select(_db.easterEggFragments)
              ..where((tbl) => tbl.eggId.equals('dawn_chorus')))
            .getSingle();
        unlockedList.add(egg);
      }
    }

    // #02 雨落芭蕉 (雨天)
    final weather = weatherCondition?.toLowerCase() ?? '';
    if (weather.contains('雨') || weather.contains('rain') || weather.contains('drizzle')) {
      final success = await unlockEasterEgg('rain_on_banana', unlockedAt: runTime);
      if (success) {
        final egg = await (_db.select(_db.easterEggFragments)
              ..where((tbl) => tbl.eggId.equals('rain_on_banana')))
            .getSingle();
        unlockedList.add(egg);
      }
    }

    // #04 午夜电台 (21:30 - 02:00)
    final isNight = (runTime.hour == 21 && runTime.minute >= 30) ||
        runTime.hour >= 22 ||
        runTime.hour < 2;
    if (isNight) {
      final success = await unlockEasterEgg('midnight_radio', unlockedAt: runTime);
      if (success) {
        final egg = await (_db.select(_db.easterEggFragments)
              ..where((tbl) => tbl.eggId.equals('midnight_radio')))
            .getSingle();
        unlockedList.add(egg);
      }
    }

    // #05 微风起时 (风速 >= 15 km/h)
    if (windSpeedKmh != null && windSpeedKmh >= 15.0) {
      final success = await unlockEasterEgg('wind_rises', unlockedAt: runTime);
      if (success) {
        final egg = await (_db.select(_db.easterEggFragments)
              ..where((tbl) => tbl.eggId.equals('wind_rises')))
            .getSingle();
        unlockedList.add(egg);
      }
    }

    // #06 满月潮汐
    if (isFullMoon) {
      final success = await unlockEasterEgg('full_moon_tide', unlockedAt: runTime);
      if (success) {
        final egg = await (_db.select(_db.easterEggFragments)
              ..where((tbl) => tbl.eggId.equals('full_moon_tide')))
            .getSingle();
        unlockedList.add(egg);
      }
    }

    return unlockedList;
  }
}

/// 全局数据库实例 Provider
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// 本地仓储服务 Provider
final databaseRepositoryProvider = Provider<DatabaseRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DatabaseRepository(db);
});

/// 历史跑步会话列表 StreamProvider (响应式)
final historySessionsStreamProvider = StreamProvider<List<RunSessionRecord>>((ref) {
  final repo = ref.watch(databaseRepositoryProvider);
  return repo.watchAllSessions();
});

/// 所有音景演化进度 StreamProvider (响应式)
final soundscapeProgressListStreamProvider =
    StreamProvider<List<SoundscapeProgress>>((ref) {
  final repo = ref.watch(databaseRepositoryProvider);
  return repo.watchAllProgresses();
});

/// 单个音景演化进度 StreamProvider (根据 themeId 动态监听)
final singleThemeProgressStreamProvider =
    StreamProvider.family<SoundscapeProgress?, String>((ref, themeId) {
  final repo = ref.watch(databaseRepositoryProvider);
  return repo.watchProgress(themeId);
});

/// 单个音景演化进度 FutureProvider (无 StreamQuery 定时器副作用)
final singleThemeProgressFutureProvider =
    FutureProvider.family<SoundscapeProgress?, String>((ref, themeId) async {
  final repo = ref.watch(databaseRepositoryProvider);
  return repo.getProgress(themeId);
});

/// 天时彩蛋碎片图鉴 StreamProvider
final easterEggsStreamProvider = StreamProvider<List<EasterEggFragment>>((ref) {
  final repo = ref.watch(databaseRepositoryProvider);
  return repo.watchAllEasterEggs();
});
