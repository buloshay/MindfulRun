import 'package:flutter/material.dart';

/// 5 套时间/天气动态弥散色板与平滑插值系统
/// 严格依照 01_UI_UX_Wireframes_and_StateMachine.md 与 05_Flutter_Architecture_and_Antigravity_Roadmap.md 规范
class PaletteToken {
  final String id;
  final String name;
  final String englishName;
  final String timeRange;
  final Color baseColor;       // 主背景基调 (Base)
  final Color orbPrimary;      // 弥散光斑 A (Primary Orb)
  final Color orbSecondary;    // 弥散光斑 B (Secondary Mist)
  final Color accentText;      // 点缀与文字高光 (Accent / Text)
  final bool isDark;

  const PaletteToken({
    required this.id,
    required this.name,
    required this.englishName,
    required this.timeRange,
    required this.baseColor,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.accentText,
    required this.isDark,
  });

  /// 1. 破晓晨雾 (05:00 - 09:00)
  static const PaletteToken dawn = PaletteToken(
    id: 'dawn',
    name: '破晓晨雾',
    englishName: 'Dawn Mist',
    timeRange: '05:00 - 09:00',
    baseColor: Color(0xFFE8ECEB),    // 晨雾灰白
    orbPrimary: Color(0xFFA3B8B0),   // 鼠尾草绿
    orbSecondary: Color(0xFFC9D6D3), // 露水微青
    accentText: Color(0xFF2C3A35),   // 深林墨绿
    isDark: false,
  );

  /// 2. 日间漫步 (09:00 - 16:30)
  static const PaletteToken day = PaletteToken(
    id: 'day',
    name: '日间漫步',
    englishName: 'Daylight Stroll',
    timeRange: '09:00 - 16:30',
    baseColor: Color(0xFFF2EFE9),    // 暖亚麻色
    orbPrimary: Color(0xFFC8D5B9),   // 苔原浅绿
    orbSecondary: Color(0xFFDFD3C3), // 燕麦暖沙
    accentText: Color(0xFF3A3832),   // 岩石暖灰
    isDark: false,
  );

  /// 3. 日落晚霞 (16:30 - 19:30)
  static const PaletteToken sunset = PaletteToken(
    id: 'sunset',
    name: '日落晚霞',
    englishName: 'Sunset Glow',
    timeRange: '16:30 - 19:30',
    baseColor: Color(0xFF2D2638),    // 暮色紫灰
    orbPrimary: Color(0xFFE07A5F),   // 晚霞赤陶
    orbSecondary: Color(0xFFF2CC8F), // 落日暖金
    accentText: Color(0xFFFAF6F0),   // 云朵柔白
    isDark: true,
  );

  /// 4. 静谧深宵 (19:30 - 05:00)
  static const PaletteToken night = PaletteToken(
    id: 'night',
    name: '静谧深宵',
    englishName: 'Midnight Calm',
    timeRange: '19:30 - 05:00',
    baseColor: Color(0xFF141B29),    // 静谧深海蓝
    orbPrimary: Color(0xFF2B3E5E),   // 午夜靛青
    orbSecondary: Color(0xFF415A77), // 星尘灰蓝
    accentText: Color(0xFFE0E6ED),   // 月光银白
    isDark: true,
  );

  /// 5. 听雨青灰 (Weather Override - 雨天特调)
  static const PaletteToken rain = PaletteToken(
    id: 'rain',
    name: '听雨青灰',
    englishName: 'Rainy Mist',
    timeRange: '雨天特调',
    baseColor: Color(0xFF1F292E),    // 听雨青灰
    orbPrimary: Color(0xFF4A6B7C),   // 雨幕灰蓝
    orbSecondary: Color(0xFF6B8E9B), // 潮湿苔青
    accentText: Color(0xFFDCE5E7),   // 雾白
    isDark: true,
  );

  static const List<PaletteToken> all = [
    dawn,
    day,
    sunset,
    night,
    rain,
  ];

  static PaletteToken findById(String id) {
    return all.firstWhere((p) => p.id == id, orElse: () => sunset);
  }

  /// 根据真实当前时间与天气自动推断色板
  static PaletteToken resolveByTime({
    DateTime? time,
    bool isRaining = false,
  }) {
    if (isRaining) return rain;

    final now = time ?? DateTime.now();
    final double hours = now.hour + now.minute / 60.0;

    if (hours >= 5.0 && hours < 9.0) {
      return dawn;
    } else if (hours >= 9.0 && hours < 16.5) {
      return day;
    } else if (hours >= 16.5 && hours < 19.5) {
      return sunset;
    } else {
      return night;
    }
  }

  /// 两个色板之间的平滑插值器（用于背景与光斑平滑流转）
  static PaletteToken lerp(PaletteToken a, PaletteToken b, double t) {
    final clampedT = t.clamp(0.0, 1.0);
    return PaletteToken(
      id: clampedT < 0.5 ? a.id : b.id,
      name: clampedT < 0.5 ? a.name : b.name,
      englishName: clampedT < 0.5 ? a.englishName : b.englishName,
      timeRange: clampedT < 0.5 ? a.timeRange : b.timeRange,
      baseColor: Color.lerp(a.baseColor, b.baseColor, clampedT) ?? a.baseColor,
      orbPrimary: Color.lerp(a.orbPrimary, b.orbPrimary, clampedT) ?? a.orbPrimary,
      orbSecondary: Color.lerp(a.orbSecondary, b.orbSecondary, clampedT) ?? a.orbSecondary,
      accentText: Color.lerp(a.accentText, b.accentText, clampedT) ?? a.accentText,
      isDark: clampedT < 0.5 ? a.isDark : b.isDark,
    );
  }
}
