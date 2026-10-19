import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/core/widgets/home_widget_service.dart';
import 'package:mindful_run/features/audio_engine/data/soundscape_catalog.dart';
import 'package:mindful_run/features/flow_runner/presentation/frequency_card_sheet.dart';
import 'package:mindful_run/features/monetization/application/subscription_notifier.dart';
import 'package:mindful_run/features/monetization/domain/subscription_model.dart';
import 'package:mindful_run/features/monetization/presentation/gentle_paywall_sheet.dart';
import 'package:mindful_run/features/sanctuary/application/habit_progression_service.dart';
import 'package:mindful_run/features/settings/application/user_settings_notifier.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';
import 'package:mindful_run/features/settings/presentation/settings_screen.dart';
import 'package:mindful_run/features/soundscapes/presentation/soundscapes_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> unmountAndSettle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  group('Phase 6 商业化模型与状态控制器单元测试 (SubscriptionNotifier)', () {
    test('1. SubscriptionTier 基础定价、试用天数与徽章元数据正确', () {
      expect(SubscriptionTier.monthly.price, 22.0);
      expect(SubscriptionTier.monthly.priceFormatted, '¥22');
      expect(SubscriptionTier.monthly.hasFreeTrial, isFalse);

      expect(SubscriptionTier.annual.price, 128.0);
      expect(SubscriptionTier.annual.priceFormatted, '¥128');
      expect(SubscriptionTier.annual.trialDays, 7);
      expect(SubscriptionTier.annual.hasFreeTrial, isTrue);
      expect(SubscriptionTier.annual.isPopular, isTrue);
      expect(SubscriptionTier.annual.badge, contains('7天免费试用'));

      expect(SubscriptionTier.lifetime.price, 298.0);
      expect(SubscriptionTier.lifetime.priceFormatted, '¥298');
      expect(SubscriptionTier.lifetime.badge, '一次买断');
    });

    test('2. 开启 7 天免费试用、切换档位与同步 UserSettings 状态机闭环', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      final initial = container.read(subscriptionProvider);
      expect(initial.isPlusMember, isFalse);
      expect(initial.activeTier, SubscriptionTier.annual);

      // 切换为月度档位
      notifier.selectTier(SubscriptionTier.monthly);
      expect(container.read(subscriptionProvider).activeTier, SubscriptionTier.monthly);

      // 切换回年度档位并开启 7 天试用
      notifier.selectTier(SubscriptionTier.annual);
      final trialResult = await notifier.startFreeTrial(
        tier: SubscriptionTier.annual,
        source: 'unit_test',
      );
      expect(trialResult, isTrue);

      final trialState = container.read(subscriptionProvider);
      expect(trialState.isPlusMember, isTrue);
      expect(trialState.isTrial, isTrue);
      expect(trialState.trialStartDate, isNotNull);
      expect(trialState.trialEndDate, isNotNull);
      final daysDiff = trialState.trialEndDate!.difference(trialState.trialStartDate!).inDays;
      expect(daysDiff, 7);

      // 校验同步到了全局 UserSettings
      expect(container.read(userSettingsProvider).isPlusMember, isTrue);

      // 直接买断终身
      final purchaseResult = await notifier.purchaseTier(SubscriptionTier.lifetime);
      expect(purchaseResult, isTrue);
      final lifetimeState = container.read(subscriptionProvider);
      expect(lifetimeState.isPlusMember, isTrue);
      expect(lifetimeState.isTrial, isFalse);
      expect(lifetimeState.activeTier, SubscriptionTier.lifetime);

      // 重置取消会员
      notifier.cancelSubscription();
      final cancelledState = container.read(subscriptionProvider);
      expect(cancelledState.isPlusMember, isFalse);
      expect(container.read(userSettingsProvider).isPlusMember, isFalse);
    });

    test('3. 恢复购买逻辑与消息反馈正常', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(subscriptionProvider.notifier);
      expect(container.read(subscriptionProvider).isPlusMember, isFalse);

      final restoreResult = await notifier.restorePurchases();
      expect(restoreResult, isTrue);
      expect(container.read(subscriptionProvider).isPlusMember, isTrue);
      expect(container.read(subscriptionProvider).successMessage, contains('已恢复'));
      expect(container.read(userSettingsProvider).isPlusMember, isTrue);
    });
  });

  group('Phase 6 桌面与锁屏小组件数据管道服务测试 (HomeWidgetService)', () {
    late HomeWidgetService service;

    setUp(() {
      service = HomeWidgetService();
    });

    test('1. 晚霞与生活锚点倒计时计算 (calculateMinutesToSunset)', () {
      final testNow = DateTime(2026, 10, 18, 18, 5); // 18:05
      final minutesRemaining = HomeWidgetService.calculateMinutesToSunset(testNow, '18:30');
      expect(minutesRemaining, 25);

      final statusStr = HomeWidgetService.formatSunsetStatus(25);
      expect(statusStr, '距离日落还有 25 分钟');

      final pastStatus = HomeWidgetService.formatSunsetStatus(-10);
      expect(pastStatus, contains('晚霞黄金时刻'));

      final nightStatus = HomeWidgetService.formatSunsetStatus(-90);
      expect(nightStatus, contains('夜幕漫步时刻'));
    });

    test('2. 弹性周节律水滴环字符串格式化 (formatDropletProgress)', () {
      final str1 = HomeWidgetService.formatDropletProgress(0, 3);
      expect(str1, '◦◦◦ (0/3)');

      final str2 = HomeWidgetService.formatDropletProgress(2, 3);
      expect(str2, '💧💧◦ (2/3)');

      final str3 = HomeWidgetService.formatDropletProgress(4, 4);
      expect(str3, '💧💧💧💧 (4/4)');
    });

    test('3. syncAllWidgetData 全量同步并在内存缓存写入全部关键字段', () async {
      final habitProgress = WeeklyRhythmProgress(
        completedCount: 2,
        targetCount: 3,
        completionRatio: 0.67,
        isGoalMet: false,
        bonusResonanceDrops: 0,
        isGentlePauseActive: false,
        fusionProgress: 0.67,
        dropStatuses: const [],
        weekStartDate: DateTime(2026, 10, 12),
        weekEndDate: DateTime(2026, 10, 18),
      );

      const settings = UserSettingsModel(
        habitAnchorTime: '18:30',
        isPlusMember: true,
      );

      final testNow = DateTime(2026, 10, 18, 18, 0); // 距日落 30 分钟

      final syncResult = await service.syncAllWidgetData(
        habitStatus: habitProgress,
        settings: settings,
        palette: PaletteToken.sunset,
        currentTheme: SoundscapeTheme.mossMist,
        currentStage: 3,
        now: testNow,
      );

      // syncResult 在无原生渠道降级测试下返回 false 或 true 均不抛异常
      expect(syncResult, isNotNull);

      // 验证内存缓存中的数据完整度
      expect(service.getSavedInMemory<String>(HomeWidgetService.keySunsetTime), '18:30');
      expect(service.getSavedInMemory<int>(HomeWidgetService.keySunsetMinutesRemaining), 30);
      expect(service.getSavedInMemory<String>(HomeWidgetService.keySunsetStatus), '距离日落还有 30 分钟');
      expect(service.getSavedInMemory<int>(HomeWidgetService.keyWeeklyCompletedDrops), 2);
      expect(service.getSavedInMemory<int>(HomeWidgetService.keyWeeklyGoalCount), 3);
      expect(service.getSavedInMemory<String>(HomeWidgetService.keyWeeklyDropletString), '💧💧◦ (2/3)');
      expect(service.getSavedInMemory<String>(HomeWidgetService.keyLatestSoundscapeTitle), '暮色森林');
      expect(service.getSavedInMemory<int>(HomeWidgetService.keyLatestSoundscapeStage), 3);
      expect(service.getSavedInMemory<bool>(HomeWidgetService.keyIsPlusMember), isTrue);
      expect(service.getSavedInMemory<String>(HomeWidgetService.keyContextGreeting), isNotEmpty);
    });

    test('4. syncInRunLiveActivity 锁屏动态数据同步', () async {
      await service.syncInRunLiveActivity(
        isRunning: true,
        elapsedSeconds: 720,
        cadenceSpm: 138.5,
        statusLabel: '心流慢跑中',
      );

      expect(service.getSavedInMemory<bool>(HomeWidgetService.keyRunIsActive), isTrue);
      expect(service.getSavedInMemory<int>(HomeWidgetService.keyRunElapsedSeconds), 720);
      expect(service.getSavedInMemory<double>(HomeWidgetService.keyRunCadenceSpm), 138.5);
      expect(service.getSavedInMemory<String>(HomeWidgetService.keyRunStateLabel), '心流慢跑中');
    });
  });

  group('Phase 6 订阅墙 Widget 测试 (GentlePaywallSheet)', () {
    testWidgets('1. 渲染透明 7 天时间轴、核心权益与三档价格卡片', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: GentlePaywallSheet(triggerSource: 'test_render'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证头部标题与徽章
      expect(find.text('MINDFULRUN PLUS'), findsOneWidget);
      expect(find.text('让声音世界，随你的步伐而丰沛'), findsOneWidget);
      expect(find.text('开启 7 天透明免费试用 · 随心探索全部大师音景与天时彩蛋'), findsOneWidget);

      // 验证 7 天试用透明时间轴三步骤
      expect(find.text('7 天试用透明时间轴 · 零套路随时取消'), findsOneWidget);
      expect(find.text('开启 7 天免费试用'), findsWidgets);
      expect(find.text('温馨提醒通知'), findsOneWidget);
      expect(find.text('正式开启年度伴随计划'), findsOneWidget);
      expect(find.text('今天'), findsOneWidget);
      expect(find.text('第 5 天'), findsOneWidget);
      expect(find.text('第 7 天'), findsOneWidget);

      // 验证 5 大专属权益
      expect(find.text('全部 12+ 款大师自适应音景'), findsOneWidget);
      expect(find.text('6 枚天时彩蛋无限叠加混音'), findsOneWidget);
      expect(find.text('Stage 4 自由多轨混音台特权'), findsOneWidget);
      expect(find.text('黑胶日签高清无损动态音画导出'), findsOneWidget);
      expect(find.text('桌面与锁屏全尺寸情境小组件'), findsOneWidget);

      // 验证三档价格卡片
      expect(find.text('月度漫游'), findsOneWidget);
      expect(find.text('年度伴随'), findsOneWidget);
      expect(find.text('终身栖息地'), findsOneWidget);
      expect(find.text('7天试用'), findsOneWidget);
      expect(find.text('一次买断'), findsOneWidget);

      // 默认选中年度档位时的 CTA 按钮
      expect(find.text('✨ 开启 7 天免费试用 (¥0)'), findsOneWidget);

      // 验证背书承诺与恢复购买
      expect(find.text('✓ App Store 随时取消'), findsOneWidget);
      expect(find.text('✓ 扣费前温馨提醒'), findsOneWidget);
      expect(find.text('✓ 支持家庭共享'), findsOneWidget);
      expect(find.text('恢复购买'), findsOneWidget);

      await unmountAndSettle(tester);
    });

    testWidgets('2. 交互式切换价格档位并动态改变 CTA 按钮文本', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: GentlePaywallSheet(triggerSource: 'tier_switch_test'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 默认选中年度伴随
      expect(find.text('✨ 开启 7 天免费试用 (¥0)'), findsOneWidget);

      // 点击切换为月度漫游
      await tester.tap(find.byKey(const ValueKey('paywall_tier_monthly')));
      await tester.pumpAndSettle();
      expect(find.text('以 ¥22/月 开启探索'), findsOneWidget);

      // 点击切换为终身栖息地
      await tester.tap(find.byKey(const ValueKey('paywall_tier_lifetime')));
      await tester.pumpAndSettle();
      expect(find.text('¥298 立即买断终身栖息地'), findsOneWidget);

      await unmountAndSettle(tester);
    });

    testWidgets('3. 点击开启 7 天试用 CTA 按钮顺利激活 Plus 会员', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: GentlePaywallSheet(triggerSource: 'cta_activation_test'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(userSettingsProvider).isPlusMember, isFalse);

      // 点击主 CTA 按钮
      final ctaButton = find.byKey(const ValueKey('gentle_paywall_cta_button'));
      expect(ctaButton, findsOneWidget);
      await tester.tap(ctaButton);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // 验证会员状态已激活为 Plus 且试用有效
      expect(container.read(userSettingsProvider).isPlusMember, isTrue);
      expect(container.read(subscriptionProvider).isPlusMember, isTrue);
      expect(container.read(subscriptionProvider).isTrial, isTrue);

      await unmountAndSettle(tester);
    });

    testWidgets('4. 点击恢复购买成功恢复 Plus 会员状态', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: GentlePaywallSheet(triggerSource: 'restore_test'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(userSettingsProvider).isPlusMember, isFalse);

      // 点击恢复购买
      final restoreButton = find.byKey(const ValueKey('paywall_restore_button'));
      expect(restoreButton, findsOneWidget);
      await tester.tap(restoreButton);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(container.read(userSettingsProvider).isPlusMember, isTrue);

      await unmountAndSettle(tester);
    });
  });

  group('Phase 6 订阅墙关键业务触点与页面联动测试', () {
    testWidgets('1. SettingsScreen 六、数据资产与会员管理 点击管理权益唤起订阅墙', (tester) async {
      tester.view.physicalSize = const Size(1170, 5000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SettingsScreen(palette: PaletteToken.sunset),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final manageButton = find.byKey(const ValueKey('settings_plus_action_button'));
      await tester.scrollUntilVisible(
        manageButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(manageButton, findsOneWidget);
      expect(find.text('管理权益'), findsOneWidget);

      await tester.tap(manageButton);
      await tester.pumpAndSettle();

      // 验证底部弹出了订阅墙
      expect(find.byType(GentlePaywallSheet), findsOneWidget);
      expect(find.text('MINDFULRUN PLUS'), findsOneWidget);

      // 点击关闭退出弹窗
      final closeButton = find.byKey(const ValueKey('gentle_paywall_close_button'));
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(find.byType(GentlePaywallSheet), findsNothing);

      await unmountAndSettle(tester);
    });

    testWidgets('2. SoundscapesScreen 顶部头部 Plus 徽章展示并支持点击弹出订阅墙', (tester) async {
      tester.view.physicalSize = const Size(1170, 3000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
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

      final plusBadge = find.byKey(const ValueKey('soundscape_plus_badge'));
      expect(plusBadge, findsOneWidget);
      expect(find.text('7天免费试用'), findsOneWidget);

      await tester.tap(plusBadge);
      await tester.pumpAndSettle();

      expect(find.byType(GentlePaywallSheet), findsOneWidget);

      // 关闭弹窗
      await tester.tap(find.byKey(const ValueKey('gentle_paywall_close_button')));
      await tester.pumpAndSettle();

      await unmountAndSettle(tester);
    });

    testWidgets('3. FrequencyCardSheet 跑后结算高光时刻浮现克制型 7 天试用入口', (tester) async {
      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FrequencyCardSheet(palette: PaletteToken.sunset),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 非会员跑后浮现 7 天试用高光提示条
      final postRunBanner = find.byKey(const ValueKey('post_run_paywall_trigger'));
      expect(postRunBanner, findsOneWidget);
      expect(find.text('让明天的落日与深海也陪伴你的步伐 · 0 元开启'), findsOneWidget);

      // 点击弹出订阅墙
      await tester.tap(postRunBanner);
      await tester.pumpAndSettle();

      expect(find.byType(GentlePaywallSheet), findsOneWidget);

      await unmountAndSettle(tester);
    });
  });
}
