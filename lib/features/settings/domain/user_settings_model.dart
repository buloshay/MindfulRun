enum CadencePreset {
  walkFriendly(105, 92, '健走友好 (105 SPM)'),
  standardJog(130, 112, '标准慢跑 (130 SPM)'),
  briskRun(145, 128, '轻快慢跑 (145 SPM)'),
  custom(130, 112, '个人踏步校准');

  final double enterSpm;
  final double exitSpm;
  final String label;
  const CadencePreset(this.enterSpm, this.exitSpm, this.label);
}

enum TrajectoryStyle {
  artisticCurve('艺术抽象曲线 (隐藏地图底图)'),
  acousticRings('纯步频声波年轮 (零 GPS 隐私模式)');

  final String label;
  const TrajectoryStyle(this.label);
}

class UserSettingsModel {
  // 1. 习惯节律与目标契约
  final int weeklyGoalCount;            // 默认每周 3 次 (可选 1~7)
  final int minValidDurationMinutes;    // 默认单次满 8 分钟计入有效出门
  final String habitAnchorTime;         // 例如 "18:30"
  final bool smartWeatherNudgeEnabled;  // 结合晚霞/好天气智能提醒
  final bool microFallbackEnabled;      // 疲惫/雨天自动开启 3~5 分钟微习惯保底
  final bool isGentlePauseActive;       // 「休眠静养模式」是否开启
  final DateTime? gentlePauseUntil;     // 休眠护盾截止时间

  // 2. 自适应音频与步频引擎校准
  final CadencePreset cadencePreset;
  final double customEnterSpm;          // 用户手动校准的进入心流步频
  final int slowDownGraceSeconds;       // 降速等红灯宽容缓冲秒数 (默认 5s)
  final bool outdoorSafetyEqEnabled;    // 户外安全通透陷波 EQ (衰减 1.2k~3.2kHz)
  final int milestoneChimeMinutes;      // 里程碑风铃间隔 (5 / 10 / 15 / 0 关闭)
  final bool mixWithExternalAudio;      // 允许与外部播客/音乐共存混音

  // 3. 健康与隐私轨迹
  final bool syncHealthKitMindful;      // 同步写入正念分钟数与步数
  final int calmHeartRateThreshold;     // 心率平复引导阈值 (默认 165 BPM)
  final TrajectoryStyle trajectoryStyle;

  // 4. 视觉与触觉感官
  final bool autoDynamicPalette;        // 背景色板随真实时间与天气自动流转
  final String lockedPaletteId;         // 手动锁定的色板 ID
  final double hapticsIntensity;        // 0.0 (关闭) ~ 1.0 (饱满)
  final int autoZeroUiSeconds;          // 起跑后自动隐藏数字延迟 (0=不隐藏, 30=30秒后)

  const UserSettingsModel({
    this.weeklyGoalCount = 3,
    this.minValidDurationMinutes = 8,
    this.habitAnchorTime = '18:30',
    this.smartWeatherNudgeEnabled = true,
    this.microFallbackEnabled = true,
    this.isGentlePauseActive = false,
    this.gentlePauseUntil,
    this.cadencePreset = CadencePreset.standardJog,
    this.customEnterSpm = 130.0,
    this.slowDownGraceSeconds = 5,
    this.outdoorSafetyEqEnabled = true,
    this.milestoneChimeMinutes = 5,
    this.mixWithExternalAudio = false,
    this.syncHealthKitMindful = true,
    this.calmHeartRateThreshold = 165,
    this.trajectoryStyle = TrajectoryStyle.artisticCurve,
    this.autoDynamicPalette = true,
    this.lockedPaletteId = 'sunset',
    this.hapticsIntensity = 0.8,
    this.autoZeroUiSeconds = 30,
  });

  double get effectiveEnterSpm =>
      cadencePreset == CadencePreset.custom ? customEnterSpm : cadencePreset.enterSpm;

  double get effectiveExitSpm => effectiveEnterSpm - 18.0;

  UserSettingsModel copyWith({
    int? weeklyGoalCount,
    int? minValidDurationMinutes,
    String? habitAnchorTime,
    bool? smartWeatherNudgeEnabled,
    bool? microFallbackEnabled,
    bool? isGentlePauseActive,
    DateTime? gentlePauseUntil,
    CadencePreset? cadencePreset,
    double? customEnterSpm,
    int? slowDownGraceSeconds,
    bool? outdoorSafetyEqEnabled,
    int? milestoneChimeMinutes,
    bool? mixWithExternalAudio,
    bool? syncHealthKitMindful,
    int? calmHeartRateThreshold,
    TrajectoryStyle? trajectoryStyle,
    bool? autoDynamicPalette,
    String? lockedPaletteId,
    double? hapticsIntensity,
    int? autoZeroUiSeconds,
  }) {
    return UserSettingsModel(
      weeklyGoalCount: weeklyGoalCount ?? this.weeklyGoalCount,
      minValidDurationMinutes: minValidDurationMinutes ?? this.minValidDurationMinutes,
      habitAnchorTime: habitAnchorTime ?? this.habitAnchorTime,
      smartWeatherNudgeEnabled: smartWeatherNudgeEnabled ?? this.smartWeatherNudgeEnabled,
      microFallbackEnabled: microFallbackEnabled ?? this.microFallbackEnabled,
      isGentlePauseActive: isGentlePauseActive ?? this.isGentlePauseActive,
      gentlePauseUntil: gentlePauseUntil ?? this.gentlePauseUntil,
      cadencePreset: cadencePreset ?? this.cadencePreset,
      customEnterSpm: customEnterSpm ?? this.customEnterSpm,
      slowDownGraceSeconds: slowDownGraceSeconds ?? this.slowDownGraceSeconds,
      outdoorSafetyEqEnabled: outdoorSafetyEqEnabled ?? this.outdoorSafetyEqEnabled,
      milestoneChimeMinutes: milestoneChimeMinutes ?? this.milestoneChimeMinutes,
      mixWithExternalAudio: mixWithExternalAudio ?? this.mixWithExternalAudio,
      syncHealthKitMindful: syncHealthKitMindful ?? this.syncHealthKitMindful,
      calmHeartRateThreshold: calmHeartRateThreshold ?? this.calmHeartRateThreshold,
      trajectoryStyle: trajectoryStyle ?? this.trajectoryStyle,
      autoDynamicPalette: autoDynamicPalette ?? this.autoDynamicPalette,
      lockedPaletteId: lockedPaletteId ?? this.lockedPaletteId,
      hapticsIntensity: hapticsIntensity ?? this.hapticsIntensity,
      autoZeroUiSeconds: autoZeroUiSeconds ?? this.autoZeroUiSeconds,
    );
  }
}
