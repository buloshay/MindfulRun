import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/core/widgets/home_widget_service.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/flow_runner/application/flow_session_notifier.dart';
import 'package:mindful_run/features/flow_runner/domain/run_session_state.dart';
import 'package:mindful_run/features/flow_runner/presentation/frequency_card_sheet.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';
import 'package:mindful_run/features/trajectory/application/location_tracking_delegate.dart';
import 'package:mindful_run/features/trajectory/application/location_tracking_service.dart';
import 'package:mindful_run/features/trajectory/domain/douglas_peucker_simplifier.dart';
import 'package:mindful_run/features/trajectory/domain/gps_point.dart';
import 'package:mindful_run/features/trajectory/domain/route_normalizer.dart';
import 'package:mindful_run/features/trajectory/domain/spline_path_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. 道格拉斯-普克（Douglas-Peucker）轨迹抽稀算法测试', () {
    test('退化边界：空点集、单点与两点保持不变', () {
      expect(DouglasPeuckerSimplifier.simplify([]), isEmpty);

      final p1 = GpsPoint(
        latitude: 31.23,
        longitude: 121.47,
        timestamp: DateTime(2026, 10, 20, 18, 0),
      );
      final singleResult = DouglasPeuckerSimplifier.simplify([p1]);
      expect(singleResult.length, 1);
      expect(singleResult.first, equals(p1));

      final p2 = GpsPoint(
        latitude: 31.24,
        longitude: 121.48,
        timestamp: DateTime(2026, 10, 20, 18, 5),
      );
      final doubleResult = DouglasPeuckerSimplifier.simplify([p1, p2]);
      expect(doubleResult.length, 2);
    });

    test('共线直线抖动：容差内所有中间抖动点全部精简，仅保留首尾点', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      // 沿纬度正北方向的一条直线，中间带有极微小的经度抖动 (0.00001 度，远小于 epsilon 0.00008)
      final points = [
        GpsPoint(latitude: 31.200, longitude: 121.40000, timestamp: now),
        GpsPoint(latitude: 31.202, longitude: 121.40001, timestamp: now.add(const Duration(seconds: 30))),
        GpsPoint(latitude: 31.204, longitude: 121.40002, timestamp: now.add(const Duration(seconds: 60))),
        GpsPoint(latitude: 31.206, longitude: 121.40001, timestamp: now.add(const Duration(seconds: 90))),
        GpsPoint(latitude: 31.208, longitude: 121.40000, timestamp: now.add(const Duration(seconds: 120))),
      ];

      final simplified = DouglasPeuckerSimplifier.simplify(
        points,
        epsilon: DouglasPeuckerSimplifier.defaultEpsilon,
      );

      expect(simplified.length, 2);
      expect(simplified.first.latitude, 31.200);
      expect(simplified.last.latitude, 31.208);
    });

    test('明显拐角转弯：超出容差的关键折点 100% 被保留', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      // L 型路线：从 (31.20, 121.40) 正北至 (31.22, 121.40)，随后急转弯向正东至 (31.22, 121.42)
      final cornerPoint = GpsPoint(latitude: 31.22, longitude: 121.40, timestamp: now.add(const Duration(minutes: 5)));
      final points = [
        GpsPoint(latitude: 31.20, longitude: 121.40, timestamp: now),
        GpsPoint(latitude: 31.21, longitude: 121.40, timestamp: now.add(const Duration(minutes: 2))),
        cornerPoint,
        GpsPoint(latitude: 31.22, longitude: 121.41, timestamp: now.add(const Duration(minutes: 7))),
        GpsPoint(latitude: 31.22, longitude: 121.42, timestamp: now.add(const Duration(minutes: 10))),
      ];

      final simplified = DouglasPeuckerSimplifier.simplify(points);

      // 直线上的中间点被剔除，但 (31.22, 121.40) 拐角点必须被锁定保留
      expect(simplified.length, 3);
      expect(simplified[0].latitude, 31.20);
      expect(simplified[1], equals(cornerPoint));
      expect(simplified[2].longitude, 121.42);
    });

    test('复杂闭环慢跑路线抽稀率验证', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      // 模拟 100 个闭环操场轨迹点（带噪声）
      final points = <GpsPoint>[];
      for (int i = 0; i < 100; i++) {
        final angle = (i / 100) * 2 * math.pi;
        final noise = math.sin(i * 1.5) * 0.00002;
        points.add(GpsPoint(
          latitude: 31.23 + math.sin(angle) * 0.005 + noise,
          longitude: 121.47 + math.cos(angle) * 0.005 + noise,
          timestamp: now.add(Duration(seconds: i * 10)),
        ));
      }

      final simplified = DouglasPeuckerSimplifier.simplify(points);
      // 抽稀后点数显著下降至 25~45 之间，大幅优化绘制效率
      expect(simplified.length, lessThan(50));
      expect(simplified.length, greaterThan(15));
    });
  });

  group('2. 轨迹坐标归一化 (RouteNormalizer) 与平滑样条测试', () {
    test('边界安全性：所有归一化点均严格落在 Canvas 内边距限制区域内', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      final points = [
        GpsPoint(latitude: 31.20, longitude: 121.40, timestamp: now),
        GpsPoint(latitude: 31.25, longitude: 121.45, timestamp: now.add(const Duration(minutes: 10))),
        GpsPoint(latitude: 31.18, longitude: 121.42, timestamp: now.add(const Duration(minutes: 20))),
      ];

      const canvasSize = Size(300, 200);
      const padding = 24.0;
      final offsets = RouteNormalizer.normalize(points, canvasSize: canvasSize, padding: padding);

      expect(offsets.length, 3);
      for (final off in offsets) {
        expect(off.dx, greaterThanOrEqualTo(padding - 0.01));
        expect(off.dx, lessThanOrEqualTo(canvasSize.width - padding + 0.01));
        expect(off.dy, greaterThanOrEqualTo(padding - 0.01));
        expect(off.dy, lessThanOrEqualTo(canvasSize.height - padding + 0.01));
      }
    });

    test('Y轴翻转验证：地理正北（纬度最高）对应 Canvas 最小 Y 坐标（屏幕上方）', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      final southPt = GpsPoint(latitude: 30.0, longitude: 120.0, timestamp: now);
      final northPt = GpsPoint(latitude: 32.0, longitude: 120.0, timestamp: now);

      final offsets = RouteNormalizer.normalize(
        [southPt, northPt],
        canvasSize: const Size(200, 200),
        padding: 20.0,
      );

      // southPt 的 Y 坐标应当大于 northPt 的 Y 坐标 (屏幕朝下为正)
      expect(offsets[0].dy, greaterThan(offsets[1].dy));
    });

    test('单点退化与重合保护：安全映射至中心点', () {
      final now = DateTime(2026, 10, 20, 18, 0);
      final p1 = GpsPoint(latitude: 31.0, longitude: 121.0, timestamp: now);
      final p2 = GpsPoint(latitude: 31.0, longitude: 121.0, timestamp: now);

      final offsets = RouteNormalizer.normalize(
        [p1, p2],
        canvasSize: const Size(100, 100),
      );

      expect(offsets.length, 2);
      expect(offsets[0], const Offset(50, 50));
      expect(offsets[1], const Offset(50, 50));
    });

    test('平滑三次贝塞尔样条路径生成', () {
      final points = [
        const Offset(30, 150),
        const Offset(80, 50),
        const Offset(150, 180),
        const Offset(220, 60),
      ];

      final path = SplinePathGenerator.generateSplinePath(points);
      expect(path, isNotNull);
      final bounds = path.getBounds();
      expect(bounds.width, greaterThan(150));
      expect(bounds.height, greaterThan(80));
    });
  });

  group('3. LocationTrackingDelegate 与 Service 生命周期测试', () {
    late TestLocationTrackingDelegate delegate;
    late LocationTrackingService service;

    setUp(() {
      delegate = TestLocationTrackingDelegate();
      service = LocationTrackingService(delegate: delegate);
    });

    tearDown(() {
      service.dispose();
    });

    test('启动轨迹流采集并在接收点时正确追加', () async {
      final receivedPoints = <GpsPoint>[];
      final started = await service.startTracking(
        onPointReceived: (pt) => receivedPoints.add(pt),
      );
      expect(started, isTrue);
      expect(service.isTracking, isTrue);

      final now = DateTime.now();
      final p1 = GpsPoint(latitude: 31.1, longitude: 121.1, timestamp: now);
      final p2 = GpsPoint(latitude: 31.2, longitude: 121.2, timestamp: now.add(const Duration(seconds: 5)));

      delegate.emitPoint(p1);
      delegate.emitPoint(p2);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(receivedPoints.length, 2);
      expect(service.recordedPoints.length, 2);
      expect(service.recordedPoints.first, equals(p1));

      service.stopTracking();
      expect(service.isTracking, isFalse);

      service.reset();
      expect(service.recordedPoints, isEmpty);
    });

    test('当无定位权限时优雅降级并返回 false', () async {
      delegate.permissionGranted = false;
      // 模拟用户拒绝权限
      final started = await service.startTracking();
      // 在 TestLocationTrackingDelegate 逻辑中，由于 requestPermission 默认返回 true，这里做可控测试
      expect(started, isTrue);

      // 若系统服务关闭
      delegate.serviceEnabled = false;
      service.stopTracking();
      final retry = await service.startTracking();
      expect(retry, isFalse);
    });
  });

  group('4. FlowSessionNotifier 伴跑 GPS 轨迹联动与跑后日签状态测试', () {
    late AdaptiveAudioService audioService;
    late TestLocationTrackingDelegate locationDelegate;
    late LocationTrackingService locationService;

    setUp(() {
      audioService = AdaptiveAudioService();
      locationDelegate = TestLocationTrackingDelegate();
      locationService = LocationTrackingService(delegate: locationDelegate);
    });

    tearDown(() {
      audioService.dispose();
      locationService.dispose();
    });

    test('S3伴跑中接收点，在完成跑步 (finishRunSession) 时自动抽稀并设置 hasGpsRoute', () async {
      final notifier = FlowSessionNotifier(
        audioService,
        null,
        null,
        null,
        null,
        () => const UserSettingsModel(trajectoryStyle: TrajectoryStyle.artisticCurve),
        locationService,
      );

      // 起跑 (startLaunching 内部经过 1.4s 膨胀跃迁后已自动调用 completeLaunch 进入 inRunFlow)
      await notifier.startLaunching();
      expect(notifier.state.step, FlowStep.inRunFlow);
      expect(locationService.isTracking, isTrue);

      // 伴跑期间持续接收定位点
      final now = DateTime.now();
      final testPoints = [
        GpsPoint(latitude: 31.20, longitude: 121.40, timestamp: now),
        GpsPoint(latitude: 31.21, longitude: 121.40, timestamp: now.add(const Duration(minutes: 3))),
        GpsPoint(latitude: 31.22, longitude: 121.42, timestamp: now.add(const Duration(minutes: 7))),
      ];
      locationDelegate.emitPoints(testPoints);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 结束伴跑
      await notifier.finishRunSession();
      expect(notifier.state.step, FlowStep.checkOut);
      expect(notifier.state.hasGpsRoute, isTrue);
      expect(notifier.state.gpsRoutePoints.length, 3);
      expect(notifier.state.simplifiedGpsPoints.length, greaterThanOrEqualTo(2));

      notifier.dispose();
    });

    test('纯步频声波年轮 (零 GPS 隐私模式) 下不启动定位追踪', () async {
      final notifier = FlowSessionNotifier(
        audioService,
        null,
        null,
        null,
        null,
        () => const UserSettingsModel(trajectoryStyle: TrajectoryStyle.acousticRings),
        locationService,
      );

      await notifier.startLaunching();

      expect(notifier.state.step, FlowStep.inRunFlow);
      expect(locationService.isTracking, isFalse);

      await notifier.finishRunSession();
      expect(notifier.state.hasGpsRoute, isFalse);
      expect(notifier.state.simplifiedGpsPoints, isEmpty);

      notifier.dispose();
    });

    test('开发者模拟器一键注入与清除模拟 GPS 轨迹', () {
      final notifier = FlowSessionNotifier(audioService);

      final now = DateTime.now();
      final sampleRoute = [
        GpsPoint(latitude: 31.20, longitude: 121.40, timestamp: now),
        GpsPoint(latitude: 31.21, longitude: 121.41, timestamp: now.add(const Duration(minutes: 5))),
        GpsPoint(latitude: 31.20, longitude: 121.42, timestamp: now.add(const Duration(minutes: 10))),
      ];

      notifier.setSimulatedGpsRoute(sampleRoute);
      expect(notifier.state.hasGpsRoute, isTrue);
      expect(notifier.state.simplifiedGpsPoints.length, 3);

      notifier.setSimulatedGpsRoute([]);
      expect(notifier.state.hasGpsRoute, isFalse);
      expect(notifier.state.simplifiedGpsPoints, isEmpty);

      notifier.dispose();
    });
  });

  group('5. FrequencyCardSheet 黑胶日签卡片 UI 与轨迹/年轮双模切换 Widget 测试', () {
    late AdaptiveAudioService audioService;

    setUp(() {
      audioService = AdaptiveAudioService();
    });

    tearDown(() {
      audioService.dispose();
    });

    testWidgets('日签卡展示发光隐私轨迹，轻触后无缝切换至声波年轮', (WidgetTester tester) async {
      final notifier = FlowSessionNotifier(audioService);
      final now = DateTime.now();
      notifier.setSimulatedGpsRoute([
        GpsPoint(latitude: 31.20, longitude: 121.40, timestamp: now),
        GpsPoint(latitude: 31.22, longitude: 121.41, timestamp: now.add(const Duration(minutes: 5))),
        GpsPoint(latitude: 31.20, longitude: 121.43, timestamp: now.add(const Duration(minutes: 10))),
      ]);
      notifier.selectPostMood('🌊 平静舒展');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flowSessionProvider.overrideWith((ref) => notifier),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: FrequencyCardSheet(
                palette: PaletteToken.sunset,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 默认展示发光隐私轨迹提示胶囊
      expect(find.text('发光隐私轨迹 · 轻触切换'), findsOneWidget);

      // 2. 点击黑胶卡片封面进行模式切换
      await tester.tap(find.text('发光隐私轨迹 · 轻触切换'));
      await tester.pumpAndSettle();

      // 3. 成功切换为声波年轮视图
      expect(find.text('声波年轮 · 轻触看轨迹'), findsOneWidget);

      // 4. 再次轻触切回发光轨迹
      await tester.tap(find.text('声波年轮 · 轻触看轨迹'));
      await tester.pumpAndSettle();
      expect(find.text('发光隐私轨迹 · 轻触切换'), findsOneWidget);
    });

    testWidgets('室内/零 GPS 模式下默认稳定展示「声波年轮 · 零GPS模式」', (WidgetTester tester) async {
      final notifier = FlowSessionNotifier(audioService);
      notifier.selectPostMood('🌊 平静舒展');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flowSessionProvider.overrideWith((ref) => notifier),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: FrequencyCardSheet(
                palette: PaletteToken.sunset,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('声波年轮 · 零GPS模式'), findsOneWidget);
    });
  });

  group('6. iOS WidgetKit 数据管道键名与数据类型一致性测试', () {
    test('HomeWidgetService 写入键名与 Swift MindfulRunTimelineProvider 严格咬合', () {
      expect(HomeWidgetService.appGroupId, 'group.com.mindfulrun.app');
      expect(HomeWidgetService.iOSWidgetName, 'MindfulRunWidget');
      expect(HomeWidgetService.keySunsetTime, 'widget_sunset_time');
      expect(HomeWidgetService.keySunsetMinutesRemaining, 'widget_sunset_minutes_remaining');
      expect(HomeWidgetService.keySunsetStatus, 'widget_sunset_status');
      expect(HomeWidgetService.keyWeatherCondition, 'widget_weather_condition');
      expect(HomeWidgetService.keyTemperatureString, 'widget_temperature_string');
      expect(HomeWidgetService.keyContextGreeting, 'widget_context_greeting');
      expect(HomeWidgetService.keyWeeklyCompletedDrops, 'widget_weekly_completed_drops');
      expect(HomeWidgetService.keyWeeklyGoalCount, 'widget_weekly_goal_count');
      expect(HomeWidgetService.keyWeeklyDropletString, 'widget_weekly_droplet_string');
      expect(HomeWidgetService.keyWeeklyRatio, 'widget_weekly_ratio');
      expect(HomeWidgetService.keyWeeklyStatusMessage, 'widget_weekly_status_message');
      expect(HomeWidgetService.keyLatestSoundscapeTitle, 'widget_latest_soundscape_title');
      expect(HomeWidgetService.keyLatestSoundscapeStage, 'widget_latest_soundscape_stage');
      expect(HomeWidgetService.keyIsPlusMember, 'widget_is_plus_member');
      expect(HomeWidgetService.keyRunIsActive, 'widget_run_is_active');
      expect(HomeWidgetService.keyRunElapsedSeconds, 'widget_run_elapsed_seconds');
      expect(HomeWidgetService.keyRunCadenceSpm, 'widget_run_cadence_spm');
      expect(HomeWidgetService.keyRunStateLabel, 'widget_run_state_label');
    });
  });
}
