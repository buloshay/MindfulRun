import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/data/soundscape_catalog.dart';

/// 单个演化阶梯的图层元数据
class StageStemInfo {
  final int stage;
  final String stageName;
  final int requiredSessions;
  final SoundscapeStemDefinition stem;
  final String stemRole; // Ambience / Pulse / Pad / Sparkles
  final String description;

  const StageStemInfo({
    required this.stage,
    required this.stageName,
    required this.requiredSessions,
    required this.stem,
    required this.stemRole,
    required this.description,
  });
}

/// 4 阶图层演化树 BottomSheet / 详情弹窗
class StemTreeSheet extends ConsumerStatefulWidget {
  final SoundscapeTheme theme;
  final SoundscapeProgress? progress;
  final PaletteToken palette;

  const StemTreeSheet({
    super.key,
    required this.theme,
    required this.progress,
    required this.palette,
  });

  /// 静态辅助方法：快速弹出半屏演化树
  static Future<void> show(
    BuildContext context, {
    required SoundscapeTheme theme,
    required SoundscapeProgress? progress,
    required PaletteToken palette,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StemTreeSheet(
        theme: theme,
        progress: progress,
        palette: palette,
      ),
    );
  }

  @override
  ConsumerState<StemTreeSheet> createState() => _StemTreeSheetState();
}

class _StemTreeSheetState extends ConsumerState<StemTreeSheet> {
  // 每个音轨的独立试听开关状态 (stemId -> bool)
  late final Map<String, bool> _stemAuditionStates;
  // Stage 4 自定义混音增益控制 (stemId -> double 0.0 ~ 1.0)
  late final Map<String, double> _customStemGains;
  bool _isPlayingPreview = false;

  @override
  void initState() {
    super.initState();
    _stemAuditionStates = {};
    _customStemGains = {};

    final currentStage = widget.progress?.currentStage ?? 1;
    final stages = _buildStageList(widget.theme);

    for (final s in stages) {
      final isUnlocked = s.stage <= currentStage;
      _stemAuditionStates[s.stem.id] = isUnlocked;
      _customStemGains[s.stem.id] = s.stem.defaultGain;
    }
  }

  List<StageStemInfo> _buildStageList(SoundscapeTheme theme) {
    if (theme.id == SoundscapeTheme.goldenDune.id) {
      return [
        StageStemInfo(
          stage: 1,
          stageName: 'Stage 1 · 初见',
          requiredSessions: 0,
          stem: theme.ambienceStem,
          stemRole: 'Ambience 基底',
          description: '旷野暖风与细沙微澜流动，抚平浮躁杂音。',
        ),
        StageStemInfo(
          stage: 2,
          stageName: 'Stage 2 · 萌芽',
          requiredSessions: 1,
          stem: theme.padStem,
          stemRole: 'Pad 氛围和弦',
          description: '模拟磁带质感的暖色复古合成器长音。',
        ),
        StageStemInfo(
          stage: 3,
          stageName: 'Stage 3 · 共生',
          requiredSessions: 3,
          stem: theme.pulseStem,
          stemRole: 'Pulse 律动脉冲',
          description: '手碟 (Hang Drum) 空灵叩击，半倍频节拍入场。',
        ),
        StageStemInfo(
          stage: 4,
          stageName: 'Stage 4 · 完满',
          requiredSessions: 6,
          stem: theme.sparklesStem,
          stemRole: 'Sparkles 泛音风铃',
          description: '暮色星群竖琴泛音琶音，开启四轨自主混音台。',
        ),
      ];
    } else if (theme.id == SoundscapeTheme.abyssalCalm.id) {
      return [
        StageStemInfo(
          stage: 1,
          stageName: 'Stage 1 · 初见',
          requiredSessions: 0,
          stem: theme.ambienceStem,
          stemRole: 'Ambience 基底',
          description: '远洋潮汐呼吸与深水包裹白噪，低通下潜。',
        ),
        StageStemInfo(
          stage: 2,
          stageName: 'Stage 2 · 萌芽',
          requiredSessions: 1,
          stem: theme.pulseStem,
          stemRole: 'Pulse 律动脉冲',
          description: '深海声呐质感温柔低频脉冲，共振步伐。',
        ),
        StageStemInfo(
          stage: 3,
          stageName: 'Stage 3 · 共生',
          requiredSessions: 3,
          stem: theme.padStem,
          stemRole: 'Pad 氛围和弦',
          description: '空灵水晶颂钵绵长共鸣，舒缓神经张力。',
        ),
        StageStemInfo(
          stage: 4,
          stageName: 'Stage 4 · 完满',
          requiredSessions: 6,
          stem: theme.sparklesStem,
          stemRole: 'Sparkles 泛音风铃',
          description: '深海发光水母清脆泛音泡泡与鲸歌，解锁混音台。',
        ),
      ];
    }

    // 默认 暮色森林
    return [
      StageStemInfo(
        stage: 1,
        stageName: 'Stage 1 · 初见',
        requiredSessions: 0,
        stem: theme.ambienceStem,
        stemRole: 'Ambience 基底',
        description: '松林微风与落叶白噪，自然原声屏障。',
      ),
      StageStemInfo(
        stage: 2,
        stageName: 'Stage 2 · 萌芽',
        requiredSessions: 1,
        stem: theme.pulseStem,
        stemRole: 'Pulse 律动脉冲',
        description: '林间清澈溪流融入木质马林巴半倍频律动。',
      ),
      StageStemInfo(
        stage: 3,
        stageName: 'Stage 3 · 共生',
        requiredSessions: 3,
        stem: theme.padStem,
        stemRole: 'Pad 氛围和弦',
        description: '大提琴温暖低音铺底和弦，流淌包容感。',
      ),
      StageStemInfo(
        stage: 4,
        stageName: 'Stage 4 · 完满',
        requiredSessions: 6,
        stem: theme.sparklesStem,
        stemRole: 'Sparkles 泛音风铃',
        description: '远方空灵山谷鲸鸣与五声音阶风铃点缀，全景开放。',
      ),
    ];
  }

  void _toggleStemAudition(String stemId, bool currentActive) {
    HapticsHelper.selection();
    setState(() {
      _stemAuditionStates[stemId] = !currentActive;
    });

    // 联动音频服务：如果是风铃，可触发一次清脆试听
    final audioService = ref.read(adaptiveAudioServiceProvider);
    if (stemId.contains('sparkles') && !currentActive) {
      audioService.triggerSparkle();
    }
  }

  void _updateStemGain(String stemId, double gain) {
    setState(() {
      _customStemGains[stemId] = gain;
    });
  }

  void _toggleMasterPreview() {
    HapticsHelper.lightTap();
    setState(() {
      _isPlayingPreview = !_isPlayingPreview;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final theme = widget.theme;
    final currentStage = widget.progress?.currentStage ?? 1;
    final totalSessions = widget.progress?.totalSessionCount ?? 0;
    final isCustomMixUnlocked =
        (widget.progress?.isCustomMixUnlocked ?? false) || currentStage >= 4;
    final stages = _buildStageList(theme);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF131A26) : const Color(0xFFF7F6F2),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: palette.accentText.withOpacity(0.12),
          width: 0.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶部小把手
          Center(
            child: Container(
              width: 38,
              height: 4.5,
              decoration: BoxDecoration(
                color: palette.accentText.withOpacity(0.22),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 标题与阶级 Badge
          Row(
            children: [
              Text(
                '${theme.emoji} ${theme.title}',
                style: TypographyTokens.soundscapeTitle(palette.accentText)
                    .copyWith(fontSize: 18),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: palette.orbPrimary.withOpacity(0.4),
                  ),
                ),
                child: Text(
                  'Stage $currentStage / 4',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.accentText,
                  ),
                ),
              ),
              const Spacer(),
              // 整体试听切换按钮
              GestureDetector(
                onTap: _toggleMasterPreview,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isPlayingPreview
                        ? palette.orbPrimary.withOpacity(0.85)
                        : palette.accentText.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isPlayingPreview
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 15,
                        color: _isPlayingPreview
                            ? palette.baseColor
                            : palette.accentText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isPlayingPreview ? '暂停试听' : '原声试听',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: _isPlayingPreview
                              ? palette.baseColor
                              : palette.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '累积出门 $totalSessions 次 · 4 阶声音图层渐进共生 · 永不枯萎',
              style: TypographyTokens.progressionCaption(palette.accentText),
            ),
          ),
          const SizedBox(height: 18),

          // 演化树主体滚动列表
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                ...stages.map((stageInfo) {
                  final isUnlocked = stageInfo.stage <= currentStage;
                  final isAuditionActive =
                      _stemAuditionStates[stageInfo.stem.id] ?? isUnlocked;

                  return _buildStageTreeItem(
                    stageInfo: stageInfo,
                    isUnlocked: isUnlocked,
                    isAuditionActive: isAuditionActive,
                    currentSessions: totalSessions,
                    palette: palette,
                  );
                }),

                const SizedBox(height: 12),

                // Stage 4 满阶特权：自主混音调音台
                _buildCustomMixSection(
                  isUnlocked: isCustomMixUnlocked,
                  stages: stages,
                  palette: palette,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建单阶演化树卡片
  Widget _buildStageTreeItem({
    required StageStemInfo stageInfo,
    required bool isUnlocked,
    required bool isAuditionActive,
    required int currentSessions,
    required PaletteToken palette,
  }) {
    final needed = stageInfo.requiredSessions - currentSessions;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnlocked
            ? (palette.isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.035))
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnlocked
              ? (isAuditionActive
                  ? palette.orbPrimary.withOpacity(0.5)
                  : palette.accentText.withOpacity(0.12))
              : palette.accentText.withOpacity(0.08),
          width: isAuditionActive && isUnlocked ? 1.2 : 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 左侧阶级图标与状态
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isUnlocked
                  ? (isAuditionActive
                      ? palette.orbPrimary.withOpacity(0.85)
                      : palette.orbPrimary.withOpacity(0.2))
                  : palette.accentText.withOpacity(0.08),
            ),
            child: Center(
              child: Icon(
                isUnlocked
                    ? (isAuditionActive
                        ? Icons.volume_up_rounded
                        : Icons.volume_mute_rounded)
                    : Icons.lock_outline_rounded,
                size: 18,
                color: isUnlocked
                    ? (isAuditionActive
                        ? palette.baseColor
                        : palette.accentText)
                    : palette.accentText.withOpacity(0.35),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 中间文字描述
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      stageInfo.stageName,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isUnlocked
                            ? palette.accentText
                            : palette.accentText.withOpacity(0.4),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: palette.orbSecondary.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        stageInfo.stemRole,
                        style: TextStyle(
                          fontSize: 10,
                          color: isUnlocked
                              ? palette.accentText
                              : palette.accentText.withOpacity(0.35),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isUnlocked
                      ? stageInfo.stem.name
                      : '🔒 未解锁图层 · 还差 $needed 次出门',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isUnlocked
                        ? palette.accentText
                        : palette.accentText.withOpacity(0.4),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  stageInfo.description,
                  style: TextStyle(
                    fontSize: 11,
                    color: isUnlocked
                        ? palette.accentText.withOpacity(0.68)
                        : palette.accentText.withOpacity(0.3),
                  ),
                ),
              ],
            ),
          ),

          // 右侧独立试听/关闭开关 (仅已解锁开放)
          if (isUnlocked)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 4),
              child: InkWell(
                onTap: () =>
                    _toggleStemAudition(stageInfo.stem.id, isAuditionActive),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isAuditionActive
                        ? palette.orbPrimary.withOpacity(0.2)
                        : palette.accentText.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isAuditionActive
                          ? palette.orbPrimary.withOpacity(0.5)
                          : palette.accentText.withOpacity(0.15),
                    ),
                  ),
                  child: Text(
                    isAuditionActive ? '试听中' : '静音',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isAuditionActive
                          ? palette.accentText
                          : palette.accentText.withOpacity(0.4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 构建 Stage 4 自主混音调音台区块
  Widget _buildCustomMixSection({
    required bool isUnlocked,
    required List<StageStemInfo> stages,
    required PaletteToken palette,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUnlocked
            ? palette.orbPrimary.withOpacity(0.1)
            : palette.accentText.withOpacity(0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUnlocked
              ? palette.orbPrimary.withOpacity(0.35)
              : palette.accentText.withOpacity(0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isUnlocked
                    ? Icons.tune_rounded
                    : Icons.lock_clock_rounded,
                size: 18,
                color: isUnlocked
                    ? palette.orbPrimary
                    : palette.accentText.withOpacity(0.4),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '四轨自主混音台 (Stage 4 特权)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isUnlocked
                        ? palette.accentText
                        : palette.accentText.withOpacity(0.5),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? palette.orbPrimary.withOpacity(0.2)
                      : palette.accentText.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isUnlocked ? '已开放' : 'Stage 4 解锁',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: isUnlocked
                        ? palette.accentText
                        : palette.accentText.withOpacity(0.4),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isUnlocked
                ? '你可以自由调节已解锁的基底、和弦、律动与风铃增益，定制专属于你的心流混音。'
                : '累积出门达 6 次即可达成 Stage 4 完满生态，永久开启四轨自主混音台特权。',
            style: TextStyle(
              fontSize: 11,
              color: palette.accentText.withOpacity(isUnlocked ? 0.72 : 0.4),
            ),
          ),
          if (isUnlocked) ...[
            const SizedBox(height: 12),
            ...stages.map((s) {
              final gain = _customStemGains[s.stem.id] ?? s.stem.defaultGain;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 66,
                      child: Text(
                        s.stemRole.split(' ').first,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.accentText.withOpacity(0.8),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6),
                          activeTrackColor: palette.orbPrimary,
                          inactiveTrackColor:
                              palette.accentText.withOpacity(0.12),
                          thumbColor: palette.orbPrimary,
                        ),
                        child: Slider(
                          value: gain,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (val) => _updateStemGain(s.stem.id, val),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${(gain * 100).round()}%',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: palette.accentText.withOpacity(0.6),
                        ),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
