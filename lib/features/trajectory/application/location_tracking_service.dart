import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/gps_point.dart';
import 'location_tracking_delegate.dart';

/// 伴跑定位轨迹采集服务 (LocationTrackingService)
class LocationTrackingService {
  final LocationTrackingDelegate _delegate;
  StreamSubscription<GpsPoint>? _subscription;
  final List<GpsPoint> _recordedPoints = [];
  bool _isTracking = false;

  LocationTrackingService({required LocationTrackingDelegate delegate})
      : _delegate = delegate;

  bool get isTracking => _isTracking;

  /// 当前会话已采集的原始轨迹点列表（只读不可变副本）
  List<GpsPoint> get recordedPoints => List.unmodifiable(_recordedPoints);

  /// 启动低功耗轨迹采集
  Future<bool> startTracking({
    void Function(GpsPoint point)? onPointReceived,
    int distanceFilterMeters = 8,
  }) async {
    if (_isTracking) return true;

    try {
      final isServiceEnabled = await _delegate.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        debugPrint('⚠️ [LocationTracking] 系统定位服务未开启');
        return false;
      }

      var hasPerm = await _delegate.hasPermission();
      if (!hasPerm) {
        hasPerm = await _delegate.requestPermission();
        if (!hasPerm) {
          debugPrint('⚠️ [LocationTracking] 未获定位权限，自动回退至纯声波年轮模式');
          return false;
        }
      }

      _isTracking = true;
      _subscription = _delegate
          .getPositionStream(distanceFilterMeters: distanceFilterMeters)
          .listen((point) {
        _recordedPoints.add(point);
        onPointReceived?.call(point);
      }, onError: (Object error) {
        debugPrint('⚠️ [LocationTracking] 轨迹流错误: $error');
      });

      return true;
    } catch (e) {
      debugPrint('⚠️ [LocationTracking] 启动轨迹采集失败: $e');
      _isTracking = false;
      return false;
    }
  }

  /// 停止轨迹采集
  void stopTracking() {
    _subscription?.cancel();
    _subscription = null;
    _isTracking = false;
  }

  /// 重置并清空轨迹点
  void reset() {
    stopTracking();
    _recordedPoints.clear();
  }

  /// 释放服务资源
  void dispose() {
    reset();
    _delegate.dispose();
  }
}

/// LocationTrackingDelegate Riverpod 全局 Provider
final locationTrackingDelegateProvider =
    Provider<LocationTrackingDelegate>((ref) {
  final delegate = DefaultLocationTrackingDelegate();
  ref.onDispose(delegate.dispose);
  return delegate;
});

/// LocationTrackingService Riverpod 全局 Provider
final locationTrackingServiceProvider =
    Provider<LocationTrackingService>((ref) {
  final delegate = ref.watch(locationTrackingDelegateProvider);
  final service = LocationTrackingService(delegate: delegate);
  ref.onDispose(service.dispose);
  return service;
});
