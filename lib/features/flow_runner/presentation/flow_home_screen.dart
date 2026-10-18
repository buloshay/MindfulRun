import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/palette_notifier.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../../core/utils/weather_time_context.dart';
import 'shader_orb_painter.dart';

class FlowHomeScreen extends ConsumerStatefulWidget {
  const FlowHomeScreen({super.key});

  @override
  ConsumerState<FlowHomeScreen> createState() => _FlowHomeScreenState();
}

class _FlowHomeScreenState extends ConsumerState<FlowHomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedEmotionIndex = 0;
  final List<String> _emotions = ['🌪️ 脑子很乱', '🔋 疲惫倦怠', '🍃 只想吹风'];

  int _selectedDurationIndex = 1;
  final List<String> _durations = ['10 min', '15 min', '自由跑'];

  double _orbIntensity = 0.15;
  Timer? _intensityDecayTimer;

  // 长按起跑 1.2 秒蓄力动画
  late AnimationController _holdController;
  bool _isHolding = false;
  bool _isLaunched = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _onLaunchCompleted();
        }
      });
  }

  void _onOrbTap() {
    HapticsHelper.lightTap();
    setState(() {
      _orbIntensity = (_orbIntensity + 0.35).clamp(0.0, 1.0);
    });
    _intensityDecayTimer?.cancel();
    _intensityDecayTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_orbIntensity > 0.15) {
        setState(() {
          _orbIntensity = (_orbIntensity - 0.03).clamp(0.15, 1.0);
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _startHolding() {
    setState(() {
      _isHolding = true;
    });
    HapticsHelper.chargePulse();
    _holdController.forward();
  }

  void _cancelHolding() {
    if (_isHolding && !_isLaunched) {
      setState(() {
        _isHolding = false;
      });
      _holdController.reverse();
    }
  }

  void _onLaunchCompleted() {
    HapticsHelper.launchSuccess();
    setState(() {
      _isLaunched = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.black.withOpacity(0.85),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: const Text(
          '✨ 步频共鸣态已就绪！伴跑画布与自适应混音已连接。',
          style: TextStyle(color: Colors.white, fontSize: 13.5),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isLaunched = false;
          _isHolding = false;
        });
        _holdController.reset();
      }
    });
  }

  @override
  void dispose() {
    _intensityDecayTimer?.cancel();
    _holdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paletteState = ref.watch(paletteProvider);
    final palette = paletteState.active;

    return Stack(
      children: [
        // 1. 全屏底图着色器呼吸球体背景 (60fps Impeller / Metal GLSL)
        Positioned.fill(
          child: ShaderOrbWidget(
            palette: palette,
            intensity: _orbIntensity + (_isHolding ? _holdController.value * 0.4 : 0.0),
          ),
        ),

        // 2. 界面核心排版层 (Safe Area)
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // 2.1 顶部极简环境栏 (时间 · 天气 · 耳机 + 5套色板快捷体验)
                        _buildTopAmbientBar(palette, paletteState),

                        const SizedBox(height: 10),

                        // 2.2 动态情境问候语 (Serif 呼吸感排版)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              WeatherTimeContext.getGreeting(palette),
                              style: TypographyTokens.greetingTitle(palette.accentText),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // 2.3 中心呼吸球体交互区与长按光圈
                        _buildCenterInteractiveOrb(palette),

                        const SizedBox(height: 12),

                        // 2.4 当前音景与演化进度指示
                        Text(
                          '《 暮色森林 · 第 3 阶 》',
                          style: TypographyTokens.soundscapeTitle(palette.accentText),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '◦ ◦ ● ◦  (差 1 次出门解锁远方鲸鸣)',
                          style: TypographyTokens.progressionCaption(palette.accentText),
                        ),

                        const Spacer(),

                        // 2.5 情绪签到胶囊单选
                        _buildEmotionCapsules(palette),

                        const SizedBox(height: 14),

                        // 2.6 目标时长选择器
                        _buildDurationSelector(palette),

                        const SizedBox(height: 18),

                        // 2.7 长按起跑按钮与蓄力光圈
                        _buildHoldToLaunchButton(palette),

                        const SizedBox(height: 90), // 留出底部毛玻璃导航栏的高度空间
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// 顶部极简环境栏与色板快速切换抽屉
  Widget _buildTopAmbientBar(PaletteToken palette, PaletteState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                WeatherTimeContext.getStatusLine(palette),
                style: TypographyTokens.ambientStatus(palette.accentText),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.headphones_rounded,
                size: 14,
                color: palette.accentText.withOpacity(0.65),
              ),
              const SizedBox(width: 3),
              Text(
                '85%',
                style: TypographyTokens.ambientStatus(palette.accentText),
              ),
            ],
          ),
          // 调色板快速体验弹出菜单
          _buildPalettePickerButton(palette, state),
        ],
      ),
    );
  }

  /// 5 套时间/天气色板体验选择器
  Widget _buildPalettePickerButton(PaletteToken palette, PaletteState state) {
    return PopupMenuButton<String>(
      tooltip: '切换时间/天气动态色板',
      offset: const Offset(0, 32),
      color: palette.baseColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.accentText.withOpacity(0.15)),
      ),
      onSelected: (val) {
        if (val == 'auto') {
          ref.read(paletteProvider.notifier).enableAutoMode();
        } else {
          final target = PaletteToken.findById(val);
          ref.read(paletteProvider.notifier).selectPalette(target);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'auto',
          child: Row(
            children: [
              Icon(
                Icons.auto_mode_rounded,
                size: 16,
                color: state.isAuto ? palette.orbPrimary : palette.accentText,
              ),
              const SizedBox(width: 10),
              Text(
                '自动（随时间/天气流转）',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: state.isAuto ? FontWeight.w600 : FontWeight.w400,
                  color: palette.accentText,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        ...PaletteToken.all.map((p) {
          final isSelected = !state.isAuto && state.target.id == p.id;
          return PopupMenuItem(
            value: p.id,
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.orbPrimary,
                    border: Border.all(color: p.baseColor, width: 1.5),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${p.name} (${p.timeRange})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: palette.accentText,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: palette.accentText.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: palette.accentText.withOpacity(0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.orbPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              state.isAuto ? '${palette.name} · 自动' : palette.name,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: palette.accentText,
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: palette.accentText.withOpacity(0.65),
            ),
          ],
        ),
      ),
    );
  }

  /// 中心呼吸球体与手势响应
  Widget _buildCenterInteractiveOrb(PaletteToken palette) {
    return GestureDetector(
      onTap: _onOrbTap,
      onLongPressStart: (_) => _startHolding(),
      onLongPressEnd: (_) => _cancelHolding(),
      child: Container(
        width: 190,
        height: 190,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.transparent,
        ),
        child: AnimatedBuilder(
          animation: _holdController,
          builder: (context, child) {
            final progress = _holdController.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                // 蓄力环
                if (_isHolding)
                  SizedBox(
                    width: 186,
                    height: 186,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        palette.orbSecondary.withOpacity(0.9),
                      ),
                      backgroundColor: palette.accentText.withOpacity(0.1),
                    ),
                  ),
                // 中心轻触波纹反馈提示
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.orbSecondary.withOpacity(0.18 + progress * 0.4),
                      width: 1.0,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 情绪签到胶囊
  Widget _buildEmotionCapsules(PaletteToken palette) {
    return Column(
      children: [
        Text(
          '此刻感觉如何？',
          style: TypographyTokens.sectionHeader(palette.accentText),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_emotions.length, (idx) {
            final isSelected = _selectedEmotionIndex == idx;
            return GestureDetector(
              onTap: () {
                HapticsHelper.selection();
                setState(() {
                  _selectedEmotionIndex = idx;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? palette.orbPrimary.withOpacity(palette.isDark ? 0.35 : 0.4)
                      : palette.accentText.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? palette.orbPrimary.withOpacity(0.8)
                        : palette.accentText.withOpacity(0.12),
                    width: isSelected ? 1.2 : 0.8,
                  ),
                ),
                child: Text(
                  _emotions[idx],
                  style: TypographyTokens.pillLabel(palette.accentText, isSelected: isSelected),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  /// 目标时长选择器
  Widget _buildDurationSelector(PaletteToken palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '目标时长：',
          style: TypographyTokens.sectionHeader(palette.accentText),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: palette.accentText.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: palette.accentText.withOpacity(0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_durations.length, (idx) {
              final isSelected = _selectedDurationIndex == idx;
              return GestureDetector(
                onTap: () {
                  HapticsHelper.selection();
                  setState(() {
                    _selectedDurationIndex = idx;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.isDark
                            ? Colors.white.withOpacity(0.18)
                            : Colors.black.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _durations[idx],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected
                          ? palette.accentText
                          : palette.accentText.withOpacity(0.6),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  /// 长按起跑触发区
  Widget _buildHoldToLaunchButton(PaletteToken palette) {
    return GestureDetector(
      onLongPressStart: (_) => _startHolding(),
      onLongPressEnd: (_) => _cancelHolding(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        decoration: BoxDecoration(
          color: _isHolding
              ? palette.orbPrimary.withOpacity(0.3)
              : palette.accentText.withOpacity(0.07),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: _isHolding
                ? palette.orbPrimary
                : palette.accentText.withOpacity(0.18),
            width: 1.0,
          ),
        ),
        child: AnimatedBuilder(
          animation: _holdController,
          builder: (context, child) {
            final text = _isLaunched
                ? '✨ 已破茧起跑'
                : _isHolding
                    ? '蓄力中 ${(_holdController.value * 100).toInt()}%'
                    : '((  长按光斑，迈步起跑  ))';
            return Text(
              text,
              style: TypographyTokens.ctaHold(palette.accentText),
            );
          },
        ),
      ),
    );
  }
}
