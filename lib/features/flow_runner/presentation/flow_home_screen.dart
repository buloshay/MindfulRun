import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/palette_notifier.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../../core/utils/weather_time_context.dart';
import '../../audio_engine/domain/audio_stem_targets.dart';
import '../../trajectory/domain/gps_point.dart';
import '../application/flow_session_notifier.dart';
import '../domain/run_session_state.dart';
import 'frequency_card_sheet.dart';
import 'in_run_blind_canvas.dart';
import 'shader_orb_painter.dart';

/// Tab 1: 当下 (Flow) —— 5 态状态机主容器
class FlowHomeScreen extends ConsumerStatefulWidget {
  const FlowHomeScreen({super.key});

  @override
  ConsumerState<FlowHomeScreen> createState() => _FlowHomeScreenState();
}

class _FlowHomeScreenState extends ConsumerState<FlowHomeScreen>
    with TickerProviderStateMixin {
  // 长按起跑 1.2 秒控制器
  late final AnimationController _holdController;

  // 待机呼吸球体点触脉冲衰减
  double _tapPulseIntensity = 0.0;
  Timer? _tapPulseDecayTimer;

  // 开发者模拟器折叠与可见状态 (5击版本号切换)
  bool _isSimulatorExpanded = false;
  bool _isSimulatorVisible = true;
  int _titleTapCount = 0;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _onLaunchHoldCompleted();
        }
      });
  }

  @override
  void dispose() {
    _tapPulseDecayTimer?.cancel();
    _holdController.dispose();
    super.dispose();
  }

  void _onOrbTap() {
    HapticsHelper.lightTap();
    setState(() {
      _tapPulseIntensity = 0.35;
    });
    _tapPulseDecayTimer?.cancel();
    _tapPulseDecayTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (_tapPulseIntensity > 0.02) {
        setState(() {
          _tapPulseIntensity -= 0.03;
        });
      } else {
        setState(() {
          _tapPulseIntensity = 0.0;
        });
        timer.cancel();
      }
    });
  }

  void _startHolding() {
    final step = ref.read(flowSessionProvider).step;
    if (step != FlowStep.idle) return;

    HapticsHelper.chargePulse();
    _holdController.forward(from: 0.0);
  }

  void _cancelHolding() {
    if (_holdController.isAnimating || _holdController.value > 0) {
      if (_holdController.value < 1.0) {
        _holdController.reverse();
      }
    }
  }

  void _onLaunchHoldCompleted() {
    _holdController.reset();
    ref.read(flowSessionProvider.notifier).startLaunching();
  }

  @override
  Widget build(BuildContext context) {
    final paletteState = ref.watch(paletteProvider);
    final palette = paletteState.active;
    final sessionState = ref.watch(flowSessionProvider);

    return Stack(
      children: [
        // 核心 5 态状态切换渲染
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: _buildStateView(sessionState, palette, paletteState),
        ),

        // 可折叠悬浮“开发者步频模拟器 (0~185 SPM)”
        _buildDeveloperSimulatorDrawer(sessionState, palette),
      ],
    );
  }

  /// 依据 5 态渲染对应视图
  Widget _buildStateView(
    FlowSessionState sessionState,
    PaletteToken palette,
    PaletteState paletteState,
  ) {
    switch (sessionState.step) {
      case FlowStep.idle:
        return _buildIdleView(sessionState, palette, paletteState);

      case FlowStep.launching:
        return _buildLaunchingTransitionView(sessionState, palette);

      case FlowStep.inRunFlow:
        return InRunBlindCanvas(
          key: const ValueKey('in_run_canvas'),
          palette: palette,
        );

      case FlowStep.checkOut:
      case FlowStep.frequencyCard:
        return FrequencyCardSheet(
          key: const ValueKey('frequency_card_sheet'),
          palette: palette,
        );
    }
  }

  /// S1: 待机态 (Idle / Check-in)
  Widget _buildIdleView(
    FlowSessionState sessionState,
    PaletteToken palette,
    PaletteState paletteState,
  ) {
    return Stack(
      key: const ValueKey('idle_view'),
      children: [
        // 1. 底图流体呼吸着色器
        Positioned.fill(
          child: ShaderOrbWidget(
            palette: palette,
            intensity: 0.15 + _tapPulseIntensity,
          ),
        ),

        // 2. 待机排版层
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
                        // 2.1 顶部环境栏与调色板体验选择器
                        _buildTopAmbientBar(palette, paletteState),

                        const SizedBox(height: 10),

                        // 2.2 动态情境问候语 (Serif 衬线体)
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

                        const SizedBox(height: 10),

                        // 戴上耳机直觉化动效引导卡
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: palette.accentText.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: palette.accentText.withOpacity(0.12),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '🎧 戴上耳机 · 步频将驱动声学生长',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                              color: palette.accentText.withOpacity(0.85),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // 2.4 当前音景与演化进度指示
                        Text(
                          '《 ${sessionState.currentTheme.title} · 第 3 阶 》',
                          style: TypographyTokens.soundscapeTitle(palette.accentText),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '◦ ◦ ● ◦  (差 1 次出门解锁远方鲸鸣)',
                          style: TypographyTokens.progressionCaption(palette.accentText),
                        ),

                        const Spacer(),

                        // 2.5 情绪签到胶囊单选
                        _buildEmotionCapsules(sessionState, palette),

                        const SizedBox(height: 14),

                        // 2.6 目标时长选择器
                        _buildDurationSelector(sessionState, palette),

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

  /// S2: 破茧起跑过渡态 (Launching Transition 1.5s)
  Widget _buildLaunchingTransitionView(
    FlowSessionState sessionState,
    PaletteToken palette,
  ) {
    return Stack(
      key: const ValueKey('launching_view'),
      fit: StackFit.expand,
      children: [
        // 光斑向四周全屏膨胀
        ShaderOrbWidget(
          palette: palette,
          intensity: 0.65,
        ),
        SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.orbSecondary.withOpacity(0.8),
                      width: 2.0,
                    ),
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(palette.orbSecondary),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '✨ 正在展开声学画布...',
                  style: TypographyTokens.greetingTitle(palette.accentText).copyWith(
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '《${sessionState.currentTheme.title}》 4 轨伴跑引擎已接入',
                  style: TypographyTokens.ambientStatus(palette.accentText).copyWith(
                    fontSize: 13,
                    color: palette.accentText.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 顶部极简环境栏与色板快速切换抽屉
  Widget _buildTopAmbientBar(PaletteToken palette, PaletteState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: GestureDetector(
                    onTap: () {
                      _titleTapCount++;
                      if (_titleTapCount >= 5) {
                        _titleTapCount = 0;
                        HapticsHelper.lightTap();
                        setState(() {
                          _isSimulatorVisible = !_isSimulatorVisible;
                        });
                      }
                    },
                    child: Text(
                      WeatherTimeContext.getStatusLine(palette),
                      style: TypographyTokens.ambientStatus(palette.accentText),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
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
          ),
          const SizedBox(width: 8),
          _buildPalettePickerButton(palette, state),
        ],
      ),
    );
  }

  /// 5 套色板体验选择器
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
                // 蓄力向心水波纹与进度环
                if (progress > 0.0) ...[
                  Transform.scale(
                    scale: 1.0 + (1.0 - progress) * 0.25,
                    child: Container(
                      width: 178,
                      height: 178,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: palette.orbPrimary.withOpacity((0.25 + 0.5 * progress).clamp(0.0, 1.0)),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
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
                ],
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
  Widget _buildEmotionCapsules(FlowSessionState state, PaletteToken palette) {
    return Column(
      children: [
        Text(
          '此刻感觉如何？',
          style: TypographyTokens.sectionHeader(palette.accentText),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: FlowSessionState.preMoods.map((mood) {
            final isSelected = state.selectedPreMood == mood;
            return GestureDetector(
              onTap: () {
                ref.read(flowSessionProvider.notifier).selectPreMood(mood);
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
                  '${mood.emoji} ${mood.label}',
                  style: TypographyTokens.pillLabel(palette.accentText, isSelected: isSelected),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// 目标时长选择器
  Widget _buildDurationSelector(FlowSessionState state, PaletteToken palette) {
    final now = DateTime.now();
    final isLateNight = (now.hour == 22 && now.minute >= 30) || now.hour >= 23 || now.hour < 5;
    final isRain = palette.id == 'rain';
    final showIndoorBreathing = isRain || isLateNight;

    final durations = [
      if (showIndoorBreathing) (3, '🍃 窗边呼吸 3 min'),
      (10, '10 min'),
      (15, '15 min'),
      (0, '自由跑'),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '目标时长：',
          style: TypographyTokens.sectionHeader(palette.accentText),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accentText.withOpacity(0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: palette.accentText.withOpacity(0.1),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: durations.map((d) {
                  final isSelected = d.$1 == 0
                      ? state.targetDurationMinutes == null
                      : state.targetDurationMinutes == d.$1;

                return GestureDetector(
                  onTap: () {
                    ref.read(flowSessionProvider.notifier).selectDuration(d.$1);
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
                      d.$2,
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
              }).toList(),
              ),
            ),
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
      child: AnimatedBuilder(
        animation: _holdController,
        builder: (context, child) {
          final progress = _holdController.value;
          final isHolding = progress > 0.0;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            decoration: BoxDecoration(
              color: isHolding
                  ? palette.orbPrimary.withOpacity(0.3)
                  : palette.accentText.withOpacity(0.07),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: isHolding
                    ? palette.orbPrimary
                    : palette.accentText.withOpacity(0.18),
                width: 1.0,
              ),
            ),
            child: Text(
              isHolding
                  ? '蓄力中 ${(progress * 100).toInt()}%'
                  : '((  长按光斑，迈步起跑  ))',
              style: TypographyTokens.ctaHold(palette.accentText),
            ),
          );
        },
      ),
    );
  }

  /// 悬浮开发者步频模拟器 (可折叠抽屉，支持5击标题隐藏/显示)
  Widget _buildDeveloperSimulatorDrawer(FlowSessionState state, PaletteToken palette) {
    if (!_isSimulatorVisible) {
      return const SizedBox.shrink();
    }
    return Positioned(
      right: 16,
      top: 50,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
        clipBehavior: Clip.hardEdge,
        width: _isSimulatorExpanded ? 280 : 110,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: palette.isDark
              ? const Color(0xFF101622).withOpacity(0.92)
              : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: palette.accentText.withOpacity(0.18),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: _isSimulatorExpanded
            ? _buildSimulatorExpandedContent(state, palette)
            : _buildSimulatorCollapsedButton(state, palette),
      ),
    );
  }

  Widget _buildSimulatorCollapsedButton(FlowSessionState state, PaletteToken palette) {
    return GestureDetector(
      onTap: () {
        HapticsHelper.lightTap();
        setState(() {
          _isSimulatorExpanded = true;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.tune_rounded,
            size: 15,
            color: state.isSimulatorEnabled ? palette.orbPrimary : palette.accentText,
          ),
          const SizedBox(width: 4),
          Text(
            state.isSimulatorEnabled
                ? '${state.simulatedSpm.round()} SPM'
                : '步频模拟',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: state.isSimulatorEnabled ? palette.orbPrimary : palette.accentText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulatorExpandedContent(FlowSessionState state, PaletteToken palette) {
    final presets = [
      (0.0, '静止 0'),
      (95.0, '漫步 95'),
      (135.0, '心流 135'),
      (165.0, '轻快 165'),
    ];

    final motionLabel = switch (state.motionState) {
      MotionState.still => '静止 (STILL)',
      MotionState.stroll => '漫步 (STROLL)',
      MotionState.flowJog => '心流 (FLOW)',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: SizedBox(
        width: 258,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头部与开关
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.tune_rounded, size: 16, color: palette.orbPrimary),
                  const SizedBox(width: 6),
                  Text(
                    '步频模拟器',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.accentText,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  // 开启/关闭开关
                  Switch(
                    value: state.isSimulatorEnabled,
                    onChanged: (_) {
                      ref.read(flowSessionProvider.notifier).toggleSimulator();
                    },
                    activeColor: palette.orbPrimary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticsHelper.lightTap();
                      setState(() {
                        _isSimulatorExpanded = false;
                      });
                    },
                    child: Icon(Icons.close_rounded, size: 16, color: palette.accentText),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 6),

          // 步频滑块数值显示
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '模拟步频: ${state.simulatedSpm.round()} SPM',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: palette.accentText,
                ),
              ),
              Text(
                '滤波: ${state.smoothedSpm.round()}',
                style: TextStyle(
                  fontSize: 11,
                  color: palette.accentText.withOpacity(0.6),
                ),
              ),
            ],
          ),

          // 步频滑块 (0 ~ 185 SPM)
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: state.simulatedSpm,
              min: 0.0,
              max: 185.0,
              activeColor: palette.orbPrimary,
              inactiveColor: palette.accentText.withOpacity(0.15),
              onChanged: (val) {
                ref.read(flowSessionProvider.notifier).setSimulatedSpm(val);
              },
            ),
          ),

          // 快速预设按钮
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: presets.map((p) {
              return GestureDetector(
                onTap: () {
                  ref.read(flowSessionProvider.notifier).setSimulatedSpm(p.$1);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.accentText.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    p.$2,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: palette.accentText,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          if (state.step == FlowStep.inRunFlow) ...[
            const SizedBox(height: 10),

            // 模拟心率数值显示
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  state.simulatedHeartRateBpm != null
                      ? '模拟心率: ${state.simulatedHeartRateBpm} BPM'
                      : '模拟心率: 未接入',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: state.isHeartRateAlert
                        ? const Color(0xFFE57373)
                        : palette.accentText,
                  ),
                ),
                if (state.isHeartRateAlert)
                  const Text(
                    '⚠️ 降速保护中',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE57373),
                    ),
                  ),
              ],
            ),

            // 模拟心率滑块 (60 ~ 200 BPM)
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: (state.simulatedHeartRateBpm ?? 120).toDouble().clamp(60.0, 200.0),
                min: 60.0,
                max: 200.0,
                activeColor: state.isHeartRateAlert
                    ? const Color(0xFFE57373)
                    : palette.orbPrimary,
                inactiveColor: palette.accentText.withOpacity(0.15),
                onChanged: (val) {
                  ref.read(flowSessionProvider.notifier).setSimulatedHeartRate(val.round());
                },
              ),
            ),

            // 心率快捷档位预设
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                (120, '常态 120'),
                (155, '热身 155'),
                (172, '超标 172 ⚠️'),
                (null, '重置'),
              ].map((p) {
                final isOverload = p.$1 != null && p.$1! > 165;
                return GestureDetector(
                  onTap: () {
                    ref.read(flowSessionProvider.notifier).setSimulatedHeartRate(p.$1);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: isOverload
                          ? const Color(0xFFE57373).withOpacity(0.2)
                          : palette.accentText.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      p.$2,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isOverload
                            ? const Color(0xFFE57373)
                            : palette.accentText,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 10),

          // 模拟 GPS 轨迹预设 (一键注入优美的心流闭环慢跑轨迹)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '模拟 GPS 轨迹: ${state.hasGpsRoute ? '已载入 (${state.simplifiedGpsPoints.length} 点)' : '无'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: palette.accentText,
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticsHelper.lightTap();
                  if (state.hasGpsRoute) {
                    ref
                        .read(flowSessionProvider.notifier)
                        .setSimulatedGpsRoute([]);
                  } else {
                    final now = DateTime.now();
                    const baseLat = 31.2304;
                    const baseLon = 121.4737;
                    final samplePoints = [
                      GpsPoint(
                        latitude: baseLat,
                        longitude: baseLon,
                        timestamp: now,
                      ),
                      GpsPoint(
                        latitude: baseLat + 0.0018,
                        longitude: baseLon + 0.0012,
                        timestamp: now.add(const Duration(minutes: 2)),
                      ),
                      GpsPoint(
                        latitude: baseLat + 0.0035,
                        longitude: baseLon + 0.0008,
                        timestamp: now.add(const Duration(minutes: 5)),
                      ),
                      GpsPoint(
                        latitude: baseLat + 0.0042,
                        longitude: baseLon - 0.0015,
                        timestamp: now.add(const Duration(minutes: 8)),
                      ),
                      GpsPoint(
                        latitude: baseLat + 0.0028,
                        longitude: baseLon - 0.0032,
                        timestamp: now.add(const Duration(minutes: 11)),
                      ),
                      GpsPoint(
                        latitude: baseLat + 0.0008,
                        longitude: baseLon - 0.0022,
                        timestamp: now.add(const Duration(minutes: 14)),
                      ),
                      GpsPoint(
                        latitude: baseLat,
                        longitude: baseLon,
                        timestamp: now.add(const Duration(minutes: 16)),
                      ),
                    ];
                    ref
                        .read(flowSessionProvider.notifier)
                        .setSimulatedGpsRoute(samplePoints);
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: state.hasGpsRoute
                        ? palette.orbPrimary.withOpacity(0.2)
                        : palette.accentText.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    state.hasGpsRoute ? '清除轨迹' : '注入心流轨迹',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: state.hasGpsRoute
                          ? palette.orbPrimary
                          : palette.accentText,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // 状态监视标签
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accentText.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '迟滞状态: $motionLabel',
              style: TextStyle(
                fontSize: 10.5,
                color: palette.accentText.withOpacity(0.75),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}
