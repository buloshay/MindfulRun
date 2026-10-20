# MindfulRun In-App Purchase & StoreKit 2 集成实施计划
(In-App Purchase & StoreKit 2 Implementation Plan)

- **对应设计文档**: [docs/plans/2026-10-20-in-app-purchase-storekit-design.md](file:///Users/xia/mobile_project/MindfulRun/docs/plans/2026-10-20-in-app-purchase-storekit-design.md)
- **交付目标**: 真实 StoreKit 2 / Google Play 支付链集成，通过 `InAppPurchaseDelegate` 抽象适配，完成交易流闭环、持久化和音景权限守卫。

---

## Task 1: 创建 StoreKit 2 配置文件与商品配置
- **涉及文件**:
  - `ios/Runner/MindfulRun_Products.storekit`
- **步骤**:
  - 创建 Apple StoreKit 2 配置文件，定义 Subscription Group（包含月度 `mindfulrun_plus_monthly` 和年度 `mindfulrun_plus_annual` 带 7 天试用）与非消耗型商品 `mindfulrun_plus_lifetime`。
- **验证方式**:
  - 检查文件内容格式为有效 StoreKit 2 JSON 结构。

---

## Task 2: 实现 `InAppPurchaseDelegate` 接口与测试桩
- **涉及文件**:
  - `lib/features/monetization/application/in_app_purchase_delegate.dart`
- **步骤**:
  - 定义抽象类 `InAppPurchaseDelegate`；
  - 实现生产环境实现 `DefaultInAppPurchaseDelegate`，封装 `InAppPurchase.instance`；
  - 实现测试环境实现 `TestInAppPurchaseDelegate`，支持流发射、手动触发 purchased / restored / error 事件，以及记录 completePurchase 调用。
- **验证方式**:
  - 编写单元测试验证 delegate 基本方法。

---

## Task 3: 扩充 `SubscriptionModel` 与存储辅助类
- **涉及文件**:
  - `lib/features/monetization/domain/subscription_model.dart`
- **步骤**:
  - 在 `SubscriptionState` 扩充 `storeProducts` 映射与 `getDisplayPrice(SubscriptionTier)` 本地化货币格式化辅助方法；
  - 保证原有的所有属性与方法兼容。
- **验证方式**:
  - 针对 `getDisplayPrice` 编写单元测试。

---

## Task 4: 改造 `SubscriptionNotifier` 接入交易流与持久化
- **涉及文件**:
  - `lib/features/monetization/application/subscription_notifier.dart`
- **步骤**:
  - 注入 `InAppPurchaseDelegate` 与 `SharedPreferences`；
  - 初始化时从 `SharedPreferences` 加载已持久化的会员状态；
  - 监听 `delegate.purchaseStream`，处理 `pending`、`purchased`、`restored`、`error`、`canceled`；
  - 在 `purchased` 与 `restored` 时持久化会员凭证，同步更新 `UserSettingsNotifier`，并调用 `completePurchase`；
  - 实现 `queryProducts()`、`startFreeTrial()`、`purchaseTier()`、`restorePurchases()`；
  - 导出 `inAppPurchaseDelegateProvider` 并注入 `subscriptionProvider`。
- **验证方式**:
  - 编写全面的购买、恢复、取消、持久化及冷启动单元测试。

---

## Task 5: 优化 `GentlePaywallSheet` 与本地化商店价格渲染
- **涉及文件**:
  - `lib/features/monetization/presentation/gentle_paywall_sheet.dart`
- **步骤**:
  - 使用 `state.getDisplayPrice(tier)` 替代静态价格展示；
  - 处理购买中的加载中指示器与错误提示；
  - 确保 CTA 按钮、档位卡片切换与恢复购买按钮平滑联动。
- **验证方式**:
  - 运行 `phase6_monetization_and_widgets_test.dart` 确保 Widget 渲染与交互正常。

---

## Task 6: 打通 Tab 2 音景馆会员专属限制 (Soundscapes Paywall Gate)
- **涉及文件**:
  - `lib/features/soundscapes/presentation/soundscapes_screen.dart`
- **步骤**:
  - 在 `_buildThemesGallery` 的设为携带按钮逻辑中，判断 `theme.isPremium && !isPlus`；
  - 若为非会员，触发 `HapticsHelper.lightTap()` 并弹出 `showGentlePaywallSheet(context, triggerSource: 'soundscape_select_${theme.id}')`；
  - 会员用户则不受限制，可自由设为携带并启动试听。
- **验证方式**:
  - 编写 Widget 测试验证非会员点击会员专属音景弹出订阅墙，会员点击直接切换成功。

---

## Task 7: 完整质量门禁回归与 Git Commit & Push
- **步骤**:
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter analyze`（确保 0 issues）；
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test`（确保全部用例 100% 通过）；
  - 执行 `git add` 与规范 Commit，并完成远程 push。
