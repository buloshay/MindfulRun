import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

/// 记录写入的单次正念会话凭据
@immutable
class MindfulSessionRecord {
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;

  const MindfulSessionRecord({
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
  });

  @override
  String toString() =>
      'MindfulSessionRecord($durationMinutes min, $startTime -> $endTime)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MindfulSessionRecord &&
          runtimeType == other.runtimeType &&
          startTime == other.startTime &&
          endTime == other.endTime &&
          durationMinutes == other.durationMinutes;

  @override
  int get hashCode => Object.hash(startTime, endTime, durationMinutes);
}

/// 健康生态平台抽象委托层
/// 生产环境使用 [DefaultHealthSyncDelegate] 代理 HealthKit / Health Connect；
/// 测试环境使用 [TestHealthSyncDelegate] 提供确定性内存记录与心率模拟。
abstract class HealthSyncDelegate {
  /// 初始化并配置健康环境 (如 Health Connect 优先)
  Future<bool> configure();

  /// 申请必要权限 (心率读取、正念分钟数与步数写入)
  Future<bool> requestPermissions();

  /// 检查当前是否已被授予所需权限
  Future<bool> hasPermissions();

  /// 跑后将会话时长写入系统健康正念分钟数 (Mindful Minutes)
  Future<bool> writeMindfulMinutes({
    required DateTime startTime,
    required DateTime endTime,
  });

  /// 采样自 [since] 至今的最新心率数据 (BPM)
  Future<int?> fetchLatestHeartRate({required DateTime since});

  /// 释放委托内部资源
  void dispose();
}

/// 生产环境默认委托实现，封装官方 `health: ^10.2.0`
class DefaultHealthSyncDelegate implements HealthSyncDelegate {
  final Health _health = Health();
  bool _isConfigured = false;

  bool get _isSupportedPlatform {
    try {
      return Platform.isIOS || Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// iOS 平台所需数据类型与读写权限
  static const List<HealthDataType> _iosTypes = [
    HealthDataType.MINDFULNESS,
    HealthDataType.HEART_RATE,
    HealthDataType.STEPS,
  ];

  static const List<HealthDataAccess> _iosPermissions = [
    HealthDataAccess.READ_WRITE,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  /// Android 平台所需数据类型与读写权限 (使用 Health Connect / Google Fit)
  static const List<HealthDataType> _androidTypes = [
    HealthDataType.MOVE_MINUTES,
    HealthDataType.HEART_RATE,
    HealthDataType.STEPS,
  ];

  static const List<HealthDataAccess> _androidPermissions = [
    HealthDataAccess.READ_WRITE,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  List<HealthDataType> get _targetTypes =>
      Platform.isIOS ? _iosTypes : _androidTypes;

  List<HealthDataAccess> get _targetPermissions =>
      Platform.isIOS ? _iosPermissions : _androidPermissions;

  @override
  Future<bool> configure() async {
    if (!_isSupportedPlatform) return false;
    if (_isConfigured) return true;
    try {
      if (Platform.isAndroid) {
        await _health.configure(useHealthConnectIfAvailable: true);
      }
      _isConfigured = true;
      return true;
    } catch (e) {
      debugPrint('⚠️ [HealthSyncDelegate] configure 降级: $e');
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (!_isSupportedPlatform) return false;
    await configure();
    try {
      final success = await _health.requestAuthorization(
        _targetTypes,
        permissions: _targetPermissions,
      );
      return success;
    } catch (e) {
      debugPrint('⚠️ [HealthSyncDelegate] requestPermissions 降级: $e');
      return false;
    }
  }

  @override
  Future<bool> hasPermissions() async {
    if (!_isSupportedPlatform) return false;
    await configure();
    try {
      final granted = await _health.hasPermissions(
        _targetTypes,
        permissions: _targetPermissions,
      );
      return granted ?? false;
    } catch (e) {
      debugPrint('⚠️ [HealthSyncDelegate] hasPermissions 降级: $e');
      return false;
    }
  }

  @override
  Future<bool> writeMindfulMinutes({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!_isSupportedPlatform) return false;
    await configure();
    try {
      final seconds = endTime.difference(startTime).inSeconds;
      final minutes = (seconds / 60.0).clamp(1.0, 1440.0);

      if (Platform.isIOS) {
        return await _health.writeHealthData(
          value: minutes,
          type: HealthDataType.MINDFULNESS,
          startTime: startTime,
          endTime: endTime,
        );
      } else if (Platform.isAndroid) {
        // Android 首选 MOVE_MINUTES，若不支持则降级写 WORKOUT
        bool success = false;
        if (_health.isDataTypeAvailable(HealthDataType.MOVE_MINUTES)) {
          success = await _health.writeHealthData(
            value: minutes,
            type: HealthDataType.MOVE_MINUTES,
            startTime: startTime,
            endTime: endTime,
          );
        }
        if (!success && _health.isDataTypeAvailable(HealthDataType.WORKOUT)) {
          success = await _health.writeWorkoutData(
            activityType: HealthWorkoutActivityType.RUNNING,
            start: startTime,
            end: endTime,
            title: 'MindfulRun 正念慢跑',
          );
        }
        return success;
      }
      return false;
    } catch (e) {
      debugPrint('⚠️ [HealthSyncDelegate] writeMindfulMinutes 降级: $e');
      return false;
    }
  }

  @override
  Future<int?> fetchLatestHeartRate({required DateTime since}) async {
    if (!_isSupportedPlatform) return null;
    await configure();
    try {
      final now = DateTime.now();
      final points = await _health.getHealthDataFromTypes(
        types: const [HealthDataType.HEART_RATE],
        startTime: since,
        endTime: now,
      );

      if (points.isEmpty) return null;

      // 按时间倒序排序获取最近心率点
      points.sort((a, b) => b.dateTo.compareTo(a.dateTo));
      final latest = points.first;
      if (latest.value is NumericHealthValue) {
        return (latest.value as NumericHealthValue).numericValue.round();
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ [HealthSyncDelegate] fetchLatestHeartRate 降级: $e');
      return null;
    }
  }

  @override
  void dispose() {
    // 原生单例无须强行销毁
  }
}

/// 测试用健康委托实现，提供确定性授权状态、记录写入历史与心率模拟
class TestHealthSyncDelegate implements HealthSyncDelegate {
  bool isConfigured = false;
  bool isAuthorized = true;
  bool shouldFailAuth = false;
  bool shouldFailWrite = false;
  int? mockHeartRate;
  final List<MindfulSessionRecord> writtenRecords = [];

  void setMockHeartRate(int? bpm) {
    mockHeartRate = bpm;
  }

  void clearRecords() {
    writtenRecords.clear();
  }

  @override
  Future<bool> configure() async {
    isConfigured = true;
    return true;
  }

  @override
  Future<bool> requestPermissions() async {
    isConfigured = true;
    if (shouldFailAuth) {
      isAuthorized = false;
      return false;
    }
    isAuthorized = true;
    return true;
  }

  @override
  Future<bool> hasPermissions() async {
    return isAuthorized;
  }

  @override
  Future<bool> writeMindfulMinutes({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!isAuthorized || shouldFailWrite) {
      return false;
    }
    final minutes = (endTime.difference(startTime).inSeconds / 60.0).round();
    final validMinutes = minutes > 0 ? minutes : 1;
    writtenRecords.add(MindfulSessionRecord(
      startTime: startTime,
      endTime: endTime,
      durationMinutes: validMinutes,
    ));
    return true;
  }

  @override
  Future<int?> fetchLatestHeartRate({required DateTime since}) async {
    if (!isAuthorized) return null;
    return mockHeartRate;
  }

  @override
  void dispose() {
    writtenRecords.clear();
  }
}
