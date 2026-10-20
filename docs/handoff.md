# Handoff

写到 `<app>/docs/handoff.md`。

- **阶段：** aso
- **应用目录：** `MindfulRun/`
- **主搜索词：** `mindful run`, `mindful running`, `walking meditation`
- **本阶段完成了什么：**
  1. 完成美区 App Store 字符预算级 ASO 方案 (`docs/aso-us.md`)：
     - **Name**（30 字符顶格，必须包含主词：`Mindful Run: Walking & Jogging`，字数：30）
     - **Subtitle**（29 字符，副词动作与利益点，与 Name 零重词：`Calm Soundscapes & Meditation`，字数：29）
     - **Keywords**（100 字符顶格，14 个高付费搜索词，无空格逗号隔开，与 Name/Subtitle 零词重叠：`tracker,cadence,ambient,tempo,outdoor,habit,gentle,audio,relax,cardio,stroll,breathe,nature,binaural`，字数：100）
     - **Promotional text**（166/170 字符，无需审核可随时调整的动态转化钩子）
     - **Description**（首段交代核心价值，短列表梳理 6 大功能卖点，符合 FDA/HealthKit 零医疗宣称合规要求）
  2. 制定高转化 6 张截图脚本（转化级叙事：声随步动、盲操光斑、桌面情境组件、音景生态生长树、透明订阅时间轴、情绪频率日签）。所有页面状态在现有代码中均完整支持，无需返工。
  3. 整理 ASC 隐私标签（Privacy Nutrition）草案，明示 Precise Location、Health & Fitness、Usage Data 申报项，确认无第三方追踪 SDK。
- **未决 / 阻塞（人、账号、证据）：**
  - 需在真机或高分屏模拟器按截图脚本捕获 6.7" / 6.5" 真实运行截图并套用无衬线衬底。
  - App Store Connect 开发者账号登录与 App ID / IAP 商品（年订 $24.99、月订 $3.99、终身 $59.99）配置。
- **不要重开的决定：**
  - v1 只做 English (U.S.)，不额外引入第二语言翻译工程。
  - 不做医疗承诺（严禁承诺诊断或治疗心理疾病，仅作为情绪疗愈与习惯养成工具）。
  - 主搜索词 `Mindful Run` 锁定在 App Name 头部，不再改动。
- **下一阶段：** ship
- **下一阶段开场应读的文件：**
  - `docs/aso-us.md`
  - `Project_Context_MindfulRun.md`
  - `03_Soundscape_Evolution_and_Monetization.md`
