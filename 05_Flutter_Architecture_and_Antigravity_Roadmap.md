# 05. Flutter 工程架构与 Antigravity 分步研发蓝图 (Flutter Architecture & Antigravity Roadmap)

> **研发目标**：本文档专为使用 **Flutter** 在 **Antigravity** 中逐步推进研发而编写。涵盖完整的跨平台插件选型（`pubspec.yaml`）、Clean Architecture 目录树、核心状态模型、GLSL 着色器与音频引擎 Dart 代码，以及划分为 **7 个独立可验收阶段（Phases 0~6）** 的 Antigravity 标准指令集。

---

## 1. Flutter 技术栈与核心依赖清单 (`pubspec.yaml`)

为了实现“60/120fps 流体弥散光影 + 零延迟 4 轨实时滤波混音 + 本地优先数据沉淀”，精选以下成熟、维护活跃的 Flutter 跨平台依赖组合：

```yaml
name: mindful_run
description: Boutique adaptive soundscape mindful running & habit-building app.
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.4.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter

  # 1. 状态管理与依赖注入 (响应式、易测试)
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5

  # 2. 路由与页面流转
  go_router: ^14.2.0

  # 3. 实时多轨 DSP 音频引擎 (基于 C++ SoLoud，支持无缝 Loop、实时 Low-pass Filter、Time-Stretch 与 Smooth Gain)
  flutter_soloud: ^2.1.0
  audio_session: ^0.1.21       # 配置与其他播客/音乐 App 混音共存 (mixWithOthers)
  audio_service: ^0.18.15      # 后台音频保活与锁屏媒体控制

  # 4. 传感器、健康与地理位置
  pedometer: ^4.0.2            # 实时硬件步数与步频脉冲
  sensors_plus: ^6.0.1         # 加速度计实时包络补偿（提升起跑前3秒响应速度）
  health: ^10.2.0              # Apple HealthKit / Google Health Connect 正念分钟数与心率同步
  geolocator: ^13.0.1          # 可选 GPS 轨迹点采集（用于生成跑后抽象艺术曲线）
  permission_handler: ^11.3.1  # 温和渐进式权限请求

  # 5. 本地优先持久化数据库与键值配置
  drift: ^2.20.0               # 强类型 SQLite 数据库（存储历史频率日签、情绪记录、音景演化树）
  sqlite3_flutter_libs: ^0.5.24
  shared_preferences: ^2.3.2   # 存储实时设置项与习惯契约配置
  path_provider: ^2.1.4

  # 6. 视觉、动效、触觉与分享导出
  flutter_animate: ^4.5.0      # 声明式微交互动画
  vibration: ^2.0.0            # 细腻线性马达脉冲反馈
  screenshot: ^3.0.0           # 将跑后“今日频率卡片”渲染为高清图片分享
  share_plus: ^10.0.2          # 系统原生分享面板
  home_widget: ^0.6.0          # iOS / Android 桌面情境小组件数据桥接
  lucide_icons: ^0.257.0       # 极简细线条呼吸感图标库

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.12
  riverpod_generator: ^2.4.3
  drift_dev: ^2.20.0
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
  shaders:
    - shaders/mesh_orb.frag    # Impeller GPU 实时流体弥散与频谱涟漪着色器
  assets:
    - assets/audio/moss_mist/  # 暮色森林 4 轨无缝 OGG/WAV 循环素材
    - assets/audio/golden_dune/
    - assets/audio/abyssal_calm/
    - assets/audio/sparkles/
    - assets/fonts/
```

---

## 2. 完整工程目录结构 (`lib/` Feature-First Architecture)

```text
lib/
├── main.dart                                  # 应用入口、ProviderScope 与 SoLoud 引擎初始化
├── app.dart                                   # MaterialApp.router、全局深色/自然色主题与路由挂载
├── core/
│   ├── theme/
│   │   ├── palette_tokens.dart                # 5 套时间/天气动态弥散色板定义与平滑插值器
│   │   └── typography_tokens.dart             # 衬线体 (Serif) 与等宽数字 (Tabular Sans) 样式
│   ├── database/
│   │   ├── app_database.dart                  # Drift SQLite 表定义 (Sessions, SoundscapeProgress, EasterEggs)
│   │   └── preferences_service.dart           # SharedPreferences 封装
│   └── utils/
│       ├── haptics_helper.dart                # 封装长按渐强震动、滑动刻度感与里程碑脉冲
│       └── weather_time_context.dart          # 本地日落时间计算与天气情境文案生成器
├── features/
│   ├── onboarding/                            # 模块 1：4 步渐进式声学与微习惯契约引导
│   │   ├── presentation/onboarding_screen.dart
│   │   └── application/onboarding_controller.dart
│   ├── flow_runner/                           # 模块 2：Tab 1「当下 (Flow)」与跑步全屏盲操画布
│   │   ├── domain/run_session_state.dart      # 5 态状态机 (Idle -> Launching -> ActiveFlow -> CheckOut -> Card)
│   │   ├── application/cadence_filter.dart    # 非对称 EMA 防抖滤波 + 施密特触发器迟滞状态机
│   │   ├── application/flow_session_notifier.dart
│   │   └── presentation/
│   │       ├── flow_home_screen.dart          # 待机态情绪胶囊、时长选择、长按起跑球体
│   │       ├── in_run_blind_canvas.dart       # 跑步中全屏手势监听 (上下混音/左右切歌/双击零UI)
│   │       ├── shader_orb_Painter.dart        # 调用 shaders/mesh_orb.frag 绘制动态涟漪光斑
│   │       └── frequency_card_sheet.dart      # 跑后结算：今日频率黑胶日签与艺术轨迹绘制
│   ├── audio_engine/                          # 模块 3：4 轨自适应音频引擎
│   │   ├── domain/audio_stem_targets.dart
│   │   ├── application/adaptive_audio_service.dart # 封装 flutter_soloud 多轨滤波、Gain 包络与变速
│   │   └── data/soundscape_catalog.dart       # 首发音景与天时彩蛋音频资源清单
│   ├── soundscapes/                           # 模块 4：Tab 2「音景陈列馆」与商业化订阅墙
│   │   ├── presentation/soundscapes_screen.dart
│   │   ├── presentation/stem_tree_sheet.dart  # 4 阶声音图层独立试听与自定义混音开关
│   │   └── presentation/gentle_paywall_sheet.dart # 透明 7 天试用时间轴订阅墙
│   ├── sanctuary/                             # 模块 5：Tab 3「印记馆」与习惯养成沉淀
│   │   ├── application/habit_progression_service.dart # 弹性周节律水滴计算、图层解锁与休眠护盾逻辑
│   │   ├── presentation/sanctuary_screen.dart
│   │   ├── presentation/weekly_rhythm_ring.dart
│   │   └── presentation/mood_spectrum_jar.dart
│   └── settings/                              # 模块 6：全量设置与声学校准中心
│       ├── domain/user_settings_model.dart    # 涵盖 6 大分组 24 项配置的不可变模型
│       ├── application/settings_notifier.dart
│       └── presentation/
│           ├── settings_screen.dart           # 完整设置主页
│           ├── cadence_calibration_sheet.dart # 10 秒原地踏步个人步频测定弹窗
│           └── gentle_pause_sheet.dart        # 「休眠静养模式」琥珀封存开启弹窗
└── shaders/
    └── mesh_orb.frag                          # GLSL Fragment Shader 源码
```

---

## 3. 核心 Flutter (Dart) 架构代码基线

### 3.1 全量设置与习惯配置数据模型 (`lib/features/settings/domain/user_settings_model.dart`)

```dart
enum CadencePreset {
  walkFriendly(105, 92, '健走友好 (105 SPM)'),
  standardJog(130, 112, '标准慢跑 (130 SPM)'),
  briskRun(145, 128, '轻快慢跑 (145 SPM)'),
  custom(130, 112, '个人踏步校准');

  final double enterSpm;
  final double exitSpm;
  final String label;
  const CadencePreset(this.enterSpm, this.exitSpm, this.label);
}

enum TrajectoryStyle {
  artisticCurve('艺术抽象曲线 (隐藏地图底图)'),
  acousticRings('纯步频声波年轮 (零 GPS 隐私模式)');

  final String label;
  const TrajectoryStyle(this.label);
}

class UserSettingsModel {
  // 1. 习惯节律与目标契约
  final int weeklyGoalCount;            // 默认每周 3 次 (可选 1~7)
  final int minValidDurationMinutes;    // 默认单次满 8 分钟计入有效出门
  final String habitAnchorTime;         // 例如 "18:30"
  final bool smartWeatherNudgeEnabled;  // 结合晚霞/好天气智能提醒
  final bool microFallbackEnabled;      // 疲惫/雨天自动开启 3~5 分钟微习惯保底
  final bool isGentlePauseActive;       // 「休眠静养模式」是否开启
  final DateTime? gentlePauseUntil;     // 休眠护盾截止时间

  // 2. 自适应音频与步频引擎校准
  final CadencePreset cadencePreset;
  final double customEnterSpm;          // 用户手动校准的进入心流步频
  final int slowDownGraceSeconds;       // 降速等红灯宽容缓冲秒数 (默认 5s)
  final bool outdoorSafetyEqEnabled;    // 户外安全通透陷波 EQ (衰减 1.2k~3.2kHz)
  final int milestoneChimeMinutes;      // 里程碑风铃间隔 (5 / 10 / 15 / 0 关闭)
  final bool mixWithExternalAudio;      // 允许与外部播客/音乐共存混音

  // 3. 健康与隐私轨迹
  final bool syncHealthKitMindful;      // 同步写入正念分钟数与步数
  final int calmHeartRateThreshold;     // 心率平复引导阈值 (默认 165 BPM)
  final TrajectoryStyle trajectoryStyle;

  // 4. 视觉与触觉感官
  final bool autoDynamicPalette;        // 背景色板随真实时间与天气自动流转
  final String lockedPaletteId;         // 手动锁定的色板 ID
  final double hapticsIntensity;        // 0.0 (关闭) ~ 1.0 (饱满)
  final int autoZeroUiSeconds;          // 起跑后自动隐藏数字延迟 (0=不隐藏, 30=30秒后)

  const UserSettingsModel({
    this.weeklyGoalCount = 3,
    this.minValidDurationMinutes = 8,
    this.habitAnchorTime = '18:30',
    this.smartWeatherNudgeEnabled = true,
    this.microFallbackEnabled = true,
    this.isGentlePauseActive = false,
    this.gentlePauseUntil,
    this.cadencePreset = CadencePreset.standardJog,
    this.customEnterSpm = 130.0,
    this.slowDownGraceSeconds = 5,
    this.outdoorSafetyEqEnabled = true,
    this.milestoneChimeMinutes = 5,
    this.mixWithExternalAudio = false,
    this.syncHealthKitMindful = true,
    this.calmHeartRateThreshold = 165,
    this.trajectoryStyle = TrajectoryStyle.artisticCurve,
    this.autoDynamicPalette = true,
    this.lockedPaletteId = 'sunset',
    this.hapticsIntensity = 0.8,
    this.autoZeroUiSeconds = 30,
  });

  double get effectiveEnterSpm =>
      cadencePreset == CadencePreset.custom ? customEnterSpm : cadencePreset.enterSpm;

  double get effectiveExitSpm => effectiveEnterSpm - 18.0;
}
```

### 3.2 Impeller 流体弥散与步频涟漪着色器 (`shaders/mesh_orb.frag`)

```glsl
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;   // 归一化运动强度 0.0 ~ 1.0 (绑定平滑步频)
uniform vec3 uBaseColor;
uniform vec3 uOrbPrimary;
uniform vec3 uOrbSecondary;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 center = vec2(0.5, 0.44);
  vec2 p = uv - center;
  p.x *= uSize.x / uSize.y;

  float dist = length(p);
  float angle = atan(p.y, p.x);

  // 随步频强度动态变形的有机流体半径
  float wave = sin(angle * 3.0 + uTime * 1.8) * 0.025 * (0.4 + uIntensity)
             + cos(angle * 5.0 - uTime * 2.4) * 0.015 * uIntensity;
  float deformedDist = dist + wave;

  // 核心呼吸光斑弥散混合
  float orbMask = smoothstep(0.48 + uIntensity * 0.12, 0.02, deformedDist);
  float innerCore = smoothstep(0.24, 0.0, deformedDist);

  // 步频同步声波涟漪环
  float rippleFreq = 18.0 + uIntensity * 14.0;
  float ripple = sin(deformedDist * rippleFreq - uTime * (2.5 + uIntensity * 4.5));
  float rippleMask = smoothstep(0.92, 1.0, ripple) * smoothstep(0.55, 0.12, deformedDist) * (0.15 + 0.35 * uIntensity);

  vec3 color = mix(uBaseColor, uOrbPrimary, orbMask);
  color = mix(color, uOrbSecondary, innerCore + rippleMask);

  fragColor = vec4(color, 1.0);
}
```

---

## 4. Antigravity 7 阶段分步研发路线图与指令集 (Step-by-Step Prompts)

当你使用 **Antigravity** 推进开发时，请按以下 **Phase 0 -> Phase 6** 顺序逐步下达指令。每个阶段均设计为独立可编译、可验证的闭环里程碑：

### Phase 0：工程脚手架、主题色板与 GLSL 流体呼吸光斑
* **阶段目标**：初始化 Flutter 工程，配置 `pubspec.yaml` 与 `shaders/mesh_orb.frag`，跑通随时间/天气平滑过渡的四点弥散背景与中心呼吸球体。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取项目根目录下的 `Project_Context_MindfulRun.md`、`01_UI_UX_Wireframes_and_StateMachine.md` 与 `05_Flutter_Architecture_and_Antigravity_Roadmap.md`。执行 **Phase 0**：
  > 1. 在当前目录初始化 Flutter 工程（包名 `mindful_run`），按 `05` 文档配置 `pubspec.yaml` 与目录结构。
  > 2. 编写 `shaders/mesh_orb.frag` GLSL 着色器，并实现 `lib/core/theme/palette_tokens.dart`（包含破晓晨雾、日间漫步、日落晚霞、静谧深宵、听雨青灰 5 套色板的平滑插值）。
  > 3. 实现底部毛玻璃三屏导航容器（当下 Flow / 音景 Scapes / 印记 Sanctuary），在首屏渲染 60fps 流体呼吸光斑与衬线体情境问候语。

### Phase 1：步频防抖滤波算法与 4 轨实时 DSP 音频引擎
* **阶段目标**：实现核心传感器防抖状态机与 `flutter_soloud`（或内置程序化合成器 Fallback）4 轨实时混音控制，确保无音频素材时也能通过程序化音频/白噪直接听见滤波与节拍效果。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取 `02_Adaptive_Audio_Engine_and_Algorithm.md` 与 `05_Flutter_Architecture_and_Antigravity_Roadmap.md`，执行 **Phase 1**：
  > 1. 在 `lib/features/flow_runner/application/cadence_filter.dart` 中实现 20Hz 非对称 EMA 步频防抖滤波器（加速 $\alpha=0.08$，减速 $\alpha=0.025$）与施密特触发器迟滞状态机（`STILL` / `STROLL` / `FLOW_JOG`）。
  > 2. 实现 `lib/features/audio_engine/application/adaptive_audio_service.dart`，完成 4 轨（Ambience 基底低通滤波 `420Hz~16kHz`、Pad 铺底和弦、Pulse 半倍频 `72.5 BPM` 变速节拍、Sparkles 五声音阶风铃）实时参数映射，并提供内置程序化音频生成器作为离线 Fallback，编写单元测试验证步频映射曲线。

### Phase 2：Tab 1「当下 (Flow)」5 态状态机與跑步全屏盲操画布
* **阶段目标**：打通起跑前情绪/时长选择、长按 1.2s 渐强震动起跑过渡、跑步中全屏手势（上下滑动调节白噪/律动比、左右切主题、双击零 UI 模式）以及开发期悬浮步频模拟调试抽屉。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取 `01_UI_UX_Wireframes_and_StateMachine.md`，执行 **Phase 2**：
  > 1. 实现 `Tab 1: 当下 (Flow)` 完整 5 态交互状态机（`Idle` -> `Launching` -> `InRunFlow` -> `CheckOut` -> `FrequencyCard`）。
  > 2. 实现长按中心光斑 1.2 秒渐强 Haptics 震动与同屏画布膨胀过渡动画。
  > 3. 实现 `in_run_blind_canvas.dart` 全屏盲操手势：上下滑动实时调节 `mixBalance` 并浮现 1.5s 半透明微提示；左右滑动交叉淡化切换音景；双击切换隐藏/显示计时数字；驻足超过 3 秒浮现“正在等红绿灯？慢慢呼吸就好”温柔提示。
  > 4. 添加一个可折叠的“开发者步频模拟滑块（0~185 SPM）”，方便在模拟器上实时测试音频与光斑联动。

### Phase 3：跑后结算「今日频率卡片」与 Drift 本地数据库持久化
* **阶段目标**：完成跑后情绪回访、生成包含抽象艺术轨迹曲线/声波年轮的“今日频率黑胶日签”，支持 15 秒高光混音回放、截图分享并存入本地 SQLite 数据库。
* **复制给 Antigravity 的指令 Prompt**：
  > 请参考 `01` 与 `03` 文档，执行 **Phase 3**：
  > 1. 使用 `drift`（或本地 JSON/SQLite 存储）构建 `RunSessionRecord`、`SoundscapeProgress` 与 `EasterEggFragment` 数据表。
  > 2. 实现跑后情绪回访与 `frequency_card_sheet.dart`（今日频率黑胶日签卡片）：使用 `CustomPainter` 绘制抽象发光轨迹曲线（或无 GPS 时的步频声波年轮图），展示跑前跑后情绪流动（如 `🌪️ 脑子很乱 ➔ 🌊 平静舒展`）、伴随分钟数、共鸣步频，并支持一键导出高清卡片图片。

### Phase 4：全周期习惯养成引擎、Tab 2「音景馆」与 Tab 3「印记馆」
* **阶段目标**：落地“弹性周节律水滴环”、“4 阶声音图层生长树”、“6 枚天时彩蛋自动捕获判定”、“3 级微习惯降级保底（含 3 分钟窗边呼吸模式）”与“月度情绪光谱瓶”。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取 `03_Soundscape_Evolution_and_Monetization.md` 与 `04_Complete_Habit_System_and_Settings_Spec.md`，执行 **Phase 4**：
  > 1. 实现 `habit_progression_service.dart`：单次满有效时长（默认 8 分钟）即累加周节律水滴与当前音景演化次数（累积 1/3/6 次分别解锁 Stage 2/3/4 新声音图层，永不倒退）；并根据跑步时的时间与天气自动判定解锁 6 枚天时彩蛋（如破晓初啼、雨落芭蕉、落日熔金）。
  > 2. 实现 **Tab 2（音景陈列馆）**：展示《暮色森林》《日落沙丘》《静谧深海》卡片、4 阶图层独立试听/混音开关、天时彩蛋图鉴以及非运动时段的“助眠/专注纯享定时器”。
  > 3. 实现 **Tab 3（印记馆）**：包含弹性周节律水滴环、月度情绪光谱瓶（Mood Spectrum Jar）动画以及历史频率日签时间轴。

### Phase 5：完整 App 设置与声学校准中心 + 4 步冷启动引导 (Onboarding)
* **阶段目标**：实现 `04` 文档定义的 **6 大分组 24 项完整设置中心**、10 秒原地踏步步频校准器、「休眠静养模式（Gentle Pause）」琥珀封存态，以及首次启动的 4 步微习惯契约引导。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取 `04_Complete_Habit_System_and_Settings_Spec.md` 与 `05` 文档的 `UserSettingsModel`，执行 **Phase 5**：
  > 1. 实现完整的 `settings_screen.dart`，涵盖：习惯节律与目标契约（周目标次数、有效时长、习惯锚点时段、3分钟微习惯保底开关）、自适应音频与步频校准（散步友好 105 / 标准慢跑 130 / 轻快 145 / 10秒踏步手动校准、户外安全通透 EQ、播客混音共存开关）、健康同步、感官视觉偏好与数据备份导出。
  > 2. 实现「休眠静养模式（Gentle Pause）」开关：开启后冻结周目标水滴，全屏转为温暖琥珀茶色静养态。
  > 3. 实现首次打开 App 的 4 步渐进式冷启动引导（`onboarding_screen.dart`）：情绪初衷选择 -> 晃动手机实时听觉校准 -> 微习惯周契约设定 -> 长按封印初心种子。

### Phase 6：商业化订阅墙 (Gentle Paywall)、桌面小组件与真机打磨
* **阶段目标**：完成克制型高转化会员订阅墙（7 天免费试用透明时间轴）、桌面情境小组件（Widgets）桥接与全局性能优化。
* **复制给 Antigravity 的指令 Prompt**：
  > 请读取 `03_Soundscape_Evolution_and_Monetization.md`，执行 **Phase 6**：
  > 1. 实现 `gentle_paywall_sheet.dart`（MindfulRun Plus 订阅墙）：包含透明的 7 天试用时间轴（今天 0 元解锁 -> 第 5 天提醒 -> 第 7 天生效）、月度/年度/终身三档价格锚点，并在首次跑后结算与解锁新音景时温和挂载。
  > 2. 配置 `home_widget` 数据输出接口（同步晚霞时间、情境问候语与本周水滴进度），并完成全流程状态持久化与边界测试。
