import 'dart:math' as math;
import 'dart:ui';
import 'gps_point.dart';

/// 轨迹点归一化器 (RouteNormalizer)
/// 将真实经纬度坐标等比例缩放、旋转适应、居中映射至目标画布，
/// 严格隐藏真实地图底图与地理坐标，保护家庭/工作地起终点隐私
class RouteNormalizer {
  /// 将一组 GPS 点归一化映射至指定 Canvas 尺寸
  /// [canvasSize] 目标画布尺寸
  /// [padding] 边缘留白内边距，保证发光光晕不被硬裁切
  static List<Offset> normalize(
    List<GpsPoint> points, {
    required Size canvasSize,
    double padding = 24.0,
  }) {
    if (points.isEmpty) return const [];
    if (canvasSize.width <= 0 || canvasSize.height <= 0) return const [];

    final availableWidth = math.max(10.0, canvasSize.width - 2 * padding);
    final availableHeight = math.max(10.0, canvasSize.height - 2 * padding);
    final canvasCenter = Offset(canvasSize.width / 2.0, canvasSize.height / 2.0);

    if (points.length == 1) {
      return [canvasCenter];
    }

    // 1. 计算经纬度包围盒
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLon = points.first.longitude;
    double maxLon = points.first.longitude;

    for (final pt in points) {
      if (pt.latitude < minLat) minLat = pt.latitude;
      if (pt.latitude > maxLat) maxLat = pt.latitude;
      if (pt.longitude < minLon) minLon = pt.longitude;
      if (pt.longitude > maxLon) maxLon = pt.longitude;
    }

    final midLat = (minLat + maxLat) / 2.0;
    final latRad = midLat * (math.pi / 180.0);
    final cosFactor = math.cos(latRad);

    // 2. 投影后的物理跨度（度数换算至平面正交投影）
    final spanX = (maxLon - minLon) * cosFactor;
    final spanY = maxLat - minLat;

    // 所有点几乎重合退化保护
    if (spanX < 1e-9 && spanY < 1e-9) {
      return List.filled(points.length, canvasCenter);
    }

    // 3. 计算等比例缩放系数 (Preserve Aspect Ratio)
    double scale;
    if (spanX < 1e-9) {
      scale = availableHeight / spanY;
    } else if (spanY < 1e-9) {
      scale = availableWidth / spanX;
    } else {
      scale = math.min(availableWidth / spanX, availableHeight / spanY);
    }

    // 4. 计算包围盒物理投影中心
    final midProjectedX = ((minLon + maxLon) / 2.0) * cosFactor;
    final midProjectedY = (minLat + maxLat) / 2.0;

    // 5. 映射至 Canvas 坐标系（Y 轴翻转，使北向上）
    return points.map((pt) {
      final projX = pt.longitude * cosFactor;
      final projY = pt.latitude;

      final x = canvasCenter.dx + (projX - midProjectedX) * scale;
      final y = canvasCenter.dy - (projY - midProjectedY) * scale;
      return Offset(x, y);
    }).toList();
  }
}
