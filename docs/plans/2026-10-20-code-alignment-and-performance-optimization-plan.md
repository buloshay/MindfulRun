# MindfulRun 代码对齐与性能优化实施计划文档 (Implementation Plan)

- **创建日期**: 2026-10-20
- **关联设计文档**: [2026-10-20-code-alignment-and-performance-optimization-design.md](./2026-10-20-code-alignment-and-performance-optimization-design.md)
- **目标**: 彻底消除 20Hz 根外壳无效重构与着色器帧重绘开销，打通天时彩蛋自动解锁、设置持久化与音频引擎热注入闭环，接入硬件计步管道与长列表虚拟化。

---

## 任务拆解与分步执行路线 (Task Breakdown & Roadmap)

### 任务 1: 根导航外壳与着色器关键渲染性能修复 (Performance P0)
* **涉及路径**:
  - `lib/app.dart`
  - `lib/features/flow_runner/presentation/shader_orb_painter.dart`
  - `lib/features/flow_runner/presentation/in_run_blind_canvas.dart`
  - `lib/features/flow_runner/presentation/flow_home_screen.dart`
* **执行步骤**:
  1. 修改 `lib/app.dart`：将 `ref.watch(flowSessionProvider)` 改为精细属性监听 `ref.watch(flowSessionProvider.select((s) => s.step == FlowStep.idle))`，阻断 20Hz 状态刷新向顶层扩散；
  2. 重构 `ShaderOrbWidget`：
     - 将 `_elapsedTime` 放入 `ValueNotifier<double>` 或直接用 `AnimationController`，移除 Ticker 中的 `setState`；
     - `ShaderOrbPainter` 构造函数接收 `repaint: _timeNotifier`；
     - 在 `ShaderOrbWidget` 的 `CustomPaint` 外层包裹 `RepaintBoundary`；
  3. 细化 `in_run_blind_canvas.dart`：计时器数字与红绿灯提示组件使用局部 Selector 监听。
* **验证方式**:
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test test/phase2_flow_runner_test.dart` 确认伴跑与待机视图正常。

---

### 任务 2: 音频 DSP FFI 差值过滤与 Pulse 轨启动零爆音 (Audio P0)
* **涉及路径**:
  - `lib/features/audio_engine/application/adaptive_audio_service.dart`
* **执行步骤**:
  1. 在 `SoLoudAudioBackend` 中增加缓存变量 `_lastAmbienceGain`, `_lastAmbienceCutoffHz`, `_lastPadGain`, `_lastPulseGain`, `_lastPulseRate`；
  2. 在 `applyTargets` 中增加 Epsilon 门限判定：
     - 音量变化绝对值 $\ge 0.005$ 时才调用 `_soLoud.setVolume`；
     - 频率变化绝对值 $\ge 5.0\text{ Hz}$ 时才调用 `_soLoud.filters.biquadResonantFilter.frequency.value`；
     - 播放倍速变化绝对值 $\ge 0.01$ 时才调用 `_soLoud.setRelativePlaySpeed`；
  3. 在 `startStems` 中修改 Pulse 轨初始启动参数：
     ```dart
     _pulseHandle = await _soLoud.play(_pulseSource!, volume: 0.0, looping: true);
     ```
     彻底杜绝起步瞬间的微小杂音。
* **验证方式**:
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test test/adaptive_audio_service_test.dart`。

---

### 任务 3: 用户设置中心持久化与向 CadenceFilter 动态注入 (Settings P0)
* **涉及路径**:
  - `pubspec.yaml`
  - `lib/features/settings/domain/user_settings_model.dart`
  - `lib/features/settings/application/user_settings_notifier.dart`
  - `lib/features/audio_engine/application/adaptive_audio_service.dart`
  - `lib/features/flow_runner/application/cadence_filter.dart`
* **执行步骤**:
  1. 引入 `shared_preferences: ^2.3.2` 到 `pubspec.yaml` 并运行 `flutter pub get`；
  2. 在 `UserSettingsModel` 中增加 `toJson()` 与 `fromJson()` 序列化方法；
  3. 在 `UserSettingsNotifier` 中增加基于 `SharedPreferences` 的读取恢复与写入持久化；
  4. 在 `AdaptiveAudioService` 中提供 `syncWithUserSettings(UserSettingsModel settings)`，并在 Riverpod `adaptiveAudioServiceProvider` 中监听 `userSettingsProvider`，实时同步 `configuredEnterSpm`、`stillGraceSeconds`、`milestoneIntervalMinutes`、`mixWithExternalAudio`。
* **验证方式**:
  - 编写并运行设置持久化与音频滤波动态参数同步单元测试。

---

### 任务 4: 天时彩蛋跑后保存自动判定与解锁闭环 (Database & Flow P0)
* **涉及路径**:
  - `lib/features/flow_runner/application/flow_session_notifier.dart`
  - `lib/features/flow_runner/presentation/frequency_card_sheet.dart`
  - `lib/core/database/database_repository.dart`
* **执行步骤**:
  1. 在 `FlowSessionNotifier.saveAndCompleteSession` 中：
     - 获取当前时间、当前色板/天气文案；
     - 判定并调用 `_repository.checkAndUnlockContextualEggs(runTime: sessionDate, ...)`；
     - 将新解锁彩蛋列表放入返回结果；
  2. 在 `FrequencyCardSheet` 中增强跑后展示：如果本次跑后解锁了新的天时彩蛋，在日签卡片下方浮现专属彩蛋祝贺徽章；
  3. 跑后完成 SnackBar 提示中同步包含天时彩蛋解锁文案。
* **验证方式**:
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test test/phase3_database_and_card_test.dart`。

---

### 任务 5: 真实硬件计步传感器管道接入与降级保护 (Sensors P1)
* **涉及路径**:
  - `pubspec.yaml`
  - `lib/features/flow_runner/application/flow_session_notifier.dart`
* **执行步骤**:
  1. 在 `pubspec.yaml` 中添加 `pedometer: ^4.0.2`；
  2. 在 `FlowSessionNotifier` 中维护 `StreamSubscription<StepCount>? _stepCountSub` 与步伐时间戳队列；
  3. 当起跑进入 `FlowStep.inRunFlow` 时：
     - 若模拟器未开启，自动订阅 `Pedometer.stepCountStream`；
     - 通过连续步数时间差计算实时瞬时 SPM 并调用 `_audioService.feedCadence(calculatedSpm)`；
     - 异常或权限不足时捕获异常，回退至平稳心流步频或激活开发者模拟器；
  4. 结束伴跑时取消订阅并清空传感器监听。
* **验证方式**:
  - 运行单元测试并验证模拟器与真实传感器双重管道互不干扰。

---

### 任务 6: Tier 3 室内 3 分钟呼吸微习惯与印记馆长列表虚拟化 (UX & Performance P1)
* **涉及路径**:
  - `lib/features/flow_runner/presentation/flow_home_screen.dart`
  - `lib/features/sanctuary/presentation/sanctuary_screen.dart`
* **执行步骤**:
  1. 在 `FlowHomeScreen` 中增加环境感知：当处于雨天色板或深夜（22:30 以后）且开启微习惯保底时，目标时长选择器旁展示「🍃 窗边呼吸 3 min」专属快捷胶囊；
  2. 点击该模式目标时长设为 3 分钟，起跑后伴跑 3 分钟即可达成有效出门计入周水滴；
  3. 修改 `SanctuaryScreen`：将时间轴卡片构建从全量 `Column` 重构为基于 `ListView.builder` 的长列表懒加载，保障长历史记录下的 60fps 流畅滑动。
* **验证方式**:
  - 运行 `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test test/phase4_habit_and_tabs_test.dart`。

---

### 任务 7: 完整回归测试与代码提交 (Verification & Git Commit)
* **执行步骤**:
  1. 执行全局全量单元与部件测试：
     `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter test`
  2. 执行代码静态分析：
     `NO_PROXY="localhost,127.0.0.1" no_proxy="localhost,127.0.0.1" flutter analyze`
  3. 审查 `git status` 与 `git diff`；
  4. 规范提交代码至 Git 仓库。
