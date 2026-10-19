import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/core/database/app_database.dart';
import 'package:mindful_run/core/database/database_repository.dart';
import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/audio_engine/domain/audio_stem_targets.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';
import 'package:mindful_run/features/flow_runner/application/flow_session_notifier.dart';
import 'package:mindful_run/features/flow_runner/domain/run_session_state.dart';
import 'package:mindful_run/features/flow_runner/presentation/frequency_card_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 3 数据库与仓库持久化单元测试', () {
    late AppDatabase db;
    late DatabaseRepository repo;

    setUp(() {
      // 使用独立的内存数据库，每次测试均具备全新的隔离环境
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('1. 数据库初始化种子数据校验 (3大首发音景 + 6枚天时彩蛋)', () async {
      // 触发初始迁移
      final progresses = await repo.watchAllProgresses().first;
      expect(progresses.length, 3);

      final mossMist = progresses.firstWhere((p) => p.themeId == 'moss_mist');
      expect(mossMist.totalSessionCount, 0);
      expect(mossMist.currentStage, 1);
      expect(mossMist.unlockedLayers, 'moss_ambience');
      expect(mossMist.isCustomMixUnlocked, isFalse);

      final eggs = await repo.getAllEasterEggs();
      expect(eggs.length, 6);
      expect(eggs.every((e) => !e.isUnlocked), isTrue);
      expect(eggs.any((e) => e.eggId == 'dawn_chorus'), isTrue);
      expect(eggs.any((e) => e.eggId == 'rain_on_banana'), isTrue);
      expect(eggs.any((e) => e.eggId == 'golden_sunset'), isTrue);
      expect(eggs.any((e) => e.eggId == 'midnight_radio'), isTrue);
      expect(eggs.any((e) => e.eggId == 'wind_rises'), isTrue);
      expect(eggs.any((e) => e.eggId == 'full_moon_tide'), isTrue);
    });

    test('2. 跑步会话持久化与 CRUD 操作完整性', () async {
      final now = DateTime.now();
      final result = await repo.saveRunSession(
        sessionDate: now,
        durationSeconds: 900,
        preMood: '🌪️ 脑子很乱',
        postMood: '🌊 平静舒展',
        resonanceSpm: 142.5,
        flowPercentage: 0.82,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 1,
        mixBalance: 0.2,
        hasGpsRoute: false,
        note: '今天傍晚微风徐徐，整个人彻底松弛下来。',
      );

      expect(result.savedRecord.id, greaterThan(0));
      expect(result.savedRecord.durationSeconds, 900);
      expect(result.savedRecord.preMood, '🌪️ 脑子很乱');
      expect(result.savedRecord.postMood, '🌊 平静舒展');
      expect(result.savedRecord.resonanceSpm, closeTo(142.5, 0.01));
      expect(result.savedRecord.note, contains('今天傍晚微风徐徐'));
      expect(result.savedRecord.hasGpsRoute, isFalse);

      // 查询所有会话
      final sessions = await repo.getAllSessions();
      expect(sessions.length, 1);
      expect(sessions.first.id, result.savedRecord.id);

      // 删除会话
      final deletedCount = await repo.deleteSession(result.savedRecord.id);
      expect(deletedCount, 1);

      final remaining = await repo.getAllSessions();
      expect(remaining.isEmpty, isTrue);
    });

    test('3. 音景生态 4 阶图层生长累积 (0 -> 1 -> 3 -> 6) 与永不倒退原则', () async {
      // 第 1 次出门：0 -> 1 次，跃迁至 Stage 2 (萌芽)
      final res1 = await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 600,
        preMood: '🔋 疲惫倦怠',
        postMood: '🍃 清爽松弛',
        resonanceSpm: 135.0,
        flowPercentage: 0.75,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 1,
      );
      expect(res1.progress.totalSessionCount, 1);
      expect(res1.progress.currentStage, 2);
      expect(res1.isStageUpgraded, isTrue);
      expect(res1.progress.unlockedLayers, contains('moss_pulse'));
      expect(res1.progress.isCustomMixUnlocked, isFalse);

      // 第 2 次出门：1 -> 2 次，维持在 Stage 2 (未晋级)
      final res2 = await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 600,
        preMood: '🍃 只想吹风',
        postMood: '✨ 能量充沛',
        resonanceSpm: 138.0,
        flowPercentage: 0.80,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 2,
      );
      expect(res2.progress.totalSessionCount, 2);
      expect(res2.progress.currentStage, 2);
      expect(res2.isStageUpgraded, isFalse);

      // 第 3 次出门：2 -> 3 次，跃迁至 Stage 3 (共生，解锁大提琴铺底)
      final res3 = await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 900,
        preMood: '🌪️ 脑子很乱',
        postMood: '🌊 平静舒展',
        resonanceSpm: 140.0,
        flowPercentage: 0.85,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 2,
      );
      expect(res3.progress.totalSessionCount, 3);
      expect(res3.progress.currentStage, 3);
      expect(res3.isStageUpgraded, isTrue);
      expect(res3.progress.unlockedLayers, contains('moss_pad'));
      expect(res3.newlyUnlockedLayerTitle, contains('大提琴'));

      // 第 4、5 次出门：维持 Stage 3
      await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 600,
        preMood: '🍃 只想吹风',
        postMood: '🌊 平静舒展',
        resonanceSpm: 135.0,
        flowPercentage: 0.75,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 3,
      );
      await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 600,
        preMood: '🍃 只想吹风',
        postMood: '🌊 平静舒展',
        resonanceSpm: 135.0,
        flowPercentage: 0.75,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 3,
      );

      // 第 6 次出门：5 -> 6 次，跃迁至 Stage 4 (完满，解锁远方鲸鸣与自定义混音特权)
      final res6 = await repo.saveRunSession(
        sessionDate: DateTime.now(),
        durationSeconds: 1200,
        preMood: '🌪️ 脑子很乱',
        postMood: '🌅 通透释怀',
        resonanceSpm: 145.0,
        flowPercentage: 0.90,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 3,
      );
      expect(res6.progress.totalSessionCount, 6);
      expect(res6.progress.currentStage, 4);
      expect(res6.isStageUpgraded, isTrue);
      expect(res6.progress.unlockedLayers, contains('moss_sparkles'));
      expect(res6.progress.isCustomMixUnlocked, isTrue);

      // 永不倒退原则验证
      final currentProgress = await repo.getProgress('moss_mist');
      expect(currentProgress?.currentStage, 4);
      expect(currentProgress?.isCustomMixUnlocked, isTrue);
    });

    test('4. 天时彩蛋条件自动捕获判定', () async {
      // 4.1 清晨破晓初啼 (06:20)
      final dawnTime = DateTime(2026, 10, 18, 6, 20);
      final unlockedDawn = await repo.checkAndUnlockContextualEggs(runTime: dawnTime);
      expect(unlockedDawn.any((e) => e.eggId == 'dawn_chorus'), isTrue);

      // 4.2 雨落芭蕉 (天气含有雨)
      final rainTime = DateTime(2026, 10, 18, 14, 0);
      final unlockedRain = await repo.checkAndUnlockContextualEggs(
        runTime: rainTime,
        weatherCondition: '雷阵雨转阴',
      );
      expect(unlockedRain.any((e) => e.eggId == 'rain_on_banana'), isTrue);

      // 4.3 午夜电台 (22:45)
      final nightTime = DateTime(2026, 10, 18, 22, 45);
      final unlockedNight = await repo.checkAndUnlockContextualEggs(runTime: nightTime);
      expect(unlockedNight.any((e) => e.eggId == 'midnight_radio'), isTrue);

      // 4.4 微风起时 (风速 18.5 km/h)
      final windTime = DateTime(2026, 10, 18, 16, 0);
      final unlockedWind = await repo.checkAndUnlockContextualEggs(
        runTime: windTime,
        windSpeedKmh: 18.5,
      );
      expect(unlockedWind.any((e) => e.eggId == 'wind_rises'), isTrue);

      // 4.5 满月潮汐
      final moonTime = DateTime(2026, 10, 18, 20, 0);
      final unlockedMoon = await repo.checkAndUnlockContextualEggs(
        runTime: moonTime,
        isFullMoon: true,
      );
      expect(unlockedMoon.any((e) => e.eggId == 'full_moon_tide'), isTrue);
    });
  });

  group('Phase 3 Riverpod Provider 状态联动测试', () {
    late AppDatabase db;
    late DatabaseRepository repo;
    late AdaptiveAudioService audioService;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
      audioService = AdaptiveAudioService(
        audioBackend: ProgrammaticSynthesizerBackend(),
        cadenceFilter: CadenceFilter(),
      );
      await audioService.init();

      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          databaseRepositoryProvider.overrideWithValue(repo),
          adaptiveAudioServiceProvider.overrideWithValue(audioService),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      audioService.dispose();
      await db.close();
    });

    test('FlowSessionNotifier 联动 DatabaseRepository 完成保存并重置状态', () async {
      final sessionNotifier = container.read(flowSessionProvider.notifier);

      // 模拟进入伴跑态并产生数据
      sessionNotifier.selectPreMood(MoodPreset.tired);
      await sessionNotifier.startLaunching();
      sessionNotifier.completeLaunch();

      expect(sessionNotifier.state.step, FlowStep.inRunFlow);

      // 结束跑步进入 S4
      await sessionNotifier.finishRunSession();
      expect(sessionNotifier.state.step, FlowStep.checkOut);

      // 选择跑后情绪进入 S5
      sessionNotifier.selectPostMood('🌊 平静舒展');
      expect(sessionNotifier.state.step, FlowStep.frequencyCard);

      // S5 点击保存日签
      final saveResult = await sessionNotifier.saveAndCompleteSession(
        note: '伴随暮色森林，疲倦完全消散。',
      );

      expect(saveResult, isNotNull);
      expect(saveResult!.savedRecord.note, contains('暮色森林'));
      expect(saveResult.progress.totalSessionCount, 1);
      expect(saveResult.newlyUnlockedEasterEggs, isNotNull);

      // 状态机重置至待机态
      expect(sessionNotifier.state.step, FlowStep.idle);

      // 数据库中已有 1 条记录
      final allSessions = await repo.getAllSessions();
      expect(allSessions.length, 1);
    });
  });

  group('Phase 3 黑胶日签卡片 UI 与导出 Widget 测试', () {
    late AppDatabase db;
    late DatabaseRepository repo;
    late AdaptiveAudioService audioService;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
      audioService = AdaptiveAudioService(
        audioBackend: ProgrammaticSynthesizerBackend(),
        cadenceFilter: CadenceFilter(),
      );
      await audioService.init();
    });

    tearDown(() async {
      audioService.dispose();
      await db.close();
    });

    testWidgets('1. S5 今日频率卡片核心视觉与无 GPS 声波年轮渲染', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            databaseRepositoryProvider.overrideWithValue(repo),
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: FrequencyCardSheet(
                palette: PaletteToken.sunset,
              ),
            ),
          ),
        ),
      );

      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
      await container.read(flowSessionProvider.notifier).finishRunSession();
      await tester.pumpAndSettle();

      // 处于 S4 态
      expect(find.text('伴跑结束 · 呼吸已平复'), findsOneWidget);
      expect(find.text('🌊 平静舒展'), findsOneWidget);

      // 点击情绪胶囊跃迁至 S5 黑胶日签结算页
      await tester.tap(find.text('🌊 平静舒展'));
      await tester.pumpAndSettle();

      // 验证卡片头部与核心文本
      expect(find.text('今日频率'), findsOneWidget);
      expect(find.text('OCT 18 · SUNDAY EVENING'), findsOneWidget);
      expect(find.text('▶ 0:15 聆听今日专属混音切片'), findsOneWidget);
      expect(find.text('情绪流动'), findsOneWidget);
      expect(find.text('伴随时间'), findsOneWidget);
      expect(find.text('共鸣步频'), findsOneWidget);
      expect(find.text('✨ 保存日签并收入印记馆'), findsOneWidget);

      // 验证 CustomPaint（同心声波年轮艺术封面）稳定渲染
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('2. 通过 RepaintBoundary 导出高清 PNG 图片并展示预览对话框', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            databaseRepositoryProvider.overrideWithValue(repo),
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: FrequencyCardSheet(
                palette: PaletteToken.sunset,
              ),
            ),
          ),
        ),
      );

      final container2 = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
      await container2.read(flowSessionProvider.notifier).finishRunSession();
      await tester.pumpAndSettle();

      // 切换至 S5
      await tester.tap(find.text('🌊 平静舒展'));
      await tester.pumpAndSettle();

      // 查找导出按钮并通过 runAsync 执行底层 Skia/Impeller 光栅化导出
      final exportButton = find.byKey(const ValueKey('export_card_button'));
      expect(exportButton, findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(exportButton);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();

      // 验证弹出导出预览对话框与渲染图片
      expect(find.text('今日黑胶日签 · 导出预览'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      expect(find.text('完成'), findsOneWidget);

      // 验证导出的高清 PNG 字节流真实有效
      final sheetState = tester.state<FrequencyCardSheetState>(find.byType(FrequencyCardSheet));
      expect(sheetState.lastExportedBytes, isNotNull);
      expect(sheetState.lastExportedBytes!.length, greaterThan(100));

      // 点击完成关闭预览
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(find.text('今日黑胶日签 · 导出预览'), findsNothing);
    });

    testWidgets('3. 随笔记录输入与点击「保存并存入印记」完成持久化闭环', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            databaseRepositoryProvider.overrideWithValue(repo),
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(
                home: Scaffold(
                  body: FrequencyCardSheet(
                    palette: PaletteToken.sunset,
                  ),
                ),
              );
            },
          ),
        ),
      );

      await container.read(flowSessionProvider.notifier).finishRunSession();
      await tester.pumpAndSettle();

      // 进入 S5
      await tester.tap(find.text('🌊 平静舒展'));
      await tester.pumpAndSettle();

      // 展开随笔输入栏并输入随笔
      final notePrompt = find.text('🎙️ 留下一句此刻的随笔或心境...');
      expect(notePrompt, findsOneWidget);

      await tester.tap(notePrompt);
      await tester.pumpAndSettle();

      final textField = find.byType(TextField);
      expect(textField, findsOneWidget);

      await tester.enterText(textField, '今天跑了 15 分钟，脚步轻盈，脑子完全放空。');
      await tester.pumpAndSettle();

      // 点击保存日签并收入印记馆
      final saveButton = find.text('✨ 保存日签并收入印记馆');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // 验证状态重置至 S1 待机态
      expect(container.read(flowSessionProvider).step, FlowStep.idle);

      // 验证本地数据库中记录已保存
      final records = await repo.getAllSessions();
      expect(records.length, 1);
      expect(records.first.note, '今天跑了 15 分钟，脚步轻盈，脑子完全放空。');

      // 验证当前音景出门次数已累加为 1，且晋升为 Stage 2
      final progress = await repo.getProgress('moss_mist');
      expect(progress?.totalSessionCount, 1);
      expect(progress?.currentStage, 2);
    });
  });
}
