# MindfulRun Apple HealthKit / Google Health Connect 双向同步实施计划

- **版本**: 1.0.0
- **创建日期**: 2026-10-20
- **对应设计文档**: [docs/plans/2026-10-20-healthkit-health-connect-sync-design.md](file:///Users/xia/mobile_project/MindfulRun/docs/plans/2026-10-20-healthkit-health-connect-sync-design.md)

---

## 阶段规划概览

| 阶段 | 任务目标 | 核心涉及文件 |
| :--- | :--- | :--- |
| **Task 1** | Android 原生配置补充与依赖确认 | `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml` |
| **Task 2** | 构建 `HealthSyncDelegate` 抽象接口与默认/测试委托 | `lib/features/health_sync/application/health_sync_delegate.dart` |
| **Task 3** | 构建 `HealthSyncService` 与 Riverpod Provider | `lib/features/health_sync/application/health_sync_service.dart` |
| **Task 4** | 升级 `CadenceFilter` 高心率降速声学保护 (高频限 1200Hz) | `lib/features/flow_runner/application/cadence_filter.dart` |
| **Task 5** | 改造 `FlowSessionState` 与 `FlowSessionNotifier` 接入心率与跑后写入 | `lib/features/flow_runner/domain/run_session_state.dart`, `flow_session_notifier.dart` |
| **Task 6** | 在 `InRunBlindCanvas` 与开发者模拟器中增加心率 UI 与控制 | `in_run_blind_canvas.dart`, `flow_home_screen.dart` |
| **Task 7** | 设置页健康权限开关交互打通 | `lib/features/settings/presentation/settings_screen.dart` |
| **Task 8** | 编写单元与集成测试套件并运行全量回归 | `test/health_sync_test.dart`, `flutter test` |

---

## 任务细分与执行步骤

### Task 1: Android 原生配置补充与依赖确认
- 检查 `pubspec.yaml` 中的 `health: ^10.2.0`；
- 在 `android/app/src/main/AndroidManifest.xml` 中增加 Health Connect 权限、intent-filter 与 queries 声明；
- 验证：运行 `flutter analyze` 确保无异常。

### Task 2: HealthSyncDelegate 抽象委托层实现
- 创建 `lib/features/health_sync/application/health_sync_delegate.dart`；
- 定义 `HealthSyncDelegate` 抽象类：
  - `Future<bool> configure();`
  - `Future<bool> requestPermissions();`
  - `Future<bool> hasPermissions();`
  - `Future<bool> writeMindfulMinutes({required DateTime startTime, required DateTime endTime});`
  - `Future<int?> fetchLatestHeartRate({required DateTime since});`
  - `void dispose();`
- 实现 `DefaultHealthSyncDelegate`：
  - 包装 `Health()`；
  - 异常全捕获与安全降级；
- 实现 `TestHealthSyncDelegate`：
  - 支持可控的权限状态、记录写入历史、心率模拟；
- 验证：文件结构清晰，无语法错误。

### Task 3: HealthSyncService 与 Riverpod 注入
- 创建 `lib/features/health_sync/application/health_sync_service.dart`；
- 支持周期性心率轮询采样器（`startHeartRateSampling` / `stopHeartRateSampling`）；
- 结合 `userSettingsProvider` 控制开关；
- 定义 `healthSyncDelegateProvider` 与 `healthSyncServiceProvider`。

### Task 4: CadenceFilter 心率过载降速声学保护升级
- 修改 `lib/features/flow_runner/application/cadence_filter.dart`；
- 满足设计规范：当 `isHrHigh` 为 true 时：
  - `padReverbWet = 0.78`；
  - `ambienceCutoffHz = math.min(1200.0, baseCutoffHz)`；
- 验证：原有音频单测保持绿色。

### Task 5: FlowSessionNotifier 伴跑生命周期与跑后正念写入联动
- 修改 `lib/features/flow_runner/domain/run_session_state.dart`：
  - 添加 `currentHeartRateBpm: int?`、`isHeartRateAlert: bool`、`simulatedHeartRateBpm: int?`；
- 修改 `lib/features/flow_runner/application/flow_session_notifier.dart`：
  - 注入 `HealthSyncService` 与 `UserSettingsNotifier`；
  - 起跑进入伴跑态时启动心率采样监听；
  - 将心率数据实时转发至 `AdaptiveAudioService.feedCadence(..., heartRateBpm: hr)`；
  - 跑后结算 `saveAndCompleteSession` 时，自动调用正念分钟数写入；
  - 暂停与结束时清理心率采样器。

### Task 6: InRunBlindCanvas 降速提醒与 FlowHomeScreen 模拟器扩展
- 在 `InRunBlindCanvas` 的 `_buildDynamicFeedbackPills` 中添加心率偏高专属舒缓胶囊；
- 在 `FlowHomeScreen` 的步频模拟器展开面板中添加心率模拟滑块（60 ~ 190 BPM）与快捷档位。

### Task 7: 设置页健康同步开关联动
- 在 `SettingsScreen` 中，当用户切换 `syncHealthKitMindful` 开关时，若开启则触发 `healthService.requestPermissions()`，并提供友好 SnackBar 提示。

### Task 8: 单元与 Widget 测试全覆盖及验证
- 新建 `test/health_sync_test.dart`，覆盖：
  - 委托授权与权限检查；
  - 跑后正念分钟数写入与时长边界校验；
  - 心率过载 > 165 BPM 时音频参数（混响 0.78、低通 1200Hz）断言；
  - InRunBlindCanvas UI 提示展示；
  - 模拟器注入心率；
  - 开关禁用时跳过写入；
  - 异常降级不阻断会话结算；
- 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test`；
- 运行 `flutter analyze` 确保 0 errors, 0 warnings。
