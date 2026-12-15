# MindfulRun GPS 轨迹采集、跑后发光隐私轨迹与 iOS WidgetKit 实施计划

- **版本**: 1.0.0
- **创建日期**: 2026-10-20
- **对应设计文档**: [docs/plans/2026-10-20-gps-trajectory-and-widgetkit-design.md](file:///Users/xia/mobile_project/MindfulRun/docs/plans/2026-10-20-gps-trajectory-and-widgetkit-design.md)

---

## 阶段规划概览

| 阶段 | 任务目标 | 核心涉及文件 |
| :--- | :--- | :--- |
| **Task 1** | 原生配置与权限声明补充 | `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml` |
| **Task 2** | 构建 `GpsPoint` 实体与 Douglas-Peucker / 归一化平滑算法 | `lib/features/trajectory/domain/gps_point.dart`, `douglas_peucker_simplifier.dart`, `route_normalizer.dart`, `spline_path_generator.dart` |
| **Task 3** | 构建 `LocationTrackingDelegate` 抽象接口与默认/测试委托 | `lib/features/trajectory/application/location_tracking_delegate.dart` |
| **Task 4** | 构建 `LocationTrackingService` 与 Riverpod 注入 | `lib/features/trajectory/application/location_tracking_service.dart` |
| **Task 5** | 改造 `FlowSessionState` 与 `FlowSessionNotifier` 采集 GPS 点并跑后计算 | `lib/features/flow_runner/domain/run_session_state.dart`, `flow_session_notifier.dart` |
| **Task 6** | 升级 `FrequencyCardSheet` 与 `_ArtisticVinylPainter` 绘制发光平滑样条及双模切换 | `lib/features/flow_runner/presentation/frequency_card_sheet.dart` |
| **Task 7** | 扩展开发者模拟器支持 GPS 轨迹生成与调试 | `lib/features/flow_runner/presentation/flow_home_screen.dart` |
| **Task 8** | 构建 iOS WidgetKit 原生 SwiftUI 小组件代码与 App Group 配置 | `ios/MindfulRunWidget/MindfulRunWidget.swift`, `MindfulRunWidgetBundle.swift`, `Runner.entitlements` |
| **Task 9** | 编写单元测试与 Widget 测试套件并回归全量测试 | `test/trajectory_and_widget_test.dart`, `flutter test` |

---

## 任务细分与执行步骤

### Task 1: 原生配置与权限声明补充
- 确保 `geolocator: ^13.0.4` 已成功引入；
- 在 `ios/Runner/Info.plist` 中添加 `NSLocationWhenInUseUsageDescription` 提示；
- 在 `android/app/src/main/AndroidManifest.xml` 中添加 `ACCESS_FINE_LOCATION` 与 `ACCESS_COARSE_LOCATION`。

### Task 2: 轨迹核心算法与实体封装
- 创建 `lib/features/trajectory/domain/gps_point.dart`；
- 创建 `lib/features/trajectory/domain/douglas_peucker_simplifier.dart`：
  - 实现基于纬度余弦投影的垂距计算；
  - 递归抽稀算法及单点/边界安全守护；
- 创建 `lib/features/trajectory/domain/route_normalizer.dart`：
  - 包围盒计算、中心化、等比例纵横比拟合与 Y 轴翻转；
- 创建 `lib/features/trajectory/domain/spline_path_generator.dart`：
  - Catmull-Rom 向三次贝塞尔平滑路径转化。

### Task 3: LocationTrackingDelegate 抽象委托层
- 创建 `lib/features/trajectory/application/location_tracking_delegate.dart`：
  - `LocationTrackingDelegate` 抽象类；
  - `DefaultLocationTrackingDelegate` 包装 `geolocator`，设置平衡功耗参数；
  - `TestLocationTrackingDelegate` 纯内存确定性测试委托。

### Task 4: LocationTrackingService 与 Riverpod 注入
- 创建 `lib/features/trajectory/application/location_tracking_service.dart`：
  - 管理伴跑期间位置监听与暂停/恢复；
  - 配合 `UserSettingsModel.trajectoryStyle` 判断是否采集。

### Task 5: FlowSessionState 与 FlowSessionNotifier 伴跑生命周期打通
- 在 `FlowSessionState` 中添加 `gpsRoutePoints: List<GpsPoint>`、`simplifiedGpsPoints: List<GpsPoint>`；
- 在 `FlowSessionNotifier` 中：
  - 起跑进入伴跑态时启动轨迹监听；
  - 跑后结算时执行 Douglas-Peucker 抽稀并赋值；
  - 存库时将 `hasGpsRoute` 设为 `true`。

### Task 6: 黑胶日签卡片发光隐私轨迹与双模切换
- 改造 `FrequencyCardSheet`：
  - `_ArtisticVinylPainter` 支持接收 `normalizedPoints` 或 `simplifiedPoints`；
  - 绘制三层发光平滑样条（外层弥散光晕、中层能量弧、内核渐变线、起止点光斑）；
  - 支持在卡片上点击切换“✨ 艺术心流轨迹”与“💿 纯步频声波年轮”。

### Task 7: 开发者模拟器支持 GPS 轨迹模拟
- 在步频模拟器展开面板中添加“模拟 GPS 轨迹”开关或一键载入预设心流跑步路线。

### Task 8: iOS WidgetKit SwiftUI 小组件打通
- 在 `ios/Runner.entitlements` 中声明 `group.com.mindfulrun.app`；
- 创建 `ios/MindfulRunWidget/MindfulRunWidget.swift` 与 `MindfulRunWidgetBundle.swift`；
- 编写支持 small, medium 与 lock screen 的 SwiftUI 视图与 TimelineProvider，读取 `HomeWidgetService` 保存的数据。

### Task 9: 自动化测试套件与全量门禁
- 编写 `test/trajectory_and_widget_test.dart`；
- 覆盖算法准确性、抽稀比率、委托行为、日签卡交互切换与小组件数据字段完整性；
- 运行 `flutter analyze`（0 issues）与全量 `flutter test`。
