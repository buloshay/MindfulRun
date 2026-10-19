import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_repository.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/data/soundscape_catalog.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/habit_progression_service.dart';
import 'mood_spectrum_jar.dart';
import 'weekly_rhythm_ring.dart';

/// Tab 3「印记馆」
class SanctuaryScreen extends ConsumerStatefulWidget {
  final PaletteToken palette;

  const SanctuaryScreen({super.key, required this.palette});

  @override
  ConsumerState<SanctuaryScreen> createState() => _SanctuaryScreenState();
}

class _SanctuaryScreenState extends ConsumerState<SanctuaryScreen> {
  // 正在播放 15s 混音切片的记录 ID (null 表示未播放)
  int? _playingSnippetSessionId;
  Timer? _snippetTimer;
  AdaptiveAudioService? _audioService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = ref.read(adaptiveAudioServiceProvider);
  }

  @override
  void dispose() {
    _snippetTimer?.cancel();
    _snippetTimer = null;
    _audioService?.stopHighlightSnippet();
    super.dispose();
  }

  void _toggleSnippetPreview(RunSessionRecord record) {
    HapticsHelper.lightTap();
    final audioService = ref.read(adaptiveAudioServiceProvider);

    _snippetTimer?.cancel();
    _snippetTimer = null;

    if (_playingSnippetSessionId == record.id) {
      setState(() => _playingSnippetSessionId = null);
      audioService.stopHighlightSnippet();
    } else {
      setState(() => _playingSnippetSessionId = record.id);
      final theme = SoundscapeTheme.findById(record.soundscapeThemeId);
      final durationSec = record.highlightSnippetDurationSec > 0
          ? record.highlightSnippetDurationSec
          : 15;
      audioService.playHighlightSnippet(
        theme: theme,
        resonanceSpm: record.resonanceSpm > 0 ? record.resonanceSpm : 145.0,
        duration: Duration(seconds: durationSec),
      );

      // 15 秒后自动停止播放切片
      _snippetTimer = Timer(
        Duration(seconds: durationSec),
        () {
          if (mounted && _playingSnippetSessionId == record.id) {
            setState(() => _playingSnippetSessionId = null);
          }
        },
      );
    }
  }

  void _handleToggleGentlePause() {
    final settings = ref.read(userSettingsProvider);
    final isPause = settings.isGentlePauseActive;
    ref.read(userSettingsProvider.notifier).setGentlePause(!isPause);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    // 1. 监听周节律水滴
    final weeklyRhythm = ref.watch(weeklyRhythmProvider);

    // 2. 监听月度情绪光谱瓶
    final moodSpectrum = ref.watch(currentMonthMoodSpectrumProvider);

    // 3. 监听历史会话列表 (倒序)
    final historyAsync = ref.watch(historySessionsStreamProvider);
    final historySessions = historyAsync.value ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          children: [
            const SizedBox(height: 8),

            // 标题与导语 + 设置入口
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '印记馆',
                        style: TypographyTokens.greetingTitle(palette.accentText),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '弹性周节律水滴 · 月度情绪光谱 · 永不归零的陪伴沉淀',
                        style: TypographyTokens.ambientStatus(palette.accentText),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('sanctuary_settings_button'),
                  icon: Icon(
                    Icons.settings_outlined,
                    color: palette.accentText.withOpacity(0.85),
                    size: 24,
                  ),
                  tooltip: '设置与声学调校',
                  onPressed: () {
                    HapticsHelper.lightTap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(palette: palette),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 22),

            // 1. 顶部弹性周节律水滴环组件
            WeeklyRhythmRing(
              progress: weeklyRhythm,
              palette: palette,
              onToggleGentlePause: _handleToggleGentlePause,
            ),

            const SizedBox(height: 26),

            // 2. 中部月度情绪光谱瓶组件
            MoodSpectrumJar(
              spectrum: moodSpectrum,
              palette: palette,
            ),

            const SizedBox(height: 28),

            // 3. 底部历史频率日签时间轴
            _buildTimelineHeader(historySessions.length, palette),
            const SizedBox(height: 14),
            _buildHistoryTimeline(historySessions, palette),

            const SizedBox(height: 90), // 预留底部导航毛玻璃悬浮空间
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineHeader(int count, PaletteToken palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '历史频率日签时间轴',
          style: TypographyTokens.soundscapeTitle(palette.accentText)
              .copyWith(fontSize: 16),
        ),
        Text(
          '累积 $count 张黑胶日签',
          style: TypographyTokens.progressionCaption(palette.accentText),
        ),
      ],
    );
  }

  Widget _buildHistoryTimeline(
    List<RunSessionRecord> sessions,
    PaletteToken palette,
  ) {
    if (sessions.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: palette.isDark
              ? Colors.white.withOpacity(0.04)
              : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: palette.accentText.withOpacity(0.08),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.radio_rounded,
              size: 32,
              color: palette.accentText.withOpacity(0.35),
            ),
            const SizedBox(height: 10),
            Text(
              '尚未生成声音黑胶日签\n在「起跑 Flow」长按起跑，迈出第一步吧。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: palette.accentText.withOpacity(0.55),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        return _buildSessionTimelineCard(
          record: sessions[index],
          palette: palette,
        );
      },
    );
  }

  Widget _buildSessionTimelineCard({
    required RunSessionRecord record,
    required PaletteToken palette,
  }) {
    final theme = SoundscapeTheme.findById(record.soundscapeThemeId);
    final durationMin = (record.durationSeconds / 60).round();
    final isPlayingSnippet = _playingSnippetSessionId == record.id;
    final dateStr = _formatSessionDate(record.sessionDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.055)
            : Colors.black.withOpacity(0.038),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isPlayingSnippet
              ? palette.orbPrimary.withOpacity(0.6)
              : palette.accentText.withOpacity(0.1),
          width: isPlayingSnippet ? 1.2 : 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(palette.isDark ? 0.2 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部时间与音景阶段
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: palette.accentText.withOpacity(0.7),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: palette.orbPrimary.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${theme.title} · Stage ${record.soundscapeStage}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: palette.accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 中间区域：黑胶小唱片 + 陪伴指标
          Row(
            children: [
              // 54x54 微缩黑胶唱片
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.isDark ? const Color(0xFF101520) : const Color(0xFF282C34),
                  boxShadow: [
                    BoxShadow(
                      color: palette.orbPrimary.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: CustomPaint(
                  painter: _MiniVinylPainter(
                    palette: palette,
                    spm: record.resonanceSpm,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // 指标
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildMetricPill(
                          '$durationMin 分钟',
                          '伴随时间',
                          palette,
                        ),
                        const SizedBox(width: 14),
                        _buildMetricPill(
                          '${record.resonanceSpm.round()} SPM',
                          '共鸣步频',
                          palette,
                        ),
                        const SizedBox(width: 14),
                        _buildMetricPill(
                          '${(record.flowPercentage * 100).round()}%',
                          '心流状态',
                          palette,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // 情绪流动
                    Text(
                      '${record.preMood} ──► ${record.postMood}',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.accentText.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 15 秒混音切片试听条
          GestureDetector(
            onTap: () => _toggleSnippetPreview(record),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isPlayingSnippet
                    ? palette.orbPrimary.withOpacity(0.2)
                    : palette.accentText.withOpacity(0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isPlayingSnippet
                      ? palette.orbPrimary.withOpacity(0.5)
                      : palette.accentText.withOpacity(0.08),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPlayingSnippet
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_filled_rounded,
                    size: 20,
                    color: isPlayingSnippet
                        ? palette.orbPrimary
                        : palette.accentText,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPlayingSnippet
                        ? '正在聆听专属混音切片...'
                        : '聆听今日 15 秒混音切片',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: palette.accentText,
                    ),
                  ),
                  const Spacer(),
                  // 律动声波柱条动画模拟
                  _buildWaveformBars(isPlayingSnippet, palette),
                  const SizedBox(width: 6),
                  Text(
                    '0:15',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 11,
                      color: palette.accentText.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 可选随笔笔记展示 (Serif 衬线体质感)
          if (record.note != null && record.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.accentText.withOpacity(0.035),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.accentText.withOpacity(0.06),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '“ ',
                    style: TextStyle(
                      fontFamily: 'Serif',
                      fontSize: 16,
                      color: palette.orbPrimary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      record.note!.trim(),
                      style: TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 12.5,
                        height: 1.45,
                        color: palette.accentText.withOpacity(0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricPill(String val, String label, PaletteToken palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          val,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: palette.accentText,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            color: palette.accentText.withOpacity(0.5),
          ),
        ),
      ],
    );
  }

  Widget _buildWaveformBars(bool isPlaying, PaletteToken palette) {
    final heights = [6.0, 14.0, 10.0, 16.0, 8.0, 12.0, 7.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: heights.map((h) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          width: 2.5,
          height: isPlaying ? h : 4.0,
          decoration: BoxDecoration(
            color: isPlaying
                ? palette.orbPrimary
                : palette.accentText.withOpacity(0.25),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }).toList(),
    );
  }

  String _formatSessionDate(DateTime dt) {
    final month = dt.month;
    final day = dt.day;
    final weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final weekday = weekdayNames[dt.weekday - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');

    return '$month月$day日 · $weekday $hour:$minute';
  }
}

/// 绘制微缩黑胶唱片 CustomPainter
class _MiniVinylPainter extends CustomPainter {
  final PaletteToken palette;
  final double spm;

  _MiniVinylPainter({required this.palette, required this.spm});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    // 同心音槽圆环
    for (int i = 1; i <= 4; i++) {
      final r = (maxR / 5) * i;
      final paint = Paint()
        ..color = palette.accentText.withOpacity(0.12 * i)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      canvas.drawCircle(center, r, paint);
    }

    // 唱片中心标签红心孔
    final corePaint = Paint()..color = palette.orbPrimary.withOpacity(0.85);
    canvas.drawCircle(center, 5.0, corePaint);

    final spindlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, 2.0, spindlePaint);
  }

  @override
  bool shouldRepaint(covariant _MiniVinylPainter oldDelegate) {
    return oldDelegate.spm != spm || oldDelegate.palette.id != palette.id;
  }
}
