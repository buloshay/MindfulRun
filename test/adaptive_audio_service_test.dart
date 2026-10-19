import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/audio_engine/data/soundscape_catalog.dart';
import 'package:mindful_run/features/audio_engine/domain/audio_stem_targets.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';

void main() {
  group('ProgrammaticSynthesizerBackend (离线程序化音频合成器)', () {
    late ProgrammaticSynthesizerBackend synth;

    setUp(() async {
      synth = ProgrammaticSynthesizerBackend();
      await synth.init();
    });

    tearDown(() async {
      await synth.dispose();
    });

    test('初始化状态检查与 fallback 标记', () {
      expect(synth.isFallback, isTrue);
      expect(synth.state.ambienceCutoffHz, 420.0);
      expect(synth.state.totalPulseBeats, 0);
      expect(synth.state.sparkleChimeCount, 0);
    });

    test('启动会话与实时参数更新', () async {
      await synth.startStems(theme: SoundscapeTheme.mossMist);

      const newTargets = AudioStemTargets(
        ambienceGain: 0.85,
        ambienceCutoffHz: 8400.0,
        padGain: 0.50,
        padReverbWet: 0.40,
        pulseGain: 0.75,
        pulsePlaybackRate: 1.05,
        triggerSparkle: true,
      );

      await synth.applyTargets(newTargets);

      expect(synth.state.ambienceCutoffHz, 8400.0);
      expect(synth.state.ambienceGain, 0.85);
      expect(synth.state.pulsePlaybackRate, 1.05);
      expect(synth.state.sparkleChimeCount, 1);
    });

    test('主动触发风铃增加计数', () async {
      await synth.triggerSparkle();
      expect(synth.state.sparkleChimeCount, 1);
      await synth.triggerSparkle();
      expect(synth.state.sparkleChimeCount, 2);
    });
  });

  group('AdaptiveAudioService 协调调度与状态机联动', () {
    late ProgrammaticSynthesizerBackend synthBackend;
    late CadenceFilter filter;
    late AdaptiveAudioService service;

    setUp(() async {
      synthBackend = ProgrammaticSynthesizerBackend();
      filter = CadenceFilter(configuredEnterSpm: 130.0);
      service = AdaptiveAudioService(
        audioBackend: synthBackend,
        cadenceFilter: filter,
        initialTheme: SoundscapeTheme.mossMist,
      );
      await service.init();
    });

    tearDown(() async {
      service.dispose();
    });

    test('会话完整生命周期：start -> pause -> resume -> stop', () async {
      expect(service.isPlaying, isFalse);
      expect(service.isPaused, isFalse);

      await service.startSession();
      expect(service.isPlaying, isTrue);
      expect(service.isPaused, isFalse);

      await service.pauseSession();
      expect(service.isPlaying, isTrue);
      expect(service.isPaused, isTrue);

      await service.resumeSession();
      expect(service.isPlaying, isTrue);
      expect(service.isPaused, isFalse);

      await service.stopSession();
      expect(service.isPlaying, isFalse);
      expect(service.isPaused, isFalse);
    });

    test('注入步频实时驱动 4 轨参数与合成器状态', () async {
      await service.startSession();

      // 模拟步频输入 140 SPM 持续 50 帧 (2.5 秒)
      for (int i = 0; i < 50; i++) {
        service.feedCadence(140.0, dtSeconds: 0.05);
      }

      final res = service.latestResult;
      expect(res.smoothedSpm, greaterThan(130.0));
      expect(res.motionState, MotionState.flowJog);
      expect(res.targets.ambienceCutoffHz, greaterThan(8000.0));
      expect(res.targets.pulseGain, greaterThan(0.3));

      // 验证程序化合成器状态也同步跟随
      expect(synthBackend.state.ambienceCutoffHz, res.targets.ambienceCutoffHz);
      expect(synthBackend.state.ambienceGain, res.targets.ambienceGain);
    });

    test('调节混音偏好影响实时目标', () async {
      await service.startSession();
      service.feedCadence(140.0, dtSeconds: 0.05);

      final initialAmbience = service.currentTargets.ambienceGain;
      service.adjustMixBalance(-0.5); // 偏向白噪

      expect(service.currentTargets.ambienceGain, greaterThan(initialAmbience));
    });

    test('切换音景主题', () async {
      await service.startSession(theme: SoundscapeTheme.mossMist);
      expect(service.currentTheme.id, 'moss_mist');

      await service.setSoundscapeTheme(SoundscapeTheme.goldenDune);
      expect(service.currentTheme.id, 'golden_dune');
    });

    test('同步用户偏好设定至 CadenceFilter 参数', () {
      expect(service.filter.configuredEnterSpm, 130.0);
      const customSettings = UserSettingsModel(
        cadencePreset: CadencePreset.briskRun, // 145 SPM
        slowDownGraceSeconds: 8,
        milestoneChimeMinutes: 10,
        mixWithExternalAudio: true,
        calmHeartRateThreshold: 155,
      );
      service.syncWithUserSettings(customSettings);
      expect(service.filter.configuredEnterSpm, 145.0);
      expect(service.filter.stillGraceSeconds, 8.0);
      expect(service.filter.milestoneIntervalMinutes, 10);
      expect(service.filter.mixWithExternalAudio, isTrue);
      expect(service.filter.calmHeartRateThreshold, 155);
    });
  });

  group('AdaptiveAudioService Riverpod Provider 整合验证', () {
    test('Provider 状态响应与生命周期', () async {
      final container = ProviderContainer(
        overrides: [
          adaptiveAudioServiceProvider.overrideWith((ref) {
            final synth = ProgrammaticSynthesizerBackend();
            final service = AdaptiveAudioService(audioBackend: synth);
            service.init();
            ref.onDispose(() => service.dispose());
            return service;
          }),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(adaptiveAudioServiceProvider);
      expect(service.isFallbackMode, isTrue);

      final playbackState = container.read(audioPlaybackNotifierProvider);
      expect(playbackState.isPlaying, isFalse);

      await service.startSession();
      final updatedState = container.read(audioPlaybackNotifierProvider);
      expect(updatedState.isPlaying, isTrue);

      final cadenceResult = container.read(cadenceResultProvider);
      expect(cadenceResult.motionState, MotionState.still);
    });
  });
}
