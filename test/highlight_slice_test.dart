import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/application/adaptive_audio_service.dart';
import 'package:mindful_run/features/audio_engine/data/soundscape_catalog.dart';
import 'package:mindful_run/features/flow_runner/application/cadence_filter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('15秒专属高光混音切片与声音试听测试 (Highlight Slice & Theme Preview)', () {
    late ProgrammaticSynthesizerBackend backend;
    late AdaptiveAudioService service;

    setUp(() async {
      backend = ProgrammaticSynthesizerBackend();
      service = AdaptiveAudioService(
        audioBackend: backend,
        cadenceFilter: CadenceFilter(),
      );
      await service.init();
    });

    tearDown(() {
      service.dispose();
    });

    test('启动 15 秒高光切片：状态设置、步频参数注入与提前停止', () async {
      expect(service.isPlayingHighlightSnippet, isFalse);
      expect(service.highlightSnippetRemainingSeconds, 15.0);

      // 启动 15 秒切片，共振步频 145 SPM
      await service.playHighlightSnippet(
        theme: SoundscapeTheme.mossMist,
        resonanceSpm: 145.0,
        duration: const Duration(seconds: 15),
      );

      expect(service.isPlayingHighlightSnippet, isTrue);
      expect(service.currentTheme.id, SoundscapeTheme.mossMist.id);
      expect(backend.state.pulseGain, 0.70);
      expect(backend.state.currentPulseBpm, closeTo(72.5, 0.1));

      // 手动停止
      await service.stopHighlightSnippet();
      expect(service.isPlayingHighlightSnippet, isFalse);
      expect(service.highlightSnippetRemainingSeconds, 0.0);
    });

    test('短时长高光切片自动倒计时与自然结束', () async {
      // 启动 300ms 短时长切片
      await service.playHighlightSnippet(
        theme: SoundscapeTheme.goldenDune,
        resonanceSpm: 150.0,
        duration: const Duration(milliseconds: 300),
      );

      expect(service.isPlayingHighlightSnippet, isTrue);

      // 等待 450ms 让其自动倒计时归零结束
      await Future.delayed(const Duration(milliseconds: 450));

      expect(service.isPlayingHighlightSnippet, isFalse);
      expect(service.highlightSnippetRemainingSeconds, 0.0);
    });

    test('声音馆主题快速独立试听与停止', () async {
      expect(service.isPreviewingTheme, isFalse);
      expect(service.previewThemeId, isNull);

      await service.previewSoundscapeTheme(SoundscapeTheme.abyssalCalm);
      expect(service.isPreviewingTheme, isTrue);
      expect(service.previewThemeId, 'abyssal_calm');
      expect(service.currentTheme.id, 'abyssal_calm');

      // 再次点击同主题或调用 stopPreview 均可停止
      await service.stopPreview();
      expect(service.isPreviewingTheme, isFalse);
      expect(service.previewThemeId, isNull);
    });
  });
}
