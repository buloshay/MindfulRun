import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/user_settings_model.dart';

/// 全局用户设置与习惯契约状态控制器 (支持 SharedPreferences 本地持久化)
class UserSettingsNotifier extends StateNotifier<UserSettingsModel> {
  static const String _prefKey = 'mindful_run_user_settings_v1';
  final SharedPreferences? _prefs;

  UserSettingsNotifier([
    super.initial = const UserSettingsModel(),
    this._prefs,
  ]) {
    if (_prefs != null) {
      _loadFromPrefs();
    } else {
      _initPrefsAsync();
    }
  }

  void _loadFromPrefs() {
    final raw = _prefs?.getString(_prefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        state = UserSettingsModel.fromJson(decoded);
      } catch (e) {
        debugPrint('UserSettings 加载异常: $e');
      }
    }
  }

  Future<void> _initPrefsAsync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        state = UserSettingsModel.fromJson(decoded);
      }
    } catch (e) {
      debugPrint('UserSettings 异步加载降级: $e');
    }
  }

  void _updateState(UserSettingsModel newState) {
    state = newState;
    _persistState();
  }

  void _persistState() async {
    try {
      final jsonStr = jsonEncode(state.toJson());
      if (_prefs != null) {
        await _prefs.setString(_prefKey, jsonStr);
      } else {
        final p = await SharedPreferences.getInstance();
        await p.setString(_prefKey, jsonStr);
      }
    } catch (e) {
      debugPrint('UserSettings 持久化写入降级: $e');
    }
  }

  // --- 1. 习惯节律与目标契约 ---
  /// 更新每周出门目标次数 (2 / 3 / 4 次)
  void setWeeklyGoalCount(int count) {
    _updateState(state.copyWith(weeklyGoalCount: count.clamp(1, 7)));
  }

  /// 更新单次有效计入时长 (分钟，默认 8 分钟)
  void setMinValidDurationMinutes(int minutes) {
    _updateState(state.copyWith(minValidDurationMinutes: minutes.clamp(1, 60)));
  }

  /// 更新习惯生活锚点时段与文案
  void setHabitAnchor({required String time, required String label}) {
    _updateState(state.copyWith(
      habitAnchorTime: time,
      habitAnchorLabel: label,
    ));
  }

  /// 切换好天气与日落智能提醒
  void setSmartWeatherNudge(bool enabled) {
    _updateState(state.copyWith(smartWeatherNudgeEnabled: enabled));
  }

  /// 切换微习惯降级保底机制开关
  void setMicroFallbackEnabled(bool enabled) {
    _updateState(state.copyWith(microFallbackEnabled: enabled));
  }

  /// 开启或关闭「休眠静养模式 (Gentle Pause)」
  void setGentlePause(bool active, {int durationDays = 7, DateTime? customUntil}) {
    if (active) {
      final until = customUntil ?? DateTime.now().add(Duration(days: durationDays));
      _updateState(state.copyWith(
        isGentlePauseActive: true,
        gentlePauseDays: durationDays,
        gentlePauseUntil: until,
      ));
    } else {
      _updateState(state.copyWith(
        isGentlePauseActive: false,
        clearGentlePauseUntil: true,
      ));
    }
  }

  // --- 2. 自适应音频与步频引擎校准 ---
  /// 切换步频档位预设
  void setCadencePreset(CadencePreset preset) {
    _updateState(state.copyWith(cadencePreset: preset));
  }

  /// 更新用户自定义心流步频 (通过 10 秒原地踏步校准得到)
  void setCustomEnterSpm(double spm) {
    _updateState(state.copyWith(
      cadencePreset: CadencePreset.custom,
      customEnterSpm: spm.clamp(80.0, 200.0),
    ));
  }

  /// 更新降速缓冲宽容秒数 (默认 5s)
  void setSlowDownGraceSeconds(int seconds) {
    _updateState(state.copyWith(slowDownGraceSeconds: seconds.clamp(1, 15)));
  }

  /// 切换户外安全通透 EQ (陷波滤波衰减 1.2k~3.2kHz)
  void setOutdoorSafetyEq(bool enabled) {
    _updateState(state.copyWith(outdoorSafetyEqEnabled: enabled));
  }

  /// 更新里程碑风铃间隔 (0 关闭, 5, 10, 15 分钟)
  void setMilestoneChimeMinutes(int minutes) {
    _updateState(state.copyWith(milestoneChimeMinutes: minutes));
  }

  /// 切换与外部播客/音乐共存混音
  void setMixWithExternalAudio(bool enabled) {
    _updateState(state.copyWith(mixWithExternalAudio: enabled));
  }

  /// 更新已缓存主题数
  void setCachedThemeCount(int count) {
    _updateState(state.copyWith(cachedThemeCount: count.clamp(0, 10)));
  }

  // --- 3. 专注与助眠纯享模式 ---
  /// 更新非运动时段定时伴眠默认时长 (15 / 30 / 45 / 60 分钟)
  void setSanctuaryTimerDefaultMinutes(int minutes) {
    _updateState(state.copyWith(sanctuaryTimerDefaultMinutes: minutes.clamp(0, 120)));
  }

  // --- 4. 健康与隐私轨迹 ---
  /// 切换 Apple Health / Health Connect 正念同步
  void setSyncHealthKitMindful(bool enabled) {
    _updateState(state.copyWith(syncHealthKitMindful: enabled));
  }

  /// 更新心率过高平复引导阈值
  void setCalmHeartRateThreshold(int bpm) {
    _updateState(state.copyWith(calmHeartRateThreshold: bpm.clamp(120, 200)));
  }

  /// 切换轨迹绘制样式 (艺术抽象 vs 纯声波年轮)
  void setTrajectoryStyle(TrajectoryStyle style) {
    _updateState(state.copyWith(trajectoryStyle: style));
  }

  // --- 5. 感官、视觉与无障碍 ---
  /// 切换背景动态跟随天气/时间
  void setAutoDynamicPalette(bool enabled) {
    _updateState(state.copyWith(autoDynamicPalette: enabled));
  }

  /// 锁定指定色板 ID
  void setLockedPaletteId(String paletteId) {
    _updateState(state.copyWith(
      autoDynamicPalette: false,
      lockedPaletteId: paletteId,
    ));
  }

  /// 更新触觉马达反馈强度 (0.0 ~ 1.0)
  void setHapticsIntensity(double intensity) {
    _updateState(state.copyWith(hapticsIntensity: intensity.clamp(0.0, 1.0)));
  }

  /// 更新起跑后自动进入无数字纯光影秒数 (0 关闭, 15, 30, 60s)
  void setAutoZeroUiSeconds(int seconds) {
    _updateState(state.copyWith(autoZeroUiSeconds: seconds.clamp(0, 120)));
  }

  /// 切换流体着色器省电模式 ('adaptive' | '60fps' | '30fps')
  void setPowerSavingShaderMode(String mode) {
    _updateState(state.copyWith(powerSavingShaderMode: mode));
  }

  // --- 6. 数据资产与 MindfulRun Plus 会员 ---
  /// 切换云端自动备份
  void setCloudBackupEnabled(bool enabled) {
    _updateState(state.copyWith(cloudBackupEnabled: enabled));
  }

  /// 切换/激活会员状态
  void setIsPlusMember(bool isMember) {
    _updateState(state.copyWith(isPlusMember: isMember));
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
    _updateState(state.copyWith(
      isOnboardingCompleted: true,
      initialSeedDate: DateTime.now(),
      selectedInitialIntention: initialIntention,
      cadencePreset: cadencePreset,
      customEnterSpm: customEnterSpm ?? state.customEnterSpm,
      weeklyGoalCount: weeklyGoalCount,
      habitAnchorTime: habitAnchorTime,
      habitAnchorLabel: habitAnchorLabel,
    ));
  }

  /// 重置冷启动（允许用户重新进入契约引导）
  void resetOnboarding() {
    _updateState(state.copyWith(
      isOnboardingCompleted: false,
    ));
  }
}

/// 全局用户设置与习惯契约 Provider
final userSettingsProvider =
    StateNotifierProvider<UserSettingsNotifier, UserSettingsModel>((ref) {
  return UserSettingsNotifier();
});
