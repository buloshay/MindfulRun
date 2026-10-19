import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/user_settings_model.dart';

/// 全局用户设置与习惯契约状态控制器
class UserSettingsNotifier extends StateNotifier<UserSettingsModel> {
  UserSettingsNotifier([super.initial = const UserSettingsModel()]);

  // --- 1. 习惯节律与目标契约 ---
  /// 更新每周出门目标次数 (2 / 3 / 4 次)
  void setWeeklyGoalCount(int count) {
    state = state.copyWith(weeklyGoalCount: count.clamp(1, 7));
  }

  /// 更新单次有效计入时长 (分钟，默认 8 分钟)
  void setMinValidDurationMinutes(int minutes) {
    state = state.copyWith(minValidDurationMinutes: minutes.clamp(1, 60));
  }

  /// 更新习惯生活锚点时段与文案
  void setHabitAnchor({required String time, required String label}) {
    state = state.copyWith(
      habitAnchorTime: time,
      habitAnchorLabel: label,
    );
  }

  /// 切换好天气与日落智能提醒
  void setSmartWeatherNudge(bool enabled) {
    state = state.copyWith(smartWeatherNudgeEnabled: enabled);
  }

  /// 切换微习惯降级保底机制开关
  void setMicroFallbackEnabled(bool enabled) {
    state = state.copyWith(microFallbackEnabled: enabled);
  }

  /// 开启或关闭「休眠静养模式 (Gentle Pause)」
  void setGentlePause(bool active, {int durationDays = 7, DateTime? customUntil}) {
    if (active) {
      final until = customUntil ?? DateTime.now().add(Duration(days: durationDays));
      state = state.copyWith(
        isGentlePauseActive: true,
        gentlePauseDays: durationDays,
        gentlePauseUntil: until,
      );
    } else {
      state = state.copyWith(
        isGentlePauseActive: false,
        clearGentlePauseUntil: true,
      );
    }
  }

  // --- 2. 自适应音频与步频引擎校准 ---
  /// 切换步频档位预设
  void setCadencePreset(CadencePreset preset) {
    state = state.copyWith(cadencePreset: preset);
  }

  /// 更新用户自定义心流步频 (通过 10 秒原地踏步校准得到)
  void setCustomEnterSpm(double spm) {
    state = state.copyWith(
      cadencePreset: CadencePreset.custom,
      customEnterSpm: spm.clamp(80.0, 200.0),
    );
  }

  /// 更新降速缓冲宽容秒数 (默认 5s)
  void setSlowDownGraceSeconds(int seconds) {
    state = state.copyWith(slowDownGraceSeconds: seconds.clamp(1, 15));
  }

  /// 切换户外安全通透 EQ (陷波滤波衰减 1.2k~3.2kHz)
  void setOutdoorSafetyEq(bool enabled) {
    state = state.copyWith(outdoorSafetyEqEnabled: enabled);
  }

  /// 更新里程碑风铃间隔 (0 关闭, 5, 10, 15 分钟)
  void setMilestoneChimeMinutes(int minutes) {
    state = state.copyWith(milestoneChimeMinutes: minutes);
  }

  /// 切换与外部播客/音乐共存混音
  void setMixWithExternalAudio(bool enabled) {
    state = state.copyWith(mixWithExternalAudio: enabled);
  }

  /// 更新已缓存主题数
  void setCachedThemeCount(int count) {
    state = state.copyWith(cachedThemeCount: count.clamp(0, 10));
  }

  // --- 3. 专注与助眠纯享模式 ---
  /// 更新非运动时段定时伴眠默认时长 (15 / 30 / 45 / 60 分钟)
  void setSanctuaryTimerDefaultMinutes(int minutes) {
    state = state.copyWith(sanctuaryTimerDefaultMinutes: minutes.clamp(0, 120));
  }

  // --- 4. 健康与隐私轨迹 ---
  /// 切换 Apple Health / Health Connect 正念同步
  void setSyncHealthKitMindful(bool enabled) {
    state = state.copyWith(syncHealthKitMindful: enabled);
  }

  /// 更新心率过高平复引导阈值
  void setCalmHeartRateThreshold(int bpm) {
    state = state.copyWith(calmHeartRateThreshold: bpm.clamp(120, 200));
  }

  /// 切换轨迹绘制样式 (艺术抽象 vs 纯声波年轮)
  void setTrajectoryStyle(TrajectoryStyle style) {
    state = state.copyWith(trajectoryStyle: style);
  }

  // --- 5. 感官、视觉与无障碍 ---
  /// 切换背景动态跟随天气/时间
  void setAutoDynamicPalette(bool enabled) {
    state = state.copyWith(autoDynamicPalette: enabled);
  }

  /// 锁定指定色板 ID
  void setLockedPaletteId(String paletteId) {
    state = state.copyWith(
      autoDynamicPalette: false,
      lockedPaletteId: paletteId,
    );
  }

  /// 更新触觉马达反馈强度 (0.0 ~ 1.0)
  void setHapticsIntensity(double intensity) {
    state = state.copyWith(hapticsIntensity: intensity.clamp(0.0, 1.0));
  }

  /// 更新起跑后自动进入无数字纯光影秒数 (0 关闭, 15, 30, 60s)
  void setAutoZeroUiSeconds(int seconds) {
    state = state.copyWith(autoZeroUiSeconds: seconds.clamp(0, 120));
  }

  /// 切换流体着色器省电模式 ('adaptive' | '60fps' | '30fps')
  void setPowerSavingShaderMode(String mode) {
    state = state.copyWith(powerSavingShaderMode: mode);
  }

  // --- 6. 数据资产与 MindfulRun Plus 会员 ---
  /// 切换云端自动备份
  void setCloudBackupEnabled(bool enabled) {
    state = state.copyWith(cloudBackupEnabled: enabled);
  }

  /// 切换/激活会员状态
  void setIsPlusMember(bool isMember) {
    state = state.copyWith(isPlusMember: isMember);
  }

  // --- 7. 冷启动引导与初心种子 ---
  /// 完成 4 步冷启动契约引导
  void completeOnboarding({
    required String initialIntention,
    required CadencePreset cadencePreset,
    double? customEnterSpm,
    required int weeklyGoalCount,
    required String habitAnchorTime,
    required String habitAnchorLabel,
  }) {
    state = state.copyWith(
      isOnboardingCompleted: true,
      initialSeedDate: DateTime.now(),
      selectedInitialIntention: initialIntention,
      cadencePreset: cadencePreset,
      customEnterSpm: customEnterSpm ?? state.customEnterSpm,
      weeklyGoalCount: weeklyGoalCount,
      habitAnchorTime: habitAnchorTime,
      habitAnchorLabel: habitAnchorLabel,
    );
  }

  /// 重置冷启动（允许用户重新进入契约引导）
  void resetOnboarding() {
    state = state.copyWith(
      isOnboardingCompleted: false,
    );
  }
}

/// 全局用户设置与习惯契约 Provider
final userSettingsProvider =
    StateNotifierProvider<UserSettingsNotifier, UserSettingsModel>((ref) {
  return UserSettingsNotifier();
});
