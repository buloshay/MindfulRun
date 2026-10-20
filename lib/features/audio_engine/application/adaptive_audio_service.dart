import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import '../../flow_runner/application/cadence_filter.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../settings/domain/user_settings_model.dart';
import '../data/soundscape_catalog.dart';
import '../domain/audio_stem_targets.dart';
import 'audio_session_manager.dart';

/// 音频后端接口抽象，解耦 SoLoud C++ 引擎与离线程序化合成器
abstract class AudioBackend {
  Future<void> init();
  Future<void> startStems({required SoundscapeTheme theme});
  Future<void> pauseStems();
  Future<void> resumeStems();
  Future<void> stopStems();
  Future<void> applyTargets(AudioStemTargets targets);
  Future<void> triggerSparkle();
  Future<void> dispose();
  bool get isFallback;
}

/// 4 轨程序化合成器状态快照 (离线与无素材 Fallback)
class SynthesizerState {
  final double ambienceCutoffHz;
  final double ambienceGain;
  final double padGain;
  final double padReverbWet;
  final double pulseGain;
  final double pulsePlaybackRate;
  final double currentPulseBpm;
  final int totalPulseBeats;
  final int sparkleChimeCount;
  final String activeChord;

  const SynthesizerState({
    required this.ambienceCutoffHz,
    required this.ambienceGain,
    required this.padGain,
    required this.padReverbWet,
    required this.pulseGain,
    required this.pulsePlaybackRate,
    required this.currentPulseBpm,
    required this.totalPulseBeats,
    required this.sparkleChimeCount,
    required this.activeChord,
  });

  factory SynthesizerState.initial() {
    return const SynthesizerState(
      ambienceCutoffHz: 420.0,
      ambienceGain: 0.72,
      padGain: 0.65,
      padReverbWet: 0.60,
      pulseGain: 0.0,
      pulsePlaybackRate: 1.0,
      currentPulseBpm: 72.5,
      totalPulseBeats: 0,
      sparkleChimeCount: 0,
      activeChord: 'F-maj9 (F2 - C3 - A3 - E4)',
    );
  }
}

/// 内置程序化音频合成器 (离线 Fallback 引擎)
/// 在无本地音频素材、模拟器或单元测试环境下，通过数学建模实时模拟 4 轨音频表现
class ProgrammaticSynthesizerBackend implements AudioBackend {
  SynthesizerState _state = SynthesizerState.initial();
  Timer? _pulseClockTimer;
  double _pulseAccumulatorSec = 0.0;
  int _beatCounter = 0;
  int _sparkleCounter = 0;
  bool _isRunning = false;
  AudioStemTargets _lastTargets = AudioStemTargets.idle();

  // 五声音阶风铃对应频率 (Hz): C5, E5, G5, B5, D6
  static const List<double> pentatonicFrequencies = [
    523.25, // C5
    659.25, // E5
    783.99, // G5
    987.77, // B5
    1174.66, // D6
  ];

  SynthesizerState get state => _state;
  final ValueNotifier<SynthesizerState> stateNotifier =
      ValueNotifier<SynthesizerState>(SynthesizerState.initial());

  @override
  bool get isFallback => true;

  @override
  Future<void> init() async {
    // 程序化合成器无需硬件初始化，直接就绪
    debugPrint('✨ [ProgrammaticSynth] Built-in audio synthesizer ready.');
  }

  @override
  Future<void> startStems({required SoundscapeTheme theme}) async {
    _isRunning = true;
    _startPulseClock();
    _updateSynthState();
    debugPrint('🌲 [ProgrammaticSynth] Started 4 stems for theme: ${theme.title}');
  }

  @override
  Future<void> pauseStems() async {
    _isRunning = false;
    _pulseClockTimer?.cancel();
  }

  @override
  Future<void> resumeStems() async {
    _isRunning = true;
    _startPulseClock();
  }

  @override
  Future<void> stopStems() async {
    _isRunning = false;
    _pulseClockTimer?.cancel();
    _state = SynthesizerState.initial();
    stateNotifier.value = _state;
  }

  @override
  Future<void> applyTargets(AudioStemTargets targets) async {
    _lastTargets = targets;
    if (targets.triggerSparkle) {
      await triggerSparkle();
    }
    _updateSynthState();
  }

  @override
  Future<void> triggerSparkle() async {
    _sparkleCounter++;
    _updateSynthState();
    debugPrint(
      '✨ [ProgrammaticSynth] Sparkle chime triggered! '
      'Pentatonic burst (${pentatonicFrequencies.join(', ')} Hz)',
    );
  }

  @override
  Future<void> dispose() async {
    _pulseClockTimer?.cancel();
    stateNotifier.dispose();
  }

  void _startPulseClock() {
    _pulseClockTimer?.cancel();
    const intervalMs = 20; // 50Hz 高精时钟轮询节拍点
    _pulseClockTimer =
        Timer.periodic(const Duration(milliseconds: intervalMs), (_) {
      if (!_isRunning) return;

      final currentBpm = 72.5 * _lastTargets.pulsePlaybackRate;
      final secondsPerBeat = 60.0 / currentBpm;

      _pulseAccumulatorSec += intervalMs / 1000.0;
      if (_pulseAccumulatorSec >= secondsPerBeat) {
        _pulseAccumulatorSec -= secondsPerBeat;
        _beatCounter++;
        _updateSynthState();
      }
    });
  }

  void _updateSynthState() {
    final currentBpm = 72.5 * _lastTargets.pulsePlaybackRate;
    _state = SynthesizerState(
      ambienceCutoffHz: _lastTargets.ambienceCutoffHz,
      ambienceGain: _lastTargets.ambienceGain,
      padGain: _lastTargets.padGain,
      padReverbWet: _lastTargets.padReverbWet,
      pulseGain: _lastTargets.pulseGain,
      pulsePlaybackRate: _lastTargets.pulsePlaybackRate,
      currentPulseBpm: currentBpm,
      totalPulseBeats: _beatCounter,
      sparkleChimeCount: _sparkleCounter,
      activeChord: _lastTargets.padReverbWet > 0.70
          ? 'F-maj9 (Calm Reverb Wet)'
          : 'F-maj9 (F2 - C3 - A3 - E4)',
    );
    stateNotifier.value = _state;
  }
}

/// 基于 flutter_soloud (C++ SoLoud 实时 DSP 引擎) 的生产级音频后端
class SoLoudAudioBackend implements AudioBackend {
  final SoLoud _soLoud = SoLoud.instance;
  bool _initialized = false;
  bool _active = false;

  bool get isActive => _active;

  // 4 轨音频播放句柄
  SoundHandle? _ambienceHandle;
  SoundHandle? _padHandle;
  SoundHandle? _pulseHandle;

  // 音频源
  AudioSource? _ambienceSource;
  AudioSource? _padSource;
  AudioSource? _pulseSource;
  AudioSource? _sparkleSource;

  // 离线备选程序化后端
  final ProgrammaticSynthesizerBackend _fallbackBackend =
      ProgrammaticSynthesizerBackend();
  bool _useFallback = false;

  // Epsilon 差值过滤缓存 (降低 20Hz 下冗余 FFI 桥接调用)
  double _lastAmbienceGain = -1.0;
  double _lastAmbienceCutoffHz = -1.0;
  double _lastPadGain = -1.0;
  double _lastPulseGain = -1.0;
  double _lastPulseRate = -1.0;

  @override
  bool get isFallback => _useFallback;

  ProgrammaticSynthesizerBackend get fallbackBackend => _fallbackBackend;

  @override
  Future<void> init() async {
    try {
      if (!_soLoud.isInitialized) {
        await _soLoud.init();
      }
      _initialized = true;
      debugPrint('🎵 SoLoud C++ DSP Engine initialized successfully.');
    } catch (e) {
      debugPrint('⚠️ SoLoud init exception: $e. Using programmatic fallback backend.');
      _useFallback = true;
      await _fallbackBackend.init();
    }
  }

  @override
  Future<void> startStems({required SoundscapeTheme theme}) async {
    if (_useFallback || !_initialized) {
      _useFallback = true;
      await _fallbackBackend.startStems(theme: theme);
      return;
    }

    try {
      _active = true;

      // 1. 加载 4 轨真实高品质声学素材
      _ambienceSource = await _loadStem(theme.ambienceStem.assetPath);
      _padSource = await _loadStem(theme.padStem.assetPath);
      _pulseSource = await _loadStem(theme.pulseStem.assetPath);
      _sparkleSource = await _loadStem(theme.sparklesStem.assetPath);

      // 若所有轨道加载均失败，安全平滑降级至程序化备用合成器
      if (_ambienceSource == null && _padSource == null && _pulseSource == null) {
        debugPrint('⚠️ Audio assets missing or unreadable, safely falling back to procedural synth.');
        _useFallback = true;
        await _fallbackBackend.startStems(theme: theme);
        return;
      }

      if (_ambienceSource != null) {
        _ambienceHandle = await _soLoud.play(_ambienceSource!, looping: true);
        // 激活 Biquad Resonant 低通滤波器
        if (!_soLoud.filters.biquadResonantFilter.isActive) {
          _soLoud.filters.biquadResonantFilter.activate();
          _soLoud.filters.biquadResonantFilter.type.value = 0.0; // LOWPASS
          _soLoud.filters.biquadResonantFilter.frequency.value = 420.0;
        }
      }

      if (_padSource != null) {
        _padHandle = await _soLoud.play(_padSource!, looping: true);
      }

      if (_pulseSource != null) {
        _pulseHandle = await _soLoud.play(_pulseSource!, volume: 0.0, looping: true);
        if (_pulseHandle != null) {
          _soLoud.setVolume(_pulseHandle!, 0.0);
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error launching SoLoud stems ($e), falling back to procedural synth.');
      _useFallback = true;
      await _fallbackBackend.startStems(theme: theme);
    }
  }

  Future<AudioSource?> _loadStem(String assetPath) async {
    try {
      return await _soLoud.loadAsset(assetPath);
    } catch (e) {
      debugPrint('Asset load failed for $assetPath: $e');
      return null;
    }
  }

  @override
  Future<void> pauseStems() async {
    if (_useFallback || !_initialized) {
      await _fallbackBackend.pauseStems();
      return;
    }
    if (_ambienceHandle != null) _soLoud.pauseSwitch(_ambienceHandle!);
    if (_padHandle != null) _soLoud.pauseSwitch(_padHandle!);
    if (_pulseHandle != null) _soLoud.pauseSwitch(_pulseHandle!);
  }

  @override
  Future<void> resumeStems() async {
    if (_useFallback || !_initialized) {
      await _fallbackBackend.resumeStems();
      return;
    }
    if (_ambienceHandle != null) _soLoud.pauseSwitch(_ambienceHandle!);
    if (_padHandle != null) _soLoud.pauseSwitch(_padHandle!);
    if (_pulseHandle != null) _soLoud.pauseSwitch(_pulseHandle!);
  }

  @override
  Future<void> stopStems() async {
    if (_useFallback || !_initialized) {
      await _fallbackBackend.stopStems();
      return;
    }
    _active = false;
    _lastAmbienceGain = -1.0;
    _lastAmbienceCutoffHz = -1.0;
    _lastPadGain = -1.0;
    _lastPulseGain = -1.0;
    _lastPulseRate = -1.0;
    if (_ambienceHandle != null) {
      await _soLoud.stop(_ambienceHandle!);
      _ambienceHandle = null;
    }
    if (_padHandle != null) {
      await _soLoud.stop(_padHandle!);
      _padHandle = null;
    }
    if (_pulseHandle != null) {
      await _soLoud.stop(_pulseHandle!);
      _pulseHandle = null;
    }
  }

  @override
  Future<void> applyTargets(AudioStemTargets targets) async {
    if (_useFallback || !_initialized) {
      await _fallbackBackend.applyTargets(targets);
      return;
    }

    try {
      // 1. 轨道 1: Ambience 增益与低通截止频率 (420Hz ~ 16kHz) 带 Epsilon 门限过滤
      if (_ambienceHandle != null && _soLoud.getIsValidVoiceHandle(_ambienceHandle!)) {
        if ((targets.ambienceGain - _lastAmbienceGain).abs() >= 0.005) {
          _soLoud.setVolume(_ambienceHandle!, targets.ambienceGain);
          _lastAmbienceGain = targets.ambienceGain;
        }
      }
      if (_soLoud.filters.biquadResonantFilter.isActive) {
        final targetCutoff = targets.ambienceCutoffHz.clamp(10.0, 16000.0);
        if ((targetCutoff - _lastAmbienceCutoffHz).abs() >= 5.0) {
          _soLoud.filters.biquadResonantFilter.frequency.value = targetCutoff;
          _lastAmbienceCutoffHz = targetCutoff;
        }
      }

      // 2. 轨道 2: Pad 增益
      if (_padHandle != null && _soLoud.getIsValidVoiceHandle(_padHandle!)) {
        if ((targets.padGain - _lastPadGain).abs() >= 0.005) {
          _soLoud.setVolume(_padHandle!, targets.padGain);
          _lastPadGain = targets.padGain;
        }
      }

      // 3. 轨道 3: Pulse 增益与半倍频变速
      if (_pulseHandle != null && _soLoud.getIsValidVoiceHandle(_pulseHandle!)) {
        if ((targets.pulseGain - _lastPulseGain).abs() >= 0.005) {
          _soLoud.setVolume(_pulseHandle!, targets.pulseGain);
          _lastPulseGain = targets.pulseGain;
        }
        if ((targets.pulsePlaybackRate - _lastPulseRate).abs() >= 0.01) {
          _soLoud.setRelativePlaySpeed(_pulseHandle!, targets.pulsePlaybackRate);
          _lastPulseRate = targets.pulsePlaybackRate;
        }
      }

      // 4. 轨道 4: 触发点缀
      if (targets.triggerSparkle) {
        await triggerSparkle();
      }
    } catch (e) {
      debugPrint('Error applying SoLoud audio targets: $e');
    }
  }

  @override
  Future<void> triggerSparkle() async {
    if (_useFallback || !_initialized) {
      await _fallbackBackend.triggerSparkle();
      return;
    }

    try {
      if (_sparkleSource != null) {
        await _soLoud.play(_sparkleSource!, volume: 0.85);
      }
    } catch (e) {
      debugPrint('Trigger sparkle sound error: $e');
    }
  }

  @override
  Future<void> dispose() async {
    await stopStems();
    await _fallbackBackend.dispose();
  }
}

/// 跑步音频会话状态
class AudioPlaybackState {
  final bool isPlaying;
  final bool isPaused;
  final bool isFallbackMode;
  final SoundscapeTheme theme;
  final CadenceFilterResult cadenceResult;
  final double elapsedSeconds;
  final bool isPlayingHighlightSnippet;
  final double highlightSnippetRemainingSeconds;
  final bool isPreviewingTheme;
  final String? previewThemeId;

  const AudioPlaybackState({
    required this.isPlaying,
    required this.isPaused,
    required this.isFallbackMode,
    required this.theme,
    required this.cadenceResult,
    required this.elapsedSeconds,
    this.isPlayingHighlightSnippet = false,
    this.highlightSnippetRemainingSeconds = 0.0,
    this.isPreviewingTheme = false,
    this.previewThemeId,
  });

  factory AudioPlaybackState.initial() {
    return AudioPlaybackState(
      isPlaying: false,
      isPaused: false,
      isFallbackMode: true,
      theme: SoundscapeTheme.mossMist,
      cadenceResult: CadenceFilterResult.initial(),
      elapsedSeconds: 0.0,
      isPlayingHighlightSnippet: false,
      highlightSnippetRemainingSeconds: 0.0,
      isPreviewingTheme: false,
      previewThemeId: null,
    );
  }

  AudioPlaybackState copyWith({
    bool? isPlaying,
    bool? isPaused,
    bool? isFallbackMode,
    SoundscapeTheme? theme,
    CadenceFilterResult? cadenceResult,
    double? elapsedSeconds,
    bool? isPlayingHighlightSnippet,
    double? highlightSnippetRemainingSeconds,
    bool? isPreviewingTheme,
    String? previewThemeId,
  }) {
    return AudioPlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      isPaused: isPaused ?? this.isPaused,
      isFallbackMode: isFallbackMode ?? this.isFallbackMode,
      theme: theme ?? this.theme,
      cadenceResult: cadenceResult ?? this.cadenceResult,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      isPlayingHighlightSnippet:
          isPlayingHighlightSnippet ?? this.isPlayingHighlightSnippet,
      highlightSnippetRemainingSeconds: highlightSnippetRemainingSeconds ??
          this.highlightSnippetRemainingSeconds,
      isPreviewingTheme: isPreviewingTheme ?? this.isPreviewingTheme,
      previewThemeId: previewThemeId ?? this.previewThemeId,
    );
  }
}

/// 4 轨自适应实时音频服务 (AdaptiveAudioService)
/// 负责协调步频防抖滤波、4 轨混音参数计算与多轨 DSP 引擎控制
class AdaptiveAudioService extends ChangeNotifier {
  final AudioBackend _audioBackend;
  final CadenceFilter _filter;
  final AudioSessionManager? _sessionManager;
  SoundscapeTheme _theme;
  Timer? _tickerTimer;
  Timer? _snippetTimer;
  Timer? _duckingTimer;

  bool _isPlaying = false;
  bool _isPaused = false;
  bool _isPlayingHighlightSnippet = false;
  double _snippetRemainingSeconds = 15.0;
  double _snippetDurationSeconds = 15.0;
  bool _isPreviewingTheme = false;
  SoundscapeTheme? _previewTheme;

  double _duckingFactor = 1.0;
  double _lastRawSpm = 0.0;
  int? _lastHeartRate;
  CadenceFilterResult _latestResult = CadenceFilterResult.initial();

  AdaptiveAudioService({
    AudioBackend? audioBackend,
    CadenceFilter? cadenceFilter,
    AudioSessionManager? audioSessionManager,
    SoundscapeTheme? initialTheme,
  })  : _audioBackend = audioBackend ?? SoLoudAudioBackend(),
        _filter = cadenceFilter ?? CadenceFilter(),
        _sessionManager = audioSessionManager,
        _theme = initialTheme ?? SoundscapeTheme.mossMist {
    _sessionManager?.addDuckingListener(_onDuckingChanged);
    _sessionManager?.addInterruptionEndedListener(_onInterruptionEnded);
  }

  void _onDuckingChanged(double factor) {
    setDuckingFactor(factor);
  }

  void _onInterruptionEnded() {
    if (_isPlaying && _isPaused) {
      resumeSession();
    }
  }

  // Getters
  bool get isPlaying => _isPlaying;
  bool get isPaused => _isPaused;
  bool get isFallbackMode => _audioBackend.isFallback;
  double get duckingFactor => _duckingFactor;
  AudioSessionManager? get sessionManager => _sessionManager;
  bool get isPlayingHighlightSnippet => _isPlayingHighlightSnippet;
  double get highlightSnippetRemainingSeconds => _snippetRemainingSeconds;
  double get highlightSnippetProgress => _snippetDurationSeconds > 0
      ? (1.0 - (_snippetRemainingSeconds / _snippetDurationSeconds)).clamp(0.0, 1.0)
      : 0.0;
  bool get isPreviewingTheme => _isPreviewingTheme;
  String? get previewThemeId => _previewTheme?.id;

  SoundscapeTheme get currentTheme => _theme;
  CadenceFilter get filter => _filter;
  CadenceFilterResult get latestResult => _latestResult;
  AudioStemTargets get currentTargets => _latestResult.targets;
  AudioBackend get backend => _audioBackend;

  AudioPlaybackState get playbackState => AudioPlaybackState(
        isPlaying: _isPlaying,
        isPaused: _isPaused,
        isFallbackMode: _audioBackend.isFallback,
        theme: _theme,
        cadenceResult: _latestResult,
        elapsedSeconds: _filter.elapsedSeconds,
        isPlayingHighlightSnippet: _isPlayingHighlightSnippet,
        highlightSnippetRemainingSeconds: _snippetRemainingSeconds,
        isPreviewingTheme: _isPreviewingTheme,
        previewThemeId: _previewTheme?.id,
      );

  /// 初始化音频服务底层引擎
  Future<void> init() async {
    await _audioBackend.init();
    notifyListeners();
  }

  /// 启动自适应慢跑声学伴跑会话
  Future<void> startSession({
    SoundscapeTheme? theme,
    MoodPreset? mood,
  }) async {
    if (theme != null) _theme = theme;
    if (mood != null) _filter.setMoodPreset(mood);

    _filter.reset();
    await _sessionManager?.setActive(true);
    await _audioBackend.startStems(theme: _theme);
    if (_isDisposed) return;
    _isPlaying = true;
    _isPaused = false;

    // 启动 20Hz 内部高频防抖驱动循环 (每 50ms 一帧)
    _startTicker();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 暂停音频会话
  Future<void> pauseSession() async {
    if (!_isPlaying || _isPaused) return;
    _isPaused = true;
    _tickerTimer?.cancel();
    await _audioBackend.pauseStems();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 恢复音频会话
  Future<void> resumeSession() async {
    if (!_isPlaying || !_isPaused) return;
    _isPaused = false;
    await _audioBackend.resumeStems();
    if (_isDisposed) return;
    _startTicker();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 停止音频会话
  Future<void> stopSession() async {
    _isPlaying = false;
    _isPaused = false;
    _tickerTimer?.cancel();
    _tickerTimer = null;
    await _audioBackend.stopStems();
    await _sessionManager?.setActive(false);
    _filter.reset();
    _latestResult = CadenceFilterResult.initial();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 注入实时硬件计步脉冲或测试步频 (SPM)
  void feedCadence(
    double rawSpm, {
    double dtSeconds = 0.05,
    int? heartRateBpm,
  }) {
    _lastRawSpm = rawSpm;
    _lastHeartRate = heartRateBpm;

    if (rawSpm > 0) {
      _filter.registerStepPulse();
    }

    _processCadenceTick(dtSeconds: dtSeconds);
  }

  /// 切换音景主题
  Future<void> setSoundscapeTheme(SoundscapeTheme theme) async {
    if (_theme.id == theme.id) return;
    _theme = theme;
    if (_isPlaying) {
      await _audioBackend.stopStems();
      await _audioBackend.startStems(theme: _theme);
    }
    notifyListeners();
  }

  /// 调整自然白噪 / 律动节拍混音偏好 balance (-1.0 ~ +1.0)
  void adjustMixBalance(double delta) {
    _filter.adjustMixBalance(delta);
    _processCadenceTick();
  }

  /// 设置自然白噪 / 律动节拍混音偏好 balance (-1.0 ~ +1.0)
  void setMixBalance(double balance) {
    _filter.setMixBalance(balance);
    _processCadenceTick();
  }

  /// 切换情绪胶囊初衷预设
  void setMoodPreset(MoodPreset mood) {
    _filter.setMoodPreset(mood);
    _processCadenceTick();
  }

  /// 手动或业务逻辑触发五声音阶风铃点缀
  Future<void> triggerSparkle() async {
    await _audioBackend.triggerSparkle();
  }

  /// 触发里程碑与契约封印风铃泛音
  Future<void> triggerMilestoneChime() async {
    await triggerSparkle();
  }

  /// 同步用户偏好设定至步频滤波与音频参数
  void syncWithUserSettings(UserSettingsModel settings) {
    _filter.configuredEnterSpm = settings.effectiveEnterSpm;
    _filter.stillGraceSeconds = settings.slowDownGraceSeconds.toDouble();
    _filter.milestoneIntervalMinutes = settings.milestoneChimeMinutes;
    _filter.mixWithExternalAudio = settings.mixWithExternalAudio;
    _filter.calmHeartRateThreshold = settings.calmHeartRateThreshold;
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  bool _isDisposed = false;

  void _startTicker() {
    _tickerTimer?.cancel();
    // 20Hz 实时 DSP 刷新时基 (50ms)
    _tickerTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_isDisposed || !_isPlaying || _isPaused) return;
      _processCadenceTick(dtSeconds: 0.05);
    });
  }

  /// 平滑设置音量闪避系数 (0.0 ~ 1.0)
  void setDuckingFactor(
    double targetFactor, {
    Duration duration = const Duration(milliseconds: 200),
  }) {
    _duckingTimer?.cancel();
    final clampedTarget = targetFactor.clamp(0.0, 1.0);
    if (duration == Duration.zero) {
      _duckingFactor = clampedTarget;
      _processCadenceTick();
      return;
    }

    const steps = 8;
    final stepDuration = Duration(milliseconds: duration.inMilliseconds ~/ steps);
    final initialFactor = _duckingFactor;
    int currentStep = 0;

    _duckingTimer = Timer.periodic(stepDuration, (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }
      currentStep++;
      final t = (currentStep / steps).clamp(0.0, 1.0);
      _duckingFactor = initialFactor + (clampedTarget - initialFactor) * t;
      _processCadenceTick();

      if (currentStep >= steps) {
        _duckingFactor = clampedTarget;
        timer.cancel();
        _duckingTimer = null;
        _processCadenceTick();
      }
    });
  }

  void _processCadenceTick({double dtSeconds = 0.05}) {
    if (_isDisposed) return;
    _latestResult = _filter.update(
      rawSpm: _lastRawSpm,
      dtSeconds: dtSeconds,
      heartRateBpm: _lastHeartRate,
    );

    final rawTargets = _latestResult.targets;
    final finalTargets = _duckingFactor < 0.999
        ? rawTargets.copyWith(
            ambienceGain: rawTargets.ambienceGain * _duckingFactor,
            padGain: rawTargets.padGain * _duckingFactor,
            pulseGain: rawTargets.pulseGain * _duckingFactor,
          )
        : rawTargets;

    _audioBackend.applyTargets(finalTargets);
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 播放 15 秒专属四轨高光混音切片
  Future<void> playHighlightSnippet({
    required SoundscapeTheme theme,
    required double resonanceSpm,
    Duration duration = const Duration(seconds: 15),
  }) async {
    // 1. 若当前正在运行伴跑会话或试听，先停止
    if (_isPlaying) {
      await stopSession();
    }
    if (_isPreviewingTheme) {
      await stopPreview();
    }
    _snippetTimer?.cancel();

    _isPlayingHighlightSnippet = true;
    _snippetDurationSeconds = duration.inMilliseconds / 1000.0;
    _snippetRemainingSeconds = _snippetDurationSeconds;
    _theme = theme;

    // 2. 启动对应主题声学轨道
    await _audioBackend.startStems(theme: theme);
    if (_isDisposed) return;

    // 3. 初始四轨高光参数设定
    final initialPulseRate = ((resonanceSpm / 2.0) / 72.5).clamp(0.5, 2.0);
    const targetAmbienceGain = 0.72;
    const targetPadGain = 0.65;
    const targetPulseGain = 0.70;

    await _audioBackend.applyTargets(AudioStemTargets(
      ambienceGain: targetAmbienceGain,
      ambienceCutoffHz: 12000.0,
      padGain: targetPadGain,
      padReverbWet: 0.55,
      pulseGain: targetPulseGain,
      pulsePlaybackRate: initialPulseRate,
      triggerSparkle: true,
    ));

    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }

    // 4. 高精度倒计时定时器 (每 100ms 刷新)
    const tickIntervalMs = 100;
    const stepSec = tickIntervalMs / 1000.0;
    const fadeOutDurationSec = 1.5;

    _snippetTimer = Timer.periodic(
      const Duration(milliseconds: tickIntervalMs),
      (timer) async {
        if (_isDisposed || !_isPlayingHighlightSnippet) {
          timer.cancel();
          return;
        }

        _snippetRemainingSeconds =
            (_snippetRemainingSeconds - stepSec).clamp(0.0, _snippetDurationSeconds);

        if (_snippetRemainingSeconds <= 0.0) {
          timer.cancel();
          await stopHighlightSnippet();
          return;
        }

        // 倒数 1.5 秒内对数平滑淡出
        if (_snippetRemainingSeconds <= fadeOutDurationSec) {
          final progress = _snippetRemainingSeconds / fadeOutDurationSec;
          final fadeFactor = math.pow(progress, 1.5).toDouble();

          await _audioBackend.applyTargets(AudioStemTargets(
            ambienceGain: targetAmbienceGain * fadeFactor,
            ambienceCutoffHz: (12000.0 * fadeFactor).clamp(420.0, 16000.0),
            padGain: targetPadGain * fadeFactor,
            padReverbWet: 0.55,
            pulseGain: targetPulseGain * fadeFactor,
            pulsePlaybackRate: initialPulseRate,
            triggerSparkle: false,
          ));
        }

        if (!_isDisposed && hasListeners) {
          notifyListeners();
        }
      },
    );
  }

  /// 停止 15 秒高光混音切片播放
  Future<void> stopHighlightSnippet() async {
    _snippetTimer?.cancel();
    _snippetTimer = null;
    _isPlayingHighlightSnippet = false;
    _snippetRemainingSeconds = 0.0;
    await _audioBackend.stopStems();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 声音馆单轨主题快速独立试听
  Future<void> previewSoundscapeTheme(SoundscapeTheme theme) async {
    if (_isPlaying) {
      await stopSession();
    }
    if (_isPlayingHighlightSnippet) {
      await stopHighlightSnippet();
    }
    if (_isPreviewingTheme && _previewTheme?.id == theme.id) {
      await stopPreview();
      return;
    }

    _isPreviewingTheme = true;
    _previewTheme = theme;
    _theme = theme;

    await _audioBackend.startStems(theme: theme);
    await _audioBackend.applyTargets(const AudioStemTargets(
      ambienceGain: 0.75,
      ambienceCutoffHz: 8000.0,
      padGain: 0.65,
      padReverbWet: 0.5,
      pulseGain: 0.0,
      pulsePlaybackRate: 1.0,
      triggerSparkle: false,
    ));

    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  /// 停止声音馆试听
  Future<void> stopPreview() async {
    _isPreviewingTheme = false;
    _previewTheme = null;
    await _audioBackend.stopStems();
    if (!_isDisposed && hasListeners) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _duckingTimer?.cancel();
    _duckingTimer = null;
    _sessionManager?.removeDuckingListener(_onDuckingChanged);
    _sessionManager?.removeInterruptionEndedListener(_onInterruptionEnded);
    _sessionManager?.setActive(false);
    _tickerTimer?.cancel();
    _tickerTimer = null;
    _snippetTimer?.cancel();
    _snippetTimer = null;
    _audioBackend.dispose();
    super.dispose();
  }
}

// ---------------- Riverpod 提供者定义 ----------------

/// 自适应音频服务单例 Provider
final adaptiveAudioServiceProvider = Provider<AdaptiveAudioService>((ref) {
  final sessionManager = ref.watch(audioSessionManagerProvider);
  final service = AdaptiveAudioService(audioSessionManager: sessionManager);
  service.init();
  service.syncWithUserSettings(ref.read(userSettingsProvider));
  ref.listen<UserSettingsModel>(userSettingsProvider, (_, next) {
    service.syncWithUserSettings(next);
  });
  ref.onDispose(() => service.dispose());
  return service;
});

/// 响应式音频播放与步频状态 StateNotifier
class AudioPlaybackNotifier extends StateNotifier<AudioPlaybackState> {
  final AdaptiveAudioService _service;

  AudioPlaybackNotifier(this._service) : super(_service.playbackState) {
    _service.addListener(_onServiceUpdate);
  }

  void _onServiceUpdate() {
    state = _service.playbackState;
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdate);
    super.dispose();
  }
}

/// 响应式音频播放与步频状态 Provider
final audioPlaybackNotifierProvider =
    StateNotifierProvider<AudioPlaybackNotifier, AudioPlaybackState>((ref) {
  final service = ref.watch(adaptiveAudioServiceProvider);
  return AudioPlaybackNotifier(service);
});

/// 当前实时滤波与 4 轨参数目标 Provider
final cadenceResultProvider = Provider<CadenceFilterResult>((ref) {
  final playbackState = ref.watch(audioPlaybackNotifierProvider);
  return playbackState.cadenceResult;
});
