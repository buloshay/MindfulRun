import 'dart:math' as math;
import '../../audio_engine/domain/audio_stem_targets.dart';

/// 20Hz 非对称指数移动平均 (Asymmetric EMA) 步频防抖滤波器与施密特迟滞状态机
class CadenceFilter {
  double _smoothedSpm = 0.0;
  MotionState _motionState = MotionState.still;
  double _mixBalance = 0.0; // -1.0 (偏重白噪) ~ +1.0 (偏重节拍)
  MoodPreset _moodPreset = MoodPreset.breeze;
  double _elapsedSeconds = 0.0;
  int _lastMilestoneBlock = 0;
  double _stillTimerSec = 0.0;
  double _timeSinceLastStepPulse = 0.0;
  bool _hasTriggeredFlowJogArrival = false;

  // 用户与系统可配置参数
  double configuredEnterSpm = 130.0;
  int milestoneIntervalMinutes = 5;
  bool mixWithExternalAudio = false;
  int calmHeartRateThreshold = 165;
  double stillGraceSeconds = 2.5;
  double stepTimeoutSeconds = 3.5;

  // EMA 滤波系数：加速敏感 (0.08) / 减速宽容 (0.025)
  static const double _alphaUp = 0.08;
  static const double _alphaDown = 0.025;
  static const double _basePulseBpm = 72.5;

  CadenceFilter({
    this.configuredEnterSpm = 130.0,
    this.milestoneIntervalMinutes = 5,
    this.mixWithExternalAudio = false,
    this.calmHeartRateThreshold = 165,
    this.stillGraceSeconds = 2.5,
    this.stepTimeoutSeconds = 3.5,
  });

  // Getters
  double get smoothedSpm => _smoothedSpm;
  MotionState get motionState => _motionState;
  double get mixBalance => _mixBalance;
  MoodPreset get moodPreset => _moodPreset;
  double get elapsedSeconds => _elapsedSeconds;
  double get effectiveEnterSpm => _moodPreset == MoodPreset.tired
      ? math.min(configuredEnterSpm, 108.0)
      : configuredEnterSpm;
  double get effectiveExitSpm => effectiveEnterSpm - 18.0;

  void setMoodPreset(MoodPreset mood) {
    _moodPreset = mood;
  }

  double adjustMixBalance(double deltaNormalized) {
    _mixBalance = (_mixBalance + deltaNormalized).clamp(-1.0, 1.0);
    return _mixBalance;
  }

  void setMixBalance(double balance) {
    _mixBalance = balance.clamp(-1.0, 1.0);
  }

  /// 外部传感器步数脉冲注入，重置无步伐超时计时器
  void registerStepPulse() {
    _timeSinceLastStepPulse = 0.0;
  }

  /// 重置滤波器状态（例如新起跑或重置会话）
  void reset() {
    _smoothedSpm = 0.0;
    _motionState = MotionState.still;
    _elapsedSeconds = 0.0;
    _lastMilestoneBlock = 0;
    _stillTimerSec = 0.0;
    _timeSinceLastStepPulse = 0.0;
    _hasTriggeredFlowJogArrival = false;
  }

  /// 20Hz 主更新循环 (每 50ms 一帧)
  CadenceFilterResult update({
    required double rawSpm,
    double dtSeconds = 0.05,
    int? heartRateBpm,
  }) {
    _elapsedSeconds += dtSeconds;
    _timeSinceLastStepPulse += dtSeconds;

    // 1. 异常值钳制与长久未迈步零值衰减
    double effectiveRaw = rawSpm.clamp(0.0, 210.0);
    if (_timeSinceLastStepPulse > stepTimeoutSeconds && rawSpm <= 0.0) {
      effectiveRaw = 0.0;
    }

    // 2. 非对称 EMA 步频滤波 (加速快速跟手，减速平缓宽容)
    final double alpha = effectiveRaw >= _smoothedSpm ? _alphaUp : _alphaDown;
    _smoothedSpm = _smoothedSpm + alpha * (effectiveRaw - _smoothedSpm);
    if (_smoothedSpm < 1.0) _smoothedSpm = 0.0;

    // 3. 施密特触发器迟滞状态机
    final double effectiveEnter = effectiveEnterSpm;
    final double effectiveExit = effectiveExitSpm;
    final MotionState previousState = _motionState;

    if (_smoothedSpm < 35.0) {
      _stillTimerSec += dtSeconds;
      if (_stillTimerSec >= stillGraceSeconds) {
        _motionState = MotionState.still;
      }
    } else {
      _stillTimerSec = 0.0;
      if (_motionState == MotionState.flowJog) {
        if (_smoothedSpm < effectiveExit) {
          _motionState = MotionState.stroll;
          _hasTriggeredFlowJogArrival = false;
        }
      } else {
        if (_smoothedSpm >= effectiveEnter) {
          _motionState = MotionState.flowJog;
        } else if (_smoothedSpm >= 42.0) {
          _motionState = MotionState.stroll;
        }
      }
    }

    // 4. 归一化运动强度因子 I in [0.0, 1.0]
    final double intensity =
        ((_smoothedSpm - 35.0) / (175.0 - 35.0)).clamp(0.0, 1.0);

    // 5. 轨道 1：基底环境层增益与对数低通滤波
    final double moodAmbBoost =
        _moodPreset == MoodPreset.messyMind ? 0.12 : 0.0;
    final double ambienceGain = (0.72 +
            moodAmbBoost -
            0.25 * _mixBalance +
            0.15 * math.sin(intensity * math.pi * 0.5))
        .clamp(0.30, 1.0);
    final double filterFactor = _smoothstep(0.0, 0.65, intensity);
    final double rawAmbienceCutoffHz =
        420.0 * math.pow(16000.0 / 420.0, filterFactor);

    // 6. 轨道 2：氛围铺垫层增益与心率过载保护 (HR > calmHeartRateThreshold 时，混响升至 0.78，高频限 1200Hz)
    final bool isHrHigh =
        heartRateBpm != null && heartRateBpm > calmHeartRateThreshold;
    final double basePad = mixWithExternalAudio
        ? 0.15
        : (_moodPreset == MoodPreset.tired ? 0.78 : 0.65);
    final double padGain =
        (basePad + 0.08 * math.sin(_elapsedSeconds * 0.05)).clamp(0.10, 0.95);
    final double padReverbWet =
        isHrHigh ? 0.78 : (0.35 + (1.0 - intensity) * 0.25);
    final double ambienceCutoffHz =
        isHrHigh ? math.min(1200.0, rawAmbienceCutoffHz) : rawAmbienceCutoffHz;

    // 7. 轨道 3：律动脉冲层增益与半倍频变速比率
    final double pulseEnvelope = _motionState == MotionState.flowJog
        ? _smoothstep(effectiveExit, effectiveEnter + 18.0, _smoothedSpm)
        : _smoothstep(effectiveExit - 10.0, effectiveEnter, _smoothedSpm) * 0.22;

    final double userPulseWeight =
        (0.72 + 0.28 * _mixBalance).clamp(0.20, 1.0);
    final double pulseGain = (pulseEnvelope * userPulseWeight).clamp(0.0, 1.0);

    final double halfTimeSpm = math.max(60.0, _smoothedSpm * 0.5);
    final double pulsePlaybackRate =
        (halfTimeSpm / _basePulseBpm).clamp(0.88, 1.12);

    // 8. 轨道 4：惊喜点缀层触发判定 (里程碑或首入心流正反馈)
    bool triggerSparkle = false;

    // 首次从 stroll 跃迁至 flowJog
    if (previousState == MotionState.stroll &&
        _motionState == MotionState.flowJog &&
        !_hasTriggeredFlowJogArrival) {
      triggerSparkle = true;
      _hasTriggeredFlowJogArrival = true;
    }

    // 周期性里程碑风铃 (如每 5 分钟)
    if (milestoneIntervalMinutes > 0) {
      final int intervalSec = milestoneIntervalMinutes * 60;
      final int currentBlock = (_elapsedSeconds ~/ intervalSec);
      if (currentBlock > _lastMilestoneBlock && _elapsedSeconds > 10.0) {
        _lastMilestoneBlock = currentBlock;
        triggerSparkle = true;
      }
    }

    return CadenceFilterResult(
      smoothedSpm: _smoothedSpm,
      normalizedIntensity: intensity,
      motionState: _motionState,
      targets: AudioStemTargets(
        ambienceGain: ambienceGain,
        ambienceCutoffHz: ambienceCutoffHz,
        padGain: padGain,
        padReverbWet: padReverbWet,
        pulseGain: pulseGain,
        pulsePlaybackRate: pulsePlaybackRate,
        triggerSparkle: triggerSparkle,
      ),
    );
  }

  static double _smoothstep(double edge0, double edge1, double x) {
    if (edge1 <= edge0) return x >= edge1 ? 1.0 : 0.0;
    final double t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }
}

/// 保持文档中 MindfulAudioController 命名兼容性
typedef MindfulAudioController = CadenceFilter;
