# MindfulRun In-App Purchase & StoreKit 2 集成技术方案设计文档
(In-App Purchase & StoreKit 2 Integration Design)

- **作者**: Antigravity Pair Programmer
- **日期**: 2026-10-20
- **目标**: 将 MindfulRun Phase 6 的模拟内购升级为真实 StoreKit 2 / Google Play 支付链集成，实现本地化定价获取、购买交易流状态机、交易完成凭据校验、离线缓存持久化与音景权益校验。

---

## 1. 背景与现状 (Background & Context)

在 MindfulRun 的前期实现中，`SubscriptionNotifier` 与 `GentlePaywallSheet` 仅通过内存延时模拟了会员订阅与试用激活。
为了实现商业化闭环并在真机与 App Store 提审环境中顺利运行，必须接入真实的应用内购买系统：
1. 引入官方一等公民插件 `in_app_purchase: ^3.2.0`（包含 iOS StoreKit 2 与 Android Google Play 平台通道）；
2. 在 iOS 工程配置 Apple 原生 `MindfulRun_Products.storekit` 配置文件，提供本地沙盒测试环境；
3. 将现有纯内存的购买状态机改造为基于 `InAppPurchase.purchaseStream` 驱动的真实交易流；
4. 确保在交易完成后严格调用 `completePurchase` 确认收据，防止订单漏单或挂起；
5. 采用分层代理架构（`InAppPurchaseDelegate`），确保单元测试和无头 CI 环境 100% 确定性运行，避免依赖平台插件通道抛出 `MissingPluginException`；
6. 完善本地凭据持久化（`SharedPreferences`）与冷启动权益恢复，打通 Tab 2《日落沙丘》《静谧深海》高阶音景的会员专属门禁。

---

## 2. 目标与非目标 (Goals & Non-Goals)

### 2.1 核心目标 (Goals)
- **商品档位统一**:
  - `mindfulrun_plus_monthly`: 月度漫游（¥22 / 月，无试用）
  - `mindfulrun_plus_annual`: 年度伴随（¥128 / 年，带 7 天免费试用，主推）
  - `mindfulrun_plus_lifetime`: 终身栖息地（¥298 一次买断，早期支持者）
- **架构解耦与测试友好**:
  - 定义 `InAppPurchaseDelegate` 接口与 `DefaultInAppPurchaseDelegate`（生产使用 `InAppPurchase.instance`）；
  - 提供 `TestInAppPurchaseDelegate`（测试使用，模拟商品查询、购买流发射、恢复购买、完成交易）；
- **全生命周期交易流管理**:
  - 监听 `purchaseStream`，处理 `PurchaseStatus.pending`、`purchased`、`restored`、`error`、`canceled`；
  - 正确响应交易并调用 `completePurchase(purchaseDetails)`；
- **冷启动与持久化**:
  - 交易成功或恢复时，自动写入 `SharedPreferences`（`is_plus_member`, `active_tier`, `is_trial`, `trial_end_date`）；
  - 应用启动时自动加载本地有效凭证，并同步更新 `UserSettingsNotifier`；
- **业务触点联动**:
  - 在 `GentlePaywallSheet` 中展示来自 App Store / Google Play 的本地化货币价格（若网络离线或无可用商品，平滑回退至预设价格）；
  - 在 Tab 2 `SoundscapesScreen` 中，非会员点击选择/携带会员专属音景（`goldenDune`、`abyssalCalm`）时，温和弹出订阅墙；已激活会员直接解锁畅听；
- **测试守护**:
  - 新增完整 IAP 交易流与持久化测试用例，全量测试套件保持 100% 通过。

### 2.2 非目标 (Non-Goals)
- **自建后端服务器收据二次校验**:
  - MindfulRun 是一款主打本地优先与隐私保护的独立产品，无中心化用户账号体系；采用客户端本地 StoreKit 2 交易签名与沙盒校验符合海外和本地独立应用规范；
- **跨平台多设备自建账号云同步**:
  - 依赖 Apple ID / Google 账号的系统级「恢复购买 (Restore Purchases)」功能实现设备间权益同步。

---

## 3. 详细架构设计 (Detailed Architecture)

### 3.1 抽象代理层架构 (`InAppPurchaseDelegate`)

```
   +------------------------------------+
   |       GentlePaywallSheet           |
   +------------------------------------+
                     |
                     v
   +------------------------------------+
   |        SubscriptionNotifier        |
   +------------------------------------+
                     |
                     v
   +------------------------------------+
   |     InAppPurchaseDelegate          |  <-- 抽象接口
   +------------------------------------+
          /                      \
         v                        v
+-----------------------+  +-----------------------+
| DefaultIapDelegate    |  | TestIapDelegate       |
| (InAppPurchase.inst)  |  | (In-memory Stream)    |
+-----------------------+  +-----------------------+
         |
         v
[StoreKit 2 / Google Play]
```

#### 接口定义：
```dart
abstract class InAppPurchaseDelegate {
  Stream<List<PurchaseDetails>> get purchaseStream;
  Future<bool> isAvailable();
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam});
  Future<bool> buyConsumable({required PurchaseParam purchaseParam, bool autoConsume = true});
  Future<void> completePurchase(PurchaseDetails purchase);
  Future<void> restorePurchases({String? applicationUserName});
}
```

### 3.2 交易流状态机流转

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Processing : 用户点击订阅/试用/买断
  Processing --> Pending : buyNonConsumable 发起
  Pending --> Purchased : Apple / Google 返回 purchased
  Pending --> Restored : 用户点击恢复购买返回 restored
  Pending --> Error : 支付取消/网络超时/风控拦截
  Purchased --> Completing : 写入本地持久化 & 校验
  Restored --> Completing : 写入本地持久化 & 校验
  Completing --> PlusActive : completePurchase 确认收据
  Error --> Idle : 抛出温柔中文提示
  PlusActive --> [*]
```

### 3.3 本地凭证持久化方案

在 `SharedPreferences` 中维护以下键值：
- `iap_is_plus_member`: `bool`
- `iap_active_tier_id`: `String` (例如 `mindfulrun_plus_annual`)
- `iap_is_trial`: `bool`
- `iap_trial_start_iso`: `String`
- `iap_trial_end_iso`: `String`
- `iap_last_receipt_time`: `String`

在 `SubscriptionNotifier` 初始化时：
1. 优先从 `SharedPreferences` 读取上述凭据；
2. 同步设置 `SubscriptionState(isPlusMember: true, ...)`；
3. 同步写入 `UserSettingsNotifier.setIsPlusMember(true)`；
4. 异步调用 `initializeIap()`，监听 `purchaseStream` 并发起 `queryProductDetails` 获取最新商店本地化定价。

### 3.4 iOS StoreKit 配置文件 (`ios/Runner/MindfulRun_Products.storekit`)

配置包含：
- **Subscription Group**: `MindfulRun_Plus_Subscriptions`
  - `mindfulrun_plus_monthly`: Auto-Renewable Subscription, 价格 ¥22 / $3.99, 每月计费.
  - `mindfulrun_plus_annual`: Auto-Renewable Subscription, 价格 ¥128 / $24.99, 每年计费, 附带 `1 Week Free Trial` 介绍优惠 (Introductory Offer).
- **Non-Consumable Product**:
  - `mindfulrun_plus_lifetime`: Non-Consumable, 价格 ¥298 / $59.99, 终身买断.

---

## 4. 数据与 API 影响 (Data & API Impact)

1. **`SubscriptionState` 扩充**:
   - 增加 `Map<String, ProductDetails> storeProducts`: 缓存从应用商店拉取的本地化定价对象；
   - 增加辅助方法 `String getDisplayPrice(SubscriptionTier tier)`：若 `storeProducts` 中有对应商品的 `price` 字符串，则使用平台本地货币字符（如 `$24.99`、`HK$198`），否则回退到 `tier.priceFormatted`。
2. **`SubscriptionNotifier` 改造**:
   - 构造函数注入可选 `InAppPurchaseDelegate? delegate` 与 `SharedPreferences? prefs`；
   - 增加 `initialize()` 方法拉取商品与监听流；
   - 重构 `startFreeTrial`、`purchaseTier`、`restorePurchases`。
3. **`SoundscapesScreen` 保护**:
   - `_buildThemesGallery` 中：当 `theme.isPremium && !isPlus` 时，点击“设为携带”不再直接切换，而是弹出 `showGentlePaywallSheet(context, triggerSource: 'soundscape_select_${theme.id}')`。

---

## 5. 测试计划 (Test Plan)

1. **`InAppPurchaseDelegate` 与 `TestInAppPurchaseDelegate` 单元测试**:
   - 模拟商品列表查询成功与离线场景；
   - 模拟购买流触发 `PurchaseStatus.pending` -> `purchased`，验证状态变为 `isPlusMember = true` 且调用 `completePurchase`；
   - 模拟恢复购买流 `PurchaseStatus.restored`；
   - 模拟购买错误 `PurchaseStatus.error`，验证错误提示及 `isProcessing = false`；
2. **持久化与冷启动测试**:
   - 写入模拟购买数据，重置 ProviderContainer，验证冷启动初始化自动将 `isPlusMember` 设为 `true`；
3. **Widget 测试**:
   - `GentlePaywallSheet`: 验证三档价格卡片动态渲染商店价格，点击试用/购买/恢复触发对应 delegate 调用；
   - `SoundscapesScreen`: 验证非会员选择《日落沙丘》《静谧深海》触发订阅墙；会员状态下顺利切换携带；
4. **全量回归**:
   - `flutter analyze` 保持 0 issues；
   - 既有 108 个测试 + 新增测试全量通过。
