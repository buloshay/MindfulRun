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
  final String habitAnchorLabel;        // 例如 "下班日落时"
  final bool smartWeatherNudgeEnabled;  // 结合晚霞/好天气智能提醒
  final bool microFallbackEnabled;      // 疲惫/雨天自动开启 3~5 分钟微习惯保底
  final bool isGentlePauseActive;       // 「休眠静养模式」是否开启
  final int gentlePauseDays;            // 休眠天数设定 (3/7/14)
  final DateTime? gentlePauseUntil;     // 休眠护盾截止时间

  // 2. 自适应音频与步频引擎校准
  final CadencePreset cadencePreset;
  final double customEnterSpm;          // 用户手动校准的进入心流步频
  final int slowDownGraceSeconds;       // 降速等红灯宽容缓冲秒数 (默认 5s)
  final bool outdoorSafetyEqEnabled;    // 户外安全通透陷波 EQ (衰减 1.2k~3.2kHz)
  final int milestoneChimeMinutes;      // 里程碑风铃间隔 (5 / 10 / 15 / 0 关闭)
  final bool mixWithExternalAudio;      // 允许与外部播客/音乐共存混音
  final int cachedThemeCount;           // 离线高解析曲包缓存数 (默认 3)

  // 3. 专注与助眠纯享模式
  final int sanctuaryTimerDefaultMinutes; // 默认定时伴眠分钟数 (15 / 30 / 45 / 60)

  // 4. 健康与隐私轨迹
  final bool syncHealthKitMindful;      // 同步写入正念分钟数与步数
  final int calmHeartRateThreshold;     // 心率平复引导阈值 (默认 165 BPM)
  final TrajectoryStyle trajectoryStyle;

  // 5. 视觉与触觉感官
  final bool autoDynamicPalette;        // 背景色板随真实时间与天气自动流转
  final String lockedPaletteId;         // 手动锁定的色板 ID
  final double hapticsIntensity;        // 0.0 (关闭) ~ 1.0 (饱满)
  final int autoZeroUiSeconds;          // 起跑后自动隐藏数字延迟 (0=不隐藏, 30=30秒后)
  final String powerSavingShaderMode;   // 'adaptive' | '60fps' | '30fps'

  // 6. 数据资产与 MindfulRun Plus 会员
  final bool cloudBackupEnabled;        // 云端自动备份 (iCloud / Google Drive)
  final bool isPlusMember;              // 会员激活状态
  final String selectedInitialIntention;// 冷启动初衷描述

  // 冷启动引导与初心种子
  final bool isOnboardingCompleted;     // 是否完成冷启动
  final DateTime? initialSeedDate;      // 初心种子封印时间

  const UserSettingsModel({
    this.weeklyGoalCount = 3,
    this.minValidDurationMinutes = 8,
    this.habitAnchorTime = '18:30',
    this.habitAnchorLabel = '下班日落时',
    this.smartWeatherNudgeEnabled = true,
    this.microFallbackEnabled = true,
    this.isGentlePauseActive = false,
    this.gentlePauseDays = 7,
    this.gentlePauseUntil,
    this.cadencePreset = CadencePreset.standardJog,
    this.customEnterSpm = 130.0,
    this.slowDownGraceSeconds = 5,
    this.outdoorSafetyEqEnabled = true,
    this.milestoneChimeMinutes = 5,
    this.mixWithExternalAudio = false,
    this.cachedThemeCount = 3,
    this.sanctuaryTimerDefaultMinutes = 30,
    this.syncHealthKitMindful = true,
    this.calmHeartRateThreshold = 165,
    this.trajectoryStyle = TrajectoryStyle.artisticCurve,
    this.autoDynamicPalette = true,
    this.lockedPaletteId = 'sunset',
    this.hapticsIntensity = 0.8,
    this.autoZeroUiSeconds = 30,
    this.powerSavingShaderMode = 'adaptive',
    this.cloudBackupEnabled = true,
    this.isPlusMember = false,
    this.selectedInitialIntention = '清空大脑杂音',
    this.isOnboardingCompleted = true,
    this.initialSeedDate,
  });

  double get effectiveEnterSpm =>
      cadencePreset == CadencePreset.custom ? customEnterSpm : cadencePreset.enterSpm;

  double get effectiveExitSpm => effectiveEnterSpm - 18.0;

  UserSettingsModel copyWith({
    int? weeklyGoalCount,
    int? minValidDurationMinutes,
    String? habitAnchorTime,
    String? habitAnchorLabel,
    bool? smartWeatherNudgeEnabled,
    bool? microFallbackEnabled,
    bool? isGentlePauseActive,
    int? gentlePauseDays,
    DateTime? gentlePauseUntil,
    bool clearGentlePauseUntil = false,
    CadencePreset? cadencePreset,
    double? customEnterSpm,
    int? slowDownGraceSeconds,
    bool? outdoorSafetyEqEnabled,
    int? milestoneChimeMinutes,
    bool? mixWithExternalAudio,
    int? cachedThemeCount,
    int? sanctuaryTimerDefaultMinutes,
    bool? syncHealthKitMindful,
    int? calmHeartRateThreshold,
    TrajectoryStyle? trajectoryStyle,
    bool? autoDynamicPalette,
    String? lockedPaletteId,
    double? hapticsIntensity,
    int? autoZeroUiSeconds,
    String? powerSavingShaderMode,
    bool? cloudBackupEnabled,
    bool? isPlusMember,
    String? selectedInitialIntention,
    bool? isOnboardingCompleted,
    DateTime? initialSeedDate,
  }) {
    return UserSettingsModel(
      weeklyGoalCount: weeklyGoalCount ?? this.weeklyGoalCount,
      minValidDurationMinutes: minValidDurationMinutes ?? this.minValidDurationMinutes,
      habitAnchorTime: habitAnchorTime ?? this.habitAnchorTime,
      habitAnchorLabel: habitAnchorLabel ?? this.habitAnchorLabel,
      smartWeatherNudgeEnabled: smartWeatherNudgeEnabled ?? this.smartWeatherNudgeEnabled,
      microFallbackEnabled: microFallbackEnabled ?? this.microFallbackEnabled,
      isGentlePauseActive: isGentlePauseActive ?? this.isGentlePauseActive,
      gentlePauseDays: gentlePauseDays ?? this.gentlePauseDays,
      gentlePauseUntil: clearGentlePauseUntil ? null : (gentlePauseUntil ?? this.gentlePauseUntil),
      cadencePreset: cadencePreset ?? this.cadencePreset,
      customEnterSpm: customEnterSpm ?? this.customEnterSpm,
      slowDownGraceSeconds: slowDownGraceSeconds ?? this.slowDownGraceSeconds,
      outdoorSafetyEqEnabled: outdoorSafetyEqEnabled ?? this.outdoorSafetyEqEnabled,
      milestoneChimeMinutes: milestoneChimeMinutes ?? this.milestoneChimeMinutes,
      mixWithExternalAudio: mixWithExternalAudio ?? this.mixWithExternalAudio,
      cachedThemeCount: cachedThemeCount ?? this.cachedThemeCount,
      sanctuaryTimerDefaultMinutes: sanctuaryTimerDefaultMinutes ?? this.sanctuaryTimerDefaultMinutes,
      syncHealthKitMindful: syncHealthKitMindful ?? this.syncHealthKitMindful,
      calmHeartRateThreshold: calmHeartRateThreshold ?? this.calmHeartRateThreshold,
      trajectoryStyle: trajectoryStyle ?? this.trajectoryStyle,
      autoDynamicPalette: autoDynamicPalette ?? this.autoDynamicPalette,
      lockedPaletteId: lockedPaletteId ?? this.lockedPaletteId,
      hapticsIntensity: hapticsIntensity ?? this.hapticsIntensity,
      autoZeroUiSeconds: autoZeroUiSeconds ?? this.autoZeroUiSeconds,
      powerSavingShaderMode: powerSavingShaderMode ?? this.powerSavingShaderMode,
      cloudBackupEnabled: cloudBackupEnabled ?? this.cloudBackupEnabled,
      isPlusMember: isPlusMember ?? this.isPlusMember,
      selectedInitialIntention: selectedInitialIntention ?? this.selectedInitialIntention,
      isOnboardingCompleted: isOnboardingCompleted ?? this.isOnboardingCompleted,
      initialSeedDate: initialSeedDate ?? this.initialSeedDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weeklyGoalCount': weeklyGoalCount,
      'minValidDurationMinutes': minValidDurationMinutes,
      'habitAnchorTime': habitAnchorTime,
      'habitAnchorLabel': habitAnchorLabel,
      'smartWeatherNudgeEnabled': smartWeatherNudgeEnabled,
      'microFallbackEnabled': microFallbackEnabled,
      'isGentlePauseActive': isGentlePauseActive,
      'gentlePauseDays': gentlePauseDays,
      'gentlePauseUntil': gentlePauseUntil?.toIso8601String(),
      'cadencePreset': cadencePreset.name,
      'customEnterSpm': customEnterSpm,
      'slowDownGraceSeconds': slowDownGraceSeconds,
      'outdoorSafetyEqEnabled': outdoorSafetyEqEnabled,
      'milestoneChimeMinutes': milestoneChimeMinutes,
      'mixWithExternalAudio': mixWithExternalAudio,
      'cachedThemeCount': cachedThemeCount,
      'sanctuaryTimerDefaultMinutes': sanctuaryTimerDefaultMinutes,
      'syncHealthKitMindful': syncHealthKitMindful,
      'calmHeartRateThreshold': calmHeartRateThreshold,
      'trajectoryStyle': trajectoryStyle.name,
      'autoDynamicPalette': autoDynamicPalette,
      'lockedPaletteId': lockedPaletteId,
      'hapticsIntensity': hapticsIntensity,
      'autoZeroUiSeconds': autoZeroUiSeconds,
      'powerSavingShaderMode': powerSavingShaderMode,
      'cloudBackupEnabled': cloudBackupEnabled,
      'isPlusMember': isPlusMember,
      'selectedInitialIntention': selectedInitialIntention,
      'isOnboardingCompleted': isOnboardingCompleted,
      'initialSeedDate': initialSeedDate?.toIso8601String(),
    };
  }

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    CadencePreset preset = CadencePreset.standardJog;
    if (json['cadencePreset'] != null) {
      preset = CadencePreset.values.firstWhere(
        (e) => e.name == json['cadencePreset'],
        orElse: () => CadencePreset.standardJog,
      );
    }

    TrajectoryStyle style = TrajectoryStyle.artisticCurve;
    if (json['trajectoryStyle'] != null) {
      style = TrajectoryStyle.values.firstWhere(
        (e) => e.name == json['trajectoryStyle'],
        orElse: () => TrajectoryStyle.artisticCurve,
      );
    }

    DateTime? pauseUntil;
    if (json['gentlePauseUntil'] != null) {
      pauseUntil = DateTime.tryParse(json['gentlePauseUntil'] as String);
    }

    DateTime? seedDate;
    if (json['initialSeedDate'] != null) {
      seedDate = DateTime.tryParse(json['initialSeedDate'] as String);
    }

    return UserSettingsModel(
      weeklyGoalCount: (json['weeklyGoalCount'] as num?)?.toInt() ?? 3,
      minValidDurationMinutes: (json['minValidDurationMinutes'] as num?)?.toInt() ?? 8,
      habitAnchorTime: (json['habitAnchorTime'] as String?) ?? '18:30',
      habitAnchorLabel: (json['habitAnchorLabel'] as String?) ?? '下班日落时',
      smartWeatherNudgeEnabled: (json['smartWeatherNudgeEnabled'] as bool?) ?? true,
      microFallbackEnabled: (json['microFallbackEnabled'] as bool?) ?? true,
      isGentlePauseActive: (json['isGentlePauseActive'] as bool?) ?? false,
      gentlePauseDays: (json['gentlePauseDays'] as num?)?.toInt() ?? 7,
      gentlePauseUntil: pauseUntil,
      cadencePreset: preset,
      customEnterSpm: (json['customEnterSpm'] as num?)?.toDouble() ?? 130.0,
      slowDownGraceSeconds: (json['slowDownGraceSeconds'] as num?)?.toInt() ?? 5,
      outdoorSafetyEqEnabled: (json['outdoorSafetyEqEnabled'] as bool?) ?? true,
      milestoneChimeMinutes: (json['milestoneChimeMinutes'] as num?)?.toInt() ?? 5,
      mixWithExternalAudio: (json['mixWithExternalAudio'] as bool?) ?? false,
      cachedThemeCount: (json['cachedThemeCount'] as num?)?.toInt() ?? 3,
      sanctuaryTimerDefaultMinutes:
          (json['sanctuaryTimerDefaultMinutes'] as num?)?.toInt() ?? 30,
      syncHealthKitMindful: (json['syncHealthKitMindful'] as bool?) ?? true,
      calmHeartRateThreshold: (json['calmHeartRateThreshold'] as num?)?.toInt() ?? 165,
      trajectoryStyle: style,
      autoDynamicPalette: (json['autoDynamicPalette'] as bool?) ?? true,
      lockedPaletteId: (json['lockedPaletteId'] as String?) ?? 'sunset',
      hapticsIntensity: (json['hapticsIntensity'] as num?)?.toDouble() ?? 0.8,
      autoZeroUiSeconds: (json['autoZeroUiSeconds'] as num?)?.toInt() ?? 30,
      powerSavingShaderMode: (json['powerSavingShaderMode'] as String?) ?? 'adaptive',
      cloudBackupEnabled: (json['cloudBackupEnabled'] as bool?) ?? true,
      isPlusMember: (json['isPlusMember'] as bool?) ?? false,
      selectedInitialIntention:
          (json['selectedInitialIntention'] as String?) ?? '清空大脑杂音',
      isOnboardingCompleted: (json['isOnboardingCompleted'] as bool?) ?? true,
      initialSeedDate: seedDate,
    );
  }
}
