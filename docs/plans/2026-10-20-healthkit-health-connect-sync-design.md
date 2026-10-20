# MindfulRun Apple HealthKit / Google Health Connect 双向同步技术方案设计文档

- **版本**: 1.0.0
- **创建日期**: 2026-10-20
- **目标**: 实现 MindfulRun 跑后写入正念分钟数（Mindful Minutes）与实时心率（HR > 165 BPM）引导降速保护，构建平台委托抽象层（`HealthSyncDelegate`）以保证 100% 单元测试与沙盒隔离。

---

## 1. 背景与核心价值

MindfulRun 作为一款以“身心觉察”与“低心率慢跑”为核心的独立应用，在两方面与系统级健康生态深度咬合：
1. **正念分钟数写入 (Mindful Minutes Write-Back)**：
   - 跑步不只是物理位移与卡路里消耗，更是一段“动态冥想”。
   - 跑步会话结算时，将有效运动时长自动写入 Apple Health 的“正念分钟数 (Mindful Session)”或 Android Health Connect 的运动/活动记录中，帮用户在系统健康仪表盘上沉淀每日觉察与正念习惯。
2. **实时心率过载保护与降速声学引导 (Heart Rate Overload Deceleration)**：
   - 慢跑的核心心法是“避免心率过高带来的应激与疲劳”。
   - 当穿戴设备监测到心率超过平复阈值（默认 `HR > 165 BPM`，支持 150/160/165/175 自定义）时：
     - Pad 氛围铺垫轨混响湿度自动激增至 `0.78`；
     - 环境轨高频切回 `1200Hz`；
     - 全屏伴跑画布浮现温和心率降速微提示（`心率偏高 (168 BPM) · 放缓呼吸，声景已转深邃`），实现声学与身心的双向反馈。

---

## 2. 总体架构与接口设计

```mermaid
flowchart TD
    subgraph UI & State
        Canvas[InRunBlindCanvas] --> Notifier[FlowSessionNotifier]
        Settings[SettingsScreen] --> Notifier
        Sim[Developer Simulator] --> Notifier
    end

    subgraph Service & Audio
        Notifier --> Service[HealthSyncService]
        Notifier --> Audio[AdaptiveAudioService]
        Audio --> Filter[CadenceFilter]
    end

    subgraph Delegation Layer
        Service --> Delegate[HealthSyncDelegate]
        Delegate -->|Production| DefaultDel[DefaultHealthSyncDelegate\nwraps health ^10.2.0]
        Delegate -->|Test / Mock| TestDel[TestHealthSyncDelegate\nDeterministic In-Memory]
    end

    subgraph Platform APIs
        DefaultDel -->|iOS| HK[Apple HealthKit\nMindful Session / HR]
        DefaultDel -->|Android| HC[Google Health Connect\nExercise / HR]
    end
```

### 2.1 `HealthSyncDelegate` 抽象接口
解耦平台原生 SDK 与业务逻辑，防止原生渠道在非手机环境（测试、桌面端）中抛出未捕获异常：
- `Future<bool> configure()`: 初始化并配置（如 Android 优先使用 Health Connect）；
- `Future<bool> requestPermissions()`: 申请心率读取与正念分钟数写入权限；
- `Future<bool> hasPermissions()`: 检查权限状态；
- `Future<bool> writeMindfulMinutes({required DateTime startTime, required DateTime endTime})`: 跑后写入正念时长；
- `Future<int?> fetchLatestHeartRate({required DateTime since})`: 获取自指定时间以来的最新心率值；
- `void dispose()`: 释放资源。

### 2.2 `DefaultHealthSyncDelegate`
- 对接 `health: ^10.2.0` 的 `Health()` 单例；
- 适配平台特性：
  - iOS: 读写 `HealthDataType.MINDFULNESS`、`HealthDataType.HEART_RATE`、`HealthDataType.STEPS`；
  - Android: 读写 `HealthDataType.MOVE_MINUTES` / `HealthDataType.WORKOUT`、`HealthDataType.HEART_RATE`、`HealthDataType.STEPS`；
- 所有原生调用均附带严格的 `try-catch` 防护与安全降级。

### 2.3 `TestHealthSyncDelegate`
- 纯内存实现，支持：
  - 自定义 `isAuthorized`；
  - 记录写入的历史记账 `writtenSessions`；
  - 设置/模拟心率变化 `setMockHeartRate(int bpm)`；
  - 支持异常模拟 `simulateError = true`。

### 2.4 `HealthSyncService`
- 聚合 `HealthSyncDelegate` 与 `UserSettingsModel`；
- 管理心率采样定时器（伴跑时每 5 秒采样一次）；
- 提供 Riverpod 全局单例 Provider。

---

## 3. 伴跑状态机与音频引擎闭环集成

### 3.1 伴跑期间心率采样与降速引导
1. 在 `FlowSessionNotifier.startLaunching / completeLaunch` 中：
   - 记录起跑时间戳 `_sessionStartTime = DateTime.now()`;
   - 启动心率采样，周期回调将当前心率 `bpm` 传回；
   - 更新 `FlowSessionState.currentHeartRateBpm = bpm` 与 `isHeartRateAlert = (bpm > calmThreshold)`;
   - 将 `bpm` 传入 `AdaptiveAudioService.feedCadence(smoothedSpm, heartRateBpm: bpm)`。
2. 在 `CadenceFilter` 中：
   - 当 `isHrHigh` 为 true 时：
     - `padReverbWet = 0.78`;
     - `ambienceCutoffHz = math.min(1200.0, baseCutoffHz)`;
3. 在 `InRunBlindCanvas` 中：
   - 当 `state.isHeartRateAlert` 时，动态浮现专属舒缓降速提示胶囊。
4. 在开发者模拟器中：
   - 提供心率模拟滑块（60 ~ 190 BPM）与快捷档位（120, 150, 172 BPM），确保随时可验证声学与 UI 降速反馈。

### 3.2 跑后正念分钟数写入
1. 用户在设置中开启 `syncHealthKitMindful`（默认 true）；
2. 用户长按结束并完成日签保存（`saveAndCompleteSession`）时：
   - 计算真实伴跑有效起止时间；
   - 调用 `healthService.writeMindfulMinutes(startTime: start, endTime: end)`;
   - 控制台输出写入完成日志，若写入失败或无权限则静默安全降级，绝不阻塞日签保存和返回待机态。

---

## 4. 平台配置与权限声明

### 4.1 iOS (`ios/Runner/Info.plist`)
已配置：
- `NSHealthShareUsageDescription`
- `NSHealthUpdateUsageDescription`

### 4.2 Android (`android/app/src/main/AndroidManifest.xml`)
补充 Health Connect 声明与 intent-filter：
- `<uses-permission android:name="android.permission.health.READ_HEART_RATE"/>`
- `<uses-permission android:name="android.permission.health.READ_STEPS"/>`
- `<uses-permission android:name="android.permission.health.WRITE_STEPS"/>`
- `<uses-permission android:name="android.permission.health.WRITE_EXERCISE"/>`
- `<queries>` 包含 `com.google.android.apps.healthdata` 与 `androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE`
- `MainActivity` 注册 `ACTION_SHOW_PERMISSIONS_RATIONALE` intent-filter。

---

## 5. 测试计划

1. **委托单元测试 (`test/health_sync_test.dart`)**:
   - `TestHealthSyncDelegate` 权限授予、拒绝状态测试；
   - 正念分钟数写入历史与时长计算测试；
   - 最新心率采样与模拟心率流测试；
   - 异常捕获与降级逻辑测试。
2. **伴跑心率保护与降速声学测试**:
   - 模拟心率 > 165 BPM，断言 `CadenceFilter` 的 `padReverbWet == 0.78` 且 `ambienceCutoffHz <= 1200.0`；
   - 伴跑状态机进入 `isHeartRateAlert` 态，UI 出现心率降速胶囊；
   - 心率回落至 <= 165 BPM，混响与滤波恢复常态。
3. **跑后结算写入测试**:
   - `FlowSessionNotifier.saveAndCompleteSession` 正确触发正念时长写入；
   - 当 `syncHealthKitMindful = false` 时不触发写入；
   - 写入失败时保证数据库保存与状态重置依旧成功（防阻断）。
4. **全量回归**:
   - 运行全部 116+ 个测试，确保 100% 通过无回归。
