import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../core/theme/palette_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../application/habit_progression_service.dart';

/// 弹性周节律水滴环组件 (呈现 3 滴水滴的饱满度与融合动效)
class WeeklyRhythmRing extends StatelessWidget {
  final WeeklyRhythmProgress progress;
  final PaletteToken palette;
  final VoidCallback? onToggleGentlePause;

  const WeeklyRhythmRing({
    super.key,
    required this.progress,
    required this.palette,
    this.onToggleGentlePause,
  });

  @override
  Widget build(BuildContext context) {
    final isPause = progress.isGentlePauseActive;
    final completed = progress.completedCount;
    final target = progress.targetCount;
    final isMet = progress.isGoalMet;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isPause
            ? const Color(0xFFD4A373).withOpacity(palette.isDark ? 0.12 : 0.16)
            : (palette.isDark
                ? Colors.white.withOpacity(0.065)
                : Colors.black.withOpacity(0.045)),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isPause
              ? const Color(0xFFE9C46A).withOpacity(0.5)
              : palette.orbPrimary.withOpacity(0.35),
          width: isPause ? 1.2 : 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: isPause
                ? const Color(0xFFE9C46A).withOpacity(0.12)
                : palette.orbPrimary.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部标题栏与休眠护盾状态
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isPause
                        ? Icons.shield_rounded
                        : Icons.water_drop_rounded,
                    size: 18,
                    color: isPause
                        ? const Color(0xFFE9C46A)
                        : palette.orbPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPause ? '休眠静养琥珀态' : '弹性周节律水滴',
                    style: TextStyle(
                      fontFamily: 'Serif',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.accentText,
                    ),
                  ),
                ],
              ),
              // 休眠护盾切换开关
              GestureDetector(
                onTap: () {
                  HapticsHelper.selection();
                  onToggleGentlePause?.call();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPause
                        ? const Color(0xFFE9C46A).withOpacity(0.25)
                        : palette.accentText.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isPause
                          ? const Color(0xFFE9C46A).withOpacity(0.6)
                          : palette.accentText.withOpacity(0.12),
                    ),
                  ),
                  child: Text(
                    isPause ? '🛡️ 护盾开启' : '开启护盾',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isPause
                          ? (palette.isDark
                              ? const Color(0xFFFFE3A8)
                              : const Color(0xFF8C5800))
                          : palette.accentText.withOpacity(0.7),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 中心水滴环绘制区域 (CustomPainter 渲染融合水滴)
          Center(
            child: SizedBox(
              width: 220,
              height: 160,
              child: CustomPaint(
                painter: _WaterDropFusionPainter(
                  completedCount: completed,
                  targetCount: target,
                  fusionProgress: progress.fusionProgress,
                  isGoalMet: isMet,
                  isGentlePause: isPause,
                  palette: palette,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isPause ? '琥珀冻结' : '$completed / $target',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: isPause
                              ? const Color(0xFFE9C46A)
                              : palette.accentText,
                        ),
                      ),
                      Text(
                        isMet
                            ? '✨ 节律圆满'
                            : (isPause ? '安心静养' : '水滴融合中'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: palette.accentText.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3 滴水滴底部状态胶囊
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(target, (index) {
              final isCompleted = index < completed;
              final isNext = !isCompleted && index == completed;

              return _buildDropIndicator(
                index: index,
                isCompleted: isCompleted,
                isNext: isNext,
                isPause: isPause,
                palette: palette,
              );
            }),
          ),
          const SizedBox(height: 12),

          // 明确周目标达成状态说明条
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: palette.accentText.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '本周目标 $target 次 · 已完成 $completed 次 · 习惯持续中',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: palette.accentText.withOpacity(0.85),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 底部温馨提示语
          Center(
            child: Text(
              progress.statusMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: palette.accentText.withOpacity(0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropIndicator({
    required int index,
    required bool isCompleted,
    required bool isNext,
    required bool isPause,
    required PaletteToken palette,
  }) {
    final dropColor = isPause
        ? const Color(0xFFE9C46A)
        : palette.orbPrimary;

    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? dropColor.withOpacity(0.85)
                : (isNext
                    ? dropColor.withOpacity(0.18)
                    : palette.accentText.withOpacity(0.06)),
            border: Border.all(
              color: isCompleted
                  ? dropColor
                  : (isNext
                      ? dropColor.withOpacity(0.7)
                      : palette.accentText.withOpacity(0.15)),
              width: isNext ? 1.5 : 1.0,
            ),
          ),
          child: Center(
            child: Icon(
              isCompleted
                  ? Icons.water_drop_rounded
                  : Icons.water_drop_outlined,
              size: 16,
              color: isCompleted
                  ? (isPause ? const Color(0xFF2C1E0A) : palette.baseColor)
                  : (isNext ? dropColor : palette.accentText.withOpacity(0.35)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '第 ${index + 1} 滴',
          style: TextStyle(
            fontSize: 11,
            color: isCompleted || isNext
                ? palette.accentText
                : palette.accentText.withOpacity(0.4),
          ),
        ),
      ],
    );
  }
}

/// 绘制水滴环与向心融合动画效果 CustomPainter
class _WaterDropFusionPainter extends CustomPainter {
  final int completedCount;
  final int targetCount;
  final double fusionProgress;
  final bool isGoalMet;
  final bool isGentlePause;
  final PaletteToken palette;

  _WaterDropFusionPainter({
    required this.completedCount,
    required this.targetCount,
    required this.fusionProgress,
    required this.isGoalMet,
    required this.isGentlePause,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringRadius = math.min(size.width, size.height) * 0.42;

    final primaryColor = isGentlePause
        ? const Color(0xFFE9C46A)
        : palette.orbPrimary;
    final secondaryColor = isGentlePause
        ? const Color(0xFFD4A373)
        : palette.orbSecondary;

    // 1. 绘制底层柔和水滴环轨道
    final trackPaint = Paint()
      ..color = palette.accentText.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawCircle(center, ringRadius, trackPaint);

    // 2. 绘制本周水滴融合进度弧线
    if (completedCount > 0) {
      final sweepAngle = (completedCount / math.max(1, targetCount)) * 2 * math.pi;
      final progressPaint = Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [
            primaryColor,
            secondaryColor,
            primaryColor,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: ringRadius))
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.0;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }

    // 3. 绘制围绕圆环分布的 3 处水滴节点
    for (int i = 0; i < targetCount; i++) {
      final angle = -math.pi / 2 + (i / targetCount) * 2 * math.pi;
      final nodeCenter = Offset(
        center.dx + ringRadius * math.cos(angle),
        center.dy + ringRadius * math.sin(angle),
      );

      final isFilled = i < completedCount;

      if (isFilled) {
        // 水滴外圈微光
        final glowPaint = Paint()
          ..color = primaryColor.withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
        canvas.drawCircle(nodeCenter, 10.0, glowPaint);

        // 水滴实体
        final fillPaint = Paint()..color = primaryColor;
        canvas.drawCircle(nodeCenter, 7.0, fillPaint);
      } else {
        final emptyPaint = Paint()
          ..color = palette.accentText.withOpacity(0.18)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(nodeCenter, 4.5, emptyPaint);
      }
    }

    // 4. 若达成 3/3 满额或开启休眠护盾，中心生成共鸣晶石光晕
    if (isGoalMet || isGentlePause) {
      final centerGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            primaryColor.withOpacity(0.28),
            secondaryColor.withOpacity(0.10),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: ringRadius * 0.7));
      canvas.drawCircle(center, ringRadius * 0.7, centerGlow);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterDropFusionPainter oldDelegate) {
    return oldDelegate.completedCount != completedCount ||
        oldDelegate.targetCount != targetCount ||
        oldDelegate.isGoalMet != isGoalMet ||
        oldDelegate.isGentlePause != isGentlePause ||
        oldDelegate.palette.id != palette.id;
  }
}
