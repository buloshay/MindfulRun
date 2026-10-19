import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/palette_notifier.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../audio_engine/application/adaptive_audio_service.dart';
import '../../audio_engine/data/soundscape_catalog.dart';
import '../../flow_runner/application/flow_session_notifier.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../settings/domain/user_settings_model.dart';

/// 首次启动的 4 步渐进式冷启动引导 (Mindful Onboarding Flow)
class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onCompleted;

  const OnboardingScreen({super.key, this.onCompleted});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  int _currentStep = 1;

  // Step 1: 情绪初衷多选
  final Set<String> _selectedIntentions = {'清空大脑杂音'};

  // Step 2: 步伐与听觉校准
  CadencePreset _selectedPreset = CadencePreset.standardJog;
  bool _isAuditionActive = false;
  Timer? _auditionTimer;

  // Step 3: 微习惯锚点契约
  int _weeklyGoal = 3;
  String _habitAnchorTime = '18:30';
  String _habitAnchorLabel = '下班日落时';

  // Step 4: 长按契约封印
  late final AnimationController _sealHoldController;
  bool _isSealed = false;

  @override
  void initState() {
    super.initState();
    _sealHoldController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _onSealCompleted();
        }
      });
  }

  @override
  void dispose() {
    _auditionTimer?.cancel();
    if (_isAuditionActive) {
      ref.read(adaptiveAudioServiceProvider).stopSession();
    }
    _sealHoldController.dispose();
    super.dispose();
  }

  void _nextStep() {
    HapticsHelper.lightTap();
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    HapticsHelper.lightTap();
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    }
  }

  String _getRecommendedThemeTitle() {
    if (_selectedIntentions.contains('缓解久坐疲惫')) {
      return '《日落沙丘》';
    } else if (_selectedIntentions.contains('找回独处边界')) {
      return '《静谧深海》';
    }
    return '《暮色森林》';
  }

  SoundscapeTheme _getRecommendedTheme() {
    if (_selectedIntentions.contains('缓解久坐疲惫')) {
      return SoundscapeTheme.goldenDune;
    } else if (_selectedIntentions.contains('找回独处边界')) {
      return SoundscapeTheme.abyssalCalm;
    }
    return SoundscapeTheme.mossMist;
  }

  void _toggleStepAudition() {
    HapticsHelper.lightTap();
    final audio = ref.read(adaptiveAudioServiceProvider);

    _auditionTimer?.cancel();
    if (_isAuditionActive) {
      setState(() => _isAuditionActive = false);
      audio.feedCadence(0.0);
    } else {
      setState(() => _isAuditionActive = true);
      audio.startSession(theme: _getRecommendedTheme());
      audio.feedCadence(_selectedPreset.enterSpm);

      // 4 秒后自动回落
      _auditionTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _isAuditionActive) {
          setState(() => _isAuditionActive = false);
          audio.feedCadence(0.0);
        }
      });
    }
  }

  void _onSealStart() {
    if (_isSealed) return;
    HapticsHelper.selection();
    _sealHoldController.forward(from: 0.0);
  }

  void _onSealEnd() {
    if (_isSealed) return;
    if (_sealHoldController.status != AnimationStatus.completed) {
      _sealHoldController.reverse();
    }
  }

  void _onSealCompleted() {
    HapticsHelper.successNotification();
    final audio = ref.read(adaptiveAudioServiceProvider);
    audio.triggerMilestoneChime();

    final recommendedTheme = _getRecommendedTheme();
    ref.read(flowSessionProvider.notifier).switchTheme(recommendedTheme);

    ref.read(userSettingsProvider.notifier).completeOnboarding(
          initialIntention: _selectedIntentions.isNotEmpty
              ? _selectedIntentions.first
              : '清空大脑杂音',
          cadencePreset: _selectedPreset,
          weeklyGoalCount: _weeklyGoal,
          habitAnchorTime: _habitAnchorTime,
          habitAnchorLabel: _habitAnchorLabel,
        );

    setState(() => _isSealed = true);
  }

  void _finishOnboarding() {
    HapticsHelper.lightTap();
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(paletteProvider).active;

    return Scaffold(
      backgroundColor: palette.baseColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // 顶部进度指示器 (Step 1~4)
              _buildTopStepIndicator(palette),

              const SizedBox(height: 20),

              // 中部根据当前步数切换
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: _buildStepContent(palette),
                ),
              ),

              const SizedBox(height: 16),

              // 底部控制按钮栏
              _buildBottomActionRow(palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopStepIndicator(PaletteToken palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 1 && !_isSealed)
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: palette.accentText.withOpacity(0.7), size: 18),
            onPressed: _prevStep,
          )
        else
          const SizedBox(width: 40),

        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (index) {
            final stepIndex = index + 1;
            final isActive = stepIndex == _currentStep;
            final isPassed = stepIndex < _currentStep || _isSealed;

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isActive ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: isPassed
                    ? palette.orbPrimary
                    : (isActive
                        ? palette.orbPrimary
                        : palette.accentText.withOpacity(0.2)),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),

        Text(
          'Step $_currentStep / 4',
          style: TypographyTokens.ambientStatus(
              palette.accentText.withOpacity(0.65)),
        ),
      ],
    );
  }

  Widget _buildStepContent(PaletteToken palette) {
    switch (_currentStep) {
      case 1:
        return _buildStep1(palette);
      case 2:
        return _buildStep2(palette);
      case 3:
        return _buildStep3(palette);
      case 4:
      default:
        return _buildStep4(palette);
    }
  }

  // --- Step 1: 情绪共鸣初衷 ---
  Widget _buildStep1(PaletteToken palette) {
    final intentions = [
      {
        'title': '清空大脑杂音',
        'desc': '卸下信息过载，在林间风声中重归专注与清明',
        'icon': '🌿',
      },
      {
        'title': '缓解久坐疲惫',
        'desc': '舒展紧绷肩颈，用温柔落日余晖唤醒身体能量',
        'icon': '🌇',
      },
      {
        'title': '找回独处边界',
        'desc': '在深海声波与海浪涨落中，留一段属于自己的空白',
        'icon': '🌊',
      },
      {
        'title': '毫无压力地动一动',
        'desc': '不看配速、不计卡路里，穿拖鞋下楼慢走也很棒',
        'icon': '👟',
      },
    ];

    return SingleChildScrollView(
      key: const ValueKey('step_1'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            '你希望出门移动的这段时间，\n为你带来什么？',
            style: TypographyTokens.greetingTitle(palette.accentText),
          ),
          const SizedBox(height: 8),
          Text(
            '选择与你此刻共鸣的初衷，为你推荐专属首发音景与初始混音比。',
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          const SizedBox(height: 20),
          ...intentions.map((item) {
            final title = item['title']!;
            final isSelected = _selectedIntentions.contains(title);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  HapticsHelper.lightTap();
                  setState(() {
                    if (isSelected) {
                      if (_selectedIntentions.length > 1) {
                        _selectedIntentions.remove(title);
                      }
                    } else {
                      _selectedIntentions.add(title);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.orbPrimary.withOpacity(palette.isDark ? 0.22 : 0.28)
                        : palette.accentText.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? palette.orbPrimary
                          : palette.accentText.withOpacity(0.1),
                      width: isSelected ? 1.4 : 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(item['icon']!, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TypographyTokens.sheetSongTitle(
                                  palette.accentText),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item['desc']!,
                              style: TypographyTokens.ambientStatus(
                                  palette.accentText),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle_rounded,
                            color: palette.orbPrimary, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: palette.accentText.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded,
                    color: palette.orbPrimary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '已为你调谐推荐首发音景 ${_getRecommendedThemeTitle()}，以自然白噪打底。',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: palette.accentText.withOpacity(0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 2: 步伐与听觉校准 ---
  Widget _buildStep2(PaletteToken palette) {
    return SingleChildScrollView(
      key: const ValueKey('step_2'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            '试着在原地踏步或晃动手机，\n听听声音如何回应你。',
            style: TypographyTokens.greetingTitle(palette.accentText),
          ),
          const SizedBox(height: 8),
          Text(
            '静止时是温柔闷声，迈开步伐时琴声清脆浮现。选择最适合你的心流基准步频。',
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          const SizedBox(height: 24),

          // 核心光斑与声学联动试听
          Center(
            child: GestureDetector(
              onTap: _toggleStepAudition,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      palette.orbPrimary
                          .withOpacity(_isAuditionActive ? 0.45 : 0.2),
                      palette.orbSecondary
                          .withOpacity(_isAuditionActive ? 0.3 : 0.08),
                      Colors.transparent,
                    ],
                  ),
                  border: Border.all(
                    color: _isAuditionActive
                        ? palette.orbPrimary
                        : palette.orbPrimary.withOpacity(0.35),
                    width: _isAuditionActive ? 2.5 : 1.2,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isAuditionActive
                            ? Icons.graphic_eq_rounded
                            : Icons.touch_app_rounded,
                        color: palette.orbPrimary,
                        size: 36,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isAuditionActive ? '律动交响中' : '点击试听',
                        style: TypographyTokens.navLabel(palette.accentText,
                            isSelected: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              _isAuditionActive ? '已点亮 Pulse 节拍轨与 Pad 泛音' : '当前处于低通闷声基底',
              style: TypographyTokens.ambientStatus(palette.accentText),
            ),
          ),
          const SizedBox(height: 24),

          // 3 档基准步频卡片
          _buildPresetOption(
            CadencePreset.walkFriendly,
            '健走友好 (105 SPM)',
            '日常散步或下楼吹风，轻松点亮全部音轨',
            palette,
          ),
          const SizedBox(height: 10),
          _buildPresetOption(
            CadencePreset.standardJog,
            '标准慢跑 (130 SPM)',
            '舒适有氧慢跑黄金节律，不喘不累 (推荐)',
            palette,
          ),
          const SizedBox(height: 10),
          _buildPresetOption(
            CadencePreset.briskRun,
            '轻快慢跑 (145 SPM)',
            '进阶活力律动，提速奔跑释放多巴胺',
            palette,
          ),
        ],
      ),
    );
  }

  Widget _buildPresetOption(
    CadencePreset preset,
    String title,
    String desc,
    PaletteToken palette,
  ) {
    final isSelected = _selectedPreset == preset;

    return GestureDetector(
      onTap: () {
        HapticsHelper.lightTap();
        setState(() => _selectedPreset = preset);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? palette.orbPrimary.withOpacity(palette.isDark ? 0.22 : 0.28)
              : palette.accentText.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? palette.orbPrimary
                : palette.accentText.withOpacity(0.1),
            width: isSelected ? 1.4 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TypographyTokens.sheetSongTitle(palette.accentText)),
                  const SizedBox(height: 2),
                  Text(desc,
                      style: TypographyTokens.ambientStatus(palette.accentText)),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  color: palette.orbPrimary, size: 20),
          ],
        ),
      ),
    );
  }

  // --- Step 3: 微习惯锚点契约 ---
  Widget _buildStep3(PaletteToken palette) {
    final anchors = [
      {
        'time': '07:00',
        'label': '晨起清醒后',
        'title': '🌅 晨起清醒后 (07:00)',
        'desc': '伴着晨曦第一缕微光，唤醒身体深呼吸',
      },
      {
        'time': '18:30',
        'label': '下班日落时',
        'title': '🌇 下班日落时 (18:30)',
        'desc': '在日落晚霞黄金时刻，卸下一天的脑力疲劳',
      },
      {
        'time': '20:30',
        'label': '晚饭散步后',
        'title': '🌙 晚饭散步后 (20:30)',
        'desc': '放下手机远离屏幕，在静谧晚风中享受独处',
      },
    ];

    return SingleChildScrollView(
      key: const ValueKey('step_3'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            '无需每天打卡。\n每周选几个你最想透口气的时刻吧。',
            style: TypographyTokens.greetingTitle(palette.accentText),
          ),
          const SizedBox(height: 8),
          Text(
            '建立有弹性、不焦虑的节律契约，达成即获能量水滴。',
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          const SizedBox(height: 24),

          Text('弹性周出门目标',
              style: TypographyTokens.navLabel(palette.accentText)),
          const SizedBox(height: 10),
          Row(
            children: [2, 3, 4].map((count) {
              final isSelected = _weeklyGoal == count;
              final label = count == 3 ? '$count 次 (推荐)' : '$count 次';

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () {
                      HapticsHelper.lightTap();
                      setState(() => _weeklyGoal = count);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.orbPrimary
                                .withOpacity(palette.isDark ? 0.25 : 0.3)
                            : palette.accentText.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? palette.orbPrimary
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected
                                ? palette.accentText
                                : palette.accentText.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 26),

          Text('生活锚点时段 (Habit Anchor)',
              style: TypographyTokens.navLabel(palette.accentText)),
          const SizedBox(height: 10),

          ...anchors.map((item) {
            final isSelected = _habitAnchorTime == item['time'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () {
                  HapticsHelper.lightTap();
                  setState(() {
                    _habitAnchorTime = item['time']!;
                    _habitAnchorLabel = item['label']!;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.orbPrimary
                            .withOpacity(palette.isDark ? 0.22 : 0.28)
                        : palette.accentText.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? palette.orbPrimary
                          : palette.accentText.withOpacity(0.09),
                      width: isSelected ? 1.4 : 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title']!,
                              style: TypographyTokens.sheetSongTitle(
                                  palette.accentText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item['desc']!,
                              style: TypographyTokens.ambientStatus(
                                  palette.accentText),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle_rounded,
                            color: palette.orbPrimary, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- Step 4: 长按契约封印 ---
  Widget _buildStep4(PaletteToken palette) {
    return SingleChildScrollView(
      key: const ValueKey('step_4'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          Text(
            '哪怕只出门慢走 8 分钟，\n你的音景也会生长。',
            textAlign: TextAlign.center,
            style: TypographyTokens.greetingTitle(palette.accentText),
          ),
          const SizedBox(height: 10),
          Text(
            _isSealed
                ? '✨ 第一枚初心种子已落入印记馆！契约正式封印'
                : '长按屏幕中心光斑 1.5 秒，封印你的第一枚初心种子',
            textAlign: TextAlign.center,
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          const SizedBox(height: 36),

          // 核心光斑长按手势区域
          GestureDetector(
            key: const ValueKey('onboarding_seal_gesture'),
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (_) => _onSealStart(),
            onLongPressEnd: (_) => _onSealEnd(),
            child: AnimatedBuilder(
              animation: _sealHoldController,
              builder: (context, child) {
                final progress = _sealHoldController.value;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // 环形长按进度绘制
                    CustomPaint(
                      size: const Size(180, 180),
                      painter: _SealProgressPainter(
                        progress: progress,
                        isSealed: _isSealed,
                        primaryColor: palette.orbPrimary,
                        accentColor: const Color(0xFFE9C46A),
                      ),
                    ),

                    // 中心呼吸发光光斑
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            (_isSealed
                                    ? const Color(0xFFE9C46A)
                                    : palette.orbPrimary)
                                .withOpacity(0.5 + progress * 0.4),
                            palette.orbSecondary.withOpacity(0.2),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isSealed
                                  ? Icons.spa_rounded
                                  : Icons.fingerprint_rounded,
                              size: 42,
                              color: _isSealed
                                  ? const Color(0xFFE9C46A)
                                  : palette.accentText,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isSealed
                                  ? '初心已封印'
                                  : (progress > 0
                                      ? '凝结中 ${(progress * 100).toInt()}%'
                                      : '长按封印'),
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
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 36),

          // 初心种子契约概览卡片
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.accentText.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: palette.accentText.withOpacity(0.1),
                width: 0.8,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('初心意图',
                        style: TypographyTokens.ambientStatus(palette.accentText)),
                    Text(
                      _selectedIntentions.join(' · '),
                      style: TypographyTokens.sheetSongTitle(palette.accentText),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('基准心流步频',
                        style: TypographyTokens.ambientStatus(palette.accentText)),
                    Text(
                      _selectedPreset.label,
                      style: TypographyTokens.sheetSongTitle(palette.accentText),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('每周陪伴契约',
                        style: TypographyTokens.ambientStatus(palette.accentText)),
                    Text(
                      '每周 $_weeklyGoal 次 · $_habitAnchorLabel',
                      style: TypographyTokens.sheetSongTitle(palette.accentText),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionRow(PaletteToken palette) {
    if (_currentStep < 4) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _nextStep,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: palette.orbPrimary,
            foregroundColor: palette.baseColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '下一步',
                style: TypographyTokens.navLabel(palette.baseColor,
                    isSelected: true),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded, size: 18, color: palette.baseColor),
            ],
          ),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isSealed ? _finishOnboarding : null,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor:
                _isSealed ? palette.orbPrimary : palette.accentText.withOpacity(0.15),
            foregroundColor: palette.baseColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: Text(
            _isSealed ? '开启当下心流之旅' : '请先长按上方光斑封印契约',
            style: TypographyTokens.navLabel(
              _isSealed
                  ? palette.baseColor
                  : palette.accentText.withOpacity(0.4),
              isSelected: true,
            ),
          ),
        ),
      );
    }
  }
}

/// Step 4 长按封印进度环 CustomPainter
class _SealProgressPainter extends CustomPainter {
  final double progress;
  final bool isSealed;
  final Color primaryColor;
  final Color accentColor;

  _SealProgressPainter({
    required this.progress,
    required this.isSealed,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // 底环
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = primaryColor.withOpacity(0.25);
    canvas.drawCircle(center, radius, bgPaint);

    // 进度弧线
    if (progress > 0.0 || isSealed) {
      final sweepAngle = isSealed ? 2 * math.pi : 2 * math.pi * progress;
      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSealed ? 3.5 : 3.0
        ..strokeCap = StrokeCap.round
        ..color = isSealed ? accentColor : primaryColor;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SealProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isSealed != isSealed;
  }
}
