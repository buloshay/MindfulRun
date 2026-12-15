# MindfulRun GPS 轨迹采集、跑后发光隐私轨迹与 iOS WidgetKit 原生小组件技术方案设计

- **版本**: 1.0.0
- **创建日期**: 2026-10-20
- **目标**: 
  1. 落地伴跑期间低功耗 GPS 轨迹采集 (`geolocator: ^13.0.1`) 与抽象委托抽象层 (`LocationTrackingDelegate`)；
  2. 实现道格拉斯-普克（Douglas-Peucker）抽稀算法与纵横比保持的归一化平滑样条（Catmull-Rom / Cubic Spline）发光绘制；
  3. 严格保护用户隐私，在黑胶日签卡上仅渲染无底图的发光流动缎带，并提供“艺术轨迹 / 声波年轮”交互切换；
  4. 打通 SwiftUI 原生 WidgetKit 小组件扩展（`MindfulRunWidget`），支持 App Group 数据共享，展示晚霞倒计时、正念问候与每周习惯水滴环进度。

---

## 1. 架构总览与交互流

```mermaid
flowchart TD
    subgraph Location & Trajectory Pipeline
        Geo[geolocator: ^13.0.1] --> DelDefault[DefaultLocationTrackingDelegate]
        DelTest[TestLocationTrackingDelegate] -.-> Del[LocationTrackingDelegate]
        DelDefault --> Del
        Del --> LocService[LocationTrackingService]
        LocService -->|Position Stream| Notifier[FlowSessionNotifier]
        Notifier -->|S3 inRunFlow| PointsAccum[GpsPoint 实时收集]
        PointsAccum -->|Run Complete| DP[DouglasPeuckerSimplifier 抽稀]
        DP --> Norm[RouteNormalizer 边界归一化与纵横比适配]
        Norm --> Spline[SplinePathGenerator 平滑样条路径]
        Spline --> Painter[_ArtisticVinylPainter 发光极简无底图渲染]
        Painter --> CardSheet[FrequencyCardSheet 黑胶日签卡片]
    end

    subgraph WidgetKit Extension Pipeline
        HabitService[HabitProgressionService] --> HomeService[HomeWidgetService]
        UserSettings[UserSettingsNotifier] --> HomeService
        HomeService -->|App Group UserDefaults| AppGroup[group.com.mindfulrun.app]
        AppGroup --> SwiftProvider[MindfulRunTimelineProvider]
        SwiftProvider --> SmallWidget[Small Widget: 晚霞/水滴环]
        SwiftProvider --> MediumWidget[Medium Widget: 晚霞条/问候/周水滴]
        SwiftProvider --> LockScreenWidget[Lock Screen Circular / Rectangular]
    end
```

---

## 2. 模块详细设计

### 2.1 模块一：GPS 轨迹采集与抽象委托 (`LocationTrackingDelegate`)
为了保持 100% 单元测试覆盖率且保证 CI/CD 及桌面测试环境下零原生崩溃，采用与 `HealthSyncDelegate` 一致的委托抽象模式：

1. **`LocationTrackingDelegate` 抽象接口**:
   - `Future<bool> isLocationServiceEnabled()`: 检查系统定位服务是否开启；
   - `Future<bool> checkPermission()`: 检查当前 App 是否具备前台定位权限；
   - `Future<bool> requestPermission()`: 申请定位权限；
   - `Stream<GpsPoint> getPositionStream({int distanceFilterMeters = 8, int intervalMs = 3000})`: 监听低功耗位置更新流；
   - `void dispose()`: 释放资源。

2. **`DefaultLocationTrackingDelegate`**:
   - 封装 `geolocator`；
   - 使用 `LocationSettings(accuracy: LocationAccuracy.balanced, distanceFilter: 8)`，兼顾低功耗（非高功耗车载导航级）与轨迹平滑度；
   - 过滤经纬度异常点（如精度过低、跳变点）；
   - 所有调用均包装在 safe `try-catch` 中，失败时优雅降级为纯声波年轮模式。

3. **`TestLocationTrackingDelegate`**:
   - 内存级确定性委托，支持预设/推送任意 `GpsPoint` 列表或模拟无权限场景。

4. **实体定义 (`GpsPoint`)**:
   ```dart
   class GpsPoint {
     final double latitude;
     final double longitude;
     final DateTime timestamp;
     final double? altitude;
     final double? speed;
     const GpsPoint({required this.latitude, required this.longitude, required this.timestamp, this.altitude, this.speed});
     Map<String, dynamic> toJson();
     factory GpsPoint.fromJson(Map<String, dynamic> json);
   }
   ```

---

### 2.2 模块二：道格拉斯-普克（Douglas-Peucker）抽稀与平滑样条生成

1. **Douglas-Peucker 抽稀算法 (`DouglasPeuckerSimplifier`)**:
   - **目标**: 将户外伴跑采集的几百至上千个高密 GPS 采样点在保持轨迹几何特征与拐角形态的前提下，精简至 30~80 个核心控制点，消除原地踏步与高频抖动；
   - **垂距公式**: 点 $P(x_0, y_0)$ 到首尾线段 $AB(x_1, y_1 \to x_2, y_2)$ 的投影垂直距离：
     $$d = \frac{|(y_2 - y_1)x_0 - (x_2 - x_1)y_0 + x_2 y_1 - y_2 x_1|}{\sqrt{(x_2 - x_1)^2 + (y_2 - y_1)^2}}$$
     其中经度按中位纬度 $\cos(\text{lat}_{\text{mid}})$ 进行投影校正，使水平与垂直尺度一致；
   - **递归阈值**: 默认 $\epsilon \approx 0.00008$（相当于地面约 8~10 米的抖动公差）。

2. **边界计算与等比例归一化 (`RouteNormalizer`)**:
   - 极简无底图渲染要求轨迹无论在操场绕圈、社区漫步或直线慢跑，均能等比例居中展示在日签卡黑胶封面矩形框内；
   - 计算包围盒 $[minLat, maxLat, minLon, maxLon]$；
   - 经度依 $\cos(lat_{center})$ 校正宽高比：$dx = (maxLon - minLon) \cdot \cos(lat_{center})$, $dy = maxLat - minLat$；
   - 结合目标画布尺寸 `Size(w, h)` 及内边距 `padding`（如 24px），等比例缩放并在中心对齐；
   - 翻转 Y 轴（因地理纬度北向递增，而屏幕 Canvas Y 轴向下递增）；
   - 边界退化保护：当点数 $<2$ 或点位重合（如室内跑/驻足）时，返回空或退化为中心微光点。

3. **平滑样条曲线生成 (`SplinePathGenerator`)**:
   - 归一化后的点若直接用折线绘制会有机械感生硬拐角；
   - 采用 Catmull-Rom 样条向三次贝塞尔（Cubic Bézier）转换算法：
     $$CP_{1, i} = P_i + \frac{P_{i+1} - P_{i-1}}{6}, \quad CP_{2, i} = P_{i+1} - \frac{P_{i+2} - P_i}{6}$$
   - 生成顺滑、流体般的艺术缎带 Path。

---

### 2.3 模块三：黑胶日签发光隐私轨迹与声波年轮双模渲染

1. **黑胶卡片渲染升级 (`_ArtisticVinylPainter`)**:
   - **绝对隐私保护**: 页面不加载任何 Mapbox / Apple Maps 底图瓦片，不绘制任何街道名称、地标或具体坐标；
   - **双层/三层弥散光晕**:
     - 外层微光流体 (Outer Glow): `MaskFilter.blur(BlurStyle.normal, 8)`, `palette.orbPrimary.withOpacity(0.35)`, 线宽 7.0px；
     - 中层能量弧 (Mid Glow): `MaskFilter.blur(BlurStyle.normal, 3)`, `palette.orbSecondary.withOpacity(0.55)`, 线宽 4.0px；
     - 内核锐利主线 (Core Gradient Line): 线性渐变色 (`palette.orbPrimary` $\to$ `palette.orbSecondary` $\to$ `palette.accentText`), 线宽 2.4px, `StrokeCap.round`, `StrokeJoin.round`；
   - **起点与终点光斑标识**:
     - 起点: 柔和微芒脉冲圆环（`palette.accentText`）；
     - 终点: 绽放星芒/同心光核（`palette.orbPrimary`）；
   - **双模切换支持**:
     - 在日签卡黑胶封面上提供触控切换状态，支持“✨ 艺术心流轨迹”与“💿 纯步频声波年轮”无缝交互切换。

---

### 2.4 模块四：iOS 原生 WidgetKit 小组件扩展 (`MindfulRunWidget`)

1. **App Group 共享架构**:
   - Flutter 端 `HomeWidgetService` 写入 `group.com.mindfulrun.app` 的 `UserDefaults`；
   - SwiftUI 小组件通过 `UserDefaults(suiteName: "group.com.mindfulrun.app")` 实时读取数据；
   - 每次跑后保存或前台情境变更时调用 `HomeWidget.updateWidget(iOSName: 'MindfulRunWidget')`。

2. **SwiftUI 原生小组件体系**:
   - **`MindfulRunEntry`**:
     - `sunsetTime`: String
     - `sunsetMinutesRemaining`: Int
     - `sunsetStatus`: String
     - `contextGreeting`: String
     - `weeklyCompletedDrops`: Int
     - `weeklyGoalCount`: Int
     - `weeklyDropletString`: String
     - `latestSoundscapeTitle`: String
     - `isPlusMember`: Bool
     - `weatherCondition`: String
     - `temperatureString`: String
   - **`Small Widget` (systemSmall)**:
     - 极简落日时计与周水滴环；
     - 环形水滴进度 `Circle().trim(...)`；
   - **`Medium Widget` (systemMedium)**:
     - 左侧：今日自然情境（晚霞倒计时条、气象温度、当下正念觉察句）；
     - 右侧：本周弹性节律水滴环进度 + 当前伴随音景卡片。
   - **`Lock Screen Widgets` (iOS 16+ accessoryCircular / accessoryRectangular)**:
     - 圆形：本周水滴完成度；
     - 矩形：日落倒计时与正念微问候。

---

## 3. 验收与质量门禁标准

1. **算法精度与鲁棒性**:
   - Douglas-Peucker 单元测试验证直线、拐角、闭环以及单点/空集退化；
   - 归一化算法保证边界完全落入内边距限制范围内，且宽高比无失真畸变。
2. **生命周期完整性**:
   - S3 伴跑中记录经纬度；跑后自动执行抽稀与结算持久化；
   - 用户在无 GPS 或选择“纯步频年轮”模式时 100% 优雅回退。
3. **Swift 原生小组件完备性**:
   - `MindfulRunWidget.swift` 语法规范，支持 Medium / Small 及 Lock Screen 规格，健壮处理 UserDefaults 空值。
4. **测试覆盖率**:
   - `flutter analyze` $\to$ **0 issues**；
   - `flutter test` $\to$ **100% 通过**，无降级阻断。
