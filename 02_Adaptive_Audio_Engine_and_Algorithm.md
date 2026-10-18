# 02. 自适应音频引擎与传感器映射算法规范 (Adaptive Audio Engine & Sensor Mapping)

> **技术选型原则**：全栈采用 **Flutter (Dart)** + **`flutter_soloud` (C++ SoLoud 实时 DSP 音频引擎)**。本文档给出可直接落地到 Flutter 工程的数学映射模型与完整的 Dart 20Hz 防抖滤波器及 4 轨混音控制器源码。

---

## 1. 传感器信号处理：步频 (SPM) 防抖与平滑滤波算法

手机计步传感器（`pedometer` 插件 + `sensors_plus` 加速度计包络）原始输出的实时步频（Steps Per Minute, SPM）存在两个典型问题：
1. **更新延迟与阶跃跳变**：硬件接口通常每 2~4 秒才刷新一次数值，直接绑定音频会导致滤波器或音量出现生硬的“台阶感”。
2. **短暂抖动误判**：用户抬手看表、跨过路障或短暂慢走几步时，瞬时 SPM 剧烈波动，若不加迟滞保护会导致律动鼓点（Pulse 轨）频繁闪烁进出，破坏心流。

### 1.1 双层滤波 + 迟滞状态机架构 (Dual-Stage EMA + Hysteresis State Machine)

我们设计三步处理管线（以 `20Hz` / 每 `50ms` 一帧运行）：

1. **异常值钳制与零值衰减 (Outlier Clamping & Zero-Decay)**：
   * 有效生理步频区间钳制在 `[0, 210] SPM`。
   * 若超过 `3.5 秒` 未收到新的步伐脉冲事件，判定为驻足（如等红绿灯），对输入步频执行指数衰减而非瞬间清零。
2. **非对称指数移动平均滤波 (Asymmetric EMA Filter)**：
   * **加速响应快（正反馈及时）**：当新步频高于当前平滑步频时，采用较大平滑系数 $\alpha_{\text{up}} = 0.08$（在 20Hz 下约 1.2 秒内丝滑跟上加速步伐）。
   * **减速响应慢（宽容降速原则）**：当新步频低于当前平滑步频时，采用较小平滑系数 $\alpha_{\text{down}} = 0.025$（约 4~5 秒缓慢回落，给用户喘息缓冲）。
   $$C_{\text{smooth}}(t) = C_{\text{smooth}}(t-1) + \alpha \cdot \left(C_{\text{raw}}(t) - C_{\text{smooth}}(t-1)\right)$$
3. **施密特触发器迟滞状态机 (Schmitt Trigger Hysteresis)**：
   * 为避免步频在阈值附近徘徊时导致律动轨（Pulse）反复开关，设置**开启阈值 $T_{\text{enter}}$**（默认 `130 SPM`，可在设置中切换为 `105 SPM` 健走友好档或 `145 SPM` 轻快档）与**退出阈值 $T_{\text{exit}} = T_{\text{enter}} - 18\text{ SPM}$**：

| 运动声学状态 (`MotionState`) | 进入条件 (Enter Threshold) | 退出条件 (Exit Threshold) | 声音表现摘要 |
| :--- | :--- | :--- | :--- |
| **`still` (驻足/等红灯)** | $C_{\text{smooth}} < 35\text{ SPM}$ 持续 2.5s | $C_{\text{smooth}} \ge 45\text{ SPM}$ | 低通滤波器下潜至 `420Hz`，水底包裹感，Pulse 轨静音 |
| **`stroll` (漫步热身/降速喘息)** | $45 \le C_{\text{smooth}} < T_{\text{enter}}$ | $C_{\text{smooth}} \ge T_{\text{enter}}$ 或 $< 35$ | 低通滤波器打开至 `1800Hz~4500Hz`，Ambience 与 Pad 轻柔交织 |
| **`flowJog` (心流慢跑态)** | $C_{\text{smooth}} \ge T_{\text{enter}}$ | $C_{\text{smooth}} < T_{\text{exit}}$ | 全频段通透（`16kHz`），Pulse 律动节拍平滑淡入并同步步伐 BPM |

---

## 2. 四轨动态混音参数映射曲线 (4-Stem Parameter Mapping Formulas)

设归一化运动强度因子 $I \in [0, 1]$ 定义为：
$$I = \text{clamp}\left(\frac{C_{\text{smooth}} - 35}{175 - 35}, 0.0, 1.0\right)$$
设用户在全屏上下滑动调节的偏好平衡因子为 $B \in [-1.0, +1.0]$（$-1$ 为偏重自然白噪，$0$ 为默认均衡，$+1$ 为偏重律动节拍）。

### 2.1 轨道 1：基底环境层 (Ambience Stem — 雨声/风声/海浪)
* **音量增益 $\text{Gain}_{\text{amb}}$**：起跑即在线，受用户上下手势 $B$ 微调：
  $$\text{Gain}_{\text{amb}} = \text{clamp}\left(0.72 - 0.25 \cdot B + 0.15 \cdot \sin(I \cdot \frac{\pi}{2}),\ 0.30,\ 1.0\right)$$
* **低通滤波器截止频率 $f_{\text{cutoff}}$ (Hz)**：使用对数频率映射（符合人耳听觉线性感知），从静止时的柔和闷声 (`420Hz`) 平滑打开至慢跑时的清脆全频 (`16000Hz`)：
  $$f_{\text{cutoff}} = 420 \times \left(\frac{16000}{420}\right)^{\text{smoothstep}(0, 0.65, I)}$$

### 2.2 轨道 2：氛围铺垫层 (Pad / Drone Stem — 温暖合成器/大提琴/颂钵)
* **时长色彩演进 (Harmonic Evolution)**：以 5 分钟（300 秒）为一个相位周期 $\phi = (t_{\text{elapsed}} \bmod 300) / 300$，控制高次谐波泛音滤波器在 `800Hz ~ 3600Hz` 之间缓慢呼吸。
* **心率过载保护 (Heart Rate Calming Override)**：若接入穿戴设备且检测到实时心率 $\text{HR} > 165\text{ BPM}$，自动将 Pad 轨混响湿度（Reverb Wet）提升至 `0.78`，并将高频切回 `1200Hz`，通过温暖低频暗示用户放慢脚步。
* **外部播客共存模式 (`mixWithExternalAudio`)**：若用户在设置中开启“播客伴奏模式”，Pad 轨自动衰减至 `0.15`，避免与播客人声频段冲突。

### 2.3 轨道 3：律动脉冲层 (Pulse / Rhythm Stem — 木鱼/水滴/手碟节拍)
* **核心淡入包络 $\text{Gain}_{\text{pulse}}$**：由迟滞状态机与步频共同驱动。当处于 `flowJog` 状态时：
  $$\text{Gain}_{\text{pulse}} = \text{smoothstep}(T_{\text{exit}}, T_{\text{enter}} + 18, C_{\text{smooth}}) \times \text{clamp}(0.72 + 0.28 \cdot B,\ 0.20,\ 1.0)$$
* **无变调变速同步 (Pitch-Lock Time-Stretching)**：
  * 原始 Pulse 音频素材采样基准为 $\text{BPM}_{\text{base}} = 72.5\text{ BPM}$（完美对应 $145\text{ SPM}$ 的半倍频 `Half-time`，听感从容不迫）。
  * 实时播放速率缩放比 $R_{\text{rate}}$ 限制在 `[0.88, 1.12]`，确保打击乐音质无损且严丝合缝贴合落脚点：
    $$R_{\text{rate}} = \text{clamp}\left(\frac{C_{\text{smooth}} / 2}{\text{BPM}_{\text{base}}},\ 0.88,\ 1.12\right)$$

### 2.4 轨道 4：惊喜点缀层 (Sparkles / Chimes Stem — 泛音风铃/鲸鸣)
* **触发条件**：
  1. 运动时长每满用户设定的里程碑间隔（默认 `5 分钟 = 300 秒`）触发一次五声音阶（Pentatonic Scale: `C5 - E5 - G5 - B5 - D6`）泛音风铃。
  2. 状态首次从 `stroll` 跃迁至 `flowJog` 并稳定维持 10 秒时，触发一次轻盈的“破风”琶音正反馈。

---

## 3. Flutter (Dart) 核心音频与步频映射引擎实现

以下 Dart 源码可直接放入 `lib/features/flow_runner/application/cadence_filter.dart`，供 Antigravity 在 **Phase 1** 研发中直接使用：

```dart
import 'dart:math' as math;

enum MoodPreset { messyMind, tired, breeze }
enum MotionState { still, stroll, flowJog }

class AudioStemTargets {
  final double ambienceGain;        // 0.0 ~ 1.0
  final double ambienceCutoffHz;    // 420.0 ~ 16000.0 Hz
  final double padGain;             // 0.0 ~ 1.0
  final double padReverbWet;        // 0.2 ~ 0.8
  final double pulseGain;           // 0.0 ~ 1.0
  final double pulsePlaybackRate;   // 0.88 ~ 1.12
  final bool triggerSparkle;        // 是否触发里程碑五声音阶风铃

  const AudioStemTargets({
    required this.ambienceGain,
    required this.ambienceCutoffHz,
    required this.padGain,
    required this.padReverbWet,
    required this.pulseGain,
    required this.pulsePlaybackRate,
    required this.triggerSparkle,
  });
}

class CadenceFilterResult {
  final double smoothedSpm;
  final double normalizedIntensity;
  final MotionState motionState;
  final AudioStemTargets targets;

  const CadenceFilterResult({
    required this.smoothedSpm,
    required this.normalizedIntensity,
    required this.motionState,
    required this.targets,
  });
}

class MindfulAudioController {
  double _smoothedSpm = 0.0;
  MotionState _motionState = MotionState.still;
  double _mixBalance = 0.0; // -1.0 (偏重自然白噪) ~ +1.0 (偏重律动节拍)
  MoodPreset _moodPreset = MoodPreset.breeze;
  double _elapsedSeconds = 0.0;
  int _lastMilestoneBlock = 0;
  double _stillTimerSec = 0.0;

  // 用户在「设置中心」配置的个性化参数
  double configuredEnterSpm = 130.0;
  int milestoneIntervalMinutes = 5;
  bool mixWithExternalAudio = false;

  static const double _alphaUp = 0.08;
  static const double _alphaDown = 0.025;
  static const double _basePulseBpm = 72.5;

  void setMoodPreset(MoodPreset mood) {
    _moodPreset = mood;
  }

  double adjustMixBalance(double deltaNormalized) {
    _mixBalance = (_mixBalance + deltaNormalized).clamp(-1.0, 1.0);
    return _mixBalance;
  }

  /// 20Hz 主更新循环 (每 50ms 调用一次)
  CadenceFilterResult update({
    required double rawSpm,
    required double dtSeconds,
    int? heartRateBpm,
  }) {
    final double clampedRaw = rawSpm.clamp(0.0, 210.0);
    _elapsedSeconds += dtSeconds;

    // 1. 非对称指数移动平均滤波 (加速快响应，减速宽容衰减)
    final double alpha = clampedRaw >= _smoothedSpm ? _alphaUp : _alphaDown;
    _smoothedSpm = _smoothedSpm + alpha * (clampedRaw - _smoothedSpm);
    if (_smoothedSpm < 1.0) _smoothedSpm = 0.0;

    // 2. 施密特触发器迟滞状态机 (Schmitt Trigger Hysteresis)
    final double effectiveEnter = _moodPreset == MoodPreset.tired
        ? math.min(configuredEnterSpm, 108.0)
        : configuredEnterSpm;
    final double effectiveExit = effectiveEnter - 18.0;

    if (_smoothedSpm < 35.0) {
      _stillTimerSec += dtSeconds;
      if (_stillTimerSec >= 2.5) {
        _motionState = MotionState.still;
      }
    } else {
      _stillTimerSec = 0.0;
      if (_motionState == MotionState.flowJog) {
        if (_smoothedSpm < effectiveExit) {
          _motionState = MotionState.stroll;
        }
      } else {
        if (_smoothedSpm >= effectiveEnter) {
          _motionState = MotionState.flowJog;
        } else if (_smoothedSpm >= 42.0) {
          _motionState = MotionState.stroll;
        }
      }
    }

    // 3. 归一化运动强度因子 I in [0.0, 1.0]
    final double intensity = ((_smoothedSpm - 35.0) / (175.0 - 35.0)).clamp(0.0, 1.0);

    // 4. 轨道 1：基底环境层 Gain 与对数低通滤波 Cutoff
    final double moodAmbBoost = _moodPreset == MoodPreset.messyMind ? 0.12 : 0.0;
    final double ambienceGain = (0.72 +
            moodAmbBoost -
            0.25 * _mixBalance +
            0.15 * math.sin(intensity * math.pi * 0.5))
        .clamp(0.30, 1.0);
    final double filterFactor = _smoothstep(0.0, 0.65, intensity);
    final double ambienceCutoffHz = 420.0 * math.pow(16000.0 / 420.0, filterFactor);

    // 5. 轨道 2：氛围铺垫层 Gain 与心率平复保护
    final bool isHrHigh = heartRateBpm != null && heartRateBpm > 165;
    final double basePad = mixWithExternalAudio
        ? 0.15
        : (_moodPreset == MoodPreset.tired ? 0.78 : 0.65);
    final double padGain =
        (basePad + 0.08 * math.sin(_elapsedSeconds * 0.05)).clamp(0.10, 0.95);
    final double padReverbWet = isHrHigh ? 0.78 : (0.35 + (1.0 - intensity) * 0.25);

    // 6. 轨道 3：律动脉冲层 Gain 与半倍频 BPM 变速比率
    final double pulseEnvelope = _motionState == MotionState.flowJog
        ? _smoothstep(effectiveExit, effectiveEnter + 18.0, _smoothedSpm)
        : _smoothstep(effectiveExit - 10.0, effectiveEnter, _smoothedSpm) * 0.22;

    final double userPulseWeight = (0.72 + 0.28 * _mixBalance).clamp(0.20, 1.0);
    final double pulseGain = (pulseEnvelope * userPulseWeight).clamp(0.0, 1.0);

    final double halfTimeSpm = math.max(60.0, _smoothedSpm * 0.5);
    final double pulsePlaybackRate = (halfTimeSpm / _basePulseBpm).clamp(0.88, 1.12);

    // 7. 轨道 4：里程碑风铃触发判定
    bool triggerSparkle = false;
    if (milestoneIntervalMinutes > 0) {
      final int intervalSec = milestoneIntervalMinutes * 60;
      final int currentBlock = (_elapsedSeconds ~/ intervalSec);
      if (currentBlock > _lastMilestoneBlock && _elapsedSeconds > 10.0) {
        _lastMilestoneBlock = currentBlock;
        triggerSparkle = true;
      }
    }

    return CadenceFilterResult(
      smoothedSpm: _smoothedSpm,
      normalizedIntensity: intensity,
      motionState: _motionState,
      targets: AudioStemTargets(
        ambienceGain: ambienceGain,
        ambienceCutoffHz: ambienceCutoffHz,
        padGain: padGain,
        padReverbWet: padReverbWet,
        pulseGain: pulseGain,
        pulsePlaybackRate: pulsePlaybackRate,
        triggerSparkle: triggerSparkle,
      ),
    );
  }

  double _smoothstep(double edge0, double edge1, double x) {
    final double t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }
}
```
