import 'package:flutter/services.dart';

/// 细腻触觉反馈封装助手 (Haptic Feedback Helper)
class HapticsHelper {
  /// 轻触胶囊选项反馈 / 滑动刻度微反馈 (每 10% 变化)
  static Future<void> selection() async {
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// 呼吸球体触碰轻敲 / 双击切换 Zero-UI 模式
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

  /// 起跑 1.2s 蓄力完成重敲
  static Future<void> launchSuccess() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  /// 左右滑动切歌成功时一次柔和双脉冲震动
  static Future<void> themeCrossfadePulse() async {
    try {
      await HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 120), () {
        HapticFeedback.lightImpact();
      });
    } catch (_) {}
  }

  /// 长按 2.0s 结束时舒缓脉冲与收尾余韵
  static Future<void> finishPulse() async {
    try {
      await HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 160), () {
        HapticFeedback.heavyImpact();
      });
    } catch (_) {}
  }

  /// 成功完成操作微震动
  static Future<void> successNotification() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}
