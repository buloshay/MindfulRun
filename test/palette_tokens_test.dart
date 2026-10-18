import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_run/core/theme/palette_tokens.dart';
import 'package:mindful_run/features/settings/domain/user_settings_model.dart';

void main() {
  group('PaletteToken 5套时间/天气色板验证', () {
    test('5套色板完整性与色值校验', () {
      expect(PaletteToken.all.length, 5);

      // 1. 破晓晨雾
      expect(PaletteToken.dawn.baseColor, const Color(0xFFE8ECEB));
      expect(PaletteToken.dawn.orbPrimary, const Color(0xFFA3B8B0));
      expect(PaletteToken.dawn.orbSecondary, const Color(0xFFC9D6D3));
      expect(PaletteToken.dawn.accentText, const Color(0xFF2C3A35));
      expect(PaletteToken.dawn.isDark, isFalse);

      // 2. 日间漫步
      expect(PaletteToken.day.baseColor, const Color(0xFFF2EFE9));
      expect(PaletteToken.day.orbPrimary, const Color(0xFFC8D5B9));
      expect(PaletteToken.day.orbSecondary, const Color(0xFFDFD3C3));
      expect(PaletteToken.day.accentText, const Color(0xFF3A3832));
      expect(PaletteToken.day.isDark, isFalse);

      // 3. 日落晚霞
      expect(PaletteToken.sunset.baseColor, const Color(0xFF2D2638));
      expect(PaletteToken.sunset.orbPrimary, const Color(0xFFE07A5F));
      expect(PaletteToken.sunset.orbSecondary, const Color(0xFFF2CC8F));
      expect(PaletteToken.sunset.accentText, const Color(0xFFFAF6F0));
      expect(PaletteToken.sunset.isDark, isTrue);

      // 4. 静谧深宵
      expect(PaletteToken.night.baseColor, const Color(0xFF141B29));
      expect(PaletteToken.night.orbPrimary, const Color(0xFF2B3E5E));
      expect(PaletteToken.night.orbSecondary, const Color(0xFF415A77));
      expect(PaletteToken.night.accentText, const Color(0xFFE0E6ED));
      expect(PaletteToken.night.isDark, isTrue);

      // 5. 听雨青灰
      expect(PaletteToken.rain.baseColor, const Color(0xFF1F292E));
      expect(PaletteToken.rain.orbPrimary, const Color(0xFF4A6B7C));
      expect(PaletteToken.rain.orbSecondary, const Color(0xFF6B8E9B));
      expect(PaletteToken.rain.accentText, const Color(0xFFDCE5E7));
      expect(PaletteToken.rain.isDark, isTrue);
    });

    test('时间与天气自动推断逻辑', () {
      // 06:30 -> 破晓晨雾
      final dawnTime = DateTime(2026, 10, 18, 6, 30);
      expect(PaletteToken.resolveByTime(time: dawnTime).id, 'dawn');

      // 12:00 -> 日间漫步
      final dayTime = DateTime(2026, 10, 18, 12, 0);
      expect(PaletteToken.resolveByTime(time: dayTime).id, 'day');

      // 18:00 -> 日落晚霞
      final sunsetTime = DateTime(2026, 10, 18, 18, 0);
      expect(PaletteToken.resolveByTime(time: sunsetTime).id, 'sunset');

      // 22:30 -> 静谧深宵
      final nightTime = DateTime(2026, 10, 18, 22, 30);
      expect(PaletteToken.resolveByTime(time: nightTime).id, 'night');

      // 雨天覆盖优先 -> 听雨青灰
      expect(PaletteToken.resolveByTime(time: dayTime, isRaining: true).id, 'rain');
    });

    test('色板平滑插值 (lerp)', () {
      final interpolated = PaletteToken.lerp(PaletteToken.sunset, PaletteToken.night, 0.5);
      expect(interpolated.baseColor, isNotNull);
      expect(interpolated.orbPrimary, isNotNull);
      expect(interpolated.orbSecondary, isNotNull);
      expect(interpolated.accentText, isNotNull);
    });

    test('UserSettingsModel 基础参数', () {
      const model = UserSettingsModel();
      expect(model.weeklyGoalCount, 3);
      expect(model.minValidDurationMinutes, 8);
      expect(model.effectiveEnterSpm, 130.0);
      expect(model.effectiveExitSpm, 112.0);
    });
  });
}
