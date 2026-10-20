import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import '../../../core/database/database_repository.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../../core/utils/weather_time_context.dart';
import '../../../core/widgets/home_widget_service.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/application/audio_session_manager.dart';
import '../../audio_engine/data/soundscape_catalog.dart';
import '../../audio_engine/domain/audio_stem_targets.dart';
import '../domain/run_session_state.dart';

/// Tab 1「当下 (Flow)」全生命周期状态机控制器
class FlowSessionNotifier extends StateNotifier<FlowSessionState> {
  final AdaptiveAudioService _audioService;
  final DatabaseRepository? _repository;
  final HomeWidgetService? _homeWidgetService;
  final AudioSessionManager? _sessionManager;
  Timer? _sessionTimer;
  final List<double> _runningSpmSamples = [];
  StreamSubscription<StepCount>? _stepSub;
  int? _lastHardwareStepCount;
  DateTime? _lastHardwareStepTime;

  FlowSessionNotifier(
    this._audioService, [
    this._repository,
    this._homeWidgetService,
    this._sessionManager,
  ]) : super(const FlowSessionState()) {
    // 监听底层音频与步频服务的实时结果
    _audioService.addListener(_onAudioServiceUpdate);
    _sessionManager?.addSafePauseListener(_onSafePauseRequested);
  }

  void _onSafePauseRequested() {
    if (state.step == FlowStep.inRunFlow && !state.isPaused) {
      pauseSession();
    }
  }

  void _onAudioServiceUpdate() {
    if (!mounted) return;
    if (state.step != FlowStep.inRunFlow && state.step != FlowStep.launching) {
      return;
    }

    final latestResult = _audioService.latestResult;
    final smoothed = latestResult.smoothedSpm;

    // 记录运动中样本用于跑后共鸣步频计算
    if (smoothed >= 40.0) {
      _runningSpmSamples.add(smoothed);
      if (_runningSpmSamples.length > 500) {
        _runningSpmSamples.removeAt(0);
      }
    }

    // 驻足等红绿灯判定 (步频 < 35 且持续满 3 秒)
    double newStillSec = state.stillDurationSec;
    bool isWaiting = state.isWaitingTrafficLight;

    if (smoothed < 35.0) {
      newStillSec += 0.05;
      if (newStillSec >= 3.0) {
        isWaiting = true;
      }
    } else {
      newStillSec = 0.0;
      isWaiting = false;
    }

    // 计算共鸣步频
    double resSpm = state.resonanceSpm;
    if (_runningSpmSamples.isNotEmpty) {
      final sum = _runningSpmSamples.reduce((a, b) => a + b);
      resSpm = sum / _runningSpmSamples.length;
    }

    state = state.copyWith(
      smoothedSpm: smoothed,
      motionState: latestResult.motionState,
      isWaitingTrafficLight: isWaiting,
      stillDurationSec: newStillSec,
      resonanceSpm: resSpm,
      mixBalance: _audioService.filter.mixBalance,
    );
  }

  /// 跑前情绪设定
  void selectPreMood(MoodPreset mood) {
    HapticsHelper.selection();
    _audioService.setMoodPreset(mood);
    state = state.copyWith(selectedPreMood: mood);
  }

  /// 目标时长选择 (minutes: 10, 15, or null for 自由跑)
  void selectDuration(int? minutes) {
    HapticsHelper.selection();
    if (minutes == null || minutes == 0) {
      state = state.copyWith(clearTargetDuration: true);
    } else {
      state = state.copyWith(targetDurationMinutes: minutes);
    }
  }

  /// 更新长按起跑蓄力进度 (0.0 ~ 1.0)
  void updateLaunchHoldProgress(double progress) {
    state = state.copyWith(launchHoldProgress: progress.clamp(0.0, 1.0));
  }

  /// 触发长按起跑跃迁 (S1 -> S2 -> S3)
  Future<void> startLaunching() async {
    HapticsHelper.launchSuccess();
    state = state.copyWith(
      step: FlowStep.launching,
      launchHoldProgress: 1.0,
      elapsedDuration: Duration.zero,
      stillDurationSec: 0.0,
      isWaitingTrafficLight: false,
    );
    _runningSpmSamples.clear();

    // 启动多轨音频引擎 (带低通滤波与初始增益)
    await _audioService.startSession(
      theme: state.currentTheme,
      mood: state.selectedPreMood,
    );

    // 如果模拟器处于激活态，注入初始步频
    if (state.isSimulatorEnabled) {
      _audioService.feedCadence(state.simulatedSpm);
    }

    // 1.2s~1.5s 膨胀淡入后自动进入 S3: InRunFlow
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted && state.step == FlowStep.launching) {
      completeLaunch();
    }
  }

  /// 膨胀过渡完成，正式进入伴跑态 (S3: InRunFlow)
  void completeLaunch() {
    if (!mounted) return;
    state = state.copyWith(
      step: FlowStep.inRunFlow,
      launchHoldProgress: 0.0,
    );
    _startSessionTimer();
    _startHardwarePedometer();
  }

  /// 取消起跑长按
  void cancelLaunch() {
    if (!mounted) return;
    _stopHardwarePedometer();
    state = state.copyWith(
      step: FlowStep.idle,
      launchHoldProgress: 0.0,
    );
  }

  /// 启动跑步计时器
  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && state.step == FlowStep.inRunFlow) {
        final newElapsed = state.elapsedDuration + const Duration(seconds: 1);
        state = state.copyWith(
          elapsedDuration: newElapsed,
        );
        if (newElapsed.inSeconds % 5 == 0) {
          _homeWidgetService?.syncInRunLiveActivity(
            isRunning: true,
            elapsedSeconds: newElapsed.inSeconds,
            cadenceSpm: state.smoothedSpm,
            statusLabel: state.motionState.label,
          );
        }
      }
    });
  }

  /// 全屏单指上下滑动：调节混音平衡 (MixBalance: -1.0 ~ +1.0)
  void adjustMixBalance(double delta) {
    final prevBalance = state.mixBalance;
    final newBalance = (prevBalance + delta).clamp(-1.0, 1.0);

    // 每变化 0.1 触发一次刻度微震动
    if ((newBalance * 10).floor() != (prevBalance * 10).floor()) {
      HapticsHelper.selection();
    }

    _audioService.setMixBalance(newBalance);
    state = state.copyWith(mixBalance: newBalance);
  }

  /// 全屏单指左右滑动：无缝交叉淡化切换音景主题
  Future<void> switchThemeRelative({required bool next}) async {
    const themes = SoundscapeTheme.allThemes;
    final currentIndex = themes.indexWhere((t) => t.id == state.currentTheme.id);
    final targetIndex = next
        ? (currentIndex + 1) % themes.length
        : (currentIndex - 1 + themes.length) % themes.length;

    final targetTheme = themes[targetIndex];
    await switchTheme(targetTheme);
  }

  Future<void> switchTheme(SoundscapeTheme theme) async {
    if (theme.id == state.currentTheme.id) return;

    HapticsHelper.themeCrossfadePulse();
    state = state.copyWith(currentTheme: theme);
    await _audioService.setSoundscapeTheme(theme);
  }

  /// 双击屏幕：切换极简计时 / 纯光影无字模式 (Zero-UI)
  void toggleZeroUiMode() {
    HapticsHelper.lightTap();
    state = state.copyWith(zeroUiMode: !state.zeroUiMode);
  }

  /// 更新长按 2 秒结束蓄力进度
  void updateFinishHoldProgress(double progress) {
    state = state.copyWith(finishHoldProgress: progress.clamp(0.0, 1.0));
  }

  /// 暂停跑步会话 (手动或耳机拔出/电话打断触发安全暂停)
  Future<void> pauseSession() async {
    if (!mounted) return;
    if (state.step != FlowStep.inRunFlow || state.isPaused) return;

    _sessionTimer?.cancel();
    HapticsHelper.lightTap();
    state = state.copyWith(isPaused: true);
    await _audioService.pauseSession();
  }

  /// 恢复跑步会话
  Future<void> resumeSession() async {
    if (!mounted) return;
    if (state.step != FlowStep.inRunFlow || !state.isPaused) return;

    HapticsHelper.selection();
    state = state.copyWith(isPaused: false);
    await _audioService.resumeSession();
    _startSessionTimer();
  }

  /// 结束跑步会话：跃迁至跑后情绪回访态 (S3 -> S4)
  Future<void> finishRunSession() async {
    _sessionTimer?.cancel();
    _stopHardwarePedometer();
    HapticsHelper.finishPulse();

    // 触发结束专属风铃泛音
    await _audioService.triggerSparkle();

    state = state.copyWith(
      step: FlowStep.checkOut,
      finishHoldProgress: 0.0,
      isWaitingTrafficLight: false,
      isPaused: false,
    );

    // 暂停后台高频音频循环
    await _audioService.pauseSession();
  }

  /// 跑后情绪回访胶囊选择：跃迁至今日频率黑胶日签结算页 (S4 -> S5)
  void selectPostMood(String postMood) {
    HapticsHelper.selection();
    state = state.copyWith(
      selectedPostMood: postMood,
      step: FlowStep.frequencyCard,
    );
  }

  /// 保存本次跑步日签到数据库并返回待机呼吸态 (S5 -> S1)
  Future<SaveSessionResult?> saveAndCompleteSession({String? note}) async {
    HapticsHelper.lightTap();
    _sessionTimer?.cancel();
    _stopHardwarePedometer();
    await _audioService.stopSession();

    SaveSessionResult? saveResult;
    if (_repository != null) {
      final now = DateTime.now();
      final elapsedSec = state.elapsedDuration.inSeconds;
      final durationSec = elapsedSec > 0 ? elapsedSec : 60;
      final preMoodLabel = state.selectedPreMood.label;
      final postMoodLabel = state.selectedPostMood ?? '🌊 平静舒展';
      final flowPercent = state.motionState == MotionState.flowJog ? 0.85 : 0.78;

      // 根据实际起跑时间与天气自动判定并解锁彩蛋
      final palette = PaletteToken.resolveByTime(time: now);
      final weatherStr = WeatherTimeContext.getStatusLine(palette, now: now);
      final unlockedEggs = await _repository.checkAndUnlockContextualEggs(
        runTime: now,
        weatherCondition: weatherStr,
      );

      saveResult = await _repository.saveRunSession(
        sessionDate: now,
        durationSeconds: durationSec,
        preMood: preMoodLabel,
        postMood: postMoodLabel,
        resonanceSpm: state.resonanceSpm,
        flowPercentage: flowPercent,
        soundscapeThemeId: state.currentTheme.id,
        soundscapeStage: 1, // repository 会根据累积次数自适应推导并累加
        mixBalance: state.mixBalance,
        hasGpsRoute: false,
        note: note,
        highlightSnippetDurationSec: 15,
        newlyUnlockedEasterEggs: unlockedEggs,
      );
    }

    _homeWidgetService?.syncInRunLiveActivity(
      isRunning: false,
      elapsedSeconds: 0,
      cadenceSpm: 0.0,
      statusLabel: 'idle',
    );

    state = FlowSessionState(
      currentTheme: state.currentTheme,
      selectedPreMood: state.selectedPreMood,
      targetDurationMinutes: state.targetDurationMinutes,
      isSimulatorEnabled: state.isSimulatorEnabled,
      simulatedSpm: state.simulatedSpm,
    );

    return saveResult;
  }

  /// 快捷完成并返回待机呼吸态 (S5 -> S1)
  Future<SaveSessionResult?> completeAndReturnToIdle({String? note}) async {
    return saveAndCompleteSession(note: note);
  }

  /// 开发者步频模拟器开关
  void toggleSimulator() {
    HapticsHelper.lightTap();
    final enabled = !state.isSimulatorEnabled;
    state = state.copyWith(isSimulatorEnabled: enabled);
    if (enabled) {
      _stopHardwarePedometer();
      if (state.step == FlowStep.inRunFlow || state.step == FlowStep.launching) {
        _audioService.feedCadence(state.simulatedSpm);
      }
    } else {
      if (state.step == FlowStep.inRunFlow) {
        _startHardwarePedometer();
      }
    }
  }

  /// 开发者滑动调节模拟步频
  void setSimulatedSpm(double spm) {
    final clamped = spm.clamp(0.0, 185.0);
    state = state.copyWith(simulatedSpm: clamped);
    if (state.isSimulatorEnabled &&
        (state.step == FlowStep.inRunFlow || state.step == FlowStep.launching)) {
      _audioService.feedCadence(clamped);
    }
  }

  void _startHardwarePedometer() {
    if (state.isSimulatorEnabled) return;
    _stopHardwarePedometer();
    try {
      _lastHardwareStepCount = null;
      _lastHardwareStepTime = null;
      _stepSub = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: (error) {
          // 在无计步传感器设备、模拟器或无权限时平滑降级，不阻断运行
        },
        cancelOnError: false,
      );
    } catch (e) {
      // 容错降级
    }
  }

  void _onStepCount(StepCount event) {
    if (!mounted || state.step != FlowStep.inRunFlow || state.isSimulatorEnabled) return;

    if (_lastHardwareStepCount != null && _lastHardwareStepTime != null) {
      final deltaSteps = event.steps - _lastHardwareStepCount!;
      final deltaMs = event.timeStamp.difference(_lastHardwareStepTime!).inMilliseconds;
      if (deltaMs > 300 && deltaSteps >= 0) {
        final deltaSeconds = deltaMs / 1000.0;
        final instantaneousSpm = (deltaSteps / deltaSeconds) * 60.0;
        _audioService.feedCadence(instantaneousSpm, dtSeconds: deltaSeconds);
        _lastHardwareStepCount = event.steps;
        _lastHardwareStepTime = event.timeStamp;
      }
    } else {
      _lastHardwareStepCount = event.steps;
      _lastHardwareStepTime = event.timeStamp;
    }
  }

  void _stopHardwarePedometer() {
    _stepSub?.cancel();
    _stepSub = null;
    _lastHardwareStepCount = null;
    _lastHardwareStepTime = null;
  }

  @override
  void dispose() {
    _sessionManager?.removeSafePauseListener(_onSafePauseRequested);
    _sessionTimer?.cancel();
    _stopHardwarePedometer();
    _audioService.removeListener(_onAudioServiceUpdate);
    super.dispose();
  }
}

/// 跑步核心会话状态 Provider (打通 DatabaseRepository 与 HomeWidgetService)
final flowSessionProvider =
    StateNotifierProvider<FlowSessionNotifier, FlowSessionState>((ref) {
  final audioService = ref.watch(adaptiveAudioServiceProvider);
  final sessionManager = ref.watch(audioSessionManagerProvider);
  final repo = ref.watch(databaseRepositoryProvider);
  final widgetService = ref.watch(homeWidgetServiceProvider);
  return FlowSessionNotifier(audioService, repo, widgetService, sessionManager);
});
