# MindfulRun 后台音频保活、原生 AudioSession 与播客混音共存设计文档 (Design Doc)

- **创建日期**: 2026-10-20
- **任务分类**: New Feature & Platform Audio Integration
- **状态**: In Progress
- **责任模块**: `lib/features/audio_engine/`, `lib/features/flow_runner/`, `ios/`, `android/`

---

## 1. 背景与业务价值 (Background & Value)

MindfulRun 作为一款主打“正念音景慢跑”的高品质独立应用，核心运动体验是将手机放置于口袋、佩戴耳机伴跑 10~30 分钟。在真实户外与健身房场景中，用户高频存在以下复合使用诉求与系统交互：
1. **播客/音乐共存混音 (`mixWithExternalAudio`)**：用户常边听播客（如小宇宙、Apple Podcasts）边慢跑，此时 MindfulRun 的自然环境音与步伐节拍应以伴奏姿态无缝混入，而非强行抢占音频独占权打断用户听觉。
2. **锁屏与切后台持续保活**：用户锁屏或熄屏后，C++ SoLoud 实时 DSP 音频引擎与 4 轨动态滤波混音必须持续平滑播放，不能被 iOS / Android 系统的省电策略与后台冻结机制中止。
3. **拔出耳机安全暂停 (`becomingNoisyEvent`)**：跑步过程中若耳机被意外拔出或蓝牙断连，应用必须立即执行静音与安全暂停，防止音频从手机外放喇叭突兀巨响，符合 Apple 与 Android 原生人机交互规范。
4. **系统音频焦点中断与平滑淡出/恢复 (`interruptionEvent`)**：电话呼入、语音通话、Siri 激活或系统导航语音提示时，引擎需区分中断类型执行平滑对数淡出暂停（电话）或音量避让闪避 Ducking（导航提醒），并在中断结束后丝滑淡入恢复。

---

## 2. 目标与非目标 (Goals and Non-Goals)

### 2.1 核心目标 (Goals)
1. **引入 `audio_session: ^0.1.21`**，在 `lib/features/audio_engine/application/` 中封装高内聚、易测试的 `AudioSessionManager`：
   - 抽象 `AudioSessionDelegate` 接口与实现 `DefaultAudioSessionDelegate`，确保生产环境使用原生平台能力，单元测试与 CI 环境下支持 100% 隔离注入模拟事件。
   - 配置原生 `AVAudioSessionCategory.playback` 与模式，根据 `UserSettingsModel.mixWithExternalAudio` 动态切换：
     - **开启混音**：`AVAudioSessionCategoryOptions.mixWithOthers`，Android 设置为 `AndroidAudioFocusGainType.gainTransientMayDuck`，允许与播客/第三方音乐并行。
     - **独占沉浸**：`AVAudioSessionCategoryOptions.duckOthers`，Android 设置为 `AndroidAudioFocusGainType.gain`，突出正念音景。
   - 监听 `becomingNoisyEvent`（耳机拔出），联动 `FlowSessionNotifier` 执行 `safePause()`。
   - 监听 `interruptionEvent`（电话/导航），实现平滑淡出（Phone call/Siri）与音量避让（Ducking）及中断结束后的丝滑恢复。
2. **后台音频保活与系统清单对齐**：
   - iOS 确认 `Info.plist` 中的 `UIBackgroundModes` 包含 `audio`。
   - Android 确认 `AndroidManifest.xml` 中配置了 `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_MEDIA_PLAYBACK` 与 `WAKE_LOCK`。
   - 联动 `AdaptiveAudioService` 生命周期：起跑或伴跑激活时激活音频会话 `setActive(true)`，停止会话时注销 `setActive(false)`。
3. **状态机补全与 UI 视觉反馈**：
   - 为 `FlowSessionState` 增加 `isPaused` 字段，并在 `FlowSessionNotifier` 中实现 `pauseSession()` 与 `resumeSession()` 方法。
   - 在 `in_run_blind_canvas.dart` 中为耳机断开/安全暂停状态提供温和的视觉反馈胶囊。
4. **质量门禁保证**：
   - 补充完善的单元测试与集成测试，覆盖 AudioSessionManager 配置、混音动态切换、Ducking 闪避、电话中断淡出淡入、耳机拔出联动暂停；
   - 确保原有的 91 个测试继续 100% 通过，`flutter analyze` 保持 0 warning。

### 2.2 非目标 (Non-Goals)
1. 本阶段不引入重型 `audio_service` 锁屏锁屏控制栏插件（后续在 MediaSession 专项中迭代），以避免引入复杂的 Service 进程间通信；
2. 不修改已有的 Drift 数据库架构与 GLSL 着色器。

---

## 3. 详细架构设计 (Architecture & Technical Design)

### 3.1 模块分层与依赖关系

```mermaid
flowchart TD
    US[UserSettingsModel\nmixWithExternalAudio] -->|ref.listen| ASM[AudioSessionManager]
    ASM -->|delegate| ASD[AudioSessionDelegate\nDefault / Test]
    ASD -->|Platform Channel| AS[audio_session Plugin\nAVAudioSession / AudioManager]
    
    AAS[AdaptiveAudioService] <-->|interruption ducking / fade / setActive| ASM
    ASM -->|becomingNoisy safePause| FSN[FlowSessionNotifier]
    FSN -->|update state.isPaused| IBC[InRunBlindCanvas UI]
```

### 3.2 `AudioSessionManager` 类设计

```dart
abstract class AudioSessionDelegate {
  Stream<void> get becomingNoisyEventStream;
  Stream<AudioInterruptionEvent> get interruptionEventStream;
  Future<void> configure(AudioSessionConfiguration configuration);
  Future<bool> setActive(bool active);
  Future<void> dispose();
}

class AudioSessionManager {
  final AudioSessionDelegate _delegate;
  bool _isInitialized = false;
  bool _mixWithExternalAudio = false;
  bool _isActive = false;
  bool _isDucked = false;
  bool _wasPausedByInterruption = false;
  
  // 回调注册
  VoidCallback? onSafePauseRequested;
  ValueChanged<double>? onDuckingChanged;
  VoidCallback? onInterruptionEnded;
  ...
}
```

### 3.3 音频会话配置矩阵 (AudioSession Configuration Matrix)

| 平台 | 模式 (`mixWithExternalAudio == true`) | 模式 (`mixWithExternalAudio == false`) |
| :--- | :--- | :--- |
| **iOS** | `category: playback`<br>`options: mixWithOthers \| allowBluetooth \| allowBluetoothA2dp \| allowAirPlay`<br>`mode: defaultMode` | `category: playback`<br>`options: duckOthers \| allowBluetooth \| allowBluetoothA2dp \| allowAirPlay`<br>`mode: defaultMode` |
| **Android** | `usage: media`<br>`contentType: music`<br>`gainType: gainTransientMayDuck`<br>`willPauseWhenDucked: false` | `usage: media`<br>`contentType: music`<br>`gainType: gain`<br>`willPauseWhenDucked: false` |

### 3.4 电话中断与导航 Ducking 处理策略

1. **临时中断 Ducking (`AudioInterruptionType.duck`)**：
   - `event.begin == true`：触发 `onDuckingChanged(0.25)`，以 200ms 对数平滑将 4 轨整体输出音量衰减至 25%，为第三方导航/语音提示留出清晰频段；
   - `event.begin == false`：触发 `onDuckingChanged(1.0)`，以 300ms 丝滑恢复正常混音音量。
2. **独占中断 (`AudioInterruptionType.pause` 或 `unknown`)**：
   - `event.begin == true`：记录 `_wasPausedByInterruption = true`，平滑淡出并在 200ms 后执行音频引擎暂停；
   - `event.begin == false`：若此前由中断导致暂停，触发 `onInterruptionEnded` 恢复播放并执行 400ms 平滑淡入。
3. **耳机拔出 (`becomingNoisyEventStream`)**：
   - 触发 `onSafePauseRequested`，通知 `FlowSessionNotifier.pauseSession()`，更新 `FlowSessionState(isPaused: true)`，全屏展示温和暂停微提示。

---

## 4. 测试计划与验证规范 (Test Plan)

1. **单元测试 (`test/audio_session_manager_test.dart`)**：
   - `TestAudioSessionDelegate` 能够正确接收并记录 `AudioSessionConfiguration` 的 category 与 options。
   - `mixWithExternalAudio` 切换时，正确更新 options 为 `mixWithOthers` 或 `duckOthers`。
   - 触发 `interruptionEvent(begin: true, duck)` 时正确触发 ducking 回调。
   - 触发 `interruptionEvent(begin: true, pause)` 与 `begin: false` 时正确联动暂停与恢复。
   - 触发 `becomingNoisyEvent` 时正确触发 `safePauseRequested`。
2. **状态联动测试 (`test/phase2_flow_runner_test.dart` & 集成测试)**：
   - `FlowSessionNotifier` 新增 `isPaused` 字段初始为 `false`。
   - 伴跑态下调用 `pauseSession()` 时 `isPaused` 变为 `true`，且计时器暂停；调用 `resumeSession()` 时 `isPaused` 变为 `false` 且计时器恢复。
   - `InRunBlindCanvas` 正确渲染暂停状态提示。
3. **全量回归测试**：
   - 执行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test`，测试用例数由 91 个扩展至 100+ 个，保证 100% 通过。
   - 执行 `flutter analyze` 保持 0 warning / 0 error。
