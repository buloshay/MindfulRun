import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../theme/palette_notifier.dart';
import '../theme/palette_tokens.dart';
import '../utils/weather_time_context.dart';
import '../../features/audio_engine/data/soundscape_catalog.dart';
import '../../features/sanctuary/application/habit_progression_service.dart';
import '../../features/settings/application/user_settings_notifier.dart';
import '../../features/settings/domain/user_settings_model.dart';

/// 桌面与锁屏小组件数据同步管道服务 (HomeWidgetService)
class HomeWidgetService {
  static const String appGroupId = 'group.com.mindfulrun.app';
  static const String iOSWidgetName = 'MindfulRunWidget';
  static const String androidWidgetReceiver = 'MindfulRunWidgetReceiver';

  // 小组件数据存储键名常量
  static const String keySunsetTime = 'widget_sunset_time';
  static const String keySunsetMinutesRemaining = 'widget_sunset_minutes_remaining';
  static const String keySunsetStatus = 'widget_sunset_status';
  static const String keyWeatherCondition = 'widget_weather_condition';
  static const String keyTemperatureString = 'widget_temperature_string';
  static const String keyContextGreeting = 'widget_context_greeting';
  static const String keyWeeklyCompletedDrops = 'widget_weekly_completed_drops';
  static const String keyWeeklyGoalCount = 'widget_weekly_goal_count';
  static const String keyWeeklyDropletString = 'widget_weekly_droplet_string';
  static const String keyWeeklyRatio = 'widget_weekly_ratio';
  static const String keyWeeklyStatusMessage = 'widget_weekly_status_message';
  static const String keyIsGentlePause = 'widget_is_gentle_pause';
  static const String keyLatestSoundscapeTitle = 'widget_latest_soundscape_title';
  static const String keyLatestSoundscapeStage = 'widget_latest_soundscape_stage';
  static const String keyIsPlusMember = 'widget_is_plus_member';
  static const String keyRunIsActive = 'widget_run_is_active';
  static const String keyRunElapsedSeconds = 'widget_run_elapsed_seconds';
  static const String keyRunCadenceSpm = 'widget_run_cadence_spm';
  static const String keyRunStateLabel = 'widget_run_state_label';
  static const String keyLastSyncedTimestamp = 'widget_last_synced_timestamp';

  // 内存缓存 (用于单元测试校验与无原生插件环境降级保底)
  final Map<String, dynamic> _inMemoryCache = {};

  HomeWidgetService() {
    _initAppGroupId();
  }

  void _initAppGroupId() {
    HomeWidget.setAppGroupId(appGroupId).then((_) {}).catchError((Object e) {
      debugPrint('HomeWidget setAppGroupId 降级: $e');
      return null;
    });
  }

  /// 同步全量情境小组件数据 (晚霞倒计时、周水滴进度、天气问候与音景状态)
  Future<bool> syncAllWidgetData({
    required WeeklyRhythmProgress habitStatus,
    required UserSettingsModel settings,
    required PaletteToken palette,
    SoundscapeTheme? currentTheme,
    int? currentStage,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    final sunsetTimeStr = settings.habitAnchorTime.isNotEmpty
        ? settings.habitAnchorTime
        : '18:30';
    final minutesToSunset = calculateMinutesToSunset(currentTime, sunsetTimeStr);
    final sunsetStatusStr = formatSunsetStatus(minutesToSunset);

    final dropletString = formatDropletProgress(
      habitStatus.completedCount,
      habitStatus.targetCount,
    );

    final rawGreeting = WeatherTimeContext.getGreeting(palette);
    // 去除文学引号与换行，适配小组件单行/双行紧凑空间
    final compactGreeting = rawGreeting
        .replaceAll('“', '')
        .replaceAll('”', '')
        .replaceAll('\n', ' ');

    final statusLine = WeatherTimeContext.getStatusLine(palette, now: currentTime);
    final weatherParts = statusLine.split('·');
    final weatherDetail = weatherParts.length > 1 ? weatherParts[1].trim() : '微风 19°C';
    final weatherSplits = weatherDetail.split(' ');
    final weatherCond = weatherSplits.isNotEmpty ? weatherSplits[0] : '微风';
    final tempStr = weatherSplits.length > 1 ? weatherSplits[1] : '19°C';

    final themeTitle = currentTheme?.title ?? '暮色森林';
    final stageNumber = currentStage ?? 1;

    final dataToSave = <String, dynamic>{
      keySunsetTime: sunsetTimeStr,
      keySunsetMinutesRemaining: minutesToSunset,
      keySunsetStatus: sunsetStatusStr,
      keyWeatherCondition: weatherCond,
      keyTemperatureString: tempStr,
      keyContextGreeting: compactGreeting,
      keyWeeklyCompletedDrops: habitStatus.completedCount,
      keyWeeklyGoalCount: habitStatus.targetCount,
      keyWeeklyDropletString: dropletString,
      keyWeeklyRatio: habitStatus.completionRatio,
      keyWeeklyStatusMessage: habitStatus.statusMessage,
      keyIsGentlePause: habitStatus.isGentlePauseActive,
      keyLatestSoundscapeTitle: themeTitle,
      keyLatestSoundscapeStage: stageNumber,
      keyIsPlusMember: settings.isPlusMember,
      keyLastSyncedTimestamp: currentTime.toIso8601String(),
    };

    // 1. 写入内存缓存
    _inMemoryCache.addAll(dataToSave);

    // 2. 写入 Native 小组件存储
    for (final entry in dataToSave.entries) {
      await _saveDataToNative(entry.key, entry.value);
    }

    // 3. 触发小组件界面刷新
    return updateWidgets();
  }

  /// 同步锁屏实时活动 (Live Activity / 跑步中动态数据)
  Future<bool> syncInRunLiveActivity({
    required bool isRunning,
    required int elapsedSeconds,
    required double cadenceSpm,
    required String statusLabel,
  }) async {
    final liveData = <String, dynamic>{
      keyRunIsActive: isRunning,
      keyRunElapsedSeconds: elapsedSeconds,
      keyRunCadenceSpm: cadenceSpm,
      keyRunStateLabel: statusLabel,
      keyLastSyncedTimestamp: DateTime.now().toIso8601String(),
    };

    _inMemoryCache.addAll(liveData);

    for (final entry in liveData.entries) {
      await _saveDataToNative(entry.key, entry.value);
    }

    return updateWidgets();
  }

  /// 安全写入 Native 数据
  Future<void> _saveDataToNative(String key, dynamic value) async {
    try {
      if (value is String) {
        await HomeWidget.saveWidgetData<String>(key, value);
      } else if (value is int) {
        await HomeWidget.saveWidgetData<int>(key, value);
      } else if (value is double) {
        await HomeWidget.saveWidgetData<double>(key, value);
      } else if (value is bool) {
        await HomeWidget.saveWidgetData<bool>(key, value);
      }
    } catch (e) {
      // 在测试环境或无原生平台渠道时静默降级
      debugPrint('HomeWidget.saveWidgetData 降级: $e');
    }
  }

  /// 触发所有桌面与锁屏小组件重绘
  Future<bool> updateWidgets() async {
    try {
      await HomeWidget.updateWidget(
        name: androidWidgetReceiver,
        androidName: androidWidgetReceiver,
        iOSName: iOSWidgetName,
      );
      return true;
    } catch (e) {
      debugPrint('HomeWidget.updateWidget 降级: $e');
      return false;
    }
  }

  /// 读取已保存数据 (优先内存缓存，其次原生查询)
  Future<T?> getWidgetData<T>(String key) async {
    if (_inMemoryCache.containsKey(key)) {
      return _inMemoryCache[key] as T?;
    }
    try {
      return await HomeWidget.getWidgetData<T>(key);
    } catch (e) {
      return null;
    }
  }

  /// 同步获取内存缓存中的数据 (专门用于无异步等待的测试场景)
  T? getSavedInMemory<T>(String key) {
    return _inMemoryCache[key] as T?;
  }

  // ---------------- 实用工具方法 ----------------

  /// 计算当前时间距离目标日落/锚点时间的剩余分钟数
  static int calculateMinutesToSunset(DateTime now, String sunsetTimeString) {
    try {
      final parts = sunsetTimeString.split(':');
      final targetHour = int.parse(parts[0].trim());
      final targetMinute = int.parse(parts[1].trim());

      final targetTime = DateTime(
        now.year,
        now.month,
        now.day,
        targetHour,
        targetMinute,
      );

      final diffMinutes = targetTime.difference(now).inMinutes;
      return diffMinutes;
    } catch (e) {
      // 容错默认返回 30 分钟
      return 30;
    }
  }

  /// 根据剩余分钟数生成富有呼吸感的情境日落文案
  static String formatSunsetStatus(int minutesRemaining) {
    if (minutesRemaining > 60) {
      final hours = minutesRemaining ~/ 60;
      final mins = minutesRemaining % 60;
      return '距离日落还有 ${hours}h ${mins}m';
    } else if (minutesRemaining > 0) {
      return '距离日落还有 $minutesRemaining 分钟';
    } else if (minutesRemaining >= -45) {
      return '🌅 晚霞黄金时刻 (Golden Hour)';
    } else {
      return '🌙 夜幕漫步时刻';
    }
  }

  /// 格式化弹性周节律水滴环字符串 (例如 "💧💧◦ (2/3)")
  static String formatDropletProgress(int completed, int target) {
    final buffer = StringBuffer();
    for (int i = 0; i < target; i++) {
      if (i < completed) {
        buffer.write('💧');
      } else {
        buffer.write('◦');
      }
    }
    buffer.write(' ($completed/$target)');
    return buffer.toString();
  }
}

/// HomeWidgetService Riverpod Provider
final homeWidgetServiceProvider = Provider<HomeWidgetService>((ref) {
  return HomeWidgetService();
});

/// 自动监听周节律与设置更新并自动同步小组件的观察者 Provider
final widgetSyncObserverProvider = Provider<void>((ref) {
  final widgetService = ref.watch(homeWidgetServiceProvider);
  final habitStatus = ref.watch(weeklyRhythmProvider);
  final settings = ref.watch(userSettingsProvider);
  final palette = ref.watch(paletteProvider).active;

  // 响应式自动同步全量小组件数据
  widgetService.syncAllWidgetData(
    habitStatus: habitStatus,
    settings: settings,
    palette: palette,
  );
});
