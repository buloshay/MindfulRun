import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/user_settings_notifier.dart';
import '../domain/subscription_model.dart';

/// MindfulRun Plus 订阅状态控制器
class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  final Ref _ref;

  SubscriptionNotifier(this._ref, [SubscriptionState initial = const SubscriptionState()])
      : super(initial) {
    // 初始化时同步 UserSettings 中的 isPlusMember 状态
    final isSettingsPlus = _ref.read(userSettingsProvider).isPlusMember;
    if (isSettingsPlus && !state.isPlusMember) {
      state = state.copyWith(
        isPlusMember: true,
        activeTier: SubscriptionTier.annual,
      );
    }
  }

  /// 选择订阅档位
  void selectTier(SubscriptionTier tier) {
    state = state.copyWith(
      activeTier: tier,
      clearError: true,
      clearSuccess: true,
    );
  }

  /// 开启 7 天免费试用 (针对年度计划或带试用期的档位)
  Future<bool> startFreeTrial({
    SubscriptionTier tier = SubscriptionTier.annual,
    String? source,
  }) async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
      source: source,
    );

    // 模拟应用商店凭证校验与订阅交易
    await Future.delayed(const Duration(milliseconds: 350));

    final now = DateTime.now();
    final trialDays = tier.trialDays > 0 ? tier.trialDays : 7;
    final trialEnd = now.add(Duration(days: trialDays));

    state = state.copyWith(
      isProcessing: false,
      isPlusMember: true,
      activeTier: tier,
      isTrial: true,
      trialStartDate: now,
      trialEndDate: trialEnd,
      successMessage: '✨ 已成功开启 7 天免费试用，尽情探索全部大师音景！',
    );

    // 同步到全局用户设置状态
    _ref.read(userSettingsProvider.notifier).setIsPlusMember(true);
    return true;
  }

  /// 直接购买指定订阅/买断档位
  Future<bool> purchaseTier(SubscriptionTier tier, {String? source}) async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
      source: source,
    );

    await Future.delayed(const Duration(milliseconds: 350));

    final isLifetime = tier == SubscriptionTier.lifetime;
    final message = isLifetime
        ? '✨ 欢迎成为 MindfulRun Plus 终身栖息地守护者！'
        : '✨ 欢迎成为 MindfulRun Plus 伴随会员！';

    state = state.copyWith(
      isProcessing: false,
      isPlusMember: true,
      activeTier: tier,
      isTrial: false,
      successMessage: message,
    );

    // 同步到全局用户设置状态
    _ref.read(userSettingsProvider.notifier).setIsPlusMember(true);
    return true;
  }

  /// 恢复购买
  Future<bool> restorePurchases() async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );

    await Future.delayed(const Duration(milliseconds: 300));

    state = state.copyWith(
      isProcessing: false,
      isPlusMember: true,
      activeTier: SubscriptionTier.annual,
      isTrial: false,
      successMessage: '✨ 已恢复您的 MindfulRun Plus 会员权益',
    );

    _ref.read(userSettingsProvider.notifier).setIsPlusMember(true);
    return true;
  }

  /// 取消/重置会员状态 (供开发、测试与设置管理使用)
  void cancelSubscription() {
    state = const SubscriptionState(
      isPlusMember: false,
      activeTier: SubscriptionTier.annual,
      isTrial: false,
      trialStartDate: null,
      trialEndDate: null,
      isProcessing: false,
      successMessage: '已重置为免费版体验',
    );
    _ref.read(userSettingsProvider.notifier).setIsPlusMember(false);
  }

  /// 清除反馈消息
  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

/// 商业化订阅状态 Provider
final subscriptionProvider =
    StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  return SubscriptionNotifier(ref);
});
