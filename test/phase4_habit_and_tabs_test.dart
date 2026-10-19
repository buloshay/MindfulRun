import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindful_run/core/database/app_database.dart';
import 'package:mindful_run/core/database/database_repository.dart';
import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/sanctuary/application/habit_progression_service.dart';
import 'package:mindful_run/features/sanctuary/presentation/mood_spectrum_jar.dart';
import 'package:mindful_run/features/sanctuary/presentation/sanctuary_screen.dart';
import 'package:mindful_run/features/sanctuary/presentation/weekly_rhythm_ring.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';
import 'package:mindful_run/features/soundscapes/application/sanctuary_timer_notifier.dart';
import 'package:mindful_run/features/soundscapes/presentation/soundscapes_screen.dart';
import 'package:mindful_run/features/soundscapes/presentation/stem_tree_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4 习惯养成业务服务 (HabitProgressionService) 单元测试', () {
    late AppDatabase db;
    late DatabaseRepository repo;
    late HabitProgressionService habitService;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
      habitService = HabitProgressionService(repo);
    });

    tearDown(() async {
      await db.close();
    });

    test('1. 单次有效出门时长判定：默认 >= 8 分钟，疲惫微习惯保底 >= 3 分钟', () {
      // 1.1 默认无疲惫心情，需满 8 分钟 (480s)
      expect(habitService.isValidOuting(480), isTrue);
      expect(habitService.isValidOuting(500), isTrue);
      expect(habitService.isValidOuting(479), isFalse);
      expect(habitService.isValidOuting(180), isFalse);

      // 1.2 携带疲惫倦怠心情胶囊，开启微习惯保底只需满 3 分钟 (180s)
      expect(
        habitService.isValidOuting(180, preMood: '🔋 疲惫倦怠'),
        isTrue,
      );
      expect(
        habitService.isValidOuting(240, preMood: '疲惫倦怠'),
        isTrue,
      );
      expect(
        habitService.isValidOuting(179, preMood: '🔋 疲惫倦怠'),
        isFalse,
      );

      // 1.3 若微习惯保底关闭，即使疲惫也需要满 8 分钟
      expect(
        habitService.isValidOuting(
          180,
          preMood: '🔋 疲惫倦怠',
          microFallbackEnabled: false,
        ),
        isFalse,
      );
      expect(
        habitService.isValidOuting(
          480,
          preMood: '🔋 疲惫倦怠',
          microFallbackEnabled: false,
        ),
        isTrue,
      );

      // 1.4 自定义时长阈值 (例如设置中心调为 5 分钟 = 300s)
      expect(
        habitService.isValidOuting(300, minValidDurationMinutes: 5),
        isTrue,
      );
      expect(
        habitService.isValidOuting(299, minValidDurationMinutes: 5),
        isFalse,
      );
    });

    test('2. 弹性周节律水滴计算：自然周筛选、3/3 目标完成度、晶石奖励与水滴融合模型', () {
      // 设定当前基准时间为周三中午
      final nowWednesday = DateTime(2026, 10, 21, 12, 0); // 2026-10-21 是周三
      // 本周周一应为 2026-10-19 00:00:00, 周日为 2026-10-25 23:59:59

      final sessions = [
        // 属于本周一的有效会话 (15分钟)
        RunSessionRecord(
          id: 1,
          sessionDate: DateTime(2026, 10, 19, 18, 30),
          durationSeconds: 900,
          preMood: '🌪️ 脑子很乱',
          postMood: '🌊 平静舒展',
          resonanceSpm: 140.0,
          flowPercentage: 0.85,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 1,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 19, 18, 45),
        ),
        // 属于本周二的疲惫微习惯有效会话 (4分钟)
        RunSessionRecord(
          id: 2,
          sessionDate: DateTime(2026, 10, 20, 20, 0),
          durationSeconds: 240,
          preMood: '🔋 疲惫倦怠',
          postMood: '✨ 能量充沛',
          resonanceSpm: 120.0,
          flowPercentage: 0.70,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 2,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 20, 20, 5),
        ),
        // 上周日会话 (不应计入本周)
        RunSessionRecord(
          id: 3,
          sessionDate: DateTime(2026, 10, 18, 19, 0),
          durationSeconds: 1200,
          preMood: '🍃 只想吹风',
          postMood: '🌊 平静舒展',
          resonanceSpm: 135.0,
          flowPercentage: 0.90,
          soundscapeThemeId: 'golden_dune',
          soundscapeStage: 1,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 18, 19, 20),
        ),
        // 本周无效短会话 (仅 2 分钟且无疲惫保底)
        RunSessionRecord(
          id: 4,
          sessionDate: DateTime(2026, 10, 21, 8, 0),
          durationSeconds: 120,
          preMood: '🍃 只想吹风',
          postMood: '🌊 平静舒展',
          resonanceSpm: 110.0,
          flowPercentage: 0.40,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 2,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 21, 8, 3),
        ),
      ];

      // 2.1 统计本周完成 2 / 3 滴
      final rhythm = habitService.calculateWeeklyRhythm(
        allSessions: sessions,
        referenceDate: nowWednesday,
      );

      expect(rhythm.completedCount, 2);
      expect(rhythm.targetCount, 3);
      expect((rhythm.completionRatio - 2 / 3).abs() < 1e-4, isTrue);
      expect(rhythm.isGoalMet, isFalse);
      expect(rhythm.bonusResonanceDrops, 0);
      expect(rhythm.dropStatuses.length, 3);
      expect(rhythm.dropStatuses[0].isCompleted, isTrue);
      expect(rhythm.dropStatuses[1].isCompleted, isTrue);
      expect(rhythm.dropStatuses[2].isCompleted, isFalse);
      expect(rhythm.dropStatuses[2].isNext, isTrue);

      // 2.2 增加第 3 次有效出门达成 3/3 圆满节律
      final sessions3 = List<RunSessionRecord>.from(sessions)
        ..add(
          RunSessionRecord(
            id: 5,
            sessionDate: DateTime(2026, 10, 21, 18, 0),
            durationSeconds: 600,
            preMood: '🍃 只想吹风',
            postMood: '🌅 通透释怀',
            resonanceSpm: 145.0,
            flowPercentage: 0.95,
            soundscapeThemeId: 'moss_mist',
            soundscapeStage: 2,
            mixBalance: 0.0,
            hasGpsRoute: false,
            highlightSnippetDurationSec: 15,
            createdAt: DateTime(2026, 10, 21, 18, 10),
          ),
        );

      final rhythmFull = habitService.calculateWeeklyRhythm(
        allSessions: sessions3,
        referenceDate: nowWednesday,
      );

      expect(rhythmFull.completedCount, 3);
      expect(rhythmFull.isGoalMet, isTrue);
      expect(rhythmFull.bonusResonanceDrops, 1);
      expect(rhythmFull.fusionProgress, 1.0);
      expect(rhythmFull.dropStatuses.every((d) => d.isCompleted), isTrue);
      expect(rhythmFull.statusMessage, contains('圆满达成'));
    });

    test('3. 休眠静养护盾 (Gentle Pause) 状态冻结机制', () {
      final now = DateTime(2026, 10, 21);
      const pausedSettings = UserSettingsModel(
        isGentlePauseActive: true,
      );

      final rhythm = habitService.calculateWeeklyRhythm(
        allSessions: const [],
        referenceDate: now,
        settings: pausedSettings,
      );

      expect(rhythm.isGentlePauseActive, isTrue);
      expect(rhythm.statusMessage, contains('休眠静养封存中'));
      expect(rhythm.statusMessage, contains('安心休息'));
    });

    test('4. 月度情绪光谱聚合分析与光珠色彩映射', () {
      final targetMonth = DateTime(2026, 10, 1);

      final sessions = [
        RunSessionRecord(
          id: 1,
          sessionDate: DateTime(2026, 10, 5, 18, 30),
          durationSeconds: 900,
          preMood: '🌪️ 脑子很乱',
          postMood: '🌊 平静舒展',
          resonanceSpm: 140.0,
          flowPercentage: 0.85,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 1,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 5, 18, 45),
        ),
        RunSessionRecord(
          id: 2,
          sessionDate: DateTime(2026, 10, 12, 19, 0),
          durationSeconds: 600,
          preMood: '🔋 疲惫倦怠',
          postMood: '✨ 能量充沛',
          resonanceSpm: 130.0,
          flowPercentage: 0.80,
          soundscapeThemeId: 'golden_dune',
          soundscapeStage: 1,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 10, 12, 19, 10),
        ),
        // 9月份记录 (不属于10月)
        RunSessionRecord(
          id: 3,
          sessionDate: DateTime(2026, 9, 30, 20, 0),
          durationSeconds: 700,
          preMood: '🍃 只想吹风',
          postMood: '🍃 清爽松弛',
          resonanceSpm: 135.0,
          flowPercentage: 0.90,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 1,
          mixBalance: 0.0,
          hasGpsRoute: false,
          highlightSnippetDurationSec: 15,
          createdAt: DateTime(2026, 9, 30, 20, 15),
        ),
      ];

      final spectrum = habitService.aggregateMonthlyMoodSpectrum(
        allSessions: sessions,
        targetMonth: targetMonth,
      );

      expect(spectrum.totalSessions, 2);
      expect(spectrum.beads.length, 2);

      // 验证第 1 颗光珠：纷扰灰 -> 平静蔚蓝
      final bead1 = spectrum.beads[0];
      expect(bead1.preMood, '🌪️ 脑子很乱');
      expect(bead1.postMood, '🌊 平静舒展');
      expect(bead1.primaryColor, const Color(0xFF6C7A89)); // 焦躁灰
      expect(bead1.secondaryColor, const Color(0xFF4A90E2)); // 平静蓝

      // 验证第 2 颗光珠：暖土琥珀 -> 曜金
      final bead2 = spectrum.beads[1];
      expect(bead2.preMood, '🔋 疲惫倦怠');
      expect(bead2.postMood, '✨ 能量充沛');
      expect(bead2.primaryColor, const Color(0xFFD4A373)); // 暖土琥珀
      expect(bead2.secondaryColor, const Color(0xFFFFB703)); // 曜金

      // 验证流动统计
      expect(spectrum.moodTransitionsCount['🌪️ 脑子很乱 ──► 🌊 平静舒展'], 1);
      expect(spectrum.moodTransitionsCount['🔋 疲惫倦怠 ──► ✨ 能量充沛'], 1);
    });

    test('5. SanctuaryTimerNotifier 专注/助眠纯享定时器状态流转', () async {
      final audioService = AdaptiveAudioService();
      final timerNotifier = SanctuaryTimerNotifier(audioService);

      expect(timerNotifier.state.selectedMinutes, 15);
      expect(timerNotifier.state.formattedRemaining, '15:00');
      expect(timerNotifier.state.isRunning, isFalse);

      timerNotifier.selectMinutes(30);
      expect(timerNotifier.state.selectedMinutes, 30);
      expect(timerNotifier.state.formattedRemaining, '30:00');

      timerNotifier.selectMinutes(45);
      expect(timerNotifier.state.selectedMinutes, 45);
      expect(timerNotifier.state.formattedRemaining, '45:00');

      timerNotifier.start();
      expect(timerNotifier.state.isRunning, isTrue);
      expect(timerNotifier.state.isPaused, isFalse);

      timerNotifier.pause();
      expect(timerNotifier.state.isPaused, isTrue);

      timerNotifier.resume();
      expect(timerNotifier.state.isPaused, isFalse);

      timerNotifier.stop();
      expect(timerNotifier.state.isRunning, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      timerNotifier.dispose();
      audioService.dispose();
    });
  });

  group('Phase 4 Widget 测试：Tab 2「音景陈列馆」交互与图层演化树', () {
    late AppDatabase db;
    late DatabaseRepository repo;
    late AdaptiveAudioService audioService;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
      audioService = AdaptiveAudioService();
      await audioService.init();
    });

    tearDown(() async {
      audioService.dispose();
      await db.close();
    });

    testWidgets('1. Tab 2 音景陈列馆核心组件渲染：顶部生长卡片、3 大核心主题馆与 6 枚天时彩蛋',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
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
            home: SoundscapesScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证标题与导语
      expect(find.text('音景陈列馆'), findsOneWidget);
      expect(find.text('正在生长的声音生态'), findsOneWidget);
      expect(find.text('🌲 暮色森林'), findsWidgets);

      // 验证 3 大核心主题展示
      expect(find.text('核心音景主题馆'), findsOneWidget);
      expect(find.text('暮色森林'), findsWidgets);
      expect(find.text('日落沙丘'), findsOneWidget);
      expect(find.text('静谧深海'), findsOneWidget);

      // 验证天时彩蛋图鉴展示 6 枚碎片
      expect(find.text('天时彩蛋图鉴'), findsOneWidget);
      expect(find.text('《破晓初啼》'), findsOneWidget);
      expect(find.text('《雨落芭蕉》'), findsOneWidget);
      expect(find.text('《落日熔金》'), findsOneWidget);
      expect(find.text('《午夜电台》'), findsOneWidget);
      expect(find.text('《微风起时》'), findsOneWidget);
      expect(find.text('《满月潮汐》'), findsOneWidget);

      // 验证纯享定时器组件
      expect(find.text('非运动时段 · 白噪音专注/助眠纯享'), findsOneWidget);
      expect(find.text('15 分钟'), findsOneWidget);
      expect(find.text('30 分钟'), findsOneWidget);
      expect(find.text('45 分钟'), findsOneWidget);
      expect(find.text('开始 15 分钟纯享'), findsOneWidget);

      // 切换专注时长到 30 分钟
      await tester.tap(find.text('30 分钟'));
      await tester.pumpAndSettle();
      expect(find.text('开始 30 分钟纯享'), findsOneWidget);

      await unmountAndSettle(tester);
    });

    testWidgets('2. 顶部生长卡片展开 4 阶图层演化树 (StemTreeSheet)，验证独立试听开关与混音台',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 3000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 模拟将《暮色森林》通过 saveRunSession 提升至 Stage 3 (累积出门 3 次)
      for (int i = 0; i < 3; i++) {
        await repo.saveRunSession(
          sessionDate: DateTime(2026, 10, 18, 10, i * 10),
          durationSeconds: 900,
          preMood: '🌪️ 脑子很乱',
          postMood: '🌊 平静舒展',
          resonanceSpm: 135.0,
          flowPercentage: 0.85,
          soundscapeThemeId: 'moss_mist',
          soundscapeStage: 1,
        );
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            databaseRepositoryProvider.overrideWithValue(repo),
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: const MaterialApp(
            home: SoundscapesScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 点击「展开 4 阶图层演化树」按钮弹出 BottomSheet
      final openTreeButton = find.text('展开 4 阶图层演化树');
      expect(openTreeButton, findsOneWidget);

      await tester.tap(openTreeButton);
      await tester.pumpAndSettle();

      // 验证演化树内容
      expect(find.byType(StemTreeSheet), findsOneWidget);
      expect(find.text('Stage 1 · 初见'), findsOneWidget);
      expect(find.text('Stage 2 · 萌芽'), findsOneWidget);
      expect(find.text('Stage 3 · 共生'), findsOneWidget);
      expect(find.text('Stage 4 · 完满'), findsOneWidget);

      // 已解锁图层展示「试听中」开关
      expect(find.text('试听中'), findsWidgets);

      // 点击其中一个已解锁图层的试听开关进行静音切换
      final firstAuditionSwitch = find.text('试听中').first;
      await tester.tap(firstAuditionSwitch);
      await tester.pumpAndSettle();

      expect(find.text('静音'), findsWidgets);

      await unmountAndSettle(tester);
    });
  });

  group('Phase 4 Widget 测试：Tab 3「印记馆」弹性周节律与情绪光谱瓶渲染', () {
    late AppDatabase db;
    late DatabaseRepository repo;
    late AdaptiveAudioService audioService;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DatabaseRepository(db);
      audioService = AdaptiveAudioService();
      await audioService.init();
    });

    tearDown(() async {
      audioService.dispose();
      await db.close();
    });

    testWidgets('1. Tab 3 印记馆核心渲染：周节律水滴环、情绪光谱瓶与空历史时间轴', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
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
            home: SanctuaryScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证头部与周节律水滴环
      expect(find.text('印记馆'), findsOneWidget);
      expect(find.byType(WeeklyRhythmRing), findsOneWidget);
      expect(find.text('弹性周节律水滴'), findsOneWidget);
      expect(find.text('第 1 滴'), findsOneWidget);
      expect(find.text('第 2 滴'), findsOneWidget);
      expect(find.text('第 3 滴'), findsOneWidget);

      // 验证情绪光谱瓶
      expect(find.byType(MoodSpectrumJar), findsOneWidget);
      expect(find.text('沉淀 0 颗光珠'), findsOneWidget);
      expect(find.text('本月暂无光珠\n出门迈出一步即可沉淀首颗情绪珠'), findsOneWidget);

      // 验证空时间轴状态
      expect(find.text('历史频率日签时间轴'), findsOneWidget);
      expect(find.text('累积 0 张黑胶日签'), findsOneWidget);
      expect(find.text('尚未生成声音黑胶日签\n在「起跑 Flow」长按起跑，迈出第一步吧。'), findsOneWidget);

      await unmountAndSettle(tester);
    });

    testWidgets('2. 注入真实历史记录，验证水滴饱满度、玻璃瓶光珠与黑胶日签时间轴 15s 混音切片播放',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 插入一条当前时间的有效会话记录
      final now = DateTime.now();
      await repo.saveRunSession(
        sessionDate: now,
        durationSeconds: 900,
        preMood: '🌪️ 脑子很乱',
        postMood: '🌊 平静舒展',
        resonanceSpm: 142.0,
        flowPercentage: 0.88,
        soundscapeThemeId: 'moss_mist',
        soundscapeStage: 2,
        note: '今天傍晚有好看的晚霞，脚步很轻盈。',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            databaseRepositoryProvider.overrideWithValue(repo),
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: const MaterialApp(
            home: SanctuaryScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证水滴环更新为 1 / 3
      expect(find.text('1 / 3'), findsOneWidget);

      // 验证情绪光谱瓶更新为 1 颗光珠
      expect(find.text('沉淀 1 颗光珠'), findsOneWidget);
      expect(find.text('🌪️ 脑子很乱 ──► 🌊 平静舒展 × 1'), findsOneWidget);

      // 验证历史日签时间轴展示该卡片
      expect(find.text('累积 1 张黑胶日签'), findsOneWidget);
      expect(find.text('15 分钟'), findsOneWidget);
      expect(find.text('142 SPM'), findsOneWidget);
      expect(find.text('88%'), findsOneWidget);
      expect(find.text('今天傍晚有好看的晚霞，脚步很轻盈。'), findsOneWidget);

      // 验证 15s 专属混音切片试听条并触发播放
      final previewSnippet = find.text('聆听今日 15 秒混音切片');
      expect(previewSnippet, findsOneWidget);

      await tester.tap(previewSnippet);
      await tester.pump();

      expect(find.text('正在聆听专属混音切片...'), findsOneWidget);

      // 再次轻点切片停止播放，重置状态
      await tester.tap(find.text('正在聆听专属混音切片...'));
      await tester.pump();

      await unmountAndSettle(tester);
    });

    testWidgets('3. 一键切换休眠静养护盾 (Gentle Pause)，水滴环呈现琥珀冻结视觉', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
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
            home: SanctuaryScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 点击开启护盾
      final shieldButton = find.text('开启护盾');
      expect(shieldButton, findsOneWidget);

      await tester.tap(shieldButton);
      await tester.pumpAndSettle();

      // 验证水滴环进入休眠静养琥珀态
      expect(find.text('休眠静养琥珀态'), findsOneWidget);
      expect(find.text('琥珀冻结'), findsOneWidget);
      expect(find.text('🛡️ 护盾开启'), findsOneWidget);
      expect(find.textContaining('水滴已琥珀冻结'), findsOneWidget);

      await unmountAndSettle(tester);
    });
  });
}

/// 辅助测试清理方法：卸载组件并触发微任务/零时延定时器，确保无残留悬挂 Timer
Future<void> unmountAndSettle(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}
