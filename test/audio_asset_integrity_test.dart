import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/features/audio_engine/data/soundscape_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('音频素材完整性与打包配置测试 (Audio Asset Integrity)', () {
    test('全部 3 款音景主题共 12 轨音频文件均真实存在于本地且大小正常', () {
      for (final theme in SoundscapeTheme.allThemes) {
        final stems = [
          theme.ambienceStem,
          theme.padStem,
          theme.pulseStem,
          theme.sparklesStem,
        ];

        for (final stem in stems) {
          final file = File(stem.assetPath);
          expect(
            file.existsSync(),
            isTrue,
            reason: '缺少音频文件: ${stem.assetPath} (主题: ${theme.title}, 轨道: ${stem.name})',
          );
          final fileSize = file.lengthSync();
          expect(
            fileSize,
            greaterThan(10 * 1024), // 大于 10KB
            reason: '音频文件异常过小: ${stem.assetPath} ($fileSize 字节)',
          );
        }
      }
    });

    test('验证 pubspec.yaml 包含 assets/audio 各子目录', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('assets/audio/moss_mist/'), isTrue);
      expect(pubspec.contains('assets/audio/golden_dune/'), isTrue);
      expect(pubspec.contains('assets/audio/abyssal_calm/'), isTrue);
    });
  });
}
