import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/features/monetization/application/in_app_purchase_delegate.dart';
import 'package:mindful_run/features/monetization/application/subscription_notifier.dart';
import 'package:mindful_run/features/monetization/domain/subscription_model.dart';
import 'package:mindful_run/features/monetization/presentation/gentle_paywall_sheet.dart';
import 'package:mindful_run/features/settings/application/user_settings_notifier.dart';
import 'package:mindful_run/features/soundscapes/presentation/soundscapes_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StoreKit 2 / Google Play 交易流与 InAppPurchaseDelegate 核心测试', () {
    test('1. TestInAppPurchaseDelegate 商品查询与可用性', () async {
      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      expect(await delegate.isAvailable(), isTrue);

      final response = await delegate.queryProductDetails({
        'mindfulrun_plus_monthly',
        'mindfulrun_plus_annual',
        'mindfulrun_plus_lifetime',
      });

      expect(response.productDetails.length, 3);
      expect(response.notFoundIDs, isEmpty);
      expect(response.error, isNull);

      final annual = response.productDetails.firstWhere(
        (p) => p.id == 'mindfulrun_plus_annual',
      );
      expect(annual.price, '¥128');
      expect(annual.rawPrice, 128.0);
    });

    test('2. 交易流 PurchaseStatus.error 错误捕获并调用 completePurchase', () async {
      final delegate = TestInAppPurchaseDelegate(autoEmitPurchasedOnBuy: false);
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(subscriptionProvider).isProcessing, isFalse);

      // 发射 pending 状态
      delegate.emitPurchases([
        PurchaseDetails(
          productID: 'mindfulrun_plus_annual',
          verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: '',
            source: 'test',
          ),
          transactionDate: DateTime.now().toIso8601String(),
          status: PurchaseStatus.pending,
        ),
      ]);

      await Future.delayed(Duration.zero);
      expect(container.read(subscriptionProvider).isProcessing, isTrue);

      // 发射 error 状态并挂起 completePurchase
      final errorPurchase = PurchaseDetails(
        productID: 'mindfulrun_plus_annual',
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'test',
        ),
        transactionDate: DateTime.now().toIso8601String(),
        status: PurchaseStatus.error,
      )
        ..error = IAPError(
          source: 'storekit',
          code: 'payment_cancelled',
          message: '用户取消了交易',
        )
        ..pendingCompletePurchase = true;

      delegate.emitPurchases([errorPurchase]);
      await Future.delayed(Duration.zero);

      final state = container.read(subscriptionProvider);
      expect(state.isProcessing, isFalse);
      expect(state.isPlusMember, isFalse);
      expect(state.errorMessage, '用户取消了交易');
      expect(delegate.completedPurchases, contains(errorPurchase));
    });

    test('3. 完整购买完成流校验：自动调用 completePurchase 确认凭证', () async {
      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      final buyResult = await notifier.purchaseTier(SubscriptionTier.lifetime);
      expect(buyResult, isTrue);

      final state = container.read(subscriptionProvider);
      expect(state.isPlusMember, isTrue);
      expect(state.activeTier, SubscriptionTier.lifetime);
      expect(state.isTrial, isFalse);
      expect(delegate.completedPurchases.length, 1);
      expect(delegate.completedPurchases.first.productID, 'mindfulrun_plus_lifetime');
      expect(delegate.completedPurchases.first.pendingCompletePurchase, isFalse);
    });

    test('4. 本地化商店货币价格格式化 (getDisplayPrice)', () {
      final customProducts = {
        'mindfulrun_plus_monthly': ProductDetails(
          id: 'mindfulrun_plus_monthly',
          title: 'Monthly',
          description: '',
          price: '\$3.99',
          rawPrice: 3.99,
          currencyCode: 'USD',
          currencySymbol: '\$',
        ),
        'mindfulrun_plus_annual': ProductDetails(
          id: 'mindfulrun_plus_annual',
          title: 'Annual',
          description: '',
          price: '\$24.99',
          rawPrice: 24.99,
          currencyCode: 'USD',
          currencySymbol: '\$',
        ),
      };

      final state = SubscriptionState(storeProducts: customProducts);
      expect(state.getDisplayPrice(SubscriptionTier.monthly), '\$3.99');
      expect(state.getDisplayPrice(SubscriptionTier.annual), '\$24.99');
      // 终身未在 storeProducts 中，优雅回退至默认 ¥298
      expect(state.getDisplayPrice(SubscriptionTier.lifetime), '¥298');
    });
  });

  group('本地凭证持久化与冷启动自动恢复测试', () {
    test('1. 购买成功后自动持久化关键凭据至 SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      await notifier.startFreeTrial(tier: SubscriptionTier.annual);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(SubscriptionNotifier.keyIsPlusMember), isTrue);
      expect(prefs.getString(SubscriptionNotifier.keyActiveTierId), 'mindfulrun_plus_annual');
      expect(prefs.getBool(SubscriptionNotifier.keyIsTrial), isTrue);
      expect(prefs.getString(SubscriptionNotifier.keyTrialStartIso), isNotNull);
      expect(prefs.getString(SubscriptionNotifier.keyTrialEndIso), isNotNull);
    });

    test('2. 应用冷启动时从 SharedPreferences 自动加载会员与试用状态', () async {
      final now = DateTime.now();
      final end = now.add(const Duration(days: 7));
      SharedPreferences.setMockInitialValues({
        SubscriptionNotifier.keyIsPlusMember: true,
        SubscriptionNotifier.keyActiveTierId: 'mindfulrun_plus_annual',
        SubscriptionNotifier.keyIsTrial: true,
        SubscriptionNotifier.keyTrialStartIso: now.toIso8601String(),
        SubscriptionNotifier.keyTrialEndIso: end.toIso8601String(),
      });

      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      await notifier.restorePersistedState();
      final reloadedState = container.read(subscriptionProvider);

      expect(reloadedState.isPlusMember, isTrue);
      expect(reloadedState.activeTier, SubscriptionTier.annual);
      expect(reloadedState.isTrial, isTrue);
      expect(container.read(userSettingsProvider).isPlusMember, isTrue);
    });
  });

  group('Tab 2 音景馆会员专属限制与订阅墙联动 Widget 测试', () {
    testWidgets('1. 非会员点击会员音景 (日落沙丘/静谧深海) 拦截并弹出订阅墙', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SoundscapesScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 日落沙丘为会员专属音景，非会员显示「解锁携带」
      final duneCarryButton = find.byKey(
        const ValueKey('soundscape_carry_button_golden_dune'),
      );
      expect(duneCarryButton, findsOneWidget);
      expect(find.text('解锁携带'), findsWidgets);

      // 点击日落沙丘的解锁携带按钮
      await tester.tap(duneCarryButton);
      await tester.pumpAndSettle();

      // 验证弹出了订阅墙
      expect(find.byType(GentlePaywallSheet), findsOneWidget);
      expect(find.text('MINDFULRUN PLUS'), findsOneWidget);

      // 关闭订阅墙
      final closeButton = find.byKey(const ValueKey('gentle_paywall_close_button'));
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(find.byType(GentlePaywallSheet), findsNothing);
    });

    testWidgets('2. Plus 会员点击会员音景直接设为携带，不触发订阅墙', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final delegate = TestInAppPurchaseDelegate();
      addTearDown(delegate.dispose);

      final container = ProviderContainer(
        overrides: [
          inAppPurchaseDelegateProvider.overrideWithValue(delegate),
        ],
      );
      addTearDown(container.dispose);

      // 先激活会员
      await container.read(subscriptionProvider.notifier).startFreeTrial();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SoundscapesScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 会员状态下，日落沙丘显示「设为携带」而非「解锁携带」
      expect(find.text('解锁携带'), findsNothing);

      final duneCarryButton = find.byKey(
        const ValueKey('soundscape_carry_button_golden_dune'),
      );
      expect(duneCarryButton, findsOneWidget);

      await tester.tap(duneCarryButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 不会弹出订阅墙
      expect(find.byType(GentlePaywallSheet), findsNothing);

      // 日落沙丘变为了当前选择
      expect(find.text('当前选择'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
