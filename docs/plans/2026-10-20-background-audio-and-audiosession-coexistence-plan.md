# MindfulRun 后台音频保活、原生 AudioSession 与播客混音共存实现计划 (Implementation Plan)

- **创建日期**: 2026-10-20
- **任务分类**: New Feature & Platform Audio Integration
- **前置依赖**: `docs/plans/2026-10-20-background-audio-and-audiosession-coexistence-design.md`
- **质量目标**: `flutter analyze` 0 issues, 单元测试全量通过 (原 91 + 新增测试 ≥ 100)

---

## 任务拆解与执行步骤 (Task Breakdown)

### Task 1: 依赖引入与原生平台清单审查 (Dependency & Platform Manifests)
- [x] 在 `pubspec.yaml` 引入 `audio_session: ^0.1.21` 并执行 `flutter pub get`。
- [x] 审查 `ios/Runner/Info.plist`，确保包含 `UIBackgroundModes` `audio`。
- [x] 审查 `android/app/src/main/AndroidManifest.xml`，确保包含 `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_MEDIA_PLAYBACK` 与 `WAKE_LOCK`。
- **验证方式**: `flutter pub get` 成功退出，清单文件配置无遗漏。

### Task 2: 封装 `AudioSessionManager` 与 `AudioSessionDelegate` (Core AudioSession Abstraction)
- [x] 在 `lib/features/audio_engine/application/audio_session_manager.dart` 中定义：
  - `AudioSessionDelegate` 抽象接口；
  - `DefaultAudioSessionDelegate`（封装实际 `AudioSession` 实例与安全降级）；
  - `AudioSessionManager` 类：
    - `init({bool mixWithExternalAudio})`；
    - `buildConfiguration({required bool mixWithExternalAudio})` 工厂映射；
    - `updateMixWithExternalAudio(bool mixWithExternalAudio)`；
    - `setActive(bool active)`；
    - `interruptionEventStream` 监听器（处理 Ducking 闪避与电话暂停/恢复）；
    - `becomingNoisyEventStream` 监听器（耳机拔出安全暂停）；
    - 回调注入：`onSafePauseRequested`、`onDuckingChanged`、`onInterruptionEnded`。
  - Riverpod `audioSessionManagerProvider` 定义，监听 `userSettingsProvider` 动态同步 `mixWithExternalAudio`。
- **验证方式**: 编写单元测试验证配置参数、事件分发与回调。

### Task 3: 改造 `FlowSessionNotifier` 与 `FlowSessionState` (State Machine Extension)
- [x] 在 `lib/features/flow_runner/domain/run_session_state.dart`：
  - 为 `FlowSessionState` 增加 `bool isPaused` 属性（默认 `false`）；
  - 更新 `copyWith` 与构造器。
- [x] 在 `lib/features/flow_runner/application/flow_session_notifier.dart`：
  - 实现 `pauseSession()`（停止计时器、调用音频服务 `pauseSession`、更新 `isPaused: true`）；
  - 实现 `resumeSession()`（恢复计时器、调用音频服务 `resumeSession`、更新 `isPaused: false`）；
  - 接入 `AudioSessionManager.onSafePauseRequested`，耳机拔出时自动触发安全暂停；
  - 在 `finishRunSession()` 与 `saveAndCompleteSession()` 时确保释放或重置暂停状态。
- **验证方式**: 针对 `FlowSessionNotifier` 新增暂停/恢复及安全暂停单测。

### Task 4: 改造 `AdaptiveAudioService` 联动 Ducking 与淡出淡入 (Ducking & Smooth Transitions)
- [x] 在 `lib/features/audio_engine/application/adaptive_audio_service.dart`：
  - 增加 `AudioSessionManager? _sessionManager` 支持注入；
  - 引入 `_duckingFactor`（默认 1.0），在 `applyTargets` 时将最终增益乘以 `_duckingFactor`；
  - 增加 `setDuckingFactor(double factor)` 平滑衰减/恢复方法；
  - 在 `startSession` 时调用 `_sessionManager?.setActive(true)`；
  - 在 `stopSession` 与 `dispose` 时调用 `_sessionManager?.setActive(false)`；
  - 联动 `AudioSessionManager` 的中断回调。
- **验证方式**: 单元测试验证 duckingFactor 乘数与 setActive 调用。

### Task 5: 优化 `InRunBlindCanvas` 伴跑画布交互 (UI Feedback for Pause)
- [x] 在 `lib/features/flow_runner/presentation/in_run_blind_canvas.dart`：
  - 当 `sessionState.isPaused` 为 `true` 时，在反馈区显示 `🎧 耳机已断开 · 音频已安全暂停 (点击屏幕恢复)` 胶囊；
  - 点击或长按时支持轻触恢复伴跑。
- **验证方式**: Widget 测试验证暂停胶囊渲染与点击恢复。

### Task 6: 编写完整测试套件并回归 (Testing & Quality Gates)
- [x] 编写 `test/audio_session_manager_test.dart`（15 个测试用例）；
- [x] 更新 `test/phase2_flow_runner_test.dart` 补充暂停状态机与 UI 测试（2 个测试用例）；
- [x] 执行全量测试 `flutter test`，确保 100% 通过（共 108 tests 全部通过）；
- [x] 执行 `flutter analyze` 确保 0 warning / 0 error。
- **验证方式**: 所有质量门禁无报错通过。

### Task 7: Git Commit (Phase 4 Git Commit)
- [ ] 遵循工程规范提交变更，清晰记录实现意图。
