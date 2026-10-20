import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/palette_notifier.dart';
import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../application/subscription_notifier.dart';
import '../domain/subscription_model.dart';

/// 快速展示克制型高转化商业化订阅墙的全局便捷函数
Future<bool?> showGentlePaywallSheet(
  BuildContext context, {
  String triggerSource = 'default',
}) {
  return GentlePaywallSheet.show(context, triggerSource: triggerSource);
}

/// 克制型高转化商业化订阅墙 (Gentle Paywall Sheet)
class GentlePaywallSheet extends ConsumerStatefulWidget {
  final String triggerSource;

  const GentlePaywallSheet({
    super.key,
    this.triggerSource = 'default',
  });

  /// 静态弹出方法
  static Future<bool?> show(
    BuildContext context, {
    String triggerSource = 'default',
  }) {
    HapticsHelper.lightTap();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (ctx) => GentlePaywallSheet(triggerSource: triggerSource),
    );
  }

  @override
  ConsumerState<GentlePaywallSheet> createState() => _GentlePaywallSheetState();
}

class _GentlePaywallSheetState extends ConsumerState<GentlePaywallSheet> {
  SubscriptionTier _selectedTier = SubscriptionTier.annual;

  @override
  void initState() {
    super.initState();
    final currentSubState = ref.read(subscriptionProvider);
    _selectedTier = currentSubState.activeTier;
  }

  Future<void> _handlePrimaryAction(PaletteToken palette) async {
    HapticsHelper.chargePulse();
    final notifier = ref.read(subscriptionProvider.notifier);

    bool success = false;
    if (_selectedTier.hasFreeTrial) {
      success = await notifier.startFreeTrial(
        tier: _selectedTier,
        source: widget.triggerSource,
      );
    } else {
      success = await notifier.purchaseTier(
        _selectedTier,
        source: widget.triggerSource,
      );
    }

    if (!mounted) return;

    if (success) {
      HapticsHelper.lightTap();
      final message = _selectedTier.hasFreeTrial
          ? '✨ 7 天免费试用已开启，尽情探索全部音景与天时彩蛋'
          : '✨ 欢迎成为 MindfulRun Plus 会员！';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: palette.baseColor,
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleRestorePurchases(PaletteToken palette) async {
    HapticsHelper.lightTap();
    final notifier = ref.read(subscriptionProvider.notifier);
    final restored = await notifier.restorePurchases();

    if (!mounted) return;

    if (restored) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✨ 已成功恢复 MindfulRun Plus 会员权益'),
          backgroundColor: palette.baseColor,
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(paletteProvider).active;
    final subState = ref.watch(subscriptionProvider);
    final mediaQuery = MediaQuery.of(context);
    final maxSheetHeight = mediaQuery.size.height * 0.92;

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      decoration: BoxDecoration(
        color: palette.isDark
            ? const Color(0xFF131A26)
            : const Color(0xFFF9F7F4),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: palette.accentText.withOpacity(0.12),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 40,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶部拖拽手柄与关闭按钮
          _buildTopBar(palette),

          // 可滚动核心内容区域
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
              children: [
                // 1. 顶部 Header (金色徽章 + 诗意标题 + 导语)
                _buildHeader(palette),

                const SizedBox(height: 22),

                // 2. 核心亮点：零套路 7 天免费试用透明时间轴 (Gentler Streak 风格)
                _buildTrialTimelineSection(palette, subState),

                const SizedBox(height: 24),

                // 3. 核心权益卡片 (5 大专属特权)
                _buildBenefitsSection(palette),

                const SizedBox(height: 24),

                // 4. 三档价格锚点选择卡片 (月/年/终身)
                _buildPricingTiersSection(palette, subState),

                if (subState.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            subState.errorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // 5. 核心 CTA 按钮 (动态试用文案)
                _buildPrimaryCtaButton(palette, subState),

                const SizedBox(height: 16),

                // 6. 信任基石承诺与法律链接
                _buildTrustFootnotes(palette),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部操作栏 (拖拽药丸 + 关闭按钮)
  Widget _buildTopBar(PaletteToken palette) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4, left: 20, right: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 38,
            height: 4.5,
            decoration: BoxDecoration(
              color: palette.accentText.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              key: const ValueKey('gentle_paywall_close_button'),
              icon: Icon(
                Icons.close_rounded,
                color: palette.accentText.withOpacity(0.6),
                size: 22,
              ),
              onPressed: () {
                HapticsHelper.lightTap();
                Navigator.of(context).pop(false);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部标题与导语
  Widget _buildHeader(PaletteToken palette) {
    return Column(
      children: [
        // 金色微光会员徽章
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFFE9C46A).withOpacity(0.22),
                palette.orbPrimary.withOpacity(0.22),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFE9C46A).withOpacity(0.6),
              width: 0.9,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 13,
                color: Color(0xFFE9C46A),
              ),
              const SizedBox(width: 6),
              Text(
                'MINDFULRUN PLUS',
                style: TextStyle(
                  fontFamily: 'Serif',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: palette.isDark
                      ? const Color(0xFFF4D06F)
                      : const Color(0xFF9E6B00),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 主标题
        Text(
          '让声音世界，随你的步伐而丰沛',
          textAlign: TextAlign.center,
          style: TypographyTokens.greetingTitle(palette.accentText).copyWith(
            fontSize: 22,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 6),

        // 副标题
        Text(
          '开启 7 天透明免费试用 · 随心探索全部大师音景与天时彩蛋',
          textAlign: TextAlign.center,
          style: TypographyTokens.ambientStatus(
            palette.accentText.withOpacity(0.72),
          ),
        ),
      ],
    );
  }

  /// 零套路 7 天免费试用透明时间轴 (Gentler Streak 风格)
  Widget _buildTrialTimelineSection(PaletteToken palette, SubscriptionState subState) {
    final steps = TrialTimelineStep.defaultSteps(
      annualPrice: subState.getDisplayPrice(SubscriptionTier.annual),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.045)
            : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.orbPrimary.withOpacity(0.3),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: Color(0xFFE9C46A),
              ),
              const SizedBox(width: 6),
              Text(
                '7 天试用透明时间轴 · 零套路随时取消',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accentText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 步骤节点列表
          Column(
            children: List.generate(steps.length, (index) {
              final step = steps[index];
              final isLast = index == steps.length - 1;

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 左侧图标与连接线
                    Column(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: step.isToday
                                ? const Color(0xFFE9C46A).withOpacity(0.25)
                                : palette.accentText.withOpacity(0.08),
                            border: Border.all(
                              color: step.isToday
                                  ? const Color(0xFFE9C46A)
                                  : palette.accentText.withOpacity(0.25),
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              step.icon,
                              size: 14,
                              color: step.isToday
                                  ? const Color(0xFFE9C46A)
                                  : palette.accentText.withOpacity(0.7),
                            ),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 1.5,
                              color: palette.accentText.withOpacity(0.18),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),

                    // 右侧说明文案
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: step.isToday
                                        ? const Color(0xFFE9C46A)
                                            .withOpacity(0.2)
                                        : palette.accentText.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    step.timeLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: step.isToday
                                          ? const Color(0xFFE9C46A)
                                          : palette.accentText.withOpacity(0.65),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    step.title,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: palette.accentText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              step.subtitle,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: palette.accentText.withOpacity(0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// 核心会员权益一览
  Widget _buildBenefitsSection(PaletteToken palette) {
    const benefits = SubscriptionBenefit.allBenefits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'PLUS 专属声音特权',
            style: TypographyTokens.navLabel(palette.accentText.withOpacity(0.6)),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.isDark
                ? Colors.white.withOpacity(0.035)
                : Colors.black.withOpacity(0.025),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.accentText.withOpacity(0.08),
            ),
          ),
          child: Column(
            children: List.generate(benefits.length, (index) {
              final b = benefits[index];
              final isLast = index == benefits.length - 1;

              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      b.icon,
                      size: 18,
                      color: palette.orbPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.accentText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.description,
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.accentText.withOpacity(0.6),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  /// 三档定价锚点选择 (月/年/终身)
  Widget _buildPricingTiersSection(PaletteToken palette, SubscriptionState subState) {
    const tiers = SubscriptionTier.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            '选择适合你的探索节奏',
            style: TypographyTokens.navLabel(palette.accentText.withOpacity(0.6)),
          ),
        ),
        Row(
          children: tiers.map((tier) {
            final isSelected = _selectedTier == tier;
            final isAnnual = tier == SubscriptionTier.annual;

            return Expanded(
              child: GestureDetector(
                key: ValueKey('paywall_tier_${tier.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticsHelper.lightTap();
                  setState(() => _selectedTier = tier);
                  ref.read(subscriptionProvider.notifier).selectTier(tier);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (palette.isDark
                            ? const Color(0xFFE9C46A).withOpacity(0.16)
                            : const Color(0xFFE9C46A).withOpacity(0.22))
                        : (palette.isDark
                            ? Colors.white.withOpacity(0.04)
                            : Colors.black.withOpacity(0.025)),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFE9C46A)
                          : palette.accentText.withOpacity(0.12),
                      width: isSelected ? 1.6 : 0.8,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFFE9C46A).withOpacity(0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      // 顶部推荐药丸标签
                      if (tier.badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9C46A),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isAnnual ? '7天试用' : '一次买断',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF261E05),
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 17),

                      // 标题
                      Text(
                        tier.title,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: palette.accentText,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // 价格
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: subState.getDisplayPrice(tier),
                              style: TextStyle(
                                fontFamily: 'Serif',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? const Color(0xFFE9C46A)
                                    : palette.accentText,
                              ),
                            ),
                            TextSpan(
                              text: ' ${tier.periodString}',
                              style: TextStyle(
                                fontSize: 10,
                                color: palette.accentText.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),

                      // 折合每周/副文案
                      Text(
                        isAnnual
                            ? '每周仅 ¥2.5'
                            : (tier == SubscriptionTier.monthly
                                ? '灵活探索'
                                : '永久陪伴'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: palette.accentText.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// 核心 CTA 操作按钮
  Widget _buildPrimaryCtaButton(PaletteToken palette, SubscriptionState subState) {
    String buttonText;
    final displayPrice = subState.getDisplayPrice(_selectedTier);
    if (_selectedTier.hasFreeTrial) {
      buttonText = '✨ 开启 7 天免费试用 (¥0)';
    } else if (_selectedTier == SubscriptionTier.monthly) {
      buttonText = '以 $displayPrice/月 开启探索';
    } else {
      buttonText = '$displayPrice 立即买断终身栖息地';
    }

    final isProcessing = subState.isProcessing;

    return GestureDetector(
      key: const ValueKey('gentle_paywall_cta_button'),
      behavior: HitTestBehavior.opaque,
      onTap: isProcessing ? null : () => _handlePrimaryAction(palette),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFE9C46A),
              Color(0xFFF4A261),
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE9C46A).withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: isProcessing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF261E05)),
                  ),
                )
              : Text(
                  buttonText,
                  style: const TextStyle(
                    fontFamily: 'Serif',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Color(0xFF261E05),
                  ),
                ),
        ),
      ),
    );
  }

  /// 信任背书与协议链接
  Widget _buildTrustFootnotes(PaletteToken palette) {
    return Column(
      children: [
        // 三大承诺
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildTrustBadge('✓ App Store 随时取消', palette),
            const SizedBox(width: 10),
            _buildTrustBadge('✓ 扣费前温馨提醒', palette),
            const SizedBox(width: 10),
            _buildTrustBadge('✓ 支持家庭共享', palette),
          ],
        ),
        const SizedBox(height: 10),

        // 恢复购买与协议
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              key: const ValueKey('paywall_restore_button'),
              onTap: () => _handleRestorePurchases(palette),
              child: Text(
                '恢复购买',
                style: TextStyle(
                  fontSize: 11.5,
                  decoration: TextDecoration.underline,
                  color: palette.accentText.withOpacity(0.6),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '•',
                style: TextStyle(
                  color: palette.accentText.withOpacity(0.3),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticsHelper.lightTap();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('MindfulRun 订阅条款：随时可在 Apple ID 设置中管理并取消')),
                );
              },
              child: Text(
                '使用条款',
                style: TextStyle(
                  fontSize: 11.5,
                  color: palette.accentText.withOpacity(0.6),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '•',
                style: TextStyle(
                  color: palette.accentText.withOpacity(0.3),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticsHelper.lightTap();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('MindfulRun 隐私承诺：零广告追踪，轨迹仅离线保存在本地设备')),
                );
              },
              child: Text(
                '隐私政策',
                style: TextStyle(
                  fontSize: 11.5,
                  color: palette.accentText.withOpacity(0.6),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTrustBadge(String text, PaletteToken palette) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        color: palette.accentText.withOpacity(0.55),
      ),
    );
  }
}
