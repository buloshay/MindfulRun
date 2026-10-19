import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/domain/audio_stem_targets.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';

void main() {
  group('CadenceFilter 20Hz 非对称防抖滤波与施密特迟滞状态机', () {
    late CadenceFilter filter;

    setUp(() {
      filter = CadenceFilter(
        configuredEnterSpm: 130.0,
        milestoneIntervalMinutes: 5,
        mixWithExternalAudio: false,
        calmHeartRateThreshold: 165,
        stillGraceSeconds: 2.5,
      );
    });

    test('初始状态与参数校验', () {
      expect(filter.smoothedSpm, 0.0);
      expect(filter.motionState, MotionState.still);
      expect(filter.mixBalance, 0.0);
      expect(filter.moodPreset, MoodPreset.breeze);
      expect(filter.effectiveEnterSpm, 130.0);
      expect(filter.effectiveExitSpm, 112.0);
    });

    test('输入异常值钳制 (0.0 ~ 210.0 SPM)', () {
      // 超过 210 钳制至 210 进行滤波
      final resOver = filter.update(rawSpm: 250.0, dtSeconds: 0.05);
      expect(resOver.smoothedSpm, lessThanOrEqualTo(210.0));
      expect(resOver.smoothedSpm, greaterThan(0.0));

      filter.reset();
      // 低于 0 钳制至 0
      final resUnder = filter.update(rawSpm: -20.0, dtSeconds: 0.05);
      expect(resUnder.smoothedSpm, 0.0);
    });

    test('非对称 EMA 滤波：加速敏感 (0.08) vs 减速宽容 (0.025)', () {
      // 1. 测试加速响应：持续输入 150 SPM，步频应快速攀升
      for (int i = 0; i < 20; i++) {
        filter.update(rawSpm: 150.0, dtSeconds: 0.05);
      }
      final acceleratedSpm = filter.smoothedSpm;
      // 20帧 (1秒) 内应达到 150 * (1 - (1 - 0.08)^20) ≈ 121 SPM
      expect(acceleratedSpm, greaterThan(115.0));

      // 2. 测试减速宽容：突然停下 (rawSpm = 0)，步频应缓慢衰减
      double prevSpm = acceleratedSpm;
      for (int i = 0; i < 5; i++) {
        filter.update(rawSpm: 0.0, dtSeconds: 0.05);
        final drop = prevSpm - filter.smoothedSpm;
        // 每帧衰减应平滑且不超过 2.5%
        expect(drop, lessThan(prevSpm * 0.035));
        prevSpm = filter.smoothedSpm;
      }
      // 经过 5 帧 (0.25s)，步频仍然保持在较高区间，给用户喘息宽容
      expect(filter.smoothedSpm, greaterThan(100.0));
    });

    test('施密特触发器迟滞状态机跃迁 (STILL -> STROLL -> FLOW_JOG -> STROLL)', () {
      expect(filter.motionState, MotionState.still);

      // 1. 漫步热身阶段：输入 60 SPM 持续 1 秒
      for (int i = 0; i < 20; i++) {
        filter.update(rawSpm: 60.0, dtSeconds: 0.05);
      }
      expect(filter.smoothedSpm, greaterThan(45.0));
      expect(filter.motionState, MotionState.stroll);

      // 2. 进入心流慢跑：输入 145 SPM 直至超过 130.0 SPM
      while (filter.smoothedSpm < 130.0) {
        filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      }
      expect(filter.motionState, MotionState.flowJog);

      // 3. 迟滞保护验证：降速到 125 SPM (低于 130 但高于 112 exit 阈值)
      for (int i = 0; i < 15; i++) {
        filter.update(rawSpm: 122.0, dtSeconds: 0.05);
      }
      // 状态仍旧保持在 flowJog，不闪烁退出！
      expect(filter.smoothedSpm, greaterThan(112.0));
      expect(filter.smoothedSpm, lessThan(130.0));
      expect(filter.motionState, MotionState.flowJog);

      // 4. 彻底降速至 exit 阈值以下 (低于 112 SPM)
      while (filter.smoothedSpm >= 112.0) {
        filter.update(rawSpm: 80.0, dtSeconds: 0.05);
      }
      // 越过退出下门限后，平滑退回 stroll
      expect(filter.motionState, MotionState.stroll);
    });

    test('疲惫倦怠情绪预设 (MoodPreset.tired) 降低心流阈值', () {
      filter.setMoodPreset(MoodPreset.tired);
      // tired 预设下 effectiveEnter 应被限制在 108.0 SPM
      expect(filter.effectiveEnterSpm, 108.0);
      expect(filter.effectiveExitSpm, 90.0);

      // 仅需达到 108 SPM 即可进入心流慢跑
      while (filter.smoothedSpm < 108.0) {
        filter.update(rawSpm: 115.0, dtSeconds: 0.05);
      }
      expect(filter.motionState, MotionState.flowJog);
    });

    test('轨道 1：对数低通滤波 Cutoff 从 420Hz 平滑展开至 16000Hz', () {
      // 静止时 (I = 0.0)
      final stillRes = filter.update(rawSpm: 0.0, dtSeconds: 0.05);
      expect(stillRes.targets.ambienceCutoffHz, closeTo(420.0, 1.0));

      // 慢跑中高强度 (SPM >= 135)
      for (int i = 0; i < 40; i++) {
        filter.update(rawSpm: 155.0, dtSeconds: 0.05);
      }
      final runRes = filter.update(rawSpm: 155.0, dtSeconds: 0.05);
      expect(runRes.targets.ambienceCutoffHz, closeTo(16000.0, 500.0));
    });

    test('轨道 3：律动脉冲 Pulse 半倍频播放速率 (基准 72.5 BPM)', () {
      // 145 SPM 时，半倍频为 72.5 SPM，比率应为 1.0
      while ((filter.smoothedSpm - 145.0).abs() > 1.0) {
        filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      }
      final res145 = filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      expect(res145.targets.pulsePlaybackRate, closeTo(1.0, 0.02));

      // 超高速 190 SPM，半倍频 95 SPM，速率被钳制在 1.12
      for (int i = 0; i < 50; i++) {
        filter.update(rawSpm: 200.0, dtSeconds: 0.05);
      }
      final resFast = filter.update(rawSpm: 200.0, dtSeconds: 0.05);
      expect(resFast.targets.pulsePlaybackRate, closeTo(1.12, 0.01));
    });

    test('轨道 2：心率超载保护 (HR > 165 BPM) 激增混响湿度暗示降速', () {
      for (int i = 0; i < 30; i++) {
        filter.update(rawSpm: 140.0, dtSeconds: 0.05);
      }

      // 正常心率
      final normalRes = filter.update(rawSpm: 140.0, dtSeconds: 0.05, heartRateBpm: 145);
      expect(normalRes.targets.padReverbWet, lessThan(0.65));

      // 高心率过载
      final highHrRes = filter.update(rawSpm: 140.0, dtSeconds: 0.05, heartRateBpm: 172);
      expect(highHrRes.targets.padReverbWet, 0.78);
    });

    test('滑动调节 MixBalance 对白噪/节拍增益的反向与正向映射', () {
      while (filter.smoothedSpm < 140.0) {
        filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      }

      // 1. 默认居中 balance = 0.0
      filter.setMixBalance(0.0);
      final midRes = filter.update(rawSpm: 145.0, dtSeconds: 0.05);

      // 2. 偏向白噪 balance = -1.0
      filter.setMixBalance(-1.0);
      final noiseRes = filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      expect(noiseRes.targets.ambienceGain, greaterThan(midRes.targets.ambienceGain));
      expect(noiseRes.targets.pulseGain, lessThan(midRes.targets.pulseGain));

      // 3. 偏向律动节拍 balance = +1.0
      filter.setMixBalance(1.0);
      final beatRes = filter.update(rawSpm: 145.0, dtSeconds: 0.05);
      expect(beatRes.targets.ambienceGain, lessThan(midRes.targets.ambienceGain));
      expect(beatRes.targets.pulseGain, greaterThan(midRes.targets.pulseGain));
    });

    test('轨道 4：首次从 stroll 跃迁到 flowJog 触发破风泛音点缀', () {
      // 漫步状态
      for (int i = 0; i < 20; i++) {
        filter.update(rawSpm: 60.0, dtSeconds: 0.05);
      }
      expect(filter.motionState, MotionState.stroll);

      // 加速进入 flowJog 瞬间
      bool triggered = false;
      for (int i = 0; i < 30; i++) {
        final res = filter.update(rawSpm: 145.0, dtSeconds: 0.05);
        if (res.targets.triggerSparkle) {
          triggered = true;
          break;
        }
      }
      expect(triggered, isTrue);
    });
  });
}
