import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../application/user_settings_notifier.dart';

/// 10 秒原地踏步步频校准弹窗/抽屉
class CadenceCalibrationDialog extends ConsumerStatefulWidget {
  final PaletteToken palette;

  const CadenceCalibrationDialog({super.key, required this.palette});

  static Future<double?> show(BuildContext context, PaletteToken palette) {
    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CadenceCalibrationDialog(palette: palette),
    );
  }

  @override
  ConsumerState<CadenceCalibrationDialog> createState() =>
      _CadenceCalibrationDialogState();
}

class _CadenceCalibrationDialogState
    extends ConsumerState<CadenceCalibrationDialog>
    with SingleTickerProviderStateMixin {
  bool _isCalibrating = false;
  bool _isCompleted = false;
  int _remainingSeconds = 10;
  int _stepCount = 0;
  double _calculatedSpm = 120.0;
  Timer? _countdownTimer;
  final List<DateTime> _stepTimestamps = [];

  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      lowerBound: 0.85,
      upperBound: 1.15,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startCalibration() {
    HapticsHelper.lightTap();
    setState(() {
      _isCalibrating = true;
      _isCompleted = false;
      _remainingSeconds = 10;
      _stepCount = 0;
      _stepTimestamps.clear();
      _calculatedSpm = 120.0;
    });

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds > 1) {
        setState(() {
          _remainingSeconds--;
          _recomputeSpm();
        });
      } else {
        _finishCalibration();
      }
    });
  }

  void _recordStep() {
    if (!_isCalibrating || _isCompleted) {
      _startCalibration();
    }

    HapticsHelper.lightTap();
    _pulseController.forward(from: 0.85);

    setState(() {
      _stepCount++;
      _stepTimestamps.add(DateTime.now());
      _recomputeSpm();
    });
  }

  void _recomputeSpm() {
    final elapsedSec = (10 - _remainingSeconds).clamp(1, 10);
    if (_stepCount >= 2) {
      final rawSpm = (_stepCount / elapsedSec) * 60.0;
      _calculatedSpm = rawSpm.clamp(80.0, 190.0);
    } else {
      _calculatedSpm = 120.0;
    }
  }

  void _finishCalibration() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    HapticsHelper.successNotification();

    // 如果未记录步数，提供舒适默认值 120 SPM
    if (_stepCount < 3) {
      _calculatedSpm = 120.0;
      _stepCount = 20;
    } else {
      _recomputeSpm();
    }

    setState(() {
      _isCalibrating = false;
      _isCompleted = true;
      _remainingSeconds = 0;
    });
  }

  void _applyCalibratedSpm() {
    HapticsHelper.lightTap();
    final finalSpm = double.parse(_calculatedSpm.toStringAsFixed(1));
    ref.read(userSettingsProvider.notifier).setCustomEnterSpm(finalSpm);
    Navigator.of(context).pop(finalSpm);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF1B2232) : const Color(0xFFF7F8FA),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: palette.orbPrimary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部提手
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: palette.accentText.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),

            // 标题与说明
            Row(
              children: [
                Icon(
                  Icons.speed_rounded,
                  color: palette.orbPrimary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  '10 秒原地踏步步频校准',
                  style: TypographyTokens.sheetTitle(palette.accentText),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '原地按你最自然的节奏踏步或点击踩点，系统将为你测定专属的心流触发步频基准。',
              style: TypographyTokens.ambientStatus(palette.accentText),
            ),

            const SizedBox(height: 24),

            // 中心倒计时与光斑区
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _isCalibrating ? _pulseController.value : 1.0,
                  child: child,
                );
              },
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      palette.orbPrimary.withOpacity(_isCalibrating ? 0.35 : 0.15),
                      palette.orbSecondary.withOpacity(_isCalibrating ? 0.2 : 0.05),
                      Colors.transparent,
                    ],
                  ),
                  border: Border.all(
                    color: _isCompleted
                        ? const Color(0xFF81C784)
                        : palette.orbPrimary.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isCompleted) ...[
                        const Icon(Icons.check_circle_rounded,
                            color: Color(0xFF81C784), size: 36),
                        const SizedBox(height: 4),
                        Text(
                          '${_calculatedSpm.toStringAsFixed(0)} SPM',
                          style: TypographyTokens.greetingTitle(palette.accentText),
                        ),
                      ] else if (_isCalibrating) ...[
                        Text(
                          '$_remainingSeconds s',
                          style: TypographyTokens.heroTimer(palette.accentText),
                        ),
                        Text(
                          '已记录 $_stepCount 步',
                          style: TypographyTokens.ambientStatus(palette.accentText),
                        ),
                      ] else ...[
                        Icon(
                          Icons.directions_run_rounded,
                          color: palette.orbPrimary,
                          size: 36,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '准备开始',
                          style: TypographyTokens.navLabel(palette.accentText,
                              isSelected: true),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 实时估算步频展示
            if (_isCalibrating || _isCompleted) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.accentText.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text('心流触发阈值',
                            style: TypographyTokens.ambientStatus(palette.accentText)),
                        const SizedBox(height: 2),
                        Text('${_calculatedSpm.toStringAsFixed(0)} SPM',
                            style: TypographyTokens.navLabel(palette.accentText,
                                isSelected: true)),
                      ],
                    ),
                    Container(width: 1, height: 24, color: palette.accentText.withOpacity(0.15)),
                    Column(
                      children: [
                        Text('降速退出阈值',
                            style: TypographyTokens.ambientStatus(palette.accentText)),
                        const SizedBox(height: 2),
                        Text('${(_calculatedSpm - 18.0).clamp(60.0, 190.0).toStringAsFixed(0)} SPM',
                            style: TypographyTokens.navLabel(palette.accentText,
                                isSelected: true)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 交互操作按钮
            if (_isCompleted) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _startCalibration,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: palette.accentText.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        '重新测定',
                        style: TypographyTokens.navLabel(palette.accentText),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _applyCalibratedSpm,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: palette.orbPrimary,
                        foregroundColor: palette.baseColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        '保存为我的基准步频',
                        style: TypographyTokens.navLabel(palette.baseColor,
                            isSelected: true),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_isCalibrating) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _recordStep,
                  icon: const Icon(Icons.touch_app_rounded),
                  label: Text('踏步节奏 (点击踩点 · 当前 $_stepCount 步)'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: palette.orbPrimary,
                    foregroundColor: palette.baseColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _finishCalibration,
                child: Text('提前完成校准',
                    style: TypographyTokens.ambientStatus(palette.accentText)),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _startCalibration,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: palette.orbPrimary,
                    foregroundColor: palette.baseColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    '开始 10 秒原地踏步测定',
                    style: TypographyTokens.navLabel(palette.baseColor,
                        isSelected: true),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
