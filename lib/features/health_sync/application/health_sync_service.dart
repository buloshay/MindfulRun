import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'health_sync_delegate.dart';

/// MindfulRun 健康生态同步服务
/// 负责管理正念分钟数写入与伴跑期间心率定时采样轮询
class HealthSyncService {
  final HealthSyncDelegate _delegate;
  Timer? _heartRateSamplerTimer;
  DateTime? _samplingStartTime;

  HealthSyncService(this._delegate);

  HealthSyncDelegate get delegate => _delegate;

  /// 初始化环境配置
  Future<bool> initialize() async {
    return await _delegate.configure();
  }

  /// 申请必要健康权限
  Future<bool> requestPermissions() async {
    return await _delegate.requestPermissions();
  }

  /// 检查是否已有健康权限
  Future<bool> hasPermissions() async {
    return await _delegate.hasPermissions();
  }

  /// 跑后将会话时长写入健康正念分钟数
  Future<bool> writeMindfulSession({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final success = await _delegate.writeMindfulMinutes(
      startTime: startTime,
      endTime: endTime,
    );
    if (success) {
      debugPrint('🌿 [HealthSyncService] 成功写入正念时长: $startTime -> $endTime');
    } else {
      debugPrint('⚠️ [HealthSyncService] 写入正念时长未生效或无权限');
    }
    return success;
  }

  /// 启动心率采样轮询
  /// 在伴跑期间以 [interval] (默认 5 秒) 采样穿戴设备传输至系统的最新心率
  void startHeartRateSampling({
    required void Function(int bpm) onHeartRate,
    Duration interval = const Duration(seconds: 5),
    DateTime? startTime,
  }) {
    stopHeartRateSampling();
    _samplingStartTime = startTime ?? DateTime.now();

    // 立即执行一次采样，随后周期轮询
    _sampleHeartRate(onHeartRate);

    _heartRateSamplerTimer = Timer.periodic(interval, (_) {
      _sampleHeartRate(onHeartRate);
    });
  }

  Future<void> _sampleHeartRate(void Function(int bpm) onHeartRate) async {
    if (_samplingStartTime == null) return;
    try {
      final hr = await _delegate.fetchLatestHeartRate(since: _samplingStartTime!);
      if (hr != null && hr > 0) {
        onHeartRate(hr);
      }
    } catch (e) {
      debugPrint('⚠️ [HealthSyncService] 采样心率异常: $e');
    }
  }

  /// 停止心率采样
  void stopHeartRateSampling() {
    _heartRateSamplerTimer?.cancel();
    _heartRateSamplerTimer = null;
    _samplingStartTime = null;
  }

  /// 释放服务资源
  void dispose() {
    stopHeartRateSampling();
    _delegate.dispose();
  }
}

/// 健康委托 Provider，生产环境使用 [DefaultHealthSyncDelegate]，测试环境可覆写为 [TestHealthSyncDelegate]
final healthSyncDelegateProvider = Provider<HealthSyncDelegate>((ref) {
  final delegate = DefaultHealthSyncDelegate();
  ref.onDispose(() => delegate.dispose());
  return delegate;
});

/// 健康同步服务全局 Provider
final healthSyncServiceProvider = Provider<HealthSyncService>((ref) {
  final delegate = ref.watch(healthSyncDelegateProvider);
  final service = HealthSyncService(delegate);
  ref.onDispose(() => service.dispose());
  return service;
});
