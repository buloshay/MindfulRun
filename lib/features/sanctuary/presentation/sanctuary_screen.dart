import 'package:flutter/material.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';

class SanctuaryScreen extends StatelessWidget {
  final PaletteToken palette;

  const SanctuaryScreen({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Text(
              '印记与微习惯',
              style: TypographyTokens.greetingTitle(palette.accentText),
            ),
            const SizedBox(height: 6),
            Text(
              '弹性周节律水滴 · 永不归零的陪伴沉淀',
              style: TypographyTokens.ambientStatus(palette.accentText),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.black.withOpacity(0.04),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: palette.accentText.withOpacity(0.12),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('本周节律契约', style: TypographyTokens.soundscapeTitle(palette.accentText)),
                      Text('已达成 2 / 3 次', style: TypographyTokens.ambientStatus(palette.accentText)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildDayWaterDrop('周一', true),
                      _buildDayWaterDrop('周三', true),
                      _buildDayWaterDrop('周五', false, isNext: true),
                      _buildDayWaterDrop('周末', false),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '“只要今天穿上跑鞋迈出门，哪怕只走 5 分钟，水滴也同样为你点亮。”',
                    textAlign: TextAlign.center,
                    style: TypographyTokens.progressionCaption(palette.accentText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.black.withOpacity(0.04),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: palette.accentText.withOpacity(0.12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_moon_outlined, color: palette.orbPrimary, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('休眠静养模式 (Gentle Pause)', style: TypographyTokens.soundscapeTitle(palette.accentText)),
                        const SizedBox(height: 4),
                        Text(
                          '感到疲惫或生病时开启，琥珀封存节律，水滴不中断。',
                          style: TypographyTokens.progressionCaption(palette.accentText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayWaterDrop(String day, bool completed, {bool isNext = false}) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: completed
                ? palette.orbPrimary.withOpacity(0.85)
                : isNext
                    ? palette.orbSecondary.withOpacity(0.2)
                    : palette.accentText.withOpacity(0.06),
            border: Border.all(
              color: isNext
                  ? palette.orbPrimary
                  : completed
                      ? Colors.transparent
                      : palette.accentText.withOpacity(0.15),
              width: isNext ? 1.5 : 1.0,
            ),
          ),
          child: Center(
            child: Icon(
              completed ? Icons.water_drop : Icons.water_drop_outlined,
              size: 20,
              color: completed
                  ? palette.baseColor
                  : isNext
                      ? palette.orbPrimary
                      : palette.accentText.withOpacity(0.3),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          day,
          style: TextStyle(
            fontSize: 12,
            color: palette.accentText.withOpacity(completed || isNext ? 0.9 : 0.4),
          ),
        ),
      ],
    );
  }
}
