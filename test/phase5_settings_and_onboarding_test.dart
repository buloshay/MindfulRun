import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mindful_run/features/sanctuary/presentation/sanctuary_screen.dart';
import 'package:mindful_run/features/settings/application/user_settings_notifier.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';
import 'package:mindful_run/features/settings/presentation/settings_screen.dart';

Future<void> unmountAndSettle(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 5 单元测试：UserSettingsModel 与 UserSettingsNotifier 状态机', () {
    test('1. 验证默认配置状态与 24 项关键参数初始值', () {
      const model = UserSettingsModel();

      // 模块 1: 习惯节律
      expect(model.weeklyGoalCount, 3);
      expect(model.minValidDurationMinutes, 8);
      expect(model.habitAnchorTime, '18:30');
      expect(model.habitAnchorLabel, '下班日落时');
      expect(model.smartWeatherNudgeEnabled, isTrue);
      expect(model.microFallbackEnabled, isTrue);
      expect(model.isGentlePauseActive, isFalse);
      expect(model.gentlePauseDays, 7);

      // 模块 2: 自适应音频与步频引擎
      expect(model.cadencePreset, CadencePreset.standardJog);
      expect(model.effectiveEnterSpm, 130.0);
      expect(model.effectiveExitSpm, 112.0);
      expect(model.slowDownGraceSeconds, 5);
      expect(model.outdoorSafetyEqEnabled, isTrue);
      expect(model.milestoneChimeMinutes, 5);
      expect(model.mixWithExternalAudio, isFalse);
      expect(model.cachedThemeCount, 3);

      // 模块 3: 专注与助眠
      expect(model.sanctuaryTimerDefaultMinutes, 30);

      // 模块 4: 健康与隐私
      expect(model.syncHealthKitMindful, isTrue);
      expect(model.calmHeartRateThreshold, 165);
      expect(model.trajectoryStyle, TrajectoryStyle.artisticCurve);

      // 模块 5: 感官与视觉
      expect(model.autoDynamicPalette, isTrue);
      expect(model.lockedPaletteId, 'sunset');
      expect(model.hapticsIntensity, 0.8);
      expect(model.autoZeroUiSeconds, 30);
      expect(model.powerSavingShaderMode, 'adaptive');

      // 模块 6: 数据与会员
      expect(model.cloudBackupEnabled, isTrue);
      expect(model.isPlusMember, isFalse);
      expect(model.selectedInitialIntention, '清空大脑杂音');
      expect(model.isOnboardingCompleted, isTrue);
    });

    test('1b. 验证 UserSettingsModel toJson 与 fromJson 序列化往返一致性', () {
      const original = UserSettingsModel(
        weeklyGoalCount: 5,
        minValidDurationMinutes: 15,
        habitAnchorTime: '20:00',
        habitAnchorLabel: '夜跑时刻',
        cadencePreset: CadencePreset.custom,
        customEnterSpm: 138.0,
        slowDownGraceSeconds: 7,
        milestoneChimeMinutes: 10,
        mixWithExternalAudio: true,
      );
      final json = original.toJson();
      final restored = UserSettingsModel.fromJson(json);

      expect(restored.weeklyGoalCount, 5);
      expect(restored.minValidDurationMinutes, 15);
      expect(restored.habitAnchorTime, '20:00');
      expect(restored.habitAnchorLabel, '夜跑时刻');
      expect(restored.cadencePreset, CadencePreset.custom);
      expect(restored.customEnterSpm, 138.0);
      expect(restored.effectiveEnterSpm, 138.0);
      expect(restored.slowDownGraceSeconds, 7);
      expect(restored.milestoneChimeMinutes, 10);
      expect(restored.mixWithExternalAudio, isTrue);
    });

    test('2. 验证 UserSettingsNotifier 6 大模块配置变更联动', () {
      final notifier = UserSettingsNotifier();

      // 模块 1
      notifier.setWeeklyGoalCount(4);
      expect(notifier.state.weeklyGoalCount, 4);

      notifier.setMinValidDurationMinutes(12);
      expect(notifier.state.minValidDurationMinutes, 12);

      notifier.setHabitAnchor(time: '07:00', label: '晨起清醒后');
      expect(notifier.state.habitAnchorTime, '07:00');
      expect(notifier.state.habitAnchorLabel, '晨起清醒后');

      notifier.setSmartWeatherNudge(false);
      expect(notifier.state.smartWeatherNudgeEnabled, isFalse);

      notifier.setMicroFallbackEnabled(false);
      expect(notifier.state.microFallbackEnabled, isFalse);

      notifier.setGentlePause(true, durationDays: 14);
      expect(notifier.state.isGentlePauseActive, isTrue);
      expect(notifier.state.gentlePauseDays, 14);
      expect(notifier.state.gentlePauseUntil, isNotNull);

      notifier.setGentlePause(false);
      expect(notifier.state.isGentlePauseActive, isFalse);
      expect(notifier.state.gentlePauseUntil, isNull);

      // 模块 2
      notifier.setCadencePreset(CadencePreset.walkFriendly);
      expect(notifier.state.cadencePreset, CadencePreset.walkFriendly);
      expect(notifier.state.effectiveEnterSpm, 105.0);

      notifier.setCustomEnterSpm(122.5);
      expect(notifier.state.cadencePreset, CadencePreset.custom);
      expect(notifier.state.customEnterSpm, 122.5);
      expect(notifier.state.effectiveEnterSpm, 122.5);
      expect(notifier.state.effectiveExitSpm, 122.5 - 18.0);

      notifier.setSlowDownGraceSeconds(8);
      expect(notifier.state.slowDownGraceSeconds, 8);

      notifier.setOutdoorSafetyEq(false);
      expect(notifier.state.outdoorSafetyEqEnabled, isFalse);

      notifier.setMilestoneChimeMinutes(10);
      expect(notifier.state.milestoneChimeMinutes, 10);

      notifier.setMixWithExternalAudio(true);
      expect(notifier.state.mixWithExternalAudio, isTrue);

      notifier.setCachedThemeCount(5);
      expect(notifier.state.cachedThemeCount, 5);

      // 模块 3
      notifier.setSanctuaryTimerDefaultMinutes(45);
      expect(notifier.state.sanctuaryTimerDefaultMinutes, 45);

      // 模块 4
      notifier.setSyncHealthKitMindful(false);
      expect(notifier.state.syncHealthKitMindful, isFalse);

      notifier.setCalmHeartRateThreshold(175);
      expect(notifier.state.calmHeartRateThreshold, 175);

      notifier.setTrajectoryStyle(TrajectoryStyle.acousticRings);
      expect(notifier.state.trajectoryStyle, TrajectoryStyle.acousticRings);

      // 模块 5
      notifier.setAutoDynamicPalette(false);
      expect(notifier.state.autoDynamicPalette, isFalse);

      notifier.setLockedPaletteId('midnight');
      expect(notifier.state.lockedPaletteId, 'midnight');

      notifier.setHapticsIntensity(1.0);
      expect(notifier.state.hapticsIntensity, 1.0);

      notifier.setAutoZeroUiSeconds(60);
      expect(notifier.state.autoZeroUiSeconds, 60);

      notifier.setPowerSavingShaderMode('60fps');
      expect(notifier.state.powerSavingShaderMode, '60fps');

      // 模块 6
      notifier.setCloudBackupEnabled(false);
      expect(notifier.state.cloudBackupEnabled, isFalse);

      notifier.setIsPlusMember(true);
      expect(notifier.state.isPlusMember, isTrue);

      // 冷启动完成与重置
      notifier.completeOnboarding(
        initialIntention: '找回独处边界',
        cadencePreset: CadencePreset.briskRun,
        weeklyGoalCount: 4,
        habitAnchorTime: '20:30',
        habitAnchorLabel: '晚饭散步后',
      );
      expect(notifier.state.isOnboardingCompleted, isTrue);
      expect(notifier.state.selectedInitialIntention, '找回独处边界');
      expect(notifier.state.cadencePreset, CadencePreset.briskRun);
      expect(notifier.state.weeklyGoalCount, 4);
      expect(notifier.state.initialSeedDate, isNotNull);

      notifier.resetOnboarding();
      expect(notifier.state.isOnboardingCompleted, isFalse);
    });
  });

  group('Phase 5 Widget 测试：SettingsScreen 6 大分组与交互功能', () {
    testWidgets('1. SettingsScreen 渲染 6 大分组标题与核心配置项', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SettingsScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 标题与休眠护盾卡片
      expect(find.text('设置与声学调校'), findsOneWidget);
      expect(find.text('🌿 休眠静养模式 (Gentle Pause)'), findsOneWidget);

      // 6 大分组标题
      expect(find.text('一、习惯节律与目标契约 (Habit & Rhythm)'), findsOneWidget);
      expect(find.text('二、自适应音频与步频引擎校准 (Audio & Cadence)'), findsOneWidget);
      expect(find.text('三、专注与助眠纯享模式 (Pure Soundscape Mode)'), findsOneWidget);
      expect(find.text('四、健康生态与隐私轨迹 (Health & Privacy)'), findsOneWidget);
      expect(find.text('五、感官、视觉与无障碍 (Sensory & Visuals)'), findsOneWidget);
      expect(find.text('六、数据资产与 MindfulRun Plus 会员'), findsOneWidget);

      // 关键配置项
      expect(find.text('每周出门目标'), findsOneWidget);
      expect(find.text('单次有效计入时长'), findsOneWidget);
      expect(find.text('律动节拍触发步频'), findsOneWidget);
      expect(find.text('10 秒原地踏步步频校准器'), findsOneWidget);
      expect(find.text('户外安全通透 EQ'), findsOneWidget);
      expect(find.text('外部播客/音乐共存混音'), findsOneWidget);
      expect(find.text('非运动时段白噪音定时伴眠'), findsOneWidget);
      expect(find.text('Apple Health / Health Connect 同步'), findsOneWidget);
      expect(find.text('触觉马达反馈强度 (Haptics)'), findsOneWidget);
      expect(find.text('MindfulRun Plus 终身支持会员'), findsOneWidget);

      await unmountAndSettle(tester);
    });

    testWidgets('2. 切换休眠静养模式 (Gentle Pause) 与选择封存天数', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SettingsScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 初始未开启
      expect(container.read(userSettingsProvider).isGentlePauseActive, isFalse);

      // 点击休眠护盾卡片中的 Switch
      final switches = find.byType(Switch);
      expect(switches, findsWidgets);
      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      expect(container.read(userSettingsProvider).isGentlePauseActive, isTrue);
      expect(find.text('封存时长：'), findsOneWidget);
      expect(find.text('14 天'), findsOneWidget);

      // 选择 14 天
      await tester.tap(find.text('14 天'));
      await tester.pumpAndSettle();
      expect(container.read(userSettingsProvider).gentlePauseDays, 14);

      await unmountAndSettle(tester);
    });

    testWidgets('3. 交互式选择每周目标、有效时长与步频档位预设', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SettingsScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 选择 4 次 / 周
      await tester.tap(find.text('4 次 / 周'));
      await tester.pumpAndSettle();
      expect(container.read(userSettingsProvider).weeklyGoalCount, 4);

      // 选择 12 分钟
      await tester.tap(find.text('12 分钟'));
      await tester.pumpAndSettle();
      expect(container.read(userSettingsProvider).minValidDurationMinutes, 12);

      // 选择 健走 105
      await tester.tap(find.text('健走 105'));
      await tester.pumpAndSettle();
      expect(container.read(userSettingsProvider).cadencePreset,
          CadencePreset.walkFriendly);
      expect(
          container.read(userSettingsProvider).effectiveEnterSpm, 105.0);

      await unmountAndSettle(tester);
    });
  });

  group('Phase 5 Widget 测试：10 秒原地踏步步频校准抽屉', () {
    testWidgets('打开校准抽屉、模拟踏步测定并应用校准步频', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SettingsScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 点击打开校准器
      final startCalibrateBtn = find.text('开始测定');
      expect(startCalibrateBtn, findsOneWidget);
      await tester.tap(startCalibrateBtn);
      await tester.pumpAndSettle();

      // 验证抽屉出现
      expect(find.text('10 秒原地踏步步频校准'), findsOneWidget);
      expect(find.text('开始 10 秒原地踏步测定'), findsOneWidget);

      // 点击开始测定
      await tester.tap(find.text('开始 10 秒原地踏步测定'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('踏步节奏'), findsOneWidget);

      // 模拟点击踩点记录步数
      final stepBtn = find.textContaining('踏步节奏');
      await tester.tap(stepBtn);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(stepBtn);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(stepBtn);
      await tester.pump(const Duration(milliseconds: 100));

      // 点击提前完成校准
      await tester.tap(find.text('提前完成校准'));
      await tester.pumpAndSettle();

      // 验证完成状态与保存按钮
      expect(find.text('保存为我的基准步频'), findsOneWidget);
      await tester.tap(find.text('保存为我的基准步频'));
      await tester.pumpAndSettle();

      // 验证已保存为自定义步频
      expect(container.read(userSettingsProvider).cadencePreset,
          CadencePreset.custom);
      expect(container.read(userSettingsProvider).effectiveEnterSpm,
          greaterThanOrEqualTo(80.0));

      await unmountAndSettle(tester);
    });
  });

  group('Phase 5 路由与入口测试：Tab 3「印记馆」右上角齿轮跳转', () {
    testWidgets('印记馆右上角齿轮点击顺利 push 进入 SettingsScreen', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final audioService = AdaptiveAudioService();
      await audioService.init();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adaptiveAudioServiceProvider.overrideWithValue(audioService),
          ],
          child: const MaterialApp(
            home: SanctuaryScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gearBtn = find.byKey(const ValueKey('sanctuary_settings_button'));
      expect(gearBtn, findsOneWidget);

      await tester.tap(gearBtn);
      await tester.pumpAndSettle();

      // 验证已进入设置页
      expect(find.text('设置与声学调校'), findsOneWidget);
      expect(find.byType(SettingsScreen), findsOneWidget);

      // 返回
      await tester.tap(find.byTooltip('返回印记馆'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);

      await unmountAndSettle(tester);
      audioService.dispose();
    });
  });

  group('Phase 5 Widget 测试：4 步冷启动渐进式契约引导 (OnboardingScreen)', () {
    testWidgets('从 Step 1 情绪初衷到 Step 4 封印初心种子完整走通', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool hasCompletedCallbackFired = false;
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: OnboardingScreen(
              onCompleted: () {
                hasCompletedCallbackFired = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // --- Step 1: 情绪初衷 ---
      expect(find.text('Step 1 / 4'), findsOneWidget);
      expect(find.text('你希望出门移动的这段时间，\n为你带来什么？'), findsOneWidget);
      expect(find.text('清空大脑杂音'), findsOneWidget);
      expect(find.text('缓解久坐疲惫'), findsOneWidget);

      // 选中「缓解久坐疲惫」
      await tester.tap(find.text('缓解久坐疲惫'));
      await tester.pumpAndSettle();
      expect(find.textContaining('《日落沙丘》'), findsOneWidget);

      // 点击下一步进入 Step 2
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // --- Step 2: 步伐与听觉校准 ---
      expect(find.text('Step 2 / 4'), findsOneWidget);
      expect(find.text('试着在原地踏步或晃动手机，\n听听声音如何回应你。'), findsOneWidget);
      expect(find.text('点击试听'), findsOneWidget);

      // 点击中心试听光斑
      await tester.tap(find.text('点击试听'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('律动交响中'), findsOneWidget);

      // 选择「健走友好 (105 SPM)」
      await tester.tap(find.text('健走友好 (105 SPM)'));
      await tester.pumpAndSettle();

      // 点击下一步进入 Step 3
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // --- Step 3: 微习惯锚点契约 ---
      expect(find.text('Step 3 / 4'), findsOneWidget);
      expect(find.text('无需每天打卡。\n每周选几个你最想透口气的时刻吧。'), findsOneWidget);
      expect(find.text('4 次'), findsOneWidget);

      // 选择 4 次
      await tester.tap(find.text('4 次'));
      await tester.pumpAndSettle();

      // 选择 晚饭散步后 (20:30)
      await tester.tap(find.text('🌙 晚饭散步后 (20:30)'));
      await tester.pumpAndSettle();

      // 点击下一步进入 Step 4
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // --- Step 4: 长按契约封印 ---
      expect(find.text('Step 4 / 4'), findsOneWidget);
      expect(find.text('哪怕只出门慢走 8 分钟，\n你的音景也会生长。'), findsOneWidget);
      expect(find.text('长按封印'), findsOneWidget);

      // 长按光斑 1.5 秒触发封印
      final sealGestureFinder = find.byKey(const ValueKey('onboarding_seal_gesture'));
      expect(sealGestureFinder, findsOneWidget);

      final gesture = await tester.startGesture(tester.getCenter(sealGestureFinder));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await tester.pumpAndSettle();

      // 验证封印完成提示
      expect(find.text('初心已封印'), findsOneWidget);
      expect(find.text('✨ 第一枚初心种子已落入印记馆！契约正式封印'), findsOneWidget);
      expect(find.text('开启当下心流之旅'), findsOneWidget);

      // 验证 UserSettingsNotifier 写入状态
      final savedSettings = container.read(userSettingsProvider);
      expect(savedSettings.isOnboardingCompleted, isTrue);
      expect(savedSettings.cadencePreset, CadencePreset.walkFriendly);
      expect(savedSettings.weeklyGoalCount, 4);
      expect(savedSettings.habitAnchorTime, '20:30');
      expect(savedSettings.initialSeedDate, isNotNull);

      // 点击开启心流之旅，触发完成回调
      await tester.tap(find.text('开启当下心流之旅'));
      await tester.pumpAndSettle();
      expect(hasCompletedCallbackFired, isTrue);

      container.read(adaptiveAudioServiceProvider).stopSession();
      await unmountAndSettle(tester);
    });
  });
}
