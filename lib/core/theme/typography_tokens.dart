import 'package:flutter/material.dart';

/// 优雅排版与呼吸感字体规范 (Typography Tokens)
/// 严格依照 01_UI_UX_Wireframes_and_StateMachine.md 规范
class TypographyTokens {
  static const List<String> serifFontFallbacks = [
    'Songti SC',
    'STSong',
    'Source Han Serif SC',
    'Noto Serif SC',
    'Georgia',
    'serif',
  ];

  static const List<String> sansFontFallbacks = [
    'PingFang SC',
    'SF Pro Display',
    'Inter',
    'Helvetica Neue',
    'sans-serif',
  ];

  /// 顶部环境栏状态文字 (06:42 PM · 微风 19°C · 🎧 85%)
  static TextStyle ambientStatus(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.8,
      color: textColor.withOpacity(0.72),
    );
  }

  /// 动态情境问候主标题 (Serif 衬线体，呼吸感排版)
  static TextStyle greetingTitle(Color textColor) {
    return TextStyle(
      fontFamilyFallback: serifFontFallbacks,
      fontSize: 23,
      fontWeight: FontWeight.w400,
      height: 1.48,
      letterSpacing: 0.6,
      color: textColor,
    );
  }

  /// 音景副标题与演化阶段 (《 暮色森林 · 第 3 阶 》)
  static TextStyle soundscapeTitle(Color textColor) {
    return TextStyle(
      fontFamilyFallback: serifFontFallbacks,
      fontSize: 15.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.2,
      color: textColor.withOpacity(0.92),
    );
  }

  /// 演化进度小字 (◦ ◦ ● ◦ 差 1 次解锁远方鲸鸣)
  static TextStyle progressionCaption(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.5,
      color: textColor.withOpacity(0.68),
    );
  }

  /// 胶囊按钮标签 (此刻感觉如何？/ 目标时长)
  static TextStyle sectionHeader(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.8,
      color: textColor.withOpacity(0.65),
    );
  }

  /// 情绪签到与时长选项胶囊
  static TextStyle pillLabel(Color textColor, {bool isSelected = false}) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 13.5,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      letterSpacing: 0.4,
      color: isSelected ? textColor : textColor.withOpacity(0.75),
    );
  }

  /// 长按起跑提示语
  static TextStyle ctaHold(Color textColor) {
    return TextStyle(
      fontFamilyFallback: serifFontFallbacks,
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 1.8,
      color: textColor.withOpacity(0.85),
    );
  }

  /// 底部导航栏标签
  static TextStyle navLabel(Color textColor, {bool isSelected = false}) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 12,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      letterSpacing: 0.6,
      color: isSelected ? textColor : textColor.withOpacity(0.55),
    );
  }

  /// 跑步中中心流动计时器 (56pt, 等宽数字，防止秒数跳动视觉抖动)
  static TextStyle flowTimer(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 56,
      fontWeight: FontWeight.w200,
      letterSpacing: 1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: textColor.withOpacity(0.88),
    );
  }

  /// 别名兼容
  static TextStyle inRunTimer(Color textColor) => flowTimer(textColor);

  /// 抽屉与设置页标题样式
  static TextStyle sheetTitle(Color textColor) {
    return TextStyle(
      fontFamilyFallback: serifFontFallbacks,
      fontSize: 18,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.8,
      color: textColor,
    );
  }

  /// 设置项与曲目标题样式
  static TextStyle sheetSongTitle(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
      color: textColor,
    );
  }

  /// 大号数字计时样式
  static TextStyle heroTimer(Color textColor) {
    return TextStyle(
      fontFamilyFallback: sansFontFallbacks,
      fontSize: 32,
      fontWeight: FontWeight.w300,
      letterSpacing: 1.0,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: textColor,
    );
  }
}
