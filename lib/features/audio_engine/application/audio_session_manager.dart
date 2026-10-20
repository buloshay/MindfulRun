import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../settings/domain/user_settings_model.dart';

/// AudioSession 底层平台委托接口，解耦原生插件与单元测试/CI 环境
abstract class AudioSessionDelegate {
  Stream<void> get becomingNoisyEventStream;
  Stream<AudioInterruptionEvent> get interruptionEventStream;
  Future<void> configure(AudioSessionConfiguration configuration);
  Future<bool> setActive(bool active);
  Future<void> dispose();
}

/// 生产环境默认委托，封装 audio_session 原生平台通道
class DefaultAudioSessionDelegate implements AudioSessionDelegate {
  AudioSession? _session;

  Future<AudioSession?> _ensureSession() async {
    if (_session != null) return _session;
    try {
      _session = await AudioSession.instance;
      return _session;
    } catch (e) {
      debugPrint('⚠️ AudioSession.instance unavailable: $e');
      return null;
    }
  }

  @override
  Stream<void> get becomingNoisyEventStream async* {
    final session = await _ensureSession();
    if (session != null) {
      yield* session.becomingNoisyEventStream;
    }
  }

  @override
  Stream<AudioInterruptionEvent> get interruptionEventStream async* {
    final session = await _ensureSession();
    if (session != null) {
      yield* session.interruptionEventStream;
    }
  }

  @override
  Future<void> configure(AudioSessionConfiguration configuration) async {
    try {
      final session = await _ensureSession();
      await session?.configure(configuration);
    } catch (e) {
      debugPrint('⚠️ AudioSession.configure exception: $e');
    }
  }

  @override
  Future<bool> setActive(bool active) async {
    try {
      final session = await _ensureSession();
      if (session != null) {
        return await session.setActive(active);
      }
    } catch (e) {
      debugPrint('⚠️ AudioSession.setActive exception: $e');
    }
    return true;
  }

  @override
  Future<void> dispose() async {
    // Singleton session doesn't need disposal
  }
}

/// 原生音频会话管理器 (AudioSessionManager)
/// 负责后台音频保活、原生 AVAudioSession / Android AudioFocus 配置、
/// 播客混音共存 (mixWithOthers / duckOthers) 动态切换、
/// 耳机拔出 (becomingNoisy) 安全暂停以及电话/导航中断 (interruptions) 平滑淡出与恢复。
class AudioSessionManager {
  final AudioSessionDelegate _delegate;
  StreamSubscription<void>? _becomingNoisySub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;

  bool _isInitialized = false;
  bool _mixWithExternalAudio = false;
  bool _isActive = false;
  bool _isDucked = false;
  bool _wasPausedByInterruption = false;
  bool _isDisposed = false;

  // 监听器集合
  final List<VoidCallback> _safePauseListeners = [];
  final List<void Function(double duckingFactor)> _duckingListeners = [];
  final List<VoidCallback> _interruptionEndedListeners = [];
  final List<VoidCallback> _interruptionBeganListeners = [];

  AudioSessionManager({AudioSessionDelegate? delegate})
      : _delegate = delegate ?? DefaultAudioSessionDelegate();

  bool get isInitialized => _isInitialized;
  bool get mixWithExternalAudio => _mixWithExternalAudio;
  bool get isActive => _isActive;
  bool get isDucked => _isDucked;
  bool get wasPausedByInterruption => _wasPausedByInterruption;
  bool get isDisposed => _isDisposed;

  /// 根据 mixWithExternalAudio 构建原生 AudioSession 配置
  static AudioSessionConfiguration buildConfiguration({
    required bool mixWithExternalAudio,
  }) {
    return AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionCategoryOptions: mixWithExternalAudio
          ? (AVAudioSessionCategoryOptions.mixWithOthers |
              AVAudioSessionCategoryOptions.allowBluetooth |
              AVAudioSessionCategoryOptions.allowBluetoothA2dp |
              AVAudioSessionCategoryOptions.allowAirPlay)
          : (AVAudioSessionCategoryOptions.duckOthers |
              AVAudioSessionCategoryOptions.allowBluetooth |
              AVAudioSessionCategoryOptions.allowBluetoothA2dp |
              AVAudioSessionCategoryOptions.allowAirPlay),
      avAudioSessionMode: AVAudioSessionMode.defaultMode,
      androidAudioAttributes: const AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.media,
        flags: AndroidAudioFlags.none,
      ),
      androidAudioFocusGainType: mixWithExternalAudio
          ? AndroidAudioFocusGainType.gainTransientMayDuck
          : AndroidAudioFocusGainType.gain,
      androidWillPauseWhenDucked: false,
    );
  }

  /// 初始化音频会话
  Future<void> init({bool mixWithExternalAudio = false}) async {
    _mixWithExternalAudio = mixWithExternalAudio;
    final config = buildConfiguration(mixWithExternalAudio: _mixWithExternalAudio);
    await _delegate.configure(config);
    _listenToEvents();
    _isInitialized = true;
    debugPrint(
      '🎧 [AudioSessionManager] Initialized with mixWithExternalAudio: $_mixWithExternalAudio '
      '(options: ${mixWithExternalAudio ? "mixWithOthers" : "duckOthers"})',
    );
  }

  void _listenToEvents() {
    _becomingNoisySub?.cancel();
    _becomingNoisySub = _delegate.becomingNoisyEventStream.listen((_) {
      _handleBecomingNoisy();
    });

    _interruptionSub?.cancel();
    _interruptionSub = _delegate.interruptionEventStream.listen((event) {
      _handleInterruption(event);
    });
  }

  void _handleBecomingNoisy() {
    debugPrint('🎧 [AudioSession] Becoming noisy event (headphones unplugged). Triggering safe pause.');
    for (final listener in List<VoidCallback>.from(_safePauseListeners)) {
      listener();
    }
  }

  void _handleInterruption(AudioInterruptionEvent event) {
    debugPrint('🔔 [AudioSession] Interruption event: begin=${event.begin}, type=${event.type}');
    if (event.begin) {
      for (final listener in List<VoidCallback>.from(_interruptionBeganListeners)) {
        listener();
      }
      switch (event.type) {
        case AudioInterruptionType.duck:
          _isDucked = true;
          for (final listener in List<void Function(double)>.from(_duckingListeners)) {
            listener(0.25);
          }
          break;
        case AudioInterruptionType.pause:
        case AudioInterruptionType.unknown:
          _wasPausedByInterruption = true;
          // 先闪避降低音量，再通知暂停
          for (final listener in List<void Function(double)>.from(_duckingListeners)) {
            listener(0.1);
          }
          for (final listener in List<VoidCallback>.from(_safePauseListeners)) {
            listener();
          }
          break;
      }
    } else {
      // 中断结束
      if (_isDucked) {
        _isDucked = false;
        for (final listener in List<void Function(double)>.from(_duckingListeners)) {
          listener(1.0);
        }
      }
      if (_wasPausedByInterruption) {
        _wasPausedByInterruption = false;
        for (final listener in List<void Function(double)>.from(_duckingListeners)) {
          listener(1.0);
        }
        for (final listener in List<VoidCallback>.from(_interruptionEndedListeners)) {
          listener();
        }
      }
    }
  }

  /// 动态更新外部播客/音乐混音共存模式
  Future<void> updateMixWithExternalAudio(bool mixWithExternalAudio) async {
    if (_mixWithExternalAudio == mixWithExternalAudio) return;
    _mixWithExternalAudio = mixWithExternalAudio;
    final config = buildConfiguration(mixWithExternalAudio: _mixWithExternalAudio);
    await _delegate.configure(config);
    debugPrint(
      '🎧 [AudioSessionManager] Updated mixWithExternalAudio to: $_mixWithExternalAudio '
      '(options: ${mixWithExternalAudio ? "mixWithOthers" : "duckOthers"})',
    );
  }

  /// 激活或反激活音频会话
  Future<bool> setActive(bool active) async {
    _isActive = active;
    debugPrint('🎧 [AudioSessionManager] Setting active: $active');
    return await _delegate.setActive(active);
  }

  // 监听器注册与解绑
  void addSafePauseListener(VoidCallback listener) {
    _safePauseListeners.add(listener);
  }

  void removeSafePauseListener(VoidCallback listener) {
    _safePauseListeners.remove(listener);
  }

  void addDuckingListener(void Function(double duckingFactor) listener) {
    _duckingListeners.add(listener);
  }

  void removeDuckingListener(void Function(double duckingFactor) listener) {
    _duckingListeners.remove(listener);
  }

  void addInterruptionEndedListener(VoidCallback listener) {
    _interruptionEndedListeners.add(listener);
  }

  void removeInterruptionEndedListener(VoidCallback listener) {
    _interruptionEndedListeners.remove(listener);
  }

  void addInterruptionBeganListener(VoidCallback listener) {
    _interruptionBeganListeners.add(listener);
  }

  void removeInterruptionBeganListener(VoidCallback listener) {
    _interruptionBeganListeners.remove(listener);
  }

  Future<void> dispose() async {
    _isDisposed = true;
    _safePauseListeners.clear();
    _duckingListeners.clear();
    _interruptionEndedListeners.clear();
    _interruptionBeganListeners.clear();
    await _becomingNoisySub?.cancel();
    _becomingNoisySub = null;
    await _interruptionSub?.cancel();
    _interruptionSub = null;
    await _delegate.dispose();
  }
}

// ---------------- Riverpod Provider ----------------

/// AudioSessionManager 全局单例 Provider
final audioSessionManagerProvider = Provider<AudioSessionManager>((ref) {
  final manager = AudioSessionManager();
  final settings = ref.read(userSettingsProvider);
  manager.init(mixWithExternalAudio: settings.mixWithExternalAudio);

  ref.listen<UserSettingsModel>(userSettingsProvider, (previous, next) {
    if (previous?.mixWithExternalAudio != next.mixWithExternalAudio) {
      manager.updateMixWithExternalAudio(next.mixWithExternalAudio);
    }
  });

  ref.onDispose(() => manager.dispose());
  return manager;
});
