import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';
import 'package:mindful_run/features/flow_runner/application/flow_session_notifier.dart';
import 'package:mindful_run/features/flow_runner/domain/run_session_state.dart';
import 'package:mindful_run/features/flow_runner/presentation/in_run_blind_canvas.dart';
import 'package:mindful_run/features/health_sync/application/health_sync_delegate.dart';
import 'package:mindful_run/features/health_sync/application/health_sync_service.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';
import 'package:mindful_run/features/settings/presentation/settings_screen.dart';
import 'package:mindful_run/core/theme/palette_tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 8: HealthKit / Health Connect 双向同步与心率保护测试', () {
    late TestHealthSyncDelegate testDelegate;
    late HealthSyncService healthService;
    late AdaptiveAudioService audioService;

    setUp(() {
      testDelegate = TestHealthSyncDelegate();
      healthService = HealthSyncService(testDelegate);
      audioService = AdaptiveAudioService();
      audioService.init();
    });

    tearDown(() {
      healthService.dispose();
      audioService.dispose();
    });

    test('1. TestHealthSyncDelegate 基础授权、正念写入与心率采样', () async {
      // 1. 检查配置与初始权限
      expect(await testDelegate.hasPermissions(), isTrue);
      expect(await testDelegate.requestPermissions(), isTrue);
      expect(testDelegate.isConfigured, isTrue);

      // 2. 模拟写入正念分钟数 (15 分钟)
      final start = DateTime(2026, 10, 20, 18, 0);
      final end = DateTime(2026, 10, 20, 18, 15);
      final writeOk = await testDelegate.writeMindfulMinutes(
        startTime: start,
        endTime: end,
      );
      expect(writeOk, isTrue);
      expect(testDelegate.writtenRecords.length, 1);
      expect(testDelegate.writtenRecords.first.durationMinutes, 15);

      // 3. 模拟心率采样
      testDelegate.setMockHeartRate(158);
      final hr = await testDelegate.fetchLatestHeartRate(since: start);
      expect(hr, 158);

      // 4. 模拟权限被拒绝与写入失败
      testDelegate.shouldFailAuth = true;
      expect(await testDelegate.requestPermissions(), isFalse);
      expect(await testDelegate.hasPermissions(), isFalse);
      expect(await testDelegate.fetchLatestHeartRate(since: start), isNull);
    });

    test('2. DefaultHealthSyncDelegate 在不支持原生渠道环境时安全降级', () async {
      final defaultDelegate = DefaultHealthSyncDelegate();
      expect(await defaultDelegate.configure(), isFalse);
      expect(await defaultDelegate.requestPermissions(), isFalse);
      expect(await defaultDelegate.hasPermissions(), isFalse);
      expect(
        await defaultDelegate.writeMindfulMinutes(
          startTime: DateTime.now().subtract(const Duration(minutes: 10)),
          endTime: DateTime.now(),
        ),
        isFalse,
      );
      expect(
        await defaultDelegate.fetchLatestHeartRate(since: DateTime.now()),
        isNull,
      );
    });

    test('3. CadenceFilter 心率过载保护 (HR > 165 BPM): 混响升至 0.78 且高频限 1200Hz', () {
      final filter = CadenceFilter(
        calmHeartRateThreshold: 165,
        configuredEnterSpm: 130.0,
      );

      // 1. 预热使步频平滑进入心流慢跑区间 (155 SPM)
      for (int i = 0; i < 30; i++) {
        filter.update(rawSpm: 155.0, dtSeconds: 0.1, heartRateBpm: 145);
      }

      // 常规慢跑心率 (145 BPM <= 165)
      final normalRes = filter.update(
        rawSpm: 155.0,
        dtSeconds: 0.1,
        heartRateBpm: 145,
      );
      expect(normalRes.targets.padReverbWet, lessThan(0.70));
      expect(normalRes.targets.ambienceCutoffHz, greaterThan(1200.0));

      // 2. 心率过载超标 (172 BPM > 165)
      final overloadRes = filter.update(
        rawSpm: 155.0,
        dtSeconds: 0.1,
        heartRateBpm: 172,
      );
      expect(overloadRes.targets.padReverbWet, 0.78);
      expect(overloadRes.targets.ambienceCutoffHz, lessThanOrEqualTo(1200.0));

      // 3. 心率回落至安全区间 (150 BPM <= 165)
      final recoveredRes = filter.update(
        rawSpm: 155.0,
        dtSeconds: 0.1,
        heartRateBpm: 150,
      );
      expect(recoveredRes.targets.padReverbWet, lessThan(0.70));
      expect(recoveredRes.targets.ambienceCutoffHz, greaterThan(1200.0));
    });

    test('4. FlowSessionNotifier 伴跑心率监听与跑后正念写入完整链路', () async {
      UserSettingsModel currentSettings = const UserSettingsModel(
        syncHealthKitMindful: true,
        calmHeartRateThreshold: 165,
      );

      final notifier = FlowSessionNotifier(
        audioService,
        null,
        null,
        null,
        healthService,
        () => currentSettings,
      );

      // 1. 起跑进入 S2 -> S3
      await notifier.startLaunching();
      expect(notifier.state.step, FlowStep.inRunFlow);

      // 2. 模拟收到健康服务心率回调 (170 BPM > 165)
      testDelegate.setMockHeartRate(170);
      healthService.startHeartRateSampling(
        interval: const Duration(milliseconds: 100),
        onHeartRate: (bpm) {
          notifier.state = notifier.state.copyWith(
            currentHeartRateBpm: bpm,
            isHeartRateAlert: bpm > currentSettings.calmHeartRateThreshold,
          );
        },
      );

      // 等待采样回调触发
      await Future.delayed(const Duration(milliseconds: 150));
      expect(notifier.state.currentHeartRateBpm, 170);
      expect(notifier.state.isHeartRateAlert, isTrue);

      // 3. 开发者模拟器调节心率至常态 (120 BPM)
      notifier.toggleSimulator();
      expect(notifier.state.isSimulatorEnabled, isTrue);
      notifier.setSimulatedHeartRate(120);
      expect(notifier.state.currentHeartRateBpm, 120);
      expect(notifier.state.isHeartRateAlert, isFalse);

      // 4. 结束并结算跑步，校验正念分钟数写入
      await notifier.finishRunSession();
      expect(notifier.state.step, FlowStep.checkOut);

      notifier.selectPostMood('🌊 平静舒展');
      expect(notifier.state.step, FlowStep.frequencyCard);

      await notifier.saveAndCompleteSession();
      expect(notifier.state.step, FlowStep.idle);
      expect(notifier.state.isHeartRateAlert, isFalse);
      expect(notifier.state.currentHeartRateBpm, isNull);

      // 校验委托成功记录了 1 次正念写入
      expect(testDelegate.writtenRecords.length, 1);

      // 5. 校验当 syncHealthKitMindful == false 时不触发写入
      currentSettings = currentSettings.copyWith(syncHealthKitMindful: false);
      testDelegate.clearRecords();

      await notifier.startLaunching();
      await notifier.finishRunSession();
      notifier.selectPostMood('✨ 能量充沛');
      await notifier.saveAndCompleteSession();

      expect(testDelegate.writtenRecords.isEmpty, isTrue);

      notifier.dispose();
    });

    testWidgets('5. InRunBlindCanvas 动态渲染心率偏高舒缓提示胶囊', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flowSessionProvider.overrideWith((ref) {
              final n = FlowSessionNotifier(audioService);
              // 设置初始为伴跑态且触发心率过载预警
              n.state = n.state.copyWith(
                step: FlowStep.inRunFlow,
                currentHeartRateBpm: 172,
                isHeartRateAlert: true,
              );
              return n;
            }),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: InRunBlindCanvas(
                palette: PaletteToken.sunset,
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // 验证全屏画布浮现心率偏高舒缓胶囊
      expect(find.text('心率偏高 (172 BPM) · 放慢呼吸，声景已转深邃'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    });

    testWidgets('6. SettingsScreen 切换健康数据同步开关与权限请求联动', (tester) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final testDel = TestHealthSyncDelegate();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthSyncDelegateProvider.overrideWithValue(testDel),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SettingsScreen(palette: PaletteToken.sunset),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 找到健康生态分组与同步开关
      final healthSwitch = find.text('Apple Health / Health Connect 同步');
      expect(healthSwitch, findsOneWidget);

      final switchRow = find.ancestor(of: healthSwitch, matching: find.byType(Row));
      final switchFinder = find.descendant(of: switchRow, matching: find.byType(Switch));
      expect(switchFinder, findsOneWidget);

      // 默认开启，先点击关闭
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // 点击重新开启，触发权限申请与提示
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // 验证提示条浮现
      expect(find.text('🌿 已开启健康数据同步，跑后将记录正念分钟数'), findsOneWidget);
    });
  });
}
