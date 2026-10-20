import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/app.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/audio_engine/data/soundscape_catalog.dart';
import 'package:mindful_run/features/audio_engine/domain/audio_stem_targets.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';
import 'package:mindful_run/features/flow_runner/application/flow_session_notifier.dart';
import 'package:mindful_run/features/flow_runner/domain/run_session_state.dart';
import 'package:mindful_run/features/flow_runner/presentation/frequency_card_sheet.dart';
import 'package:mindful_run/features/flow_runner/presentation/in_run_blind_canvas.dart';

void main() {
  group('FlowSessionNotifier 5态状态机与伴跑生命周期测试', () {
    late AdaptiveAudioService audioService;
    late FlowSessionNotifier sessionNotifier;

    setUp(() async {
      audioService = AdaptiveAudioService(
        audioBackend: ProgrammaticSynthesizerBackend(),
        cadenceFilter: CadenceFilter(),
      );
      await audioService.init();
      sessionNotifier = FlowSessionNotifier(audioService);
    });

    tearDown(() {
      sessionNotifier.dispose();
      audioService.dispose();
    });

    test('1. 初始待机态 S1: Idle 状态参数校验', () {
      final state = sessionNotifier.state;
      expect(state.step, FlowStep.idle);
      expect(state.selectedPreMood, MoodPreset.breeze);
      expect(state.targetDurationMinutes, 15);
      expect(state.zeroUiMode, isFalse);
      expect(state.isWaitingTrafficLight, isFalse);
      expect(state.mixBalance, 0.0);
    });

    test('2. 跑前情绪与目标时长设定', () {
      sessionNotifier.selectPreMood(MoodPreset.messyMind);
      expect(sessionNotifier.state.selectedPreMood, MoodPreset.messyMind);
      expect(audioService.filter.moodPreset, MoodPreset.messyMind);

      sessionNotifier.selectDuration(10);
      expect(sessionNotifier.state.targetDurationMinutes, 10);

      sessionNotifier.selectDuration(0);
      expect(sessionNotifier.state.targetDurationMinutes, isNull);
    });

    test('3. 长按起跑 (S1 -> S2 -> S3) 破茧过渡与伴跑启动', () async {
      final launchFuture = sessionNotifier.startLaunching();
      expect(sessionNotifier.state.step, FlowStep.launching);

      await launchFuture;
      expect(audioService.isPlaying, isTrue);
      expect(sessionNotifier.state.step, FlowStep.inRunFlow);
    });

    test('4. 全屏手势响应：上下调节混音平衡 (MixBalance)', () {
      sessionNotifier.adjustMixBalance(0.25);
      expect(sessionNotifier.state.mixBalance, closeTo(0.25, 0.01));
      expect(audioService.filter.mixBalance, closeTo(0.25, 0.01));

      sessionNotifier.adjustMixBalance(-2.0);
      expect(sessionNotifier.state.mixBalance, -1.0);
      expect(audioService.filter.mixBalance, -1.0);
    });

    test('5. 全屏手势响应：左右滑动交叉淡化切换音景主题', () async {
      expect(sessionNotifier.state.currentTheme.id, SoundscapeTheme.mossMist.id);

      await sessionNotifier.switchThemeRelative(next: true);
      expect(sessionNotifier.state.currentTheme.id, SoundscapeTheme.goldenDune.id);

      await sessionNotifier.switchThemeRelative(next: true);
      expect(sessionNotifier.state.currentTheme.id, SoundscapeTheme.abyssalCalm.id);

      await sessionNotifier.switchThemeRelative(next: true);
      expect(sessionNotifier.state.currentTheme.id, SoundscapeTheme.mossMist.id);
    });

    test('6. 双击屏幕切换纯光影无字模式 (Zero-UI)', () {
      expect(sessionNotifier.state.zeroUiMode, isFalse);

      sessionNotifier.toggleZeroUiMode();
      expect(sessionNotifier.state.zeroUiMode, isTrue);

      sessionNotifier.toggleZeroUiMode();
      expect(sessionNotifier.state.zeroUiMode, isFalse);
    });

    test('7. 驻足检测：步频持续低于 35 SPM 满 3 秒触发红绿灯提示', () {
      sessionNotifier.completeLaunch();
      expect(sessionNotifier.state.isWaitingTrafficLight, isFalse);

      for (int i = 0; i < 65; i++) {
        audioService.feedCadence(0.0);
      }

      expect(sessionNotifier.state.isWaitingTrafficLight, isTrue);

      for (int i = 0; i < 20; i++) {
        audioService.feedCadence(135.0);
      }

      expect(sessionNotifier.state.isWaitingTrafficLight, isFalse);
    });

    test('8. 结束跑步 (S3 -> S4 -> S5 -> S1) 完整闭环', () async {
      await audioService.startSession(theme: sessionNotifier.state.currentTheme);
      sessionNotifier.completeLaunch();
      expect(sessionNotifier.state.step, FlowStep.inRunFlow);

      await sessionNotifier.finishRunSession();
      expect(sessionNotifier.state.step, FlowStep.checkOut);
      expect(audioService.isPaused, isTrue);

      sessionNotifier.selectPostMood('🌊 平静舒展');
      expect(sessionNotifier.state.step, FlowStep.frequencyCard);
      expect(sessionNotifier.state.selectedPostMood, '🌊 平静舒展');

      await sessionNotifier.completeAndReturnToIdle();
      expect(sessionNotifier.state.step, FlowStep.idle);
      expect(audioService.isPlaying, isFalse);
    });

    test('9. 开发者步频模拟器开关与步频注入', () {
      expect(sessionNotifier.state.isSimulatorEnabled, isFalse);

      sessionNotifier.toggleSimulator();
      expect(sessionNotifier.state.isSimulatorEnabled, isTrue);

      sessionNotifier.completeLaunch();
      sessionNotifier.setSimulatedSpm(145.0);
      expect(sessionNotifier.state.simulatedSpm, 145.0);

      sessionNotifier.setSimulatedSpm(250.0);
      expect(sessionNotifier.state.simulatedSpm, 185.0);

      sessionNotifier.setSimulatedSpm(-10.0);
      expect(sessionNotifier.state.simulatedSpm, 0.0);
    });

    test('10. 伴跑态安全暂停 pauseSession 与 resumeSession 联动', () async {
      await audioService.startSession(theme: sessionNotifier.state.currentTheme);
      sessionNotifier.completeLaunch();
      expect(sessionNotifier.state.step, FlowStep.inRunFlow);
      expect(sessionNotifier.state.isPaused, isFalse);

      await sessionNotifier.pauseSession();
      expect(sessionNotifier.state.isPaused, isTrue);
      expect(audioService.isPaused, isTrue);

      await sessionNotifier.resumeSession();
      expect(sessionNotifier.state.isPaused, isFalse);
      expect(audioService.isPaused, isFalse);
    });
  });

  group('Phase 2 UI 交互与同屏流体形变 Widget 测试', () {
    testWidgets('待机态交互组件完整性与情绪胶囊点击', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MindfulRunApp(),
        ),
      );
      await tester.pump();

      expect(find.text('起跑 Flow'), findsOneWidget);
      expect(find.text('此刻感觉如何？'), findsOneWidget);
      expect(find.text('目标时长：'), findsOneWidget);
      expect(find.text('((  长按光斑，迈步起跑  ))'), findsOneWidget);
      expect(find.text('步频模拟'), findsOneWidget);

      final emotionPill = find.text('🌪️ 脑子很乱');
      expect(emotionPill, findsOneWidget);
      await tester.tap(emotionPill);
      await tester.pump();

      final simButton = find.text('步频模拟');
      await tester.tap(simButton);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('步频模拟器'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('S3 动态伴跑全屏盲操画布与双击 Zero-UI', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MindfulRunApp(),
        ),
      );
      await tester.pump();

      final container = ProviderScope.containerOf(tester.element(find.byType(MindfulRunApp)));
      container.read(flowSessionProvider.notifier).completeLaunch();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(InRunBlindCanvas), findsOneWidget);
      expect(find.text('已伴随你'), findsOneWidget);
      expect(find.text('[ 长按任意位置 2 秒结束 ]'), findsOneWidget);

      await tester.tap(find.byType(InRunBlindCanvas));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byType(InRunBlindCanvas));
      await tester.pump(const Duration(milliseconds: 300));

      expect(container.read(flowSessionProvider).zeroUiMode, isTrue);
    });

    testWidgets('S3 动态伴跑态下安全暂停微提示与轻触恢复', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MindfulRunApp(),
        ),
      );
      await tester.pump();

      final container = ProviderScope.containerOf(tester.element(find.byType(MindfulRunApp)));
      container.read(flowSessionProvider.notifier).completeLaunch();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(InRunBlindCanvas), findsOneWidget);
      expect(find.text('耳机已断开 · 音频安全暂停 (轻触恢复)'), findsNothing);

      // 触发安全暂停
      await container.read(flowSessionProvider.notifier).pauseSession();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('耳机已断开 · 音频安全暂停 (轻触恢复)'), findsOneWidget);
      expect(container.read(flowSessionProvider).isPaused, isTrue);

      // 轻触恢复
      await tester.tap(find.text('耳机已断开 · 音频安全暂停 (轻触恢复)'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(container.read(flowSessionProvider).isPaused, isFalse);
      expect(find.text('耳机已断开 · 音频安全暂停 (轻触恢复)'), findsNothing);
    });

    testWidgets('S4 情绪回访与 S5 声音黑胶日签结算页结算流程', (tester) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MindfulRunApp(),
        ),
      );
      await tester.pump();

      final container = ProviderScope.containerOf(tester.element(find.byType(MindfulRunApp)));
      await container.read(flowSessionProvider.notifier).finishRunSession();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(FrequencyCardSheet), findsOneWidget);
      expect(find.text('伴跑结束 · 呼吸已平复'), findsOneWidget);
      expect(find.text('🌊 平静舒展'), findsOneWidget);

      await tester.tap(find.text('🌊 平静舒展'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('今日频率'), findsOneWidget);
      expect(find.text('OCT 18 · SUNDAY EVENING'), findsOneWidget);
      expect(find.text('▶ 0:15 聆听今日专属混音切片'), findsOneWidget);

      final saveButton = find.text('✨ 保存日签并收入印记馆');
      expect(saveButton, findsOneWidget);

      await tester.tap(saveButton);
      await tester.pump(const Duration(milliseconds: 500));

      expect(container.read(flowSessionProvider).step, FlowStep.idle);
      expect(find.text('((  长按光斑，迈步起跑  ))'), findsOneWidget);
    });
  });
}
