import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/theme/palette_tokens.dart';

/// 60fps 流体呼吸光斑着色器组件 (Breathing Shader Orb)
/// 支持 Impeller GLSL Fragment Shader (shaders/mesh_orb.frag)
/// 同时包含 60fps 高性能 Canvas 拟真流体光影 Fallback
class ShaderOrbWidget extends StatefulWidget {
  final PaletteToken palette;
  final double intensity; // 0.0 ~ 1.0 (静止呼吸 -> 高频步频心流)
  final VoidCallback? onTap;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;
  final double? width;
  final double? height;

  const ShaderOrbWidget({
    super.key,
    required this.palette,
    this.intensity = 0.15,
    this.onTap,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.width,
    this.height,
  });

  @override
  State<ShaderOrbWidget> createState() => _ShaderOrbWidgetState();
}

class _ShaderOrbWidgetState extends State<ShaderOrbWidget> with SingleTickerProviderStateMixin {
  ui.FragmentShader? _shader;
  late final Ticker _ticker;
  double _elapsedTime = 0.0;
  Duration _lastElapsed = Duration.zero;
  final ValueNotifier<double> _timeNotifier = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _loadShader();

    // 60/120fps 高精度屏幕刷新节拍器 (直接更新 ValueNotifier 驱动 CustomPainter repaint，不触发 setState 重新 build)
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
      _lastElapsed = elapsed;
      if (delta > 0 && delta < 0.1) {
        _elapsedTime += delta;
        _timeNotifier.value = _elapsedTime;
      }
    });
    _ticker.start();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/mesh_orb.frag');
      if (mounted) {
        setState(() {
          _shader = program.fragmentShader();
        });
      }
    } catch (e) {
      debugPrint('Shader loading fallback mode active: $e');
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _timeNotifier.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(
          widget.width ?? double.infinity,
          widget.height ?? double.infinity,
        ),
        painter: ShaderOrbPainter(
          shader: _shader,
          palette: widget.palette,
          timeNotifier: _timeNotifier,
          time: _elapsedTime,
          intensity: widget.intensity,
        ),
      ),
    );
  }
}

/// 负责实际绘制像素的 CustomPainter
class ShaderOrbPainter extends CustomPainter {
  final ui.FragmentShader? shader;
  final PaletteToken palette;
  final double time;
  final ValueNotifier<double>? timeNotifier;
  final double intensity;

  ShaderOrbPainter({
    required this.shader,
    required this.palette,
    this.time = 0.0,
    this.timeNotifier,
    required this.intensity,
  }) : super(repaint: timeNotifier);

  double get currentTime => timeNotifier?.value ?? time;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    if (shader != null) {
      _paintWithShader(canvas, size);
    } else {
      _paintProceduralFallback(canvas, size);
    }
  }

  void _paintWithShader(Canvas canvas, Size size) {
    final s = shader!;
    final t = currentTime;

    // Uniform 0, 1: uSize (vec2)
    s.setFloat(0, size.width);
    s.setFloat(1, size.height);

    // Uniform 2: uTime (float)
    s.setFloat(2, t);

    // Uniform 3: uIntensity (float)
    s.setFloat(3, intensity.clamp(0.0, 1.0));

    // Uniform 4, 5, 6: uBaseColor (vec3)
    s.setFloat(4, palette.baseColor.red / 255.0);
    s.setFloat(5, palette.baseColor.green / 255.0);
    s.setFloat(6, palette.baseColor.blue / 255.0);

    // Uniform 7, 8, 9: uOrbPrimary (vec3)
    s.setFloat(7, palette.orbPrimary.red / 255.0);
    s.setFloat(8, palette.orbPrimary.green / 255.0);
    s.setFloat(9, palette.orbPrimary.blue / 255.0);

    // Uniform 10, 11, 12: uOrbSecondary (vec3)
    s.setFloat(10, palette.orbSecondary.red / 255.0);
    s.setFloat(11, palette.orbSecondary.green / 255.0);
    s.setFloat(12, palette.orbSecondary.blue / 255.0);

    final paint = Paint()..shader = s;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  /// 当 Shader 未就绪或在非 GPU 离线环境时的 60fps 拟真流体呼吸备选绘制器
  void _paintProceduralFallback(Canvas canvas, Size size) {
    final t = currentTime;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final center = Offset(size.width * 0.5, size.height * 0.44);
    final baseRadius = math.min(size.width, size.height) * 0.38;

    // 1. 底色铺设
    canvas.drawRect(rect, Paint()..color = palette.baseColor);

    // 2. 6秒自然呼吸正弦波动
    final breath = math.sin(t * (2 * math.pi / 6.0)) * 0.08;
    final dynamicRadius = baseRadius * (1.0 + breath + intensity * 0.2);

    // 3. 外层次级光晕 (Secondary Mist)
    final mistPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.orbSecondary.withOpacity(0.65),
          palette.orbPrimary.withOpacity(0.35),
          palette.baseColor.withOpacity(0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: dynamicRadius * 1.35))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36);
    canvas.drawCircle(center, dynamicRadius * 1.35, mistPaint);

    // 4. 核心主光斑 (Primary Orb)
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.orbSecondary.withOpacity(0.9),
          palette.orbPrimary.withOpacity(0.75),
          palette.baseColor.withOpacity(0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: dynamicRadius))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(center, dynamicRadius, corePaint);

    // 5. 声波呼吸涟漪环 (Ripples)
    const rippleCount = 3;
    for (int i = 0; i < rippleCount; i++) {
      final phase = (t * 0.35 + i * (1.0 / rippleCount)) % 1.0;
      final ringRadius = dynamicRadius * (0.6 + phase * 0.7);
      final ringOpacity = (1.0 - phase) * (0.25 + intensity * 0.35);

      final ripplePaint = Paint()
        ..color = palette.orbSecondary.withOpacity(ringOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 + intensity * 1.0;
      canvas.drawCircle(center, ringRadius, ripplePaint);
    }
  }

  @override
  bool shouldRepaint(covariant ShaderOrbPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.intensity != intensity ||
        oldDelegate.palette.id != palette.id ||
        oldDelegate.palette.baseColor != palette.baseColor ||
        oldDelegate.palette.orbPrimary != palette.orbPrimary ||
        oldDelegate.palette.orbSecondary != palette.orbSecondary;
  }
}
