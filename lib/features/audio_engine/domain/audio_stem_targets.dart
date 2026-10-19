/// 情绪初始预设 (三态心境胶囊)
enum MoodPreset {
  messyMind('脑子很乱', '🌪️', '雨声/白噪增益提升，抚平纷乱思绪'),
  tired('疲惫倦怠', '🔋', '降低心流阈值，增强温暖 Pad 铺底陪伴'),
  breeze('只想吹风', '🍃', '均衡通透，自然与半倍频节拍柔和交织');

  final String label;
  final String emoji;
  final String description;

  const MoodPreset(this.label, this.emoji, this.description);
}

/// 运动声学迟滞状态 (施密特触发器三态机)
enum MotionState {
  still('驻足等候', '低通下潜至 420Hz，柔和水底包裹'),
  stroll('漫步舒展', '频段轻柔打开至 1.8k~4.5kHz，热身铺垫'),
  flowJog('心流慢跑', '全频通透 16kHz，半倍频节拍入场同步');

  final String label;
  final String description;

  const MotionState(this.label, this.description);
}

/// 4 轨音频实时混音与 DSP 控制参数目标
class AudioStemTargets {
  /// 轨道 1：基底环境层增益 (0.0 ~ 1.0)
  final double ambienceGain;

  /// 轨道 1：基底环境层对数低通滤波器截止频率 (420.0 ~ 16000.0 Hz)
  final double ambienceCutoffHz;

  /// 轨道 2：氛围铺垫层增益 (0.0 ~ 1.0)
  final double padGain;

  /// 轨道 2：氛围铺垫层混响湿度 (0.2 ~ 0.8)
  final double padReverbWet;

  /// 轨道 3：律动脉冲层增益 (0.0 ~ 1.0)
  final double pulseGain;

  /// 轨道 3：律动脉冲层无变调变速播放比率 (0.88 ~ 1.12，基准 72.5 BPM)
  final double pulsePlaybackRate;

  /// 轨道 4：惊喜点缀层触发信号 (五声音阶风铃脉冲)
  final bool triggerSparkle;

  const AudioStemTargets({
    required this.ambienceGain,
    required this.ambienceCutoffHz,
    required this.padGain,
    required this.padReverbWet,
    required this.pulseGain,
    required this.pulsePlaybackRate,
    this.triggerSparkle = false,
  });

  /// 静止待机默认声学参数
  factory AudioStemTargets.idle() {
    return const AudioStemTargets(
      ambienceGain: 0.72,
      ambienceCutoffHz: 420.0,
      padGain: 0.65,
      padReverbWet: 0.60,
      pulseGain: 0.0,
      pulsePlaybackRate: 1.0,
      triggerSparkle: false,
    );
  }

  AudioStemTargets copyWith({
    double? ambienceGain,
    double? ambienceCutoffHz,
    double? padGain,
    double? padReverbWet,
    double? pulseGain,
    double? pulsePlaybackRate,
    bool? triggerSparkle,
  }) {
    return AudioStemTargets(
      ambienceGain: ambienceGain ?? this.ambienceGain,
      ambienceCutoffHz: ambienceCutoffHz ?? this.ambienceCutoffHz,
      padGain: padGain ?? this.padGain,
      padReverbWet: padReverbWet ?? this.padReverbWet,
      pulseGain: pulseGain ?? this.pulseGain,
      pulsePlaybackRate: pulsePlaybackRate ?? this.pulsePlaybackRate,
      triggerSparkle: triggerSparkle ?? this.triggerSparkle,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioStemTargets &&
        (other.ambienceGain - ambienceGain).abs() < 1e-4 &&
        (other.ambienceCutoffHz - ambienceCutoffHz).abs() < 1e-2 &&
        (other.padGain - padGain).abs() < 1e-4 &&
        (other.padReverbWet - padReverbWet).abs() < 1e-4 &&
        (other.pulseGain - pulseGain).abs() < 1e-4 &&
        (other.pulsePlaybackRate - pulsePlaybackRate).abs() < 1e-4 &&
        other.triggerSparkle == triggerSparkle;
  }

  @override
  int get hashCode => Object.hash(
        (ambienceGain * 1000).round(),
        (ambienceCutoffHz).round(),
        (padGain * 1000).round(),
        (padReverbWet * 1000).round(),
        (pulseGain * 1000).round(),
        (pulsePlaybackRate * 1000).round(),
        triggerSparkle,
      );

  @override
  String toString() {
    return 'AudioStemTargets(ambienceGain: ${ambienceGain.toStringAsFixed(2)}, '
        'cutoff: ${ambienceCutoffHz.toStringAsFixed(0)}Hz, '
        'padGain: ${padGain.toStringAsFixed(2)}, '
        'pulseGain: ${pulseGain.toStringAsFixed(2)}, '
        'rate: ${pulsePlaybackRate.toStringAsFixed(2)}, '
        'sparkle: $triggerSparkle)';
  }
}

/// 步频滤波与音频映射计算输出
class CadenceFilterResult {
  /// 20Hz 非对称滤波后的平滑步频 (0.0 ~ 210.0 SPM)
  final double smoothedSpm;

  /// 归一化运动强度因子 (0.0 ~ 1.0)
  final double normalizedIntensity;

  /// 当前运动声学迟滞状态
  final MotionState motionState;

  /// 实时输出的 4 轨音频控制参数
  final AudioStemTargets targets;

  const CadenceFilterResult({
    required this.smoothedSpm,
    required this.normalizedIntensity,
    required this.motionState,
    required this.targets,
  });

  factory CadenceFilterResult.initial() {
    return CadenceFilterResult(
      smoothedSpm: 0.0,
      normalizedIntensity: 0.0,
      motionState: MotionState.still,
      targets: AudioStemTargets.idle(),
    );
  }

  CadenceFilterResult copyWith({
    double? smoothedSpm,
    double? normalizedIntensity,
    MotionState? motionState,
    AudioStemTargets? targets,
  }) {
    return CadenceFilterResult(
      smoothedSpm: smoothedSpm ?? this.smoothedSpm,
      normalizedIntensity: normalizedIntensity ?? this.normalizedIntensity,
      motionState: motionState ?? this.motionState,
      targets: targets ?? this.targets,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CadenceFilterResult &&
        (other.smoothedSpm - smoothedSpm).abs() < 1e-3 &&
        (other.normalizedIntensity - normalizedIntensity).abs() < 1e-3 &&
        other.motionState == motionState &&
        other.targets == targets;
  }

  @override
  int get hashCode => Object.hash(
        (smoothedSpm * 100).round(),
        (normalizedIntensity * 100).round(),
        motionState,
        targets,
      );

  @override
  String toString() {
    return 'CadenceFilterResult(smoothedSpm: ${smoothedSpm.toStringAsFixed(1)}, '
        'intensity: ${normalizedIntensity.toStringAsFixed(2)}, '
        'state: ${motionState.name}, '
        'targets: $targets)';
  }
}
