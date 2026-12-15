import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../domain/gps_point.dart';

/// 地理定位与轨迹采集委托抽象接口
/// 隔离原生平台插件差异，保障测试环境沙盒安全与零原生崩溃
abstract class LocationTrackingDelegate {
  /// 检查系统定位服务是否开启
  Future<bool> isLocationServiceEnabled();

  /// 检查当前 App 是否具备定位权限
  Future<bool> hasPermission();

  /// 申请前台定位权限
  Future<bool> requestPermission();

  /// 监听位置流 (低功耗模式，仅在移动指定米数时派发)
  Stream<GpsPoint> getPositionStream({int distanceFilterMeters = 8});

  /// 释放相关流与监听器
  void dispose();
}

/// 生产环境默认委托：封装 geolocator 官方插件
class DefaultLocationTrackingDelegate implements LocationTrackingDelegate {
  StreamSubscription<Position>? _positionSubscription;
  StreamController<GpsPoint>? _controller;

  @override
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      debugPrint('Geolocator.isLocationServiceEnabled 降级: $e');
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      debugPrint('Geolocator.checkPermission 降级: $e');
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final status = await Geolocator.requestPermission();
      return status == LocationPermission.always ||
          status == LocationPermission.whileInUse;
    } catch (e) {
      debugPrint('Geolocator.requestPermission 降级: $e');
      return false;
    }
  }

  @override
  Stream<GpsPoint> getPositionStream({int distanceFilterMeters = 8}) {
    _controller?.close();
    _controller = StreamController<GpsPoint>.broadcast();

    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.medium,
      distanceFilter: distanceFilterMeters,
    );

    try {
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position pos) {
          final pt = GpsPoint(
            latitude: pos.latitude,
            longitude: pos.longitude,
            timestamp: pos.timestamp,
            altitude: pos.altitude,
            speed: pos.speed,
          );
          _controller?.add(pt);
        },
        onError: (Object error) {
          debugPrint('Geolocator position stream error 降级: $error');
        },
      );
    } catch (e) {
      debugPrint('Geolocator.getPositionStream 降级: $e');
    }

    return _controller!.stream;
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _controller?.close();
    _controller = null;
  }
}

/// 测试环境确定性内存委托
class TestLocationTrackingDelegate implements LocationTrackingDelegate {
  bool serviceEnabled;
  bool permissionGranted;
  final StreamController<GpsPoint> _controller = StreamController<GpsPoint>.broadcast();
  final List<GpsPoint> emittedPoints = [];

  TestLocationTrackingDelegate({
    this.serviceEnabled = true,
    this.permissionGranted = true,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> requestPermission() async {
    permissionGranted = true;
    return true;
  }

  @override
  Stream<GpsPoint> getPositionStream({int distanceFilterMeters = 8}) {
    return _controller.stream;
  }

  /// 模拟发送定位点
  void emitPoint(GpsPoint point) {
    emittedPoints.add(point);
    _controller.add(point);
  }

  /// 模拟批量推送定位点
  void emitPoints(List<GpsPoint> points) {
    for (final pt in points) {
      emitPoint(pt);
    }
  }

  @override
  void dispose() {
    _controller.close();
  }
}
