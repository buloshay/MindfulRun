import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings/application/user_settings_notifier.dart';
import '../domain/subscription_model.dart';
import 'in_app_purchase_delegate.dart';

/// MindfulRun Plus 订阅状态控制器 (对接 StoreKit 2 / Google Play 真实交易流)
class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  final Ref _ref;
  final InAppPurchaseDelegate _delegate;
  SharedPreferences? _prefs;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  Completer<void>? _purchaseCompleter;
  bool _isPendingTrial = false;

  // SharedPreferences 持久化键名
  static const String keyIsPlusMember = 'iap_is_plus_member';
  static const String keyActiveTierId = 'iap_active_tier_id';
  static const String keyIsTrial = 'iap_is_trial';
  static const String keyTrialStartIso = 'iap_trial_start_iso';
  static const String keyTrialEndIso = 'iap_trial_end_iso';

  SubscriptionNotifier(
    this._ref, {
    InAppPurchaseDelegate? delegate,
    SharedPreferences? prefs,
    SubscriptionState initial = const SubscriptionState(),
  })  : _delegate = delegate ?? DefaultInAppPurchaseDelegate(),
        _prefs = prefs,
        super(initial) {
    _initialize();
  }

  void _initialize() {
    // 1. 同步 UserSettings 中的既有 isPlusMember 状态
    final isSettingsPlus = _ref.read(userSettingsProvider).isPlusMember;
    if (isSettingsPlus && !state.isPlusMember) {
      state = state.copyWith(
        isPlusMember: true,
        activeTier: SubscriptionTier.annual,
      );
    }

    // 2. 监听真实购买交易流
    _purchaseSub = _delegate.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (e) {
        state = state.copyWith(
          isProcessing: false,
          errorMessage: '内购服务监听异常: $e',
        );
      },
    );

    // 3. 异步加载持久化状态并拉取应用商店本地化商品信息
    restorePersistedState();
    queryStoreProducts();
  }

  /// 恢复持久化的会员与试用凭据
  Future<void> restorePersistedState() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      final isPlus = prefs.getBool(keyIsPlusMember) ?? false;
      if (isPlus) {
        final tierId = prefs.getString(keyActiveTierId);
        final tier = SubscriptionTier.fromId(tierId);
        final isTrial = prefs.getBool(keyIsTrial) ?? false;
        final startStr = prefs.getString(keyTrialStartIso);
        final endStr = prefs.getString(keyTrialEndIso);
        final trialStart = startStr != null ? DateTime.tryParse(startStr) : null;
        final trialEnd = endStr != null ? DateTime.tryParse(endStr) : null;

        state = state.copyWith(
          isPlusMember: true,
          activeTier: tier,
          isTrial: isTrial,
          trialStartDate: trialStart,
          trialEndDate: trialEnd,
        );
        _ref.read(userSettingsProvider.notifier).setIsPlusMember(true);
      }
    } catch (_) {}
  }

  /// 持久化会员权益至本地
  Future<void> _persistSubscription({
    required bool isPlus,
    required SubscriptionTier tier,
    required bool isTrial,
    DateTime? trialStart,
    DateTime? trialEnd,
  }) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      await prefs.setBool(keyIsPlusMember, isPlus);
      await prefs.setString(keyActiveTierId, tier.id);
      await prefs.setBool(keyIsTrial, isTrial);
      if (trialStart != null) {
        await prefs.setString(keyTrialStartIso, trialStart.toIso8601String());
      } else {
        await prefs.remove(keyTrialStartIso);
      }
      if (trialEnd != null) {
        await prefs.setString(keyTrialEndIso, trialEnd.toIso8601String());
      } else {
        await prefs.remove(keyTrialEndIso);
      }
    } catch (_) {}
  }

  /// 查询 StoreKit / Google Play 商店商品详细元数据与本地化价格
  Future<void> queryStoreProducts() async {
    try {
      final available = await _delegate.isAvailable();
      if (!available) return;

      final productIds = {
        SubscriptionTier.monthly.id,
        SubscriptionTier.annual.id,
        SubscriptionTier.lifetime.id,
      };
      final response = await _delegate.queryProductDetails(productIds);
      if (response.productDetails.isNotEmpty) {
        final map = {for (final p in response.productDetails) p.id: p};
        state = state.copyWith(storeProducts: map);
      }
    } catch (_) {}
  }

  /// 内部处理 InAppPurchase 购买事件流
  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(isProcessing: true, clearError: true);
          break;

        case PurchaseStatus.error:
          state = state.copyWith(
            isProcessing: false,
            errorMessage: purchase.error?.message ?? '支付遇到问题，请稍后重试',
          );
          if (purchase.pendingCompletePurchase) {
            await _delegate.completePurchase(purchase);
          }
          break;

        case PurchaseStatus.canceled:
          state = state.copyWith(isProcessing: false, clearError: true);
          break;

        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final tier = SubscriptionTier.fromId(purchase.productID);
          final isRestored = purchase.status == PurchaseStatus.restored;
          final isTrial = !isRestored && tier.hasFreeTrial && _isPendingTrial;
          final now = DateTime.now();
          final trialEnd = isTrial ? now.add(Duration(days: tier.trialDays)) : null;

          final message = isRestored
              ? '✨ 已恢复您的 MindfulRun Plus 会员权益'
              : (tier == SubscriptionTier.lifetime
                  ? '✨ 欢迎成为 MindfulRun Plus 终身栖息地守护者！'
                  : (isTrial
                      ? '✨ 已成功开启 7 天免费试用，尽情探索全部大师音景！'
                      : '✨ 欢迎成为 MindfulRun Plus 伴随会员！'));

          state = state.copyWith(
            isProcessing: false,
            isPlusMember: true,
            activeTier: tier,
            isTrial: isTrial,
            trialStartDate: isTrial ? now : null,
            trialEndDate: trialEnd,
            successMessage: message,
            clearError: true,
          );

          // 同步到全局用户设置状态
          _ref.read(userSettingsProvider.notifier).setIsPlusMember(true);

          // 持久化到本地磁盘
          await _persistSubscription(
            isPlus: true,
            tier: tier,
            isTrial: isTrial,
            trialStart: isTrial ? now : null,
            trialEnd: trialEnd,
          );

          // 确认收据，防止订单挂起
          if (purchase.pendingCompletePurchase) {
            await _delegate.completePurchase(purchase);
          }
          break;
      }
    }

    if (_purchaseCompleter != null && !_purchaseCompleter!.isCompleted) {
      _purchaseCompleter!.complete();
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
    _isPendingTrial = true;

    final product = state.storeProducts[tier.id] ??
        ProductDetails(
          id: tier.id,
          title: tier.title,
          description: tier.description,
          price: tier.priceFormatted,
          rawPrice: tier.price,
          currencyCode: 'CNY',
          currencySymbol: '¥',
        );

    final purchaseParam = PurchaseParam(productDetails: product);
    _purchaseCompleter = Completer<void>();
    final launched = await _delegate.buyNonConsumable(purchaseParam: purchaseParam);
    if (!launched && state.isProcessing && !state.isPlusMember) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: '无法调起应用内购买，请检查设备支付设置',
      );
      return false;
    }

    try {
      await _purchaseCompleter?.future.timeout(const Duration(milliseconds: 300));
    } catch (_) {}

    return state.isPlusMember || launched;
  }

  /// 直接购买指定订阅/买断档位
  Future<bool> purchaseTier(SubscriptionTier tier, {String? source}) async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
      source: source,
    );
    _isPendingTrial = false;

    final product = state.storeProducts[tier.id] ??
        ProductDetails(
          id: tier.id,
          title: tier.title,
          description: tier.description,
          price: tier.priceFormatted,
          rawPrice: tier.price,
          currencyCode: 'CNY',
          currencySymbol: '¥',
        );

    final purchaseParam = PurchaseParam(productDetails: product);
    _purchaseCompleter = Completer<void>();
    final launched = await _delegate.buyNonConsumable(purchaseParam: purchaseParam);
    if (!launched && state.isProcessing && !state.isPlusMember) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: '无法调起应用内购买，请检查设备支付设置',
      );
      return false;
    }

    try {
      await _purchaseCompleter?.future.timeout(const Duration(milliseconds: 300));
    } catch (_) {}

    return state.isPlusMember || launched;
  }

  /// 恢复购买
  Future<bool> restorePurchases() async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearSuccess: true,
    );

    _purchaseCompleter = Completer<void>();
    await _delegate.restorePurchases();
    try {
      await _purchaseCompleter?.future.timeout(const Duration(milliseconds: 300));
    } catch (_) {}

    if (!state.isPlusMember) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: '未检测到有效的 MindfulRun Plus 历史购买凭据',
      );
      return false;
    }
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
    _persistSubscription(
      isPlus: false,
      tier: SubscriptionTier.annual,
      isTrial: false,
    );
    _ref.read(userSettingsProvider.notifier).setIsPlusMember(false);
  }

  /// 清除反馈消息
  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }
}

/// 检查是否在单元测试/CI 环境中运行
bool get _isTestEnvironment {
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}

/// InAppPurchaseDelegate Provider
final inAppPurchaseDelegateProvider = Provider<InAppPurchaseDelegate>((ref) {
  final delegate = _isTestEnvironment
      ? TestInAppPurchaseDelegate()
      : DefaultInAppPurchaseDelegate();
  ref.onDispose(() => delegate.dispose());
  return delegate;
});

/// 商业化订阅状态 Provider
final subscriptionProvider =
    StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  final delegate = ref.watch(inAppPurchaseDelegateProvider);
  return SubscriptionNotifier(ref, delegate: delegate);
});
