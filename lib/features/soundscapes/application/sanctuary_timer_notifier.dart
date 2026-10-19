import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/data/soundscape_catalog.dart';

/// 非运动时段白噪音专注/助眠纯享定时器状态
class SanctuaryTimerState {
  final int selectedMinutes; // 15, 30, 45
  final int remainingSeconds;
  final bool isRunning;
  final bool isPaused;
  final double fadeGain; // 0.0 ~ 1.0 (最后 60 秒平滑渐弱)
  final SoundscapeTheme theme;

  const SanctuaryTimerState({
    this.selectedMinutes = 15,
    this.remainingSeconds = 15 * 60,
    this.isRunning = false,
    this.isPaused = false,
    this.fadeGain = 1.0,
    this.theme = SoundscapeTheme.mossMist,
  });

  bool get isActive => isRunning && !isPaused;

  String get formattedRemaining {
    final m = remainingSeconds ~/ 60;
    final s = remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  SanctuaryTimerState copyWith({
    int? selectedMinutes,
    int? remainingSeconds,
    bool? isRunning,
    bool? isPaused,
    double? fadeGain,
    SoundscapeTheme? theme,
  }) {
    return SanctuaryTimerState(
      selectedMinutes: selectedMinutes ?? this.selectedMinutes,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      fadeGain: fadeGain ?? this.fadeGain,
      theme: theme ?? this.theme,
    );
  }
}

/// 纯享定时器 StateNotifier
class SanctuaryTimerNotifier extends StateNotifier<SanctuaryTimerState> {
  final AdaptiveAudioService _audioService;
  Timer? _countdownTimer;

  SanctuaryTimerNotifier(this._audioService)
      : super(const SanctuaryTimerState());

  /// 选择伴眠/专注时长 (15 / 30 / 45 分钟)
  void selectMinutes(int minutes) {
    if (state.isRunning) return;
    HapticsHelper.selection();
    state = state.copyWith(
      selectedMinutes: minutes,
      remainingSeconds: minutes * 60,
      fadeGain: 1.0,
    );
  }

  /// 依据分钟数配置并启动定时器
  void startTimer({required int minutes}) {
    selectMinutes(minutes);
    start();
  }

  /// 取消并停止定时器
  void cancelTimer() {
    stop();
  }

  /// 切换纯享伴奏音景主题
  void setTheme(SoundscapeTheme theme) {
    state = state.copyWith(theme: theme);
    if (state.isRunning && !state.isPaused) {
      _audioService.setSoundscapeTheme(theme);
    }
  }

  /// 启动定时纯享模式
  void start() {
    HapticsHelper.lightTap();
    _countdownTimer?.cancel();

    state = state.copyWith(
      isRunning: true,
      isPaused: false,
      remainingSeconds: state.selectedMinutes * 60,
      fadeGain: 1.0,
    );

    // 启动音频播放
    _audioService.startSession(theme: state.theme);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (state.isPaused) return;

      final nextRemaining = state.remainingSeconds - 1;
      if (nextRemaining <= 0) {
        stop();
        return;
      }

      // 最后 60 秒平滑渐弱淡出 (1.0 -> 0.0)
      double gain = 1.0;
      if (nextRemaining < 60) {
        gain = (nextRemaining / 60.0).clamp(0.0, 1.0);
      }

      state = state.copyWith(
        remainingSeconds: nextRemaining,
        fadeGain: gain,
      );
    });
  }

  /// 暂停定时器
  void pause() {
    HapticsHelper.selection();
    state = state.copyWith(isPaused: true);
    _audioService.pauseSession();
  }

  /// 恢复定时器
  void resume() {
    HapticsHelper.selection();
    state = state.copyWith(isPaused: false);
    _audioService.resumeSession();
  }

  /// 停止并重置定时器
  void stop() {
    HapticsHelper.selection();
    _countdownTimer?.cancel();
    _countdownTimer = null;

    state = state.copyWith(
      isRunning: false,
      isPaused: false,
      remainingSeconds: state.selectedMinutes * 60,
      fadeGain: 1.0,
    );

    _audioService.stopSession();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}

/// 全局纯享定时器 Provider
final sanctuaryTimerProvider =
    StateNotifierProvider<SanctuaryTimerNotifier, SanctuaryTimerState>((ref) {
  final audioService = ref.watch(adaptiveAudioServiceProvider);
  return SanctuaryTimerNotifier(audioService);
});
