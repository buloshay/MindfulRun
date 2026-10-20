import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/audio_engine/application/audio_session_manager.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';
import 'package:mindful_run/features/flow_runner/application/flow_session_notifier.dart';
import 'package:mindful_run/features/flow_runner/domain/run_session_state.dart';
import 'package:mindful_run/features/settings/application/user_settings_notifier.dart';

/// 单元测试专用 Mock AudioSessionDelegate
class TestAudioSessionDelegate implements AudioSessionDelegate {
  final StreamController<void> _becomingNoisyController =
      StreamController<void>.broadcast();
  final StreamController<AudioInterruptionEvent> _interruptionController =
      StreamController<AudioInterruptionEvent>.broadcast();

  AudioSessionConfiguration? lastConfiguration;
  bool? lastActiveState;
  int configureCallCount = 0;
  int setActiveCallCount = 0;
  bool isDisposed = false;

  void emitBecomingNoisy() {
    _becomingNoisyController.add(null);
  }

  void emitInterruption(AudioInterruptionEvent event) {
    _interruptionController.add(event);
  }

  @override
  Stream<void> get becomingNoisyEventStream => _becomingNoisyController.stream;

  @override
  Stream<AudioInterruptionEvent> get interruptionEventStream =>
      _interruptionController.stream;

  @override
  Future<void> configure(AudioSessionConfiguration configuration) async {
    lastConfiguration = configuration;
    configureCallCount++;
  }

  @override
  Future<bool> setActive(bool active) async {
    lastActiveState = active;
    setActiveCallCount++;
    return true;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
    await _becomingNoisyController.close();
    await _interruptionController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioSessionConfiguration 静态映射规范测试', () {
    test('1. 独占沉浸模式 (mixWithExternalAudio = false) 配置校验', () {
      final config =
          AudioSessionManager.buildConfiguration(mixWithExternalAudio: false);

      expect(config.avAudioSessionCategory, AVAudioSessionCategory.playback);
      expect(config.avAudioSessionMode, AVAudioSessionMode.defaultMode);

      final options = config.avAudioSessionCategoryOptions!;
      expect(options.contains(AVAudioSessionCategoryOptions.duckOthers), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.mixWithOthers), isFalse);
      expect(options.contains(AVAudioSessionCategoryOptions.allowBluetooth), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.allowBluetoothA2dp), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.allowAirPlay), isTrue);

      expect(config.androidAudioAttributes!.contentType, AndroidAudioContentType.music);
      expect(config.androidAudioAttributes!.usage, AndroidAudioUsage.media);
      expect(config.androidAudioFocusGainType, AndroidAudioFocusGainType.gain);
      expect(config.androidWillPauseWhenDucked, isFalse);
    });

    test('2. 播客混音共存模式 (mixWithExternalAudio = true) 配置校验', () {
      final config =
          AudioSessionManager.buildConfiguration(mixWithExternalAudio: true);

      expect(config.avAudioSessionCategory, AVAudioSessionCategory.playback);
      expect(config.avAudioSessionMode, AVAudioSessionMode.defaultMode);

      final options = config.avAudioSessionCategoryOptions!;
      expect(options.contains(AVAudioSessionCategoryOptions.mixWithOthers), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.duckOthers), isFalse);
      expect(options.contains(AVAudioSessionCategoryOptions.allowBluetooth), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.allowBluetoothA2dp), isTrue);
      expect(options.contains(AVAudioSessionCategoryOptions.allowAirPlay), isTrue);

      expect(config.androidAudioAttributes!.contentType, AndroidAudioContentType.music);
      expect(config.androidAudioAttributes!.usage, AndroidAudioUsage.media);
      expect(
        config.androidAudioFocusGainType,
        AndroidAudioFocusGainType.gainTransientMayDuck,
      );
      expect(config.androidWillPauseWhenDucked, isFalse);
    });
  });

  group('AudioSessionManager 核心逻辑与事件监听测试', () {
    late TestAudioSessionDelegate delegate;
    late AudioSessionManager manager;

    setUp(() async {
      delegate = TestAudioSessionDelegate();
      manager = AudioSessionManager(delegate: delegate);
      await manager.init(mixWithExternalAudio: false);
    });

    tearDown(() async {
      await manager.dispose();
    });

    test('1. 初始化状态与 Delegate 联动', () {
      expect(manager.isInitialized, isTrue);
      expect(manager.mixWithExternalAudio, isFalse);
      expect(delegate.configureCallCount, 1);
      expect(
        delegate.lastConfiguration!.avAudioSessionCategoryOptions!
            .contains(AVAudioSessionCategoryOptions.duckOthers),
        isTrue,
      );
    });

    test('2. 动态切换 mixWithExternalAudio 更新配置', () async {
      await manager.updateMixWithExternalAudio(true);
      expect(manager.mixWithExternalAudio, isTrue);
      expect(delegate.configureCallCount, 2);
      expect(
        delegate.lastConfiguration!.avAudioSessionCategoryOptions!
            .contains(AVAudioSessionCategoryOptions.mixWithOthers),
        isTrue,
      );

      // 重复设置相同参数应幂等忽略
      await manager.updateMixWithExternalAudio(true);
      expect(delegate.configureCallCount, 2);

      // 切回独占模式
      await manager.updateMixWithExternalAudio(false);
      expect(manager.mixWithExternalAudio, isFalse);
      expect(delegate.configureCallCount, 3);
      expect(
        delegate.lastConfiguration!.avAudioSessionCategoryOptions!
            .contains(AVAudioSessionCategoryOptions.duckOthers),
        isTrue,
      );
    });

    test('3. setActive 控制音频会话激活状态', () async {
      expect(manager.isActive, isFalse);

      await manager.setActive(true);
      expect(manager.isActive, isTrue);
      expect(delegate.lastActiveState, isTrue);
      expect(delegate.setActiveCallCount, 1);

      await manager.setActive(false);
      expect(manager.isActive, isFalse);
      expect(delegate.lastActiveState, isFalse);
      expect(delegate.setActiveCallCount, 2);
    });

    test('4. becomingNoisyEvent (耳机拔出) 触发安全暂停回调', () async {
      bool safePauseTriggered = false;
      manager.addSafePauseListener(() {
        safePauseTriggered = true;
      });

      delegate.emitBecomingNoisy();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(safePauseTriggered, isTrue);
    });

    test('5. 临时中断 Ducking (系统导航提醒) 流程与音量闪避恢复', () async {
      double currentDucking = 1.0;
      manager.addDuckingListener((factor) {
        currentDucking = factor;
      });

      // 导航播报开始 (duck)
      delegate.emitInterruption(
        AudioInterruptionEvent(true, AudioInterruptionType.duck),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(manager.isDucked, isTrue);
      expect(currentDucking, 0.25);

      // 导航播报结束
      delegate.emitInterruption(
        AudioInterruptionEvent(false, AudioInterruptionType.duck),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(manager.isDucked, isFalse);
      expect(currentDucking, 1.0);
    });

    test('6. 独占中断 (电话呼入/Siri) 流程：淡出、安全暂停与通话结束后恢复', () async {
      bool safePauseTriggered = false;
      bool interruptionEndedTriggered = false;
      double currentDucking = 1.0;

      manager.addSafePauseListener(() {
        safePauseTriggered = true;
      });
      manager.addInterruptionEndedListener(() {
        interruptionEndedTriggered = true;
      });
      manager.addDuckingListener((factor) {
        currentDucking = factor;
      });

      // 电话呼入开始
      delegate.emitInterruption(
        AudioInterruptionEvent(true, AudioInterruptionType.pause),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(manager.wasPausedByInterruption, isTrue);
      expect(safePauseTriggered, isTrue);
      expect(currentDucking, 0.1);

      // 电话挂断结束
      delegate.emitInterruption(
        AudioInterruptionEvent(false, AudioInterruptionType.pause),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(manager.wasPausedByInterruption, isFalse);
      expect(interruptionEndedTriggered, isTrue);
      expect(currentDucking, 1.0);
    });
  });

  group('AdaptiveAudioService 与 AudioSessionManager 联动测试', () {
    late TestAudioSessionDelegate delegate;
    late AudioSessionManager manager;
    late ProgrammaticSynthesizerBackend synthBackend;
    late CadenceFilter filter;
    late AdaptiveAudioService service;

    setUp(() async {
      delegate = TestAudioSessionDelegate();
      manager = AudioSessionManager(delegate: delegate);
      await manager.init();

      synthBackend = ProgrammaticSynthesizerBackend();
      filter = CadenceFilter();
      service = AdaptiveAudioService(
        audioBackend: synthBackend,
        cadenceFilter: filter,
        audioSessionManager: manager,
      );
      await service.init();
    });

    tearDown(() async {
      service.dispose();
      await manager.dispose();
    });

    test('1. startSession 激活 setActive(true)，stopSession 释放 setActive(false)', () async {
      expect(manager.isActive, isFalse);

      await service.startSession();
      expect(manager.isActive, isTrue);
      expect(delegate.lastActiveState, isTrue);

      await service.stopSession();
      expect(manager.isActive, isFalse);
      expect(delegate.lastActiveState, isFalse);
    });

    test('2. setDuckingFactor 平滑衰减输出 Gain', () async {
      await service.startSession();
      service.feedCadence(130.0);

      final normalTargets = synthBackend.state;
      expect(normalTargets.ambienceGain, greaterThan(0.5));

      // 触发 Ducking 到 0.25 (duration: 0 立即生效)
      service.setDuckingFactor(0.25, duration: Duration.zero);
      expect(service.duckingFactor, 0.25);

      service.feedCadence(130.0);
      final duckedTargets = synthBackend.state;
      expect(duckedTargets.ambienceGain, closeTo(normalTargets.ambienceGain * 0.25, 0.05));

      // 恢复 Ducking 到 1.0
      service.setDuckingFactor(1.0, duration: Duration.zero);
      expect(service.duckingFactor, 1.0);
      service.feedCadence(130.0);
      final restoredTargets = synthBackend.state;
      expect(restoredTargets.ambienceGain, closeTo(normalTargets.ambienceGain, 0.05));
    });
  });

  group('FlowSessionNotifier 状态机与安全暂停测试', () {
    late TestAudioSessionDelegate delegate;
    late AudioSessionManager manager;
    late ProgrammaticSynthesizerBackend synthBackend;
    late AdaptiveAudioService audioService;
    late FlowSessionNotifier notifier;

    setUp(() async {
      delegate = TestAudioSessionDelegate();
      manager = AudioSessionManager(delegate: delegate);
      await manager.init();

      synthBackend = ProgrammaticSynthesizerBackend();
      audioService = AdaptiveAudioService(
        audioBackend: synthBackend,
        audioSessionManager: manager,
      );
      await audioService.init();

      notifier = FlowSessionNotifier(
        audioService,
        null,
        null,
        manager,
      );
    });

    tearDown(() async {
      notifier.dispose();
      audioService.dispose();
      await manager.dispose();
    });

    test('1. 初始状态 isPaused 为 false', () {
      expect(notifier.state.isPaused, isFalse);
      expect(notifier.state.step, FlowStep.idle);
    });

    test('2. 伴跑态下手动 pauseSession 与 resumeSession 状态流转', () async {
      await notifier.startLaunching();
      notifier.completeLaunch();

      expect(notifier.state.step, FlowStep.inRunFlow);
      expect(notifier.state.isPaused, isFalse);
      expect(audioService.isPlaying, isTrue);
      expect(audioService.isPaused, isFalse);

      // 执行暂停
      await notifier.pauseSession();
      expect(notifier.state.isPaused, isTrue);
      expect(audioService.isPaused, isTrue);

      // 执行恢复
      await notifier.resumeSession();
      expect(notifier.state.isPaused, isFalse);
      expect(audioService.isPaused, isFalse);
    });

    test('3. 耳机拔出 (becomingNoisy) 自动触发安全暂停', () async {
      await notifier.startLaunching();
      notifier.completeLaunch();

      expect(notifier.state.step, FlowStep.inRunFlow);
      expect(notifier.state.isPaused, isFalse);

      // 模拟硬件拔出耳机
      delegate.emitBecomingNoisy();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(notifier.state.isPaused, isTrue);
      expect(audioService.isPaused, isTrue);

      // 用户轻触屏幕恢复
      await notifier.resumeSession();
      expect(notifier.state.isPaused, isFalse);
      expect(audioService.isPaused, isFalse);
    });

    test('4. 结束跑步 (finishRunSession) 时重置 isPaused 状态', () async {
      await notifier.startLaunching();
      notifier.completeLaunch();
      await notifier.pauseSession();
      expect(notifier.state.isPaused, isTrue);

      await notifier.finishRunSession();
      expect(notifier.state.step, FlowStep.checkOut);
      expect(notifier.state.isPaused, isFalse);
    });
  });

  group('Riverpod Provider 依赖动态注入测试', () {
    test('修改 UserSettingsModel.mixWithExternalAudio 自动更新 AudioSessionManager', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final sessionManager = container.read(audioSessionManagerProvider);
      final settingsNotifier = container.read(userSettingsProvider.notifier);

      expect(sessionManager.mixWithExternalAudio, isFalse);

      // 更新设置中的 mixWithExternalAudio 为 true
      settingsNotifier.setMixWithExternalAudio(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(sessionManager.mixWithExternalAudio, isTrue);

      // 切回 false
      settingsNotifier.setMixWithExternalAudio(false);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(sessionManager.mixWithExternalAudio, isFalse);
    });
  });
}
