import '../../audio_engine/data/soundscape_catalog.dart';
import '../../audio_engine/domain/audio_stem_targets.dart';
import '../../trajectory/domain/gps_point.dart';

/// Tab 1「当下 (Flow)」核心 5 态交互状态
enum FlowStep {
  /// S1: 呼吸待机态 (选择情绪、时长、轻触球体、长按起跑)
  idle,

  /// S2: 破茧起跑过渡态 (1.2s~1.5s 光斑全屏膨胀、导航下沉、音频淡入)
  launching,

  /// S3: 动态伴跑态 (全屏盲操画布：上下混音、左右切歌、双击零UI、红灯提示)
  inRunFlow,

  /// S4: 跑后情绪回访态 (轻点跑后心情胶囊)
  checkOut,

  /// S5: 声音黑胶日签结算页 (艺术轨迹、情绪流动、15秒专属混音回放与分享)
  frequencyCard,
}

/// 跑步会话运行时核心状态
class FlowSessionState {
  final FlowStep step;
  final MoodPreset selectedPreMood;
  final String? selectedPostMood;
  final int? targetDurationMinutes; // null 表示自由跑
  final Duration elapsedDuration;
  final SoundscapeTheme currentTheme;
  final double smoothedSpm;
  final MotionState motionState;
  final double mixBalance; // -1.0 (白噪) ~ +1.0 (律动)
  final bool zeroUiMode; // 纯光影无字模式
  final bool isWaitingTrafficLight; // 驻足 > 3s 温柔提示
  final double stillDurationSec;
  final double resonanceSpm; // 跑步过程中的共振/特征步频
  final double launchHoldProgress; // 起跑蓄力 0.0 ~ 1.0
  final double finishHoldProgress; // 结束蓄力 0.0 ~ 1.0
  final bool isSimulatorEnabled; // 开发者步频模拟器开关
  final double simulatedSpm; // 模拟步频滑块值 (0 ~ 185)
  final bool isPaused; // 安全暂停/手动暂停态
  final int? currentHeartRateBpm; // 实时检测心率 (BPM)
  final bool isHeartRateAlert; // 是否触发心率过载降速引导 (HR > calmThreshold)
  final int? simulatedHeartRateBpm; // 模拟心率滑块值 (BPM)
  final List<GpsPoint> gpsRoutePoints; // 伴跑期间实时采样的原始 GPS 轨迹点
  final List<GpsPoint> simplifiedGpsPoints; // 经道格拉斯-普克抽稀后的核心轨迹点
  final bool hasGpsRoute; // 是否包含有效 GPS 隐私轨迹

  const FlowSessionState({
    this.step = FlowStep.idle,
    this.selectedPreMood = MoodPreset.breeze,
    this.selectedPostMood,
    this.targetDurationMinutes = 15,
    this.elapsedDuration = Duration.zero,
    this.currentTheme = SoundscapeTheme.mossMist,
    this.smoothedSpm = 0.0,
    this.motionState = MotionState.still,
    this.mixBalance = 0.0,
    this.zeroUiMode = false,
    this.isWaitingTrafficLight = false,
    this.stillDurationSec = 0.0,
    this.resonanceSpm = 135.0,
    this.launchHoldProgress = 0.0,
    this.finishHoldProgress = 0.0,
    this.isSimulatorEnabled = false,
    this.simulatedSpm = 130.0,
    this.isPaused = false,
    this.currentHeartRateBpm,
    this.isHeartRateAlert = false,
    this.simulatedHeartRateBpm,
    this.gpsRoutePoints = const [],
    this.simplifiedGpsPoints = const [],
    this.hasGpsRoute = false,
  });

  /// 预设跑前情绪清单
  static const List<MoodPreset> preMoods = [
    MoodPreset.messyMind,
    MoodPreset.tired,
    MoodPreset.breeze,
  ];

  /// 预设跑后情绪标签
  static const List<String> postMoodOptions = [
    '🌊 平静舒展',
    '✨ 能量充沛',
    '🌅 通透释怀',
    '🍃 清爽松弛',
    '🔋 电量回血',
  ];

  /// 目标时长选项 (分钟, 0 表示自由跑)
  static const List<int> durationOptions = [10, 15, 0];

  FlowSessionState copyWith({
    FlowStep? step,
    MoodPreset? selectedPreMood,
    String? selectedPostMood,
    int? targetDurationMinutes,
    bool clearTargetDuration = false,
    Duration? elapsedDuration,
    SoundscapeTheme? currentTheme,
    double? smoothedSpm,
    MotionState? motionState,
    double? mixBalance,
    bool? zeroUiMode,
    bool? isWaitingTrafficLight,
    double? stillDurationSec,
    double? resonanceSpm,
    double? launchHoldProgress,
    double? finishHoldProgress,
    bool? isSimulatorEnabled,
    double? simulatedSpm,
    bool? isPaused,
    int? currentHeartRateBpm,
    bool clearHeartRate = false,
    bool? isHeartRateAlert,
    int? simulatedHeartRateBpm,
    bool clearSimulatedHeartRate = false,
    List<GpsPoint>? gpsRoutePoints,
    List<GpsPoint>? simplifiedGpsPoints,
    bool? hasGpsRoute,
  }) {
    return FlowSessionState(
      step: step ?? this.step,
      selectedPreMood: selectedPreMood ?? this.selectedPreMood,
      selectedPostMood: selectedPostMood ?? this.selectedPostMood,
      targetDurationMinutes: clearTargetDuration
          ? null
          : (targetDurationMinutes ?? this.targetDurationMinutes),
      elapsedDuration: elapsedDuration ?? this.elapsedDuration,
      currentTheme: currentTheme ?? this.currentTheme,
      smoothedSpm: smoothedSpm ?? this.smoothedSpm,
      motionState: motionState ?? this.motionState,
      mixBalance: mixBalance ?? this.mixBalance,
      zeroUiMode: zeroUiMode ?? this.zeroUiMode,
      isWaitingTrafficLight: isWaitingTrafficLight ?? this.isWaitingTrafficLight,
      stillDurationSec: stillDurationSec ?? this.stillDurationSec,
      resonanceSpm: resonanceSpm ?? this.resonanceSpm,
      launchHoldProgress: launchHoldProgress ?? this.launchHoldProgress,
      finishHoldProgress: finishHoldProgress ?? this.finishHoldProgress,
      isSimulatorEnabled: isSimulatorEnabled ?? this.isSimulatorEnabled,
      simulatedSpm: simulatedSpm ?? this.simulatedSpm,
      isPaused: isPaused ?? this.isPaused,
      currentHeartRateBpm: clearHeartRate
          ? null
          : (currentHeartRateBpm ?? this.currentHeartRateBpm),
      isHeartRateAlert: isHeartRateAlert ?? this.isHeartRateAlert,
      simulatedHeartRateBpm: clearSimulatedHeartRate
          ? null
          : (simulatedHeartRateBpm ?? this.simulatedHeartRateBpm),
      gpsRoutePoints: gpsRoutePoints ?? this.gpsRoutePoints,
      simplifiedGpsPoints: simplifiedGpsPoints ?? this.simplifiedGpsPoints,
      hasGpsRoute: hasGpsRoute ?? this.hasGpsRoute,
    );
  }
}
