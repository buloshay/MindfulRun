# MindfulRun 代码与设计规范对齐及性能专项优化设计文档 (Design Doc)

- **创建日期**: 2026-10-20
- **任务分类**: Large Bug Fix, Architecture Refactor & Performance Optimization
- **状态**: Pending Review
- **责任模块**: `lib/app.dart`, `lib/core/`, `lib/features/flow_runner/`, `lib/features/audio_engine/`, `lib/features/settings/`, `lib/features/sanctuary/`

---

## 1. 背景与现状问题分析 (Background & Problem Analysis)

在对 MindfulRun 全项目代码及开篇 5 篇设计文档进行全面审查后，发现整体工程架构与核心体验（4 轨无缝音频、莫兰迪动态色板、GLSL 着色器、5 态状态机、Drift 本地优先数据库）还原度极高，但存在以下关键架构脱节与性能隐患：

### 1.1 性能与渲染架构隐患 (Performance & Rendering Bottlenecks)
1. **根外壳 20Hz 无效全树重构**：`lib/app.dart` 中 `MainNavigationShell` 调用了 `ref.watch(flowSessionProvider)`。伴跑期间音频引擎以 20Hz（每 50ms 一次）触发步频防抖刷新，导致 `Scaffold`、`IndexedStack`、`BottomNavigationBar` 每秒被强制全树重构 20 次。
2. **着色器节拍器每帧触发 `setState`**：`ShaderOrbWidget` 在 60/120Hz `Ticker` 回调中调用 `setState`，每帧重新分配 `ShaderOrbPainter`，且缺少 `RepaintBoundary` 图层隔离，造成相邻视图连带重绘。
3. **音频引擎 FFI 跨语言调用无差值过滤**：`SoLoudAudioBackend.applyTargets` 每 50ms 无条件向 C++ 引擎写入音量、频率与倍速，匀速慢跑时产生高频冗余 FFI 桥接开销。
4. **历史记录长列表缺乏视口懒加载**：`SanctuaryScreen` 中的历史日签时间轴使用 `Column(children: ...)` 嵌套于 `ListView`，所有卡片在进页瞬间全量实例化。

### 1.2 核心业务闭环与设计文档脱节 (Gaps & Incomplete Business Loops)
1. **天时彩蛋未自动闭环**：`DatabaseRepository.checkAndUnlockContextualEggs` 方法已实现且单测通过，但在 `FlowSessionNotifier.saveAndCompleteSession` 跑后保存中未被调用，导致正常跑步无法自动解锁 6 大天时彩蛋。
2. **用户设置未持久化且未联动声学滤波引擎**：
   - 24 项用户设置未接入 `SharedPreferences`，应用重启后全部丢失；
   - 用户在设置中切换的步频阈值（如健走友好档 105 SPM 或自定义步频）、里程碑间隔、降速缓冲时间未动态注入到正在运行的 `CadenceFilter`。
3. **缺少真实硬件计步管道**：`pubspec.yaml` 缺少 `pedometer`，`feedCadence` 仅由开发者模拟器滑块调用，真实用户在户外跑动时无法读取传感器脉冲。
4. **缺少 Tier 3 窗边 3 分钟室内呼吸保底交互**：深夜或暴雨时仅有后台时长放宽逻辑，缺少直观的“窗边听雨 / 室内静息呼吸”专属卡片与状态引导。

---

## 2. 目标与非目标 (Goals and Non-Goals)

### 2.1 核心目标 (Goals)
1. **消除 20Hz 根节点无效重建与 120Hz 着色器帧开销**：
   - `app.dart` 改为精确的属性选择器监听（`.select`），跑步时根导航壳重构率降为 0；
   - `ShaderOrbWidget` 重构为 `repaint: Listenable` 驱动，彻底移除每帧 `setState`，并强制包裹 `RepaintBoundary`。
2. **打通天时彩蛋跑后自动判定与解锁闭环**：
   - 会话保存时自动获取起跑时间、当地天气、日落时间与风速，自动触发彩蛋判定，并在黑胶日签卡片中高亮提示新解锁碎片。
3. **实现全量设置持久化与音频引擎实时双向联动**：
   - 引入 `shared_preferences` 实现 `UserSettingsModel` 键值持久化，冷启动自动恢复；
   - 用户修改设置即时热更新到 `CadenceFilter`（步频阈值、降速缓冲、风铃间隔、外部混音共存）。
4. **接入真机硬件计步传感器管道 (`pedometer`)**：
   - 监听硬件步伐流，自动计算实时步频并平滑注入 `AdaptiveAudioService.feedCadence`，同时保留开发者模拟器作为 Debug 备选。
5. **音频 DSP FFI 差值过滤与干净启动**：
   - 为音量、滤波器频率、播放速率设置 Epsilon 门限，仅在差值超过阈值时发起 FFI 调用；
   - 修复 Pulse 轨启动瞬间未带 `volume: 0.0` 导致的微弱杂音。
6. **补全 Tier 3 室内呼吸保底视图与长列表虚拟化优化**：
   - 深夜（22:30 后）或雨天首页展示“窗边听雨 · 3 分钟室内呼吸”轻量契约卡；
   - `SanctuaryScreen` 历史时间轴优化为 `ListView.builder` 懒加载。

### 2.2 非目标 (Non-Goals)
1. 不推翻现有的 Drift SQLite 数据库结构，保持向下兼容；
2. 不替换现有的 GLSL Fragment Shader 着色器代码；
3. 本阶段不接入真实的 Apple StoreKit / Google Play 支付 SDK，保持沙盒模拟状态。

---

## 3. 详细架构与技术设计方案 (Detailed Technical Design)

### 3.1 渲染与状态分发性能优化方案

#### 3.1.1 顶级导航壳选择器重构 (`lib/app.dart`)
- **原代码隐患**:
  ```dart
  final sessionState = ref.watch(flowSessionProvider);
  final isIdle = sessionState.step == FlowStep.idle;
  ```
- **改造方案**:
  ```dart
  final isIdle = ref.watch(flowSessionProvider.select((s) => s.step == FlowStep.idle));
  ```
  通过 Riverpod 的 `.select` 操作符，只有当 `step == FlowStep.idle` 的布尔值发生变化时，才会触发 `MainNavigationShell.build()`。伴跑期间每 50ms 的 `smoothedSpm` 波动不再波及根组件，彻底消除全局 20 FPS 无效重构。

#### 3.1.2 着色器动画重构与图层隔离 (`shader_orb_painter.dart`)
- **原代码隐患**: Ticker 每帧调用 `setState`，在 120Hz 下每秒 build 120 次。
- **改造方案**:
  1. `_ShaderOrbWidgetState` 内部维护 `AnimationController`（或者直接利用 Ticker 更新 `ValueNotifier<double>` 作为 `Listenable`）；
  2. `ShaderOrbPainter` 继承 `CustomPainter(repaint: _timeNotifier)`；
  3. `CustomPaint` 外层包裹 `RepaintBoundary`，将 GPU 着色器渲染独立限制在其专属离屏 Layer 中，完全阻断对父级与同级组件的 Dirty 标记传播。

#### 3.1.3 伴跑画布细粒度拆分 (`in_run_blind_canvas.dart`)
- 将 `Text('$minutes : $seconds')` 计时器提取为独立的 `ConsumerWidget` 或使用 `select((s) => s.elapsedDuration)`，仅在秒数改变（1Hz）时更新排版；
- 将红绿灯提示组件独立使用 `select((s) => s.isWaitingTrafficLight)`，避免在 20Hz 循环中重复计算装饰盒。

---

### 3.2 用户设置持久化与音频滤波动态注入方案

#### 3.2.1 `UserSettingsNotifier` 持久化改造 (`lib/features/settings/`)
1. 在 `pubspec.yaml` 中添加 `shared_preferences: ^2.3.2`；
2. 在 `lib/core/database/` 中创建 `preferences_service.dart` 或在 `UserSettingsNotifier` 中通过 JSON/键值对进行全量映射；
3. 支持序列化配置：`weeklyGoalCount`, `minValidDurationMinutes`, `cadencePreset`, `customEnterSpm`, `slowDownGraceSeconds`, `milestoneChimeMinutes`, `mixWithExternalAudio`, `isPlusMember`, `isOnboardingCompleted`, `initialSeedDate` 等；
4. 初始化时异步恢复用户配置，避免冷启动时重置为初始状态。

#### 3.2.2 设置到音频引擎的响应式动态注入
1. 在 `AdaptiveAudioService` 初始化或监听 `userSettingsProvider` 时，执行实时同步：
   ```dart
   void syncWithUserSettings(UserSettingsModel settings) {
     _filter.configuredEnterSpm = settings.effectiveEnterSpm;
     _filter.stillGraceSeconds = settings.slowDownGraceSeconds.toDouble();
     _filter.milestoneIntervalMinutes = settings.milestoneChimeMinutes;
     _filter.mixWithExternalAudio = settings.mixWithExternalAudio;
     _filter.calmHeartRateThreshold = settings.calmHeartRateThreshold;
   }
   ```
2. 当用户在「设置中心」切换为“健走友好 (105 SPM)”或完成 10 秒原地踏步测定时，`CadenceFilter` 的心流触发阈值立即热生效，无需重启应用。

---

### 3.3 天时彩蛋跑后自动判定与解锁闭环方案

#### 3.3.1 闭环触发点 (`flow_session_notifier.dart`)
在 `saveAndCompleteSession` 方法中：
1. 获取当前时间 `sessionDate`；
2. 解析当前主题和天气情况（来自 `palette` 或 `weather_time_context.dart` 的实时状态）；
3. 调用 `DatabaseRepository.checkAndUnlockContextualEggs`：
   ```dart
   final newlyUnlockedEggs = await _repository.checkAndUnlockContextualEggs(
     runTime: sessionDate,
     weatherCondition: weatherString,
     windSpeedKmh: windSpeed,
     isFullMoon: isFullMoonDate(sessionDate),
   );
   ```
4. 将新解锁的彩蛋信息打包入 `SaveSessionResult`，跑后结算页及 SnackBar 弹出通知：*“✨ 达成天时奇遇！成功捕获《雨落芭蕉》声音碎片”*。

---

### 3.4 真实硬件计步传感器管道方案 (`pedometer`)

#### 3.4.1 传感器数据流接入
1. 引入 `pedometer: ^4.0.2`；
2. 在 `FlowSessionNotifier` 中维护 `StreamSubscription<StepCount>? _stepSubscription`；
3. 当状态跃迁至 `FlowStep.inRunFlow` 时：
   - 订阅 `Pedometer.stepCountStream`；
   - 记录步伐脉冲时间戳差值 $\Delta t$，计算瞬时步频 $\text{rawSPM} = 60.0 / \Delta t$；
   - 持续调用 `_audioService.feedCadence(rawSpm)`；
   - 遇到权限拒绝或传感器不可用时（如模拟器），安全降级并自动开启开发者模拟器。
4. 会话结束或暂停时及时取消订阅，释放硬件监听通道。

---

### 3.5 音频 DSP FFI 差值过滤与干净启动方案

#### 3.5.1 Epsilon 差值过滤门限 (`adaptive_audio_service.dart`)
在 `SoLoudAudioBackend.applyTargets` 中维护上一帧应用值：
- 音量变化门限 $\Delta \text{Gain} > 0.005$；
- 截止频率变化门限 $\Delta \text{Cutoff} > 5.0\text{ Hz}$；
- 播放速度变化门限 $\Delta \text{Rate} > 0.01$；
只有超过门限时才发起 `_soLoud.setVolume` 等 FFI 跨语言调用，将稳定跑步状态下的 CPU 桥接开销降低 70% 以上。

#### 3.5.2 Pulse 轨启动零爆音
在 `SoLoudAudioBackend.startStems` 中：
```dart
_pulseHandle = await _soLoud.play(_pulseSource!, volume: 0.0, looping: true);
```
杜绝先全音量播放后下调音量的毫秒级杂音风险。

---

### 3.6 室内呼吸保底与印记馆长列表虚拟化

1. **Tier 3 室内呼吸保底**：
   - 当检测到当前时间为深夜（22:30~05:00）或雨天色板时，在待机页微习惯目标选择器右侧浮现「3分钟窗边呼吸」专属入口；
   - 运行 3 分钟即可顺利触发跑后结算并获得周水滴。
2. **印记馆时间轴长列表懒加载**：
   - 将 `sanctuary_screen.dart` 的 `Column` 改为 `SliverList` 或 `ListView.builder`，仅在卡片进入视口时创建渲染对象。

---

## 4. 测试与验证计划 (Test & Verification Plan)

1. **单元测试集扩展**:
   - `test/performance_and_selector_test.dart`：验证 `app.dart` 与伴跑状态变化时根组件不发生多余 build；
   - `test/settings_persistence_test.dart`：验证设置修改后持久化恢复与向 `CadenceFilter` 阈值注入；
   - `test/contextual_eggs_auto_unlock_test.dart`：验证会话保存时自动触发并点亮彩蛋。
2. **回归测试**:
   - 确保原有 89 项测试（Phase 2~7、音频完整性、步频滤波等）100% 保持通过。
3. **静态分析**:
   - 运行 `flutter analyze` 确保 0 告警。
