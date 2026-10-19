# MindfulRun 音频重构与体验人话化实施计划文档 (Implementation Plan)

- **创建日期**: 2026-10-20
- **关联设计文档**: [2026-10-20-audio-engine-and-ux-overhaul-design.md](./2026-10-20-audio-engine-and-ux-overhaul-design.md)
- **目标**: 彻底修复音频无声/单声蜂鸣 Bug，落地真实 15 秒高光混音切片播放，并将 Flow / Scapes / Sanctuary 三大屏全面人话化与体验降噪。

---

## 任务拆解与执行路线 (Task Breakdown & Roadmap)

### 任务 1: 生成并装配高品质 4 轨正念环境音音频素材
* **涉及路径**:
  - `assets/audio/moss_mist/ambience.ogg` (松林微风与溪流)
  - `assets/audio/moss_mist/pad.ogg` (温暖大提琴与和弦铺底)
  - `assets/audio/moss_mist/pulse.ogg` (木质马林巴半倍频律动，72.5 BPM)
  - `assets/audio/moss_mist/sparkles.ogg` (五声音阶清脆泛音风铃)
  - `assets/audio/golden_dune/` 与 `assets/audio/abyssal_calm/` (次级主题素材)
  - `pubspec.yaml`
* **执行步骤**:
  1. 编写纯净声学合成生成脚本，生成立体声 44.1kHz 无缝 Loop 4 轨音频，并使用 `ffmpeg` 转换为标准 Ogg Vorbis 格式；
  2. 放置于 `assets/audio/` 对应主题目录下；
  3. 在 `pubspec.yaml` 中配置 `assets/audio/` 及其子目录；
  4. 验证素材完整性（文件大小、编码格式、首尾无爆音衔接）。
* **验证方式**:
  - 使用 macOS `afinfo` 检查 ogg 编码与时长；
  - 运行 `flutter pub get` 确保打包资产正确索引。

---

### 任务 2: 重构与修复 `AdaptiveAudioService` 与 `SoLoudAudioBackend`
* **涉及路径**:
  - `lib/features/audio_engine/application/adaptive_audio_service.dart`
  - `lib/features/audio_engine/data/soundscape_catalog.dart`
* **执行步骤**:
  1. 彻底移除原有的 `WaveForm.sin` 0.4s 单音蜂鸣兜底；
  2. 重构 `SoLoudAudioBackend.startStems`：按正确的资源路径并发加载 4 轨 `AudioSource`，并建立无缝同步循环句柄；
  3. 修复 Biquad 滤波器类型与截止频率动态调节（平滑插值，避免突然爆音）；
  4. 新增 `playHighlightSnippet({required SoundscapeTheme theme, required double resonanceSpm, Duration duration = const Duration(seconds: 15)})` 方法：
     - 精准配置 15 秒倒计时；
     - 注入对应步频的律动速度；
     - 在最后 1.5 秒自动执行对数衰减淡出（Fade-out）并安全释放；
  5. 新增 `previewSoundscapeTheme(SoundscapeTheme theme)` 独立试听方法。
* **验证方式**:
  - 运行测试 `flutter test test/adaptive_audio_service_test.dart`，确保服务生命周期、参数注入与切片调度全部通过。

---

### 任务 3: 落地结算页与印记页的“15秒高光混音切片”真实播放
* **涉及路径**:
  - `lib/features/flow_runner/presentation/frequency_card_sheet.dart`
  - `lib/features/sanctuary/presentation/sanctuary_screen.dart`
* **执行步骤**:
  1. 修改 `FrequencyCardSheetState`：
     - 将 `_toggleHighlightSlice()` 真正连接至 `audioService.playHighlightSnippet`；
     - 增加实时声波跳动视觉指示条与 `0:15` 递减倒计时；
  2. 修复 `SanctuaryScreen` 中的 `_toggleSnippetPreview`，确保历史卡片上的 15 秒播放按钮能调起真实声学回放并具备播放中呼吸态；
  3. 增加播放中断与页面切换时的音频安全自动释放。
* **验证方式**:
  - 运行 `flutter test test/phase3_database_and_card_test.dart`；
  - 编写专门的切片回放部件测试验证点击后进入播放态并在 15 秒后自动复位。

---

### 任务 4: 底部导航栏与信息架构全面人话化 (Demystify Navigation)
* **涉及路径**:
  - `lib/app.dart`
  - `lib/core/theme/typography_tokens.dart`
* **执行步骤**:
  1. 将导航栏文本从 `当下 Flow`、`音景 Scapes`、`印记 Sanctuary` 重塑为：
     - `起跑 Flow` (附带跑步脉冲图标)
     - `声音 Scapes` (附带耳机音景图标)
     - `记录 Sanctuary` (附带日签收藏图标)
  2. 调整导航栏指示文案排版与字号，保证在中英文环境下均舒适耐看。
* **验证方式**:
  - 运行 `flutter test test/phase4_habit_and_tabs_test.dart`。

---

### 任务 5: Flow 起跑台体验优化与去除开发调试干扰
* **涉及路径**:
  - `lib/features/flow_runner/presentation/flow_home_screen.dart`
* **执行步骤**:
  1. 建立第一眼跑步直觉：在呼吸光斑球下方添加友好动效提示卡：
     `🎧 戴上耳机 · 步频将驱动声学生长`
  2. 起跑交互优化：长按呼吸球时，外圈光环呈现向内蓄力的水波纹向心收缩动效，并在达到 1.2 秒时产生轻快释放震动；
  3. 降噪与隐藏：默认隐藏“开发者步频模拟器 (0~185 SPM)”抽屉，改为在 App 标题区域轻点 5 次（或在 Debug 调试菜单中）才显现。
* **验证方式**:
  - 运行 `flutter test test/phase2_flow_runner_test.dart`。

---

### 任务 6: 改造 Scapes 声音馆与 Sanctuary 记录页
* **涉及路径**:
  - `lib/features/soundscapes/presentation/soundscapes_screen.dart`
  - `lib/features/sanctuary/presentation/sanctuary_screen.dart`
* **执行步骤**:
  1. **Scapes 声音馆**：
     - 将原本晦涩的“4 阶图层演化树”改写为通俗易懂的“习惯成长图层”：
       - `第 1 阶`：初始微风与自然流水
       - `第 2 阶`：出门满 1 次融入步频律动脉冲
       - `第 3 阶`：出门满 3 次浮现大提琴温暖铺垫
       - `第 4 阶`：出门满 6 次解锁空灵风铃与自由混音
     - 在每个音景卡片上增加【试听】小按钮，用户无需起跑就能提前聆听大自然声响；
  2. **Sanctuary 记录页**：
     - 为弹性水滴环增加清晰说明：“本周目标 3 次 · 已完成 X 次 · 习惯持续中”；
     - 为月度情绪光谱瓶增加通俗解读：“本月跑后平静率提升 82%”；
     - 确保历史记录中导出的“黑胶日签”排版规范清晰。
* **验证方式**:
  - 运行全部测试集 `flutter test`，确保无任何破坏性错误。
