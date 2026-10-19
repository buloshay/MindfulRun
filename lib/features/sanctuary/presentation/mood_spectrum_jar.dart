import 'package:flutter/material.dart';

import '../../../core/theme/palette_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../application/habit_progression_service.dart';

/// 月度情绪光谱瓶组件 (根据真实跑步记录渲染彩色情绪光珠)
class MoodSpectrumJar extends StatefulWidget {
  final MonthlyMoodSpectrum spectrum;
  final PaletteToken palette;

  const MoodSpectrumJar({
    super.key,
    required this.spectrum,
    required this.palette,
  });

  @override
  State<MoodSpectrumJar> createState() => _MoodSpectrumJarState();
}

class _MoodSpectrumJarState extends State<MoodSpectrumJar> {
  MoodBead? _selectedBead;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final spectrum = widget.spectrum;
    final totalCount = spectrum.totalSessions;

    final monthTitle = _formatMonthTitle(spectrum.month);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.065)
            : Colors.black.withOpacity(0.045),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: spectrum.dominantGlowColor.withOpacity(0.35),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: spectrum.dominantGlowColor.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题与总数
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.bubble_chart_rounded,
                      size: 20, color: spectrum.dominantGlowColor),
                  const SizedBox(width: 8),
                  Text(
                    '$monthTitle 情绪光谱瓶',
                    style: TextStyle(
                      fontFamily: 'Serif',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.accentText,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: spectrum.dominantGlowColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '沉淀 $totalCount 颗光珠',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: palette.accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '每一次出行，都在玻璃瓶中凝结一颗从纷扰灰向平静蓝/晚霞金流动的心流光珠',
            style: TextStyle(
              fontSize: 11.5,
              color: palette.accentText.withOpacity(0.68),
            ),
          ),
          const SizedBox(height: 18),

          // 核心玻璃瓶容器与光珠渲染区域
          Center(
            child: SizedBox(
              width: 220,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 1. 绘制玻璃瓶体与反光
                  CustomPaint(
                    size: const Size(220, 240),
                    painter: _GlassJarPainter(
                      glowColor: spectrum.dominantGlowColor,
                      palette: palette,
                    ),
                  ),

                  // 2. 瓶内光珠交互层
                  if (spectrum.beads.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          '本月暂无光珠\n出门迈出一步即可沉淀首颗情绪珠',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: palette.accentText.withOpacity(0.35),
                          ),
                        ),
                      ),
                    )
                  else
                    ...spectrum.beads.map((bead) {
                      final isSelected = _selectedBead?.sessionId == bead.sessionId;

                      return Positioned(
                        left: (bead.normalizedX * 220) - (bead.radius),
                        top: (bead.normalizedY * 240) - (bead.radius),
                        child: GestureDetector(
                          onTap: () {
                            HapticsHelper.lightTap();
                            setState(() {
                              _selectedBead = isSelected ? null : bead;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: (bead.radius * 2) * (isSelected ? 1.3 : 1.0),
                            height: (bead.radius * 2) * (isSelected ? 1.3 : 1.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  bead.secondaryColor,
                                  bead.primaryColor,
                                ],
                                stops: const [0.3, 1.0],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: bead.glowColor.withOpacity(isSelected ? 0.9 : 0.6),
                                  blurRadius: isSelected ? 12 : 7,
                                  spreadRadius: isSelected ? 2 : 0,
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withOpacity(isSelected ? 0.9 : 0.4),
                                width: isSelected ? 1.5 : 0.8,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 选中的单颗光珠情绪详情提示条
          if (_selectedBead != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _selectedBead!.secondaryColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _selectedBead!.secondaryColor.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _selectedBead!.secondaryColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_formatDateDay(_selectedBead!.date)}: ${_selectedBead!.flowDescription}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: palette.accentText,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _selectedBead = null),
                    child: Icon(Icons.close_rounded,
                        size: 14, color: palette.accentText.withOpacity(0.5)),
                  ),
                ],
              ),
            ),

          // 情绪通俗解读条 (跑后轻松平静率)
          if (spectrum.beads.isNotEmpty) ...[
            Builder(
              builder: (context) {
                final calmCount = spectrum.beads.where((b) {
                  return b.postMood.contains('平静') ||
                      b.postMood.contains('舒展') ||
                      b.postMood.contains('松弛') ||
                      b.postMood.contains('清爽') ||
                      b.postMood.contains('释怀') ||
                      b.postMood.contains('充沛') ||
                      b.postMood.contains('回血');
                }).length;
                final calmPercentage =
                    ((calmCount / spectrum.beads.length) * 100).round();

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: spectrum.dominantGlowColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: spectrum.dominantGlowColor.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: spectrum.dominantGlowColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '✨ 跑后感到轻松平静的比例：$calmPercentage% · 心灵负荷持续释放',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: palette.accentText.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          // 情绪流动分布统计 Chips
          if (spectrum.moodTransitionsCount.isNotEmpty) ...[
            Text(
              '情绪流动统计',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.accentText.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: spectrum.moodTransitionsCount.entries.map((entry) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.accentText.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette.accentText.withOpacity(0.1),
                    ),
                  ),
                  child: Text(
                    '${entry.key} × ${entry.value}',
                    style: TextStyle(
                      fontSize: 11,
                      color: palette.accentText.withOpacity(0.85),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  String _formatMonthTitle(DateTime dt) {
    const months = [
      '一月', '二月', '三月', '四月', '五月', '六月',
      '七月', '八月', '九月', '十月', '十一月', '十二月'
    ];
    return months[dt.month - 1];
  }

  String _formatDateDay(DateTime dt) {
    return '${dt.month}月${dt.day}日';
  }
}

/// 绘制极简清透玻璃瓶容器的 CustomPainter
class _GlassJarPainter extends CustomPainter {
  final Color glowColor;
  final PaletteToken palette;

  _GlassJarPainter({
    required this.glowColor,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 瓶身外形路径
    final jarPath = Path();
    final neckWidth = w * 0.38;
    final neckLeft = (w - neckWidth) / 2;
    final neckRight = neckLeft + neckWidth;
    final neckHeight = h * 0.12;

    // 瓶口与木塞
    jarPath.moveTo(neckLeft, neckHeight);
    jarPath.lineTo(neckLeft, 8);
    jarPath.lineTo(neckRight, 8);
    jarPath.lineTo(neckRight, neckHeight);

    // 瓶肩至瓶身圆弧
    jarPath.cubicTo(
      neckRight + w * 0.22,
      neckHeight + 10,
      w - 12,
      neckHeight + 40,
      w - 12,
      h - 30,
    );

    // 瓶底圆角
    jarPath.cubicTo(w - 12, h - 8, w * 0.65, h - 6, w / 2, h - 6);
    jarPath.cubicTo(w * 0.35, h - 6, 12, h - 8, 12, h - 30);

    // 左侧瓶身回拉至左瓶颈
    jarPath.cubicTo(
      12,
      neckHeight + 40,
      neckLeft - w * 0.22,
      neckHeight + 10,
      neckLeft,
      neckHeight,
    );
    jarPath.close();

    // 1. 瓶内玻璃环境底色与漫反射微光
    final jarGlowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.4),
        radius: 0.75,
        colors: [
          glowColor.withOpacity(palette.isDark ? 0.12 : 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(jarPath, jarGlowPaint);

    // 2. 玻璃瓶身轮廓线条
    final jarOutlinePaint = Paint()
      ..color = palette.accentText.withOpacity(0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(jarPath, jarOutlinePaint);

    // 3. 玻璃高光反光 (左侧一条纤细白色高光条)
    final highlightPath = Path();
    highlightPath.moveTo(22, neckHeight + 40);
    highlightPath.cubicTo(18, h * 0.4, 18, h * 0.7, 26, h - 40);

    final highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;
    canvas.drawPath(highlightPath, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant _GlassJarPainter oldDelegate) {
    return oldDelegate.glowColor != glowColor ||
        oldDelegate.palette.id != palette.id;
  }
}
