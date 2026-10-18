import 'package:flutter/material.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';

class SoundscapesScreen extends StatelessWidget {
  final PaletteToken palette;

  const SoundscapesScreen({super.key, required this.palette});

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
              '音景陈列馆',
              style: TypographyTokens.greetingTitle(palette.accentText),
            ),
            const SizedBox(height: 6),
            Text(
              '随步伐演化的有机声学图层 · 4 轨无缝自适应',
              style: TypographyTokens.ambientStatus(palette.accentText),
            ),
            const SizedBox(height: 28),
            _buildSoundscapeCard(
              title: '暮色森林 · 第 3 阶',
              tag: '主打',
              description: '高耸红杉林与溪流微澜，伴随远方偶鸣的沉静大提琴。',
              stems: ['基底晚风', '溪水微流', '提琴长音', '远方鲸鸣(待解锁)'],
              currentStage: 3,
            ),
            const SizedBox(height: 16),
            _buildSoundscapeCard(
              title: '日落沙丘 · 第 1 阶',
              tag: '天时',
              description: '空旷干热的微风，粗粝沙粒摩挲，温暖大调七和弦。',
              stems: ['沙鸣低频', '暖风和弦', '未解锁', '未解锁'],
              currentStage: 1,
            ),
            const SizedBox(height: 16),
            _buildSoundscapeCard(
              title: '静谧深海 · 第 2 阶',
              tag: '夜跑专属',
              description: '水分子包裹的静谧共鸣，低通滤波心率伴奏。',
              stems: ['深海暗涌', '水滴脉冲', '空灵颂钵', '未解锁'],
              currentStage: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoundscapeCard({
    required String title,
    required String tag,
    required String description,
    required List<String> stems,
    required int currentStage,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.06)
            : Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.accentText.withOpacity(0.12),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TypographyTokens.soundscapeTitle(palette.accentText)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: palette.accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TypographyTokens.progressionCaption(palette.accentText),
          ),
          const SizedBox(height: 14),
          Row(
            children: stems.asMap().entries.map((entry) {
              final idx = entry.key;
              final name = entry.value;
              final isUnlocked = idx < currentStage;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: idx < 3 ? 6 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? palette.orbSecondary.withOpacity(0.25)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isUnlocked
                          ? palette.orbSecondary.withOpacity(0.5)
                          : palette.accentText.withOpacity(0.08),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isUnlocked
                            ? palette.accentText
                            : palette.accentText.withOpacity(0.35),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
