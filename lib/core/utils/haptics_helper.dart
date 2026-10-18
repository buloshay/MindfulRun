import 'package:flutter/services.dart';

class HapticsHelper {
  /// 轻触胶囊选项反馈
  static Future<void> selection() async {
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// 呼吸球体触碰轻敲
  static Future<void> lightTap() async {
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// 起跑长按蓄力脉冲
  static Future<void> chargePulse() async {
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  /// 起跑完成重敲
  static Future<void> launchSuccess() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}
