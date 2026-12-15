import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_repository.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../monetization/presentation/gentle_paywall_sheet.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../trajectory/domain/gps_point.dart';
import '../../trajectory/domain/route_normalizer.dart';
import '../../trajectory/domain/spline_path_generator.dart';
import '../application/flow_session_notifier.dart';
import '../domain/run_session_state.dart';

/// 跑后结算容器：包含 S4 跑后情绪回访态 与 S5 声音黑胶日签结算页
class FrequencyCardSheet extends ConsumerStatefulWidget {
  final PaletteToken palette;

  const FrequencyCardSheet({
    super.key,
    required this.palette,
  });

  @override
  ConsumerState<FrequencyCardSheet> createState() => FrequencyCardSheetState();
}

class FrequencyCardSheetState extends ConsumerState<FrequencyCardSheet> {
  final GlobalKey _cardRepaintBoundaryKey = GlobalKey();
  final TextEditingController _noteController = TextEditingController();

  bool _isPlayingHighlightSlice = false;
  bool _isSaving = false;
  bool _showNoteInput = false;
  bool _showAcousticRingsOverride = false;
  Uint8List? _lastExportedBytes;

  /// 提供给测试与外部访问最近导出的图片字节
  Uint8List? get lastExportedBytes => _lastExportedBytes;

  AdaptiveAudioService? _audioService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = ref.read(adaptiveAudioServiceProvider);
  }

  @override
  void dispose() {
    _noteController.dispose();
    _audioService?.stopHighlightSnippet();
    super.dispose();
  }

  void _toggleHighlightSlice() {
    HapticsHelper.lightTap();
    final audioService = ref.read(adaptiveAudioServiceProvider);
    final sessionState = ref.read(flowSessionProvider);

    if (_isPlayingHighlightSlice) {
      audioService.stopHighlightSnippet();
      setState(() {
        _isPlayingHighlightSlice = false;
      });
    } else {
      setState(() {
        _isPlayingHighlightSlice = true;
      });
      final theme = sessionState.currentTheme;
      final spm = sessionState.resonanceSpm > 0 ? sessionState.resonanceSpm : 145.0;
      audioService.playHighlightSnippet(
        theme: theme,
        resonanceSpm: spm,
        duration: const Duration(seconds: 15),
      );
    }
  }

  Widget _buildPlayingWaveform(PaletteToken palette) {
    final heights = [5.0, 13.0, 8.0, 15.0, 9.0, 12.0, 6.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: heights.map((h) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          width: 2.2,
          height: h,
          decoration: BoxDecoration(
            color: palette.orbPrimary,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }).toList(),
    );
  }

  /// 通过 RepaintBoundary 导出黑胶日签卡片为高清图片字节 (PNG)
  Future<Uint8List?> exportCardAsPng({double pixelRatio = 3.0}) async {
    try {
      HapticsHelper.lightTap();
      final boundary = _cardRepaintBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        debugPrint('RenderRepaintBoundary 未找到');
        return null;
      }

      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final pngBytes = byteData.buffer.asUint8List();
      if (mounted) {
        setState(() {
          _lastExportedBytes = pngBytes;
        });
      }
      return pngBytes;
    } catch (e, stack) {
      debugPrint('黑胶卡片导出 PNG 失败: $e\n$stack');
      return null;
    }
  }

  /// 点击右上角「导出 ↗」：导出高清图片并展示预览对话框
  Future<void> _handleExport() async {
    final bytes = await exportCardAsPng(pixelRatio: 2.5);
    if (!mounted || bytes == null) return;

    final palette = widget.palette;
    final sizeKb = (bytes.lengthInBytes / 1024).toStringAsFixed(1);

    // 弹出导出图片预览对话框
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.isDark ? const Color(0xFF161F2E) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: palette.accentText.withOpacity(0.15),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '今日黑胶日签 · 导出预览',
                      style: TypographyTokens.soundscapeTitle(palette.accentText).copyWith(
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, size: 20, color: palette.accentText),
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.memory(
                    bytes,
                    height: 280,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '✨ 高清 24-bit PNG 日签已就绪 ($sizeKb KB)\n长按可保存至相册或直接分享给朋友。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: palette.accentText.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.orbPrimary,
                      foregroundColor: palette.accentText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: palette.isDark ? Colors.black87 : Colors.white,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          content: Text(
                            '✨ 黑胶日签已导出，随时可分享至朋友圈或保存相册。',
                            style: TextStyle(color: palette.accentText, fontSize: 13),
                          ),
                        ),
                      );
                    },
                    child: const Text('完成', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 点击「保存日签并存入印记」
  Future<void> _handleSaveAndComplete() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    final note = _noteController.text.trim().isEmpty ? null : _noteController.text.trim();
    final saveResult = await ref
        .read(flowSessionProvider.notifier)
        .saveAndCompleteSession(note: note);

    if (mounted) {
      setState(() {
        _isSaving = false;
      });

      final palette = widget.palette;
      final count = saveResult?.progress.totalSessionCount ?? 1;
      final upgradeMsg = saveResult?.isStageUpgraded == true
          ? '，并已永久解锁「${saveResult?.newlyUnlockedLayerTitle ?? '新声音'}」！'
          : '。';
      final eggMsg = (saveResult != null && saveResult.newlyUnlockedEasterEggs.isNotEmpty)
          ? ' 🥚 偶遇并收集了 ${saveResult.newlyUnlockedEasterEggs.map((e) => e.title).join('、')}！'
          : '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: palette.isDark ? Colors.black87 : Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Text(
            '✨ 今日频率已存入印记馆！当前音景出门累积 $count 次$upgradeMsg$eggMsg',
            style: TextStyle(color: palette.accentText, fontSize: 13),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(flowSessionProvider);
    final palette = widget.palette;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: sessionState.step == FlowStep.checkOut
          ? _buildCheckOutView(sessionState, palette)
          : _buildFrequencyCardView(sessionState, palette),
    );
  }

  /// S4: 跑后情绪回访视图 (Post-Run Check-Out)
  Widget _buildCheckOutView(FlowSessionState state, PaletteToken palette) {
    final preMoodLabel = state.selectedPreMood.label;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
        decoration: BoxDecoration(
          color: palette.isDark
              ? const Color(0xFF161F2E).withOpacity(0.92)
              : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: palette.accentText.withOpacity(0.12),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 36,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.orbPrimary.withOpacity(0.2),
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: palette.orbPrimary,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '伴跑结束 · 呼吸已平复',
              style: TypographyTokens.greetingTitle(palette.accentText).copyWith(
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '跑前状态：$preMoodLabel',
              style: TypographyTokens.ambientStatus(palette.accentText).copyWith(
                fontSize: 13,
                color: palette.accentText.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '此刻感觉如何？',
              style: TypographyTokens.sectionHeader(palette.accentText),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: FlowSessionState.postMoodOptions.map((mood) {
                return GestureDetector(
                  onTap: () {
                    ref.read(flowSessionProvider.notifier).selectPostMood(mood);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.accentText.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: palette.accentText.withOpacity(0.15),
                      ),
                    ),
                    child: Text(
                      mood,
                      style: TypographyTokens.pillLabel(palette.accentText, isSelected: true)
                          .copyWith(fontSize: 13.5),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// S5: 声音黑胶日签结算页 (Frequency Card & Share)
  Widget _buildFrequencyCardView(FlowSessionState state, PaletteToken palette) {
    final elapsedMinutes = math.max(1, (state.elapsedDuration.inSeconds / 60).round());
    final postMood = state.selectedPostMood ?? '🌊 平静舒展';

    // 监听当前音景在本地数据库中的实时累积进度
    final progressAsync = ref.watch(singleThemeProgressFutureProvider(state.currentTheme.id));
    final existingCount = progressAsync.valueOrNull?.totalSessionCount ?? 0;
    final projectedCount = existingCount + 1;
    final currentStage = DatabaseRepository.deriveStageFromCount(existingCount);
    final projectedStage = DatabaseRepository.deriveStageFromCount(projectedCount);
    final isPlus = ref.watch(userSettingsProvider).isPlusMember;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          children: [
            // 顶部导航栏 (✕ 完成 / 导出)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: _handleSaveAndComplete,
                  icon: Icon(
                    Icons.close_rounded,
                    color: palette.accentText,
                    size: 24,
                  ),
                ),
                Text(
                  '今日频率',
                  style: TypographyTokens.soundscapeTitle(palette.accentText).copyWith(
                    fontSize: 16,
                  ),
                ),
                GestureDetector(
                  key: const ValueKey('export_card_button'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleExport,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.share_outlined, size: 16, color: palette.accentText),
                        const SizedBox(width: 5),
                        Text(
                          '导出',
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
              ],
            ),

            const SizedBox(height: 10),

            // RepaintBoundary 包裹今日频率黑胶日签卡片主体
            RepaintBoundary(
              key: _cardRepaintBoundaryKey,
              child: Container(
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0xFF141D2B).withOpacity(0.95)
                      : Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: palette.accentText.withOpacity(0.14),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.18),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 卡片头部：日期与时间
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _formattedDateHeader(),
                              style: TextStyle(
                                fontFamily: 'Serif',
                                fontSize: 11.5,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                                color: palette.accentText.withOpacity(0.6),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formattedTimeHeader(),
                            style: TextStyle(
                              fontSize: 11.5,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w500,
                              color: palette.accentText.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 抽象艺术轨迹与同心声波年轮黑胶封面 (CustomPainter)
                    Builder(builder: (context) {
                      final effectiveHasGps = state.hasGpsRoute &&
                          state.simplifiedGpsPoints.length >= 2;
                      final showRings =
                          _showAcousticRingsOverride || !effectiveHasGps;

                      return GestureDetector(
                        onTap: effectiveHasGps
                            ? () {
                                HapticsHelper.lightTap();
                                setState(() {
                                  _showAcousticRingsOverride =
                                      !_showAcousticRingsOverride;
                                });
                              }
                            : null,
                        child: Container(
                          height: 180,
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: palette.isDark
                                ? const Color(0xFF0D141F)
                                : const Color(0xFFEBE8E1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CustomPaint(
                                  painter: _ArtisticVinylPainter(
                                    palette: palette,
                                    resonanceSpm: state.resonanceSpm,
                                    hasGpsRoute: effectiveHasGps,
                                    routePoints: state.simplifiedGpsPoints,
                                    showAcousticRingsOnly: showRings,
                                  ),
                                ),
                                Positioned(
                                  top: 12,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (palette.isDark
                                              ? Colors.black
                                              : Colors.white)
                                          .withOpacity(0.55),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: palette.accentText
                                            .withOpacity(0.18),
                                        width: 0.6,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          showRings
                                              ? Icons.album_outlined
                                              : Icons.auto_awesome,
                                          size: 11,
                                          color: palette.accentText
                                              .withOpacity(0.85),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          effectiveHasGps
                                              ? (showRings
                                                  ? '声波年轮 · 轻触看轨迹'
                                                  : '发光隐私轨迹 · 轻触切换')
                                              : '声波年轮 · 零GPS模式',
                                          style: TextStyle(
                                            fontSize: 10,
                                            letterSpacing: 0.2,
                                            fontWeight: FontWeight.w500,
                                            color: palette.accentText
                                                .withOpacity(0.85),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                    const SizedBox(height: 16),

                    // 音景信息与 15 秒高光混音切片播放器
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '今日频率 · ${state.currentTheme.title} (Stage $currentStage/4)',
                            style: TextStyle(
                              fontFamily: 'Serif',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.accentText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          // 15 秒高光混音切片试听条
                          Consumer(
                            builder: (context, ref, _) {
                              final playback = ref.watch(audioPlaybackNotifierProvider);
                              final isPlaying = _isPlayingHighlightSlice && playback.isPlayingHighlightSnippet;

                              return GestureDetector(
                                onTap: _toggleHighlightSlice,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isPlaying
                                        ? palette.orbPrimary.withOpacity(0.18)
                                        : palette.accentText.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isPlaying
                                          ? palette.orbPrimary.withOpacity(0.55)
                                          : palette.accentText.withOpacity(0.12),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isPlaying
                                            ? Icons.pause_circle_filled_rounded
                                            : Icons.play_circle_fill_rounded,
                                        color: palette.orbPrimary,
                                        size: 26,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isPlaying
                                                  ? '正在回放 0:15 专属四轨混音切片...'
                                                  : '▶ 0:15 聆听今日专属混音切片',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w500,
                                                color: palette.accentText,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '截取自步频最稳心流区间 (${state.resonanceSpm.round()} SPM)',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: palette.accentText.withOpacity(0.55),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isPlaying) ...[
                                        _buildPlayingWaveform(palette),
                                        const SizedBox(width: 4),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 28, indent: 22, endIndent: 22),

                    // 情绪流动记录
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '情绪流动',
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.accentText.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${state.selectedPreMood.label}  ───►  $postMood',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: palette.accentText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 伴随时间与共鸣步频
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildMetricCol('伴随时间', '$elapsedMinutes 分钟', palette),
                          _buildMetricCol('共鸣步频', '${state.resonanceSpm.round()} SPM', palette),
                          _buildMetricCol('律动心流', '78%', palette),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 渐进式声音图层解锁反馈卡片
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: palette.orbPrimary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: palette.orbPrimary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                            color: palette.orbPrimary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildEvolutionFeedback(
                              state.currentTheme.title,
                              state.currentTheme.id,
                              projectedCount,
                              projectedStage,
                              palette,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 可选随笔轻记录输入框 (🎙️ 留下一句此刻的语音/随笔)
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 250),
              crossFadeState: _showNoteInput
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: GestureDetector(
                onTap: () {
                  setState(() => _showNoteInput = true);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: palette.accentText.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.accentText.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18, color: palette.accentText.withOpacity(0.6)),
                      const SizedBox(width: 8),
                      Text(
                        '🎙️ 留下一句此刻的随笔或心境...',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.accentText.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              secondChild: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.accentText.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.accentText.withOpacity(0.15)),
                ),
                child: TextField(
                  controller: _noteController,
                  maxLines: 2,
                  style: TextStyle(fontSize: 13, color: palette.accentText),
                  decoration: InputDecoration(
                    hintText: '留下一句此刻的随笔（将存入印记馆）...',
                    hintStyle: TextStyle(fontSize: 12, color: palette.accentText.withOpacity(0.4)),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // 跑后高光时刻克制型商业化入口 (Post-Run Euphoria Gentle Paywall Trigger)
            if (!isPlus) ...[
              GestureDetector(
                key: const ValueKey('post_run_paywall_trigger'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticsHelper.lightTap();
                  showGentlePaywallSheet(context, triggerSource: 'post_run_checkout');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9C46A).withOpacity(palette.isDark ? 0.12 : 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFE9C46A).withOpacity(0.55),
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 18,
                        color: Color(0xFFE9C46A),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '开启 7 天免费试用',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: palette.accentText,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '让明天的落日与深海也陪伴你的步伐 · 0 元开启',
                              style: TextStyle(
                                fontSize: 11,
                                color: palette.accentText.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: palette.accentText.withOpacity(0.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 保存日签按钮
            GestureDetector(
              onTap: _isSaving ? null : _handleSaveAndComplete,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(palette.isDark ? 0.35 : 0.45),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: palette.orbPrimary.withOpacity(0.8),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          '✨ 保存日签并收入印记馆',
                          style: TextStyle(
                            fontFamily: 'Serif',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.accentText,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildEvolutionFeedback(
    String themeTitle,
    String themeId,
    int projectedCount,
    int projectedStage,
    PaletteToken palette,
  ) {
    String headline;
    String detail;

    if (projectedCount >= 6) {
      headline = '✨ 声音生态已至完满 · 累积 $projectedCount 次出门';
      detail = '已解锁全部 4 阶图层，并获得专属自定义混音台特权！';
    } else if (projectedCount >= 3) {
      headline = '✨ 新声音萌芽：已累积 $projectedCount/3 次出门';
      detail = '成功为《$themeTitle》永久解锁「${DatabaseRepository.getStageUnlockTitle(themeId, 3)}」';
    } else if (projectedCount >= 1) {
      headline = '✨ 新声音萌芽：已累积 $projectedCount/1 次出门';
      detail = '成功为《$themeTitle》永久解锁「${DatabaseRepository.getStageUnlockTitle(themeId, 2)}」';
    } else {
      headline = '✨ 初见萌芽：今日完成第 1 次出门';
      detail = '迈出第一步，即将解锁《$themeTitle》下一自然图层';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          headline,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: palette.accentText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: TextStyle(
            fontSize: 11,
            color: palette.accentText.withOpacity(0.75),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCol(String label, String value, PaletteToken palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: palette.accentText.withOpacity(0.55),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: palette.accentText,
          ),
        ),
      ],
    );
  }

  String _formattedDateHeader() {
    return 'OCT 18 · SUNDAY EVENING';
  }

  String _formattedTimeHeader() {
    return '18:45 PM';
  }
}

/// 绘制生成式黑胶年轮与发光平滑隐私轨迹曲线
class _ArtisticVinylPainter extends CustomPainter {
  final PaletteToken palette;
  final double resonanceSpm;
  final bool hasGpsRoute;
  final List<GpsPoint> routePoints;
  final bool showAcousticRingsOnly;

  _ArtisticVinylPainter({
    required this.palette,
    required this.resonanceSpm,
    this.hasGpsRoute = false,
    this.routePoints = const [],
    this.showAcousticRingsOnly = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final center = Offset(size.width * 0.42, size.height * 0.5);
    final maxRadius = math.min(size.width, size.height) * 0.44;

    // 0. 底层微光流体弥散光晕 (Radial Glow)
    final glowRect = Rect.fromCircle(center: center, radius: maxRadius * 1.1);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.orbPrimary.withOpacity(0.22),
          palette.orbSecondary.withOpacity(0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(glowRect);
    canvas.drawCircle(center, maxRadius * 1.1, glowPaint);

    final shouldDrawGpsRoute =
        hasGpsRoute && routePoints.length >= 2 && !showAcousticRingsOnly;

    if (shouldDrawGpsRoute) {
      // 1. 轨迹模式下的微光黑胶质感底环 (Subtle Vinyl Texture Grooves)
      for (int i = 1; i <= 4; i++) {
        final radius = (maxRadius / 5) * i;
        final ringPaint = Paint()
          ..color = palette.accentText.withOpacity(0.04 * i)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        canvas.drawCircle(center, radius, ringPaint);
      }

      // 2. 轨迹坐标归一化与平滑三次贝塞尔样条生成
      final normalizedPoints = RouteNormalizer.normalize(
        routePoints,
        canvasSize: size,
        padding: 24.0,
      );
      final splinePath =
          SplinePathGenerator.generateSplinePath(normalizedPoints);

      // 3. 多层呼吸发光绘制 (Multi-layer Luminous Glow)
      // 3.1 外层弥散光晕 (Soft Outer Aura)
      final outerGlowPaint = Paint()
        ..color = palette.orbPrimary.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawPath(splinePath, outerGlowPaint);

      // 3.2 中层能量弧 (Vibrant Mid Glow)
      final midGlowPaint = Paint()
        ..color = palette.orbSecondary.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawPath(splinePath, midGlowPaint);

      // 3.3 内核锐利主渐变线 (Core Gradient Ribbon)
      final bounds = splinePath.getBounds();
      final gradientRect = bounds.isEmpty
          ? Rect.fromLTWH(0, 0, size.width, size.height)
          : bounds.inflate(10.0);
      final coreLinePaint = Paint()
        ..shader = LinearGradient(
          colors: [
            palette.orbPrimary,
            palette.orbSecondary,
            palette.accentText,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(gradientRect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.4;
      canvas.drawPath(splinePath, coreLinePaint);

      // 3.4 起点微芒圆环与终点完满星芒
      if (normalizedPoints.isNotEmpty) {
        final startPt = normalizedPoints.first;
        final endPt = normalizedPoints.last;

        // 起点：晨光微芒
        final startHaloPaint = Paint()
          ..color = palette.orbPrimary.withOpacity(0.35)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(startPt, 6.0, startHaloPaint);
        final startCorePaint = Paint()
          ..color = palette.accentText
          ..style = PaintingStyle.fill;
        canvas.drawCircle(startPt, 2.8, startCorePaint);

        // 终点：完满归航光斑
        final endHaloPaint = Paint()
          ..color = palette.orbSecondary.withOpacity(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(endPt, 8.5, endHaloPaint);
        final endCorePaint = Paint()
          ..color = palette.orbSecondary
          ..style = PaintingStyle.fill;
        canvas.drawCircle(endPt, 4.0, endCorePaint);
        final endWhiteDotPaint = Paint()
          ..color = Colors.white.withOpacity(0.9)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(endPt, 1.8, endWhiteDotPaint);
      }
    } else {
      // 1. 同心声波年轮圆环 (Concentric Acoustic Growth Rings)
      final validSpm =
          resonanceSpm > 0 ? resonanceSpm.clamp(60.0, 200.0) : 135.0;
      final ringCount = ((validSpm - 60) / 18).clamp(5, 9).round();

      for (int i = 1; i <= ringCount; i++) {
        final radius = (maxRadius / (ringCount + 1)) * i;
        final opacity = (0.04 * i).clamp(0.04, 0.32);

        // 绘制带微正弦振幅的声波凹槽圆环
        final ringPath = Path();
        const int segments = 72;
        for (int s = 0; s <= segments; s++) {
          final theta = (s / segments) * 2 * math.pi;
          // 声波微扰动：在无 GPS 时体现步频声波共振质感
          final waveDelta = math.sin(theta * 6.0 + i) * (0.8 + 0.15 * i);
          final r = (radius + waveDelta).clamp(2.0, maxRadius);
          final x = center.dx + r * math.cos(theta);
          final y = center.dy + r * math.sin(theta);
          if (s == 0) {
            ringPath.moveTo(x, y);
          } else {
            ringPath.lineTo(x, y);
          }
        }
        ringPath.close();

        final ringPaint = Paint()
          ..color = palette.accentText.withOpacity(opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9;
        canvas.drawPath(ringPath, ringPaint);
      }

      // 2. 黑胶唱片中心唱心孔与金属同心同轴环
      final centerCorePaint =
          Paint()..color = palette.orbSecondary.withOpacity(0.85);
      canvas.drawCircle(center, 9.0, centerCorePaint);

      final innerSpindlePaint = Paint()
        ..color = palette.accentText.withOpacity(0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(center, 3.5, innerSpindlePaint);

      // 3. 唯美心流呼吸辅助丝带 (Acoustic Flow Wave)
      final path = Path();
      path.moveTo(size.width * 0.12, size.height * 0.76);
      path.cubicTo(
        size.width * 0.28,
        size.height * 0.18,
        size.width * 0.58,
        size.height * 0.88,
        size.width * 0.88,
        size.height * 0.32,
      );

      final pathGlowPaint = Paint()
        ..color = palette.orbPrimary.withOpacity(0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawPath(path, pathGlowPaint);

      final pathLinePaint = Paint()
        ..shader = LinearGradient(
          colors: [
            palette.orbPrimary,
            palette.orbSecondary,
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.4;
      canvas.drawPath(path, pathLinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ArtisticVinylPainter oldDelegate) {
    return oldDelegate.palette.id != palette.id ||
        oldDelegate.resonanceSpm != resonanceSpm ||
        oldDelegate.hasGpsRoute != hasGpsRoute ||
        oldDelegate.showAcousticRingsOnly != showAcousticRingsOnly ||
        oldDelegate.routePoints.length != routePoints.length;
  }
}
