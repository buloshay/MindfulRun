import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// 商业化订阅阶梯
enum SubscriptionTier {
  monthly(
    id: 'mindfulrun_plus_monthly',
    title: '月度漫游',
    price: 22.0,
    priceFormatted: '¥22',
    periodString: '/ 月',
    description: '\$3.99 / 月 · 随时取消',
    trialDays: 0,
    isPopular: false,
  ),
  annual(
    id: 'mindfulrun_plus_annual',
    title: '年度伴随',
    price: 128.0,
    priceFormatted: '¥128',
    periodString: '/ 年',
    description: '\$24.99 / 年 · 折合每周仅 ¥2.5',
    trialDays: 7,
    isPopular: true,
    badge: '主推 · 7天免费试用',
  ),
  lifetime(
    id: 'mindfulrun_plus_lifetime',
    title: '终身栖息地',
    price: 298.0,
    priceFormatted: '¥298',
    periodString: '买断',
    description: '\$59.99 买断 · 早期支持者限定',
    trialDays: 0,
    isPopular: false,
    badge: '一次买断',
  );

  final String id;
  final String title;
  final double price;
  final String priceFormatted;
  final String periodString;
  final String description;
  final int trialDays;
  final bool isPopular;
  final String? badge;

  const SubscriptionTier({
    required this.id,
    required this.title,
    required this.price,
    required this.priceFormatted,
    required this.periodString,
    required this.description,
    required this.trialDays,
    required this.isPopular,
    this.badge,
  });

  bool get hasFreeTrial => trialDays > 0;

  static SubscriptionTier fromId(String? id) {
    if (id == null) return SubscriptionTier.annual;
    return SubscriptionTier.values.firstWhere(
      (t) => t.id == id,
      orElse: () => SubscriptionTier.annual,
    );
  }
}

/// 7 天试用透明时间轴步骤 (Gentler Streak 风格)
class TrialTimelineStep {
  final int stepIndex;
  final String timeLabel;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isToday;

  const TrialTimelineStep({
    required this.stepIndex,
    required this.timeLabel,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isToday = false,
  });

  static List<TrialTimelineStep> defaultSteps({required String annualPrice}) {
    return [
      const TrialTimelineStep(
        stepIndex: 1,
        timeLabel: '今天',
        title: '开启 7 天免费试用',
        subtitle: '立即解锁全部 12 款大师音景与天时彩蛋 · 今日 0 元',
        icon: Icons.lock_open_rounded,
        isToday: true,
      ),
      const TrialTimelineStep(
        stepIndex: 2,
        timeLabel: '第 5 天',
        title: '温馨提醒通知',
        subtitle: '在试用到期前 2 天发送温柔推送，若不需要可随时一键关闭',
        icon: Icons.notifications_active_outlined,
      ),
      TrialTimelineStep(
        stepIndex: 3,
        timeLabel: '第 7 天',
        title: '正式开启年度伴随计划',
        subtitle: '$annualPrice / 年 (折合每周不到一杯水钱)，支持家庭共享',
        icon: Icons.auto_awesome_rounded,
      ),
    ];
  }
}

/// MindfulRun Plus 会员核心权益项目
class SubscriptionBenefit {
  final IconData icon;
  final String title;
  final String description;

  const SubscriptionBenefit({
    required this.icon,
    required this.title,
    required this.description,
  });

  static const List<SubscriptionBenefit> allBenefits = [
    SubscriptionBenefit(
      icon: Icons.nature_people_rounded,
      title: '全部 12+ 款大师自适应音景',
      description: '暮色森林、日落沙丘、静谧深海、极光雪原、京都庭院无限制畅听。',
    ),
    SubscriptionBenefit(
      icon: Icons.cloud_done_rounded,
      title: '6 枚天时彩蛋无限叠加混音',
      description: '真实雨天、日落熔金、破晓初啼声音碎片随心叠加，打造专属氛围。',
    ),
    SubscriptionBenefit(
      icon: Icons.tune_rounded,
      title: 'Stage 4 自由多轨混音台特权',
      description: '自由调控 Ambience、Pad、Pulse、Sparkles 四声部增益与立体声场。',
    ),
    SubscriptionBenefit(
      icon: Icons.auto_awesome_motion_rounded,
      title: '黑胶日签高清无损动态音画导出',
      description: '15 秒高光混音切片与高解析声波年轮日签无水印导出，定格心流瞬间。',
    ),
    SubscriptionBenefit(
      icon: Icons.widgets_rounded,
      title: '桌面与锁屏全尺寸情境小组件',
      description: '晚霞倒计时、弹性周节律水滴环与天气微风问候实时同步呈现。',
    ),
  ];
}

/// 商业化订阅状态模型
class SubscriptionState {
  final bool isPlusMember;
  final SubscriptionTier activeTier;
  final bool isTrial;
  final DateTime? trialStartDate;
  final DateTime? trialEndDate;
  final bool isProcessing;
  final String? errorMessage;
  final String? successMessage;
  final String? source;
  final Map<String, ProductDetails> storeProducts;

  const SubscriptionState({
    this.isPlusMember = false,
    this.activeTier = SubscriptionTier.annual,
    this.isTrial = false,
    this.trialStartDate,
    this.trialEndDate,
    this.isProcessing = false,
    this.errorMessage,
    this.successMessage,
    this.source,
    this.storeProducts = const {},
  });

  /// 获取当前档位在应用商店的本地化定价（如 ¥128.00 / $24.99），若离线或未拉取到则平滑回退至预设价格
  String getDisplayPrice(SubscriptionTier tier) {
    final product = storeProducts[tier.id];
    if (product != null && product.price.trim().isNotEmpty) {
      return product.price;
    }
    return tier.priceFormatted;
  }

  SubscriptionState copyWith({
    bool? isPlusMember,
    SubscriptionTier? activeTier,
    bool? isTrial,
    DateTime? trialStartDate,
    DateTime? trialEndDate,
    bool? isProcessing,
    String? errorMessage,
    String? successMessage,
    String? source,
    Map<String, ProductDetails>? storeProducts,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return SubscriptionState(
      isPlusMember: isPlusMember ?? this.isPlusMember,
      activeTier: activeTier ?? this.activeTier,
      isTrial: isTrial ?? this.isTrial,
      trialStartDate: trialStartDate ?? this.trialStartDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      isProcessing: isProcessing ?? this.isProcessing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
      source: source ?? this.source,
      storeProducts: storeProducts ?? this.storeProducts,
    );
  }
}
