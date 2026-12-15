import 'dart:ui';

/// 平滑样条路径生成器 (SplinePathGenerator)
/// 使用基于 Catmull-Rom 向三次贝塞尔（Cubic Bézier）转换的样条插值算法，
/// 将抽稀后的离散点平滑拟合成有机流动的发光丝带
class SplinePathGenerator {
  /// 生成平滑三次贝塞尔样条路径
  static Path generateSplinePath(List<Offset> points) {
    final path = Path();
    if (points.isEmpty) return path;

    if (points.length == 1) {
      path.moveTo(points.first.dx, points.first.dy);
      return path;
    }

    if (points.length == 2) {
      path.moveTo(points[0].dx, points[0].dy);
      path.lineTo(points[1].dx, points[1].dy);
      return path;
    }

    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = i == 0 ? points[0] : points[i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = (i + 2 < points.length) ? points[i + 2] : points[i + 1];

      // Catmull-Rom to Cubic Bézier 控制点计算公式
      final cp1X = p1.dx + (p2.dx - p0.dx) / 6.0;
      final cp1Y = p1.dy + (p2.dy - p0.dy) / 6.0;

      final cp2X = p2.dx - (p3.dx - p1.dx) / 6.0;
      final cp2Y = p2.dy - (p3.dy - p1.dy) / 6.0;

      path.cubicTo(cp1X, cp1Y, cp2X, cp2Y, p2.dx, p2.dy);
    }

    return path;
  }
}
