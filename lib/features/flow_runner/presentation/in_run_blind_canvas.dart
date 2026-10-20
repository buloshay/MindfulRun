import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../application/flow_session_notifier.dart';
import '../domain/run_session_state.dart';
import 'shader_orb_painter.dart';

/// 状态 S3：动态伴跑态 —— 全屏盲操声学画布 (In-Run Blind Canvas)
class InRunBlindCanvas extends ConsumerStatefulWidget {
  final PaletteToken palette;

  const InRunBlindCanvas({
    super.key,
    required this.palette,
  });

  @override
  ConsumerState<InRunBlindCanvas> createState() => _InRunBlindCanvasState();
}

class _InRunBlindCanvasState extends ConsumerState<InRunBlindCanvas>
    with SingleTickerProviderStateMixin {
  // 长按 2.0 秒结束会话控制器
  late final AnimationController _finishHoldController;

  // 手势状态记录
  Offset _touchDownPos = Offset.zero;
  DateTime _lastPointerUpTime = DateTime.fromMillisecondsSinceEpoch(0);
  Offset _lastPointerUpPos = Offset.zero;
  double _accumulatedDx = 0.0;
  bool _isDragging = false;

  // 1.5 秒半透明混音微提示
  bool _showMixHint = false;
  Timer? _mixHintFadeTimer;

  // 切歌微提示
  String? _themeSwitchToast;
  Timer? _themeToastTimer;

  @override
  void initState() {
    super.initState();
    _finishHoldController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _onFinishHoldCompleted();
        }
      });
  }

  @override
  void dispose() {
    _mixHintFadeTimer?.cancel();
    _themeToastTimer?.cancel();
    _finishHoldController.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    _touchDownPos = event.position;
    _accumulatedDx = 0.0;
    _isDragging = false;

    final now = DateTime.now();
    final timeDiff = now.difference(_lastPointerUpTime).inMilliseconds;
    final dist = (event.position - _lastPointerUpPos).distance;

    // 双击判定：320ms 内同区域触碰
    if (timeDiff < 320 && dist < 30) {
      _onDoubleTap();
      return;
    }

    // 启动 2.0 秒向心结束蓄力动画
    _finishHoldController.forward(from: 0.0);
  }

  void _onPointerMove(PointerMoveEvent event) {
    final totalDelta = event.position - _touchDownPos;

    // 超过 15px 判定为滑动手势，立即取消长按结束蓄力
    if (totalDelta.distance > 15.0) {
      _isDragging = true;
      if (_finishHoldController.isAnimating || _finishHoldController.value > 0) {
        _finishHoldController.reset();
      }
    }

    if (_isDragging) {
      final dy = event.delta.dy;
      final dx = event.delta.dx;
      _accumulatedDx += dx;

      // 纵向滑动为主：连续调节白噪 vs 律动混音比 (-1.0 ~ +1.0)
      if (dy.abs() >= dx.abs()) {
        final deltaBalance = -dy / 240.0; // 上滑为正 (增强节拍)，下滑为负 (增强白噪)
        ref.read(flowSessionProvider.notifier).adjustMixBalance(deltaBalance);
        _triggerMixHint();
      }
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _lastPointerUpTime = DateTime.now();
    _lastPointerUpPos = event.position;

    // 取消长按结束控制器
    if (_finishHoldController.isAnimating || _finishHoldController.value > 0) {
      if (_finishHoldController.value < 1.0) {
        _finishHoldController.reverse();
      }
    }

    // 如果处于安全暂停状态，且属于轻点触碰 (未拖拽且未蓄力长按)，轻触恢复伴跑
    final isPaused = ref.read(flowSessionProvider).isPaused;
    if (isPaused && !_isDragging && _accumulatedDx.abs() < 15.0 && _finishHoldController.value < 0.2) {
      ref.read(flowSessionProvider.notifier).resumeSession();
      return;
    }

    // 横向滑动快速切歌判定 (滑移距离超过 60px)
    if (_isDragging && _accumulatedDx.abs() > 60.0) {
      final isNext = _accumulatedDx < 0; // 向左划切下一首，向右划切上一首
      _onSwipeTheme(isNext: isNext);
    }

    // 滑动结束后 1.5 秒延时渐隐混音提示
    if (_showMixHint) {
      _mixHintFadeTimer?.cancel();
      _mixHintFadeTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _showMixHint = false;
          });
        }
      });
    }

    _isDragging = false;
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _finishHoldController.reset();
    _isDragging = false;
  }

  /// 双击屏幕：切换极简计时 / 纯光影无字模式 (Zero-UI)
  void _onDoubleTap() {
    _finishHoldController.reset();
    ref.read(flowSessionProvider.notifier).toggleZeroUiMode();
  }

  /// 横向滑动切换音景
  void _onSwipeTheme({required bool isNext}) {
    ref.read(flowSessionProvider.notifier).switchThemeRelative(next: isNext);
    final currentTheme = ref.read(flowSessionProvider).currentTheme;

    setState(() {
      _themeSwitchToast = '已无缝切换至 《${currentTheme.title}》';
    });

    _themeToastTimer?.cancel();
    _themeToastTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          _themeSwitchToast = null;
        });
      }
    });
  }

  /// 激活混音比例半透明微提示
  void _triggerMixHint() {
    _mixHintFadeTimer?.cancel();
    if (!_showMixHint) {
      setState(() {
        _showMixHint = true;
      });
    }
  }

  /// 长按 2.0s 蓄力完成：进入跑后情绪回访态 (S4)
  void _onFinishHoldCompleted() {
    ref.read(flowSessionProvider.notifier).finishRunSession();
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(flowSessionProvider);
    final palette = widget.palette;

    // 格式化时长 MM:SS
    final minutes = sessionState.elapsedDuration.inMinutes.toString().padLeft(2, '0');
    final seconds = (sessionState.elapsedDuration.inSeconds % 60).toString().padLeft(2, '0');

    // 归一化运动强度
    final intensity = ((sessionState.smoothedSpm - 35.0) / (175.0 - 35.0)).clamp(0.0, 1.0);

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 全屏底图着色器动态呼吸球体与步频共振
          ShaderOrbWidget(
            palette: palette,
            intensity: 0.2 + intensity * 0.75,
          ),

          // 2. 长按 2.0s 结束屏幕向心收缩水波纹与向心光圈
          AnimatedBuilder(
            animation: _finishHoldController,
            builder: (context, child) {
              final progress = _finishHoldController.value;
              if (progress <= 0.0) return const SizedBox.shrink();

              return Positioned.fill(
                child: CustomPaint(
                  painter: _InwardRippleFinishPainter(
                    progress: progress,
                    accentColor: palette.orbSecondary,
                  ),
                ),
              );
            },
          ),

          // 3. 核心视觉布局层
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 38),

                // 3.1 极简计时器数字 (双击平滑淡出/淡入)
                AnimatedOpacity(
                  opacity: sessionState.zeroUiMode ? 0.0 : 0.85,
                  duration: const Duration(milliseconds: 350),
                  child: Column(
                    children: [
                      Text(
                        '$minutes : $seconds',
                        style: TypographyTokens.inRunTimer(palette.accentText),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '已伴随你',
                        style: TypographyTokens.ambientStatus(palette.accentText).copyWith(
                          fontSize: 13,
                          letterSpacing: 1.5,
                          color: palette.accentText.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // 3.2 浮动反馈提示区 (混音微提示 / 切歌提示 / 驻足等红绿灯提示)
                _buildDynamicFeedbackPills(sessionState, palette),

                const Spacer(),

                // 3.3 底部长按 2 秒结束微提示
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text(
                    '[ 长按任意位置 2 秒结束 ]',
                    style: TypographyTokens.ambientStatus(palette.accentText).copyWith(
                      fontSize: 12.5,
                      color: palette.accentText.withOpacity(0.32),
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 浮动动态反馈微提示 (混音滑动比例 / 左右切歌 / 等红绿灯温柔提示)
  Widget _buildDynamicFeedbackPills(FlowSessionState state, PaletteToken palette) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 安全暂停微提示 (耳机拔出或电话中断)
        if (state.isPaused) ...[
          GestureDetector(
            onTap: () => ref.read(flowSessionProvider.notifier).resumeSession(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: palette.isDark
                    ? const Color(0xFF2C241D).withOpacity(0.9)
                    : const Color(0xFFFBF4ED).withOpacity(0.95),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFE28A3B).withOpacity(0.6),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pause_circle_outline_rounded,
                    size: 16,
                    color: Color(0xFFE28A3B),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '耳机已断开 · 音频安全暂停 (轻触恢复)',
                    style: TextStyle(
                      color: palette.accentText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 心率过载平复微提示 (HR > calmThreshold 时温和浮现，引导降速)
        if (state.isHeartRateAlert && state.currentHeartRateBpm != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: palette.isDark
                  ? const Color(0xFF332022).withOpacity(0.9)
                  : const Color(0xFFFDECEE).withOpacity(0.95),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFE57373).withOpacity(0.6),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  size: 16,
                  color: Color(0xFFE57373),
                ),
                const SizedBox(width: 8),
                Text(
                  '心率偏高 (${state.currentHeartRateBpm} BPM) · 放慢呼吸，声景已转深邃',
                  style: TextStyle(
                    color: palette.accentText,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 混音平衡微提示 (上下滑动时浮现 1.5s)
        AnimatedOpacity(
          opacity: _showMixHint ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 250),
          child: _buildMixBalancePill(state.mixBalance, palette),
        ),

        const SizedBox(height: 12),

        // 切歌提示 (左右滑动时浮现)
        if (_themeSwitchToast != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: palette.isDark
                  ? Colors.black.withOpacity(0.5)
                  : Colors.white.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: palette.accentText.withOpacity(0.18),
              ),
            ),
            child: Text(
              _themeSwitchToast!,
              style: TextStyle(
                color: palette.accentText,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        const SizedBox(height: 12),

        // 驻足温柔提示 (步频 < 35 持续 3 秒后浮现)
        AnimatedOpacity(
          opacity: state.isWaitingTrafficLight ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 500),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: palette.isDark
                  ? const Color(0xFF1F2B28).withOpacity(0.85)
                  : const Color(0xFFE8EFEA).withOpacity(0.9),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: palette.orbPrimary.withOpacity(0.4),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '🍃 正在等红绿灯？慢慢呼吸就好',
                  style: TextStyle(
                    color: palette.accentText.withOpacity(0.9),
                    fontSize: 13.5,
                    fontFamily: 'Serif',
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 混音比例胶囊
  Widget _buildMixBalancePill(double mixBalance, PaletteToken palette) {
    final isPulseBias = mixBalance >= 0;
    final percentage = (50 + (mixBalance.abs() * 50)).round();

    final text = isPulseBias
        ? '▲ 上滑：增强律动节拍 (Pulse $percentage%)'
        : '▼ 下滑：增强自然白噪 (Ambience $percentage%)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.black.withOpacity(0.45)
            : Colors.white.withOpacity(0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.accentText.withOpacity(0.15),
          width: 0.8,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: palette.accentText,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// 长按 2.0s 结束时向心收缩水波纹绘制器
class _InwardRippleFinishPainter extends CustomPainter {
  final double progress; // 0.0 ~ 1.0
  final Color accentColor;

  _InwardRippleFinishPainter({
    required this.progress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxRadius = math.max(size.width, size.height) * 0.65;

    // 向心收缩圆环
    final currentRadius = maxRadius * (1.0 - progress * 0.7);

    final ringPaint = Paint()
      ..color = accentColor.withOpacity(0.25 + progress * 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 + progress * 4.0;

    canvas.drawCircle(center, currentRadius, ringPaint);

    // 中心蓄力水滴光斑
    final corePaint = Paint()
      ..color = accentColor.withOpacity(0.15 + progress * 0.45)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 40 * progress, corePaint);
  }

  @override
  bool shouldRepaint(covariant _InwardRippleFinishPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.accentColor != accentColor;
  }
}
