# 精品正念音景跑步 App —— 产品与架构基线文档 (Project Context)

## 1. 项目定位与核心理念 (Vision & Positioning)
* **产品形态**：主打“习惯养成”与“情绪疗愈”的精品（Indie/Boutique）慢跑/健走应用。
* **核心破局点**：跳出传统跑步软件（Keep、Strava 等）“重社交、拼配速、数据焦虑”的红海，对标 **Endel / Calm / Gentler Streak**。将竞争维度从“体育竞技”转移到“心理健康与情绪价值”。
* **目标受众**：讨厌运动数据压力、容易半途而废的新手、佛系跑者，以及需要通过户外移动缓解精神内耗的都市人群。
* **核心价值主张**：用慢跑/快走作为“动态冥想”的载体。**让用户的身体运动成为“乐器”本身**——跑动起来，声音才真正完整。无真人语音说教，采用**纯粹的自适应环境音乐/白噪音（Adaptive Soundscapes）**伴随，支持无限复听，具备天然的全球化发行基因。

---

## 2. 视觉与交互美学基调 (Aesthetics & Vibe)
* **去运动化色彩**：摒弃刺眼的荧光绿/活力橙与纯黑背景。采用自然大地色系与莫兰迪流体弥散渐变（Mesh Gradient），如晨雾灰、鼠尾草绿、晚霞暖金、静谧深蓝，背景随真实时间与当地天气动态演变。
* **排版与字体**：引导语与标题采用富有文学呼吸感的衬线体（Serif）；计时器等轻量级数据采用圆润克制的无衬线字体。
* **生成式视觉中心**：界面中央以具备生命力的抽象几何体或流体光斑（基于 Flutter Impeller GLSL Fragment Shader 实现）替代传统仪表盘。静止时如水面微澜，跑动时随步频（SPM）与音频频谱泛起涟漪。
* **多维感官与盲操交互**：
  * **跑步中零阅读成本**：默认仅展示流动计时器（支持双击全屏隐藏数字，仅留光影），隐藏实时配速以消除自我批判。
  * **全屏盲操手势**：上下滑动调节“环境白噪音 vs 律动节拍”混音比例；左右滑动切换音景主题；长按屏幕（配合渐强的线性马达 Haptics 震动与水波纹动效）起跑或结束。

---

## 3. 核心灵魂：自适应音频引擎 (Adaptive Audio Engine)
采用**多轨分层动态混音（Multi-Track Stem Mixing）**架构。每个音景主题由 4 个独立的无缝循环音频轨道（Stems）组成，根据手机传感器捕获的运动状态实时调节各轨的音量（Gain）、低通滤波器（Low-pass Filter）、混响（Reverb）与微调速度（Time-Stretching）：

| 轨道层级 | 声音元素特征 | 绑定的传感器 / 状态 | 动态交互与反馈逻辑 |
| :--- | :--- | :--- | :--- |
| **1. 基底环境层 (Ambience)** | 自然白噪音（雨声、风声、海浪、底噪） | 运动状态 / 移动速度 | 点击起跑即浮现。静止或等红绿灯时开启低通滤波（声音柔和偏闷）；迈开腿移动时滤波器打开，声音变得清脆通透。 |
| **2. 氛围铺垫层 (Pad / Drone)** | 温暖绵长的合成器铺底和弦、空灵钵声 | 运动持续时长 / 心率区间 | 随运动时长推进（如每满 5 分钟）发生微妙的和弦色彩演进；若心率过高，切入舒缓低频段引导降速平复。 |
| **3. 律动脉冲层 (Pulse / Rhythm)** | 柔和木鱼/水滴节拍、Lo-Fi 鼓点、低频脉冲 | 实时步频 (Cadence / SPM) | **核心正反馈**：当用户从散步加速至慢跑（如步频 > 130 SPM），节拍轨平滑淡入（Fade-in），并动态微调 BPM 贴合步伐。 |
| **4. 惊喜点缀层 (Sparkles / Chimes)** | 清脆风铃、泛音和弦、钢琴单音 | 里程碑节点（每5分钟/每公里） | 替代冰冷的 TTS 语音播报。达成微小节点时触发悦耳和弦，配合手机/手表细腻的脉冲震动。 |

* **宽容降速原则（零挫败感）**：当用户跑累了减速成散步或停下休息时，音乐绝不戛然而止。律动层（Pulse）平滑淡出，基底环境层与铺垫层依然温柔包裹，让“停下来喘口气”也成为疗愈的一部分。

---

## 4. 习惯养成闭环设计 (Hook Model & Retention)
摒弃严苛的“每日打卡连胜”与“好友里程榜单”，通过低启动阻力与收集演化机制建立长期内驱力：

1. **微习惯与低门槛起跑（Trigger & Action）**：
   * **情境化桌面小组件（Widgets）**：结合天气 API、日落时间展示动态文案（如：“今晚 18:30 有晚霞，微风 20°C，出门放空 15 分钟吧”），点击一键直达起跑。
   * **情绪签到与三级微习惯保底**：起跑前轻点当下状态（`脑子很乱` / `疲惫倦怠` / `只想吹风`），疲惫或大雨时自动提供“5分钟下楼散步”或“3分钟窗边呼吸”保底契约，维持习惯链条不断裂。
2. **音景生态的渐进生长（Evolving Soundscapes - 核心留存引擎）**：
   * 初始音景较为纯粹简单。随着用户出门次数的累积（采用**弹性周目标**，如每周出门 3 次，且支持生病/忙碌时开启**「休眠静养护盾」**琥珀封存），当前音景会**永久解锁并叠加新的声音图层**（例如：第 1 次跑只有微风，第 2 次加入溪流，第 3 次浮现大提琴，第 4 阶解锁远方鲸鸣）。
3. **天时彩蛋收集（Contextual Rewards）**：
   * 联动真实世界的时间与天气解锁特殊声音碎片（如：真实雨天出门解锁《雨落芭蕉》，清晨 6 点出门解锁《破晓初啼》，夜晚 9 点后解锁《午夜电台》）。
4. **跑后结算：可听可看的“声音黑胶日签”（Reflection & Share）**：
   * 结算页不展示枯燥折线图，而是记录跑前跑后的**情绪转变**（如从 `焦躁` -> `平静`），生成融合当日轨迹线条与弥散光影的**“今日频率卡片（Frequency Card）”**。

---

## 5. 页面架构与 Flutter 技术选型基线 (Architecture & Flutter Stack)

### 核心四屏/抽屉架构
* **Tab 1：当下 (Flow / Today)** —— 核心主屏（占 70% 交互重心）。包含沉浸式流体背景、情绪状态胶囊选择、时长设定、长按起跑交互，以及跑步中的全屏手势声学画布。
* **Tab 2：音景 (Soundscapes)** —— 声音主题陈列馆与非运动时段“助眠/专注纯享定时器”。展示各音景 4 阶演化收集进度与天时彩蛋解锁状态。
* **Tab 3：印记 (Sanctuary / Journal)** —— 习惯沉淀池。采用“弹性周节律水滴环”与“月度情绪光谱瓶”展示运动节律，存放历史生成的“频率日签卡片”。
* **Tab 4 / 抽屉：设置与声学调校中心 (Settings & Calibration)** —— 涵盖 6 大分组 24 项完整配置（休眠静养护盾、习惯锚点契约、105/130/145 SPM 步频阈值校准、户外安全通透 EQ、播客伴奏混音模式、HealthKit 正念同步等）。

### Flutter 跨平台研发技术栈
* **UI 与状态管理**：**Flutter** (`>=3.22`) + `flutter_riverpod` + **Impeller Custom Fragment Shader (`shaders/mesh_orb.frag`)**。
* **多轨实时 DSP 音频引擎**：`flutter_soloud`（基于 C++ SoLoud 引擎，支持 4 轨无缝 Loop、实时 Biquad Low-pass Filter、Time-Stretching 与平滑 Gain 包络）+ `audio_session`（支持与外部播客混音共存）。
* **传感器与本地持久化**：`pedometer` + `sensors_plus` + `health` + `drift` (SQLite Local-First 数据库)。

---

## 6. 全套详细设计文档与 Antigravity 研发路线图索引 (Documentation Index)
> 在使用 **Antigravity** 推进研发时，可直接按以下文档体系与 `05` 中的分阶段指令（Phase 0 ~ Phase 6）逐步执行：
>
> 1. **[01_UI_UX_Wireframes_and_StateMachine.md](./01_UI_UX_Wireframes_and_StateMachine.md)**：四点流体弥散渐变色板（Design Tokens）、三屏详细线框图、5 态交互状态机、全屏盲操手势矩阵与跑后“今日频率卡片”结算规范。
> 2. **[02_Adaptive_Audio_Engine_and_Algorithm.md](./02_Adaptive_Audio_Engine_and_Algorithm.md)**：步频（SPM）非对称 EMA 防抖滤波 + 施密特触发器迟滞状态机、4 轨音频参数数学映射公式及 **Flutter (Dart) `MindfulAudioController` 完整实现源码**。
> 3. **[03_Soundscape_Evolution_and_Monetization.md](./03_Soundscape_Evolution_and_Monetization.md)**：弹性周节律（永不归零）养成数值、首发 3 大音景的 4 阶图层生长树、6 枚真实天气/时间彩蛋触发矩阵，以及克制型高转化会员订阅墙（Paywall）设计。
> 4. **[04_Complete_Habit_System_and_Settings_Spec.md](./04_Complete_Habit_System_and_Settings_Spec.md)**：全周期习惯养成闭环（4 步冷启动契约、3 级微习惯降级保底、窗边 3 分钟呼吸模式、生病/忙碌「休眠静养护盾」）与 **6 大模块 24 项完整 App 设置与声学校准中心**规范。
> 5. **[05_Flutter_Architecture_and_Antigravity_Roadmap.md](./05_Flutter_Architecture_and_Antigravity_Roadmap.md)**：Flutter `pubspec.yaml` 完整依赖清单、`lib/` 目录架构、`UserSettingsModel` 与 `mesh_orb.frag` GLSL 着色器源码，以及**可直接复制给 Antigravity 逐步执行的 Phase 0 ~ Phase 6 分阶段研发 Prompt 指令集**。
> 6. **[prototype/index.html](./prototype/index.html)**：可直接在浏览器打开交互试听的**高保真声学与设置调校原型**（已升级包含完整「设置 Tune」调校中心、休眠静养琥珀态、疲惫微习惯降级保底横幅与步频阈值实时校准）。
