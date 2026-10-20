import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_repository.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/data/soundscape_catalog.dart';
import '../../monetization/presentation/gentle_paywall_sheet.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../application/sanctuary_timer_notifier.dart';
import 'stem_tree_sheet.dart';

/// Tab 2「音景陈列馆」
class SoundscapesScreen extends ConsumerStatefulWidget {
  final PaletteToken palette;

  const SoundscapesScreen({super.key, required this.palette});

  @override
  ConsumerState<SoundscapesScreen> createState() => _SoundscapesScreenState();
}

class _SoundscapesScreenState extends ConsumerState<SoundscapesScreen> {
  // 当前在陈列馆中选中的主视觉音景 (默认暮色森林)
  SoundscapeTheme _focusedTheme = SoundscapeTheme.mossMist;
  AdaptiveAudioService? _audioService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = ref.read(adaptiveAudioServiceProvider);
  }

  @override
  void dispose() {
    _audioService?.stopPreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    // 监听所有音景在数据库中的生长进度
    final progressesAsync = ref.watch(soundscapeProgressListStreamProvider);
    final progresses = progressesAsync.value ?? [];

    // 查找当前聚焦音景的进度
    final focusedProgress = progresses.firstWhere(
      (p) => p.themeId == _focusedTheme.id,
      orElse: () => SoundscapeProgress(
        themeId: _focusedTheme.id,
        totalSessionCount: 0,
        currentStage: 1,
        unlockedLayers: _focusedTheme.ambienceStem.id,
        isCustomMixUnlocked: false,
      ),
    );

    // 监听 6 大天时彩蛋图鉴
    final easterEggsAsync = ref.watch(easterEggsStreamProvider);
    final easterEggs = easterEggsAsync.value ?? [];

    // 监听纯享专注/助眠定时器
    final timerState = ref.watch(sanctuaryTimerProvider);
    final isPlus = ref.watch(userSettingsProvider).isPlusMember;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          children: [
            const SizedBox(height: 8),

            // 标题与自然导语 + Plus 会员试用入口徽章
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '音景陈列馆',
                  style: TypographyTokens.greetingTitle(palette.accentText),
                ),
                GestureDetector(
                  key: const ValueKey('soundscape_plus_badge'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticsHelper.lightTap();
                    showGentlePaywallSheet(context, triggerSource: 'soundscape_header');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9C46A).withOpacity(isPlus ? 0.22 : 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE9C46A).withOpacity(0.55),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 12,
                          color: Color(0xFFE9C46A),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPlus ? 'PLUS 已激活' : '7天免费试用',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: palette.isDark
                                ? const Color(0xFFF4D06F)
                                : const Color(0xFF9E6B00),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '随步伐演化的有机声学图层 · 4 轨无缝自适应 · 永不倒退',
              style: TypographyTokens.ambientStatus(palette.accentText),
            ),
            const SizedBox(height: 22),

            // 1. 顶部：正在生长的音景主卡片 (含 4 阶演化树入口与独立试听)
            _buildGrowingSoundscapeCard(
              theme: _focusedTheme,
              progress: focusedProgress,
              palette: palette,
            ),

            const SizedBox(height: 26),

            // 2. 中部：核心音景主题馆 (横向/网格陈列 3 大核心主题)
            _buildCoreThemesHeader(palette),
            const SizedBox(height: 12),
            _buildThemesGallery(
              progresses: progresses,
              palette: palette,
            ),

            const SizedBox(height: 28),

            // 3. 底部：天时彩蛋图鉴 (6 枚声音碎片)
            _buildEasterEggsSection(
              eggs: easterEggs,
              palette: palette,
            ),

            const SizedBox(height: 28),

            // 4. 非运动时段：白噪音专注/助眠纯享定时器
            _buildSanctuaryTimerCard(
              timerState: timerState,
              palette: palette,
            ),

            const SizedBox(height: 90), // 预留底部导航毛玻璃悬浮空间
          ],
        ),
      ),
    );
  }

  // ---------------- 1. 顶部生长音景主卡片 ----------------

  Widget _buildGrowingSoundscapeCard({
    required SoundscapeTheme theme,
    required SoundscapeProgress progress,
    required PaletteToken palette,
  }) {
    final stage = progress.currentStage;
    final totalCount = progress.totalSessionCount;
    final isCustomMix = progress.isCustomMixUnlocked || stage >= 4;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.065)
            : Colors.black.withOpacity(0.045),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: palette.orbPrimary.withOpacity(0.35),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.orbPrimary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标签与生长状态
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: palette.orbPrimary.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.spa_rounded, size: 12, color: palette.accentText),
                    const SizedBox(width: 4),
                    Text(
                      '正在生长的声音生态',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.accentText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Stage $stage / 4 (${_getStageTitle(stage)})',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accentText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 主题大标题与英文副标
          Text(
            '${theme.emoji} ${theme.title}',
            style: TypographyTokens.soundscapeTitle(palette.accentText)
                .copyWith(fontSize: 22),
          ),
          const SizedBox(height: 2),
          Text(
            '${theme.englishTitle} · 已累积出门 $totalCount 次',
            style: TypographyTokens.progressionCaption(palette.accentText),
          ),
          const SizedBox(height: 12),
          Text(
            theme.description,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: palette.accentText.withOpacity(0.78),
            ),
          ),
          const SizedBox(height: 18),

          // 4 阶图层演化指示条 (4 节点进度)
          Row(
            children: [
              _buildStagePill(1, '基底', stage >= 1, palette),
              const SizedBox(width: 6),
              _buildStagePill(2, '律动', stage >= 2, palette),
              const SizedBox(width: 6),
              _buildStagePill(3, '和弦', stage >= 3, palette),
              const SizedBox(width: 6),
              _buildStagePill(4, '泛音', stage >= 4, palette),
            ],
          ),
          const SizedBox(height: 18),

          // 底部操作区：展开 4 阶图层演化树与快速独立试听
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticsHelper.lightTap();
                    StemTreeSheet.show(
                      context,
                      theme: theme,
                      progress: progress,
                      palette: palette,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: palette.orbPrimary
                          .withOpacity(palette.isDark ? 0.35 : 0.45),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: palette.orbPrimary.withOpacity(0.8),
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCustomMix
                                ? Icons.tune_rounded
                                : Icons.account_tree_outlined,
                            size: 16,
                            color: palette.accentText,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isCustomMix ? '展开演化树与自主混音台' : '展开 4 阶图层演化树',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // 主卡片快速独立试听按钮
              Consumer(
                builder: (context, ref, _) {
                  final playback = ref.watch(audioPlaybackNotifierProvider);
                  final isPreviewing = playback.isPreviewingTheme &&
                      playback.previewThemeId == theme.id;
                  return GestureDetector(
                    onTap: () {
                      HapticsHelper.lightTap();
                      final audio = ref.read(adaptiveAudioServiceProvider);
                      if (isPreviewing) {
                        audio.stopPreview();
                      } else {
                        audio.previewSoundscapeTheme(theme);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: isPreviewing
                            ? palette.orbPrimary.withOpacity(0.3)
                            : palette.accentText.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isPreviewing
                              ? palette.orbPrimary
                              : palette.accentText.withOpacity(0.12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPreviewing
                                ? Icons.volume_up_rounded
                                : Icons.headphones_outlined,
                            size: 16,
                            color: isPreviewing
                                ? palette.orbPrimary
                                : palette.accentText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isPreviewing ? '试听中' : '试听',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: isPreviewing
                                  ? palette.orbPrimary
                                  : palette.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStagePill(
      int index, String label, bool isUnlocked, PaletteToken palette) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: isUnlocked
              ? palette.orbSecondary.withOpacity(0.3)
              : palette.accentText.withOpacity(0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isUnlocked
                ? palette.orbSecondary.withOpacity(0.6)
                : palette.accentText.withOpacity(0.08),
          ),
        ),
        child: Center(
          child: Text(
            isUnlocked ? '✓ $label' : '◦ $label',
            style: TextStyle(
              fontSize: 11,
              fontWeight: isUnlocked ? FontWeight.w600 : FontWeight.normal,
              color: isUnlocked
                  ? palette.accentText
                  : palette.accentText.withOpacity(0.35),
            ),
          ),
        ),
      ),
    );
  }

  String _getStageTitle(int stage) {
    switch (stage) {
      case 1:
        return '初见';
      case 2:
        return '萌芽';
      case 3:
        return '共生';
      case 4:
        return '完满';
      default:
        return '初见';
    }
  }

  // ---------------- 2. 中部核心音景主题馆 ----------------

  Widget _buildCoreThemesHeader(PaletteToken palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '核心音景主题馆',
          style: TypographyTokens.soundscapeTitle(palette.accentText)
              .copyWith(fontSize: 16),
        ),
        Text(
          '全 3 款自适应曲包',
          style: TypographyTokens.progressionCaption(palette.accentText),
        ),
      ],
    );
  }

  Widget _buildThemesGallery({
    required List<SoundscapeProgress> progresses,
    required PaletteToken palette,
  }) {
    return Column(
      children: SoundscapeTheme.allThemes.map((theme) {
        final progress = progresses.firstWhere(
          (p) => p.themeId == theme.id,
          orElse: () => SoundscapeProgress(
            themeId: theme.id,
            totalSessionCount: 0,
            currentStage: 1,
            unlockedLayers: theme.ambienceStem.id,
            isCustomMixUnlocked: false,
          ),
        );

        final isSelected = _focusedTheme.id == theme.id;
        final stage = progress.currentStage;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? (palette.isDark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.black.withOpacity(0.05))
                : (palette.isDark
                    ? Colors.white.withOpacity(0.035)
                    : Colors.black.withOpacity(0.02)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? palette.orbPrimary.withOpacity(0.6)
                  : palette.accentText.withOpacity(0.09),
              width: isSelected ? 1.2 : 0.8,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji 与当前阶级徽章
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    theme.emoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // 标题、阶段与描述
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          theme.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.accentText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: palette.orbSecondary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Stage $stage / 4',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: palette.accentText,
                            ),
                          ),
                        ),
                        if (theme.isPremium)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: palette.accentText.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '会员',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: palette.accentText.withOpacity(0.6),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      theme.description,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.accentText.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // 操作按钮组 (试听与携带选择)
              Consumer(
                builder: (context, ref, _) {
                  final playback = ref.watch(audioPlaybackNotifierProvider);
                  final isPreviewing = playback.isPreviewingTheme &&
                      playback.previewThemeId == theme.id;
                  final isPlus = ref.watch(userSettingsProvider).isPlusMember;

                  return Column(
                    children: [
                      // 独立试听按钮
                      GestureDetector(
                        onTap: () {
                          HapticsHelper.lightTap();
                          final audio = ref.read(adaptiveAudioServiceProvider);
                          if (isPreviewing) {
                            audio.stopPreview();
                          } else {
                            audio.previewSoundscapeTheme(theme);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isPreviewing
                                ? palette.orbPrimary.withOpacity(0.25)
                                : palette.accentText.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPreviewing
                                  ? palette.orbPrimary
                                  : palette.accentText.withOpacity(0.12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isPreviewing
                                    ? Icons.volume_up_rounded
                                    : Icons.headphones_outlined,
                                size: 12,
                                color: isPreviewing
                                    ? palette.orbPrimary
                                    : palette.accentText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isPreviewing ? '试听中' : '试听',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: isPreviewing
                                      ? palette.orbPrimary
                                      : palette.accentText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // 设为聚焦或携带按钮 (非会员点击会员主题拦截唤起订阅墙)
                      GestureDetector(
                        key: ValueKey('soundscape_carry_button_${theme.id}'),
                        onTap: () {
                          if (theme.isPremium && !isPlus) {
                            HapticsHelper.lightTap();
                            showGentlePaywallSheet(
                              context,
                              triggerSource: 'soundscape_select_${theme.id}',
                            );
                            return;
                          }
                          HapticsHelper.selection();
                          setState(() {
                            _focusedTheme = theme;
                          });
                          ref.read(sanctuaryTimerProvider.notifier).setTheme(theme);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.orbPrimary.withOpacity(0.85)
                                : palette.accentText.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            isSelected
                                ? '当前选择'
                                : (theme.isPremium && !isPlus ? '解锁携带' : '设为携带'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? palette.baseColor
                                  : palette.accentText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------- 3. 底部天时彩蛋图鉴 ----------------

  Widget _buildEasterEggsSection({
    required List<EasterEggFragment> eggs,
    required PaletteToken palette,
  }) {
    final unlockedCount = eggs.where((e) => e.isUnlocked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '天时彩蛋图鉴',
              style: TypographyTokens.soundscapeTitle(palette.accentText)
                  .copyWith(fontSize: 16),
            ),
            Text(
              '已捕获 $unlockedCount / 6 枚声音碎片',
              style: TypographyTokens.progressionCaption(palette.accentText),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '在真实世界的特殊时刻 (破晓/雨天/晚霞/深夜/大风/满月) 出门漫步即可自动点亮',
          style: TextStyle(
            fontSize: 11.5,
            color: palette.accentText.withOpacity(0.6),
          ),
        ),
        const SizedBox(height: 14),

        // 6 枚彩蛋卡片列表
        ...eggs.map((egg) {
          return _buildEasterEggCard(egg: egg, palette: palette);
        }),
      ],
    );
  }

  Widget _buildEasterEggCard({
    required EasterEggFragment egg,
    required PaletteToken palette,
  }) {
    final isUnlocked = egg.isUnlocked;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnlocked
            ? palette.orbPrimary.withOpacity(palette.isDark ? 0.12 : 0.16)
            : (palette.isDark
                ? Colors.white.withOpacity(0.03)
                : Colors.black.withOpacity(0.02)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnlocked
              ? palette.orbPrimary.withOpacity(0.55)
              : palette.accentText.withOpacity(0.08),
          width: isUnlocked ? 1.0 : 0.8,
        ),
        boxShadow: isUnlocked
            ? [
                BoxShadow(
                  color: palette.orbPrimary.withOpacity(0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 图标 (已解锁带金色光晕，未解锁为剪影锁)
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isUnlocked
                  ? palette.orbPrimary.withOpacity(0.85)
                  : palette.accentText.withOpacity(0.08),
            ),
            child: Center(
              child: Icon(
                isUnlocked
                    ? Icons.auto_awesome_rounded
                    : Icons.lock_outline_rounded,
                size: 18,
                color: isUnlocked
                    ? palette.baseColor
                    : palette.accentText.withOpacity(0.35),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 标题与触发线索
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      egg.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isUnlocked
                            ? palette.accentText
                            : palette.accentText.withOpacity(0.5),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isUnlocked
                            ? palette.orbSecondary.withOpacity(0.25)
                            : palette.accentText.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isUnlocked ? '已捕获' : '线索剪影',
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
                  isUnlocked ? egg.soundDescription : '线索：${egg.triggerCondition}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isUnlocked
                        ? palette.accentText.withOpacity(0.8)
                        : palette.accentText.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),

          // 如果已解锁，可轻点试听风铃音效
          if (isUnlocked)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 4),
              child: InkWell(
                onTap: () {
                  HapticsHelper.lightTap();
                  ref.read(adaptiveAudioServiceProvider).triggerSparkle();
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: palette.orbPrimary.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 15,
                    color: palette.accentText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- 4. 白噪音专注/助眠纯享定时器 ----------------

  Widget _buildSanctuaryTimerCard({
    required SanctuaryTimerState timerState,
    required PaletteToken palette,
  }) {
    final notifier = ref.read(sanctuaryTimerProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.035),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.accentText.withOpacity(0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bedtime_outlined, color: palette.orbPrimary, size: 20),
              const SizedBox(width: 8),
              Text(
                '非运动时段 · 白噪音专注/助眠纯享',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accentText,
                ),
              ),
              const Spacer(),
              if (timerState.isRunning)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.orbPrimary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    timerState.formattedRemaining,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.accentText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '用跑步解锁出的自然音景伴随办公专注或睡前安眠，最后 60 秒平滑渐弱淡出。',
            style: TextStyle(
              fontSize: 11.5,
              color: palette.accentText.withOpacity(0.68),
            ),
          ),
          const SizedBox(height: 14),

          // 时长档位选择器 [ 15 min ]  [ 30 min ]  [ 45 min ]
          Row(
            children: [15, 30, 45].map((m) {
              final isSelected = timerState.selectedMinutes == m;
              return Expanded(
                child: GestureDetector(
                  onTap: () => notifier.selectMinutes(m),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? palette.orbPrimary.withOpacity(0.25)
                          : palette.accentText.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? palette.orbPrimary.withOpacity(0.6)
                            : Colors.transparent,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$m 分钟',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected
                              ? palette.accentText
                              : palette.accentText.withOpacity(0.55),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // 播放控制按钮
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (timerState.isRunning) {
                      if (timerState.isPaused) {
                        notifier.resume();
                      } else {
                        notifier.pause();
                      }
                    } else {
                      notifier.start();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: timerState.isRunning && !timerState.isPaused
                          ? palette.orbSecondary.withOpacity(0.3)
                          : palette.orbPrimary.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: palette.orbPrimary.withOpacity(0.5),
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            timerState.isRunning && !timerState.isPaused
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 16,
                            color: palette.accentText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            timerState.isRunning
                                ? (timerState.isPaused ? '继续播放' : '暂停伴眠')
                                : '开始 ${timerState.selectedMinutes} 分钟纯享',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: palette.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (timerState.isRunning) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => notifier.stop(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: palette.accentText.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        '结束',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.accentText.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
