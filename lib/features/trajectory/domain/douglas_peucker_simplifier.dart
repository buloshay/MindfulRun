import 'dart:math' as math;
import 'gps_point.dart';

/// 道格拉斯-普克（Douglas-Peucker）轨迹抽稀算法
/// 用于在保留跑步轨迹主要几何转向与轮廓特征的前提下，过滤微小抖动并大幅精简点位数量
class DouglasPeuckerSimplifier {
  /// 默认抽稀公差阈值 (经纬度度数，约 8~10 米地面距离)
  static const double defaultEpsilon = 0.00008;

  /// 对 GPS 点列表执行递归抽稀
  /// [epsilon] 容差阈值，越小越细腻保留细节，越大曲线越极简
  static List<GpsPoint> simplify(
    List<GpsPoint> points, {
    double epsilon = defaultEpsilon,
  }) {
    if (points.length <= 2) {
      return List<GpsPoint>.from(points);
    }

    // 寻找距离首尾连线垂直投影距离最大的点
    double maxDistance = 0.0;
    int index = 0;
    final int end = points.length - 1;

    for (int i = 1; i < end; i++) {
      final distance = _perpendicularDistance(points[i], points[0], points[end]);
      if (distance > maxDistance) {
        maxDistance = distance;
        index = i;
      }
    }

    // 若最大距离超过容差阈值，则保留该关键拐角点并向左右两段递归
    if (maxDistance > epsilon) {
      final leftPart = simplify(points.sublist(0, index + 1), epsilon: epsilon);
      final rightPart = simplify(points.sublist(index, points.length), epsilon: epsilon);

      // 合并两段抽稀结果（避免重复首尾连接点）
      return [
        ...leftPart.sublist(0, leftPart.length - 1),
        ...rightPart,
      ];
    } else {
      // 容差范围内的微抖动全部精简，仅保留首尾点
      return [points[0], points[end]];
    }
  }

  /// 计算点 P 到线段 AB 的投影垂直距离
  /// 采用中位纬度余弦投影，校正球面经度在平面上的几何投影尺度
  static double _perpendicularDistance(GpsPoint p, GpsPoint a, GpsPoint b) {
    final latRad = ((a.latitude + b.latitude + p.latitude) / 3.0) * (math.pi / 180.0);
    final cosFactor = math.cos(latRad);

    final pX = p.longitude * cosFactor;
    final pY = p.latitude;
    final aX = a.longitude * cosFactor;
    final aY = a.latitude;
    final bX = b.longitude * cosFactor;
    final bY = b.latitude;

    final dx = bX - aX;
    final dy = bY - aY;
    final lineLengthSq = dx * dx + dy * dy;

    // 起止点重叠保护
    if (lineLengthSq < 1e-14) {
      final distSq = (pX - aX) * (pX - aX) + (pY - aY) * (pY - aY);
      return math.sqrt(distSq);
    }

    // 点到直线垂直距离公式: |(y2-y1)*x0 - (x2-x1)*y0 + x2*y1 - y2*x1| / sqrt(dx^2 + dy^2)
    final numerator = ((bY - aY) * pX - (bX - aX) * pY + bX * aY - bY * aX).abs();
    return numerator / math.sqrt(lineLengthSq);
  }
}
