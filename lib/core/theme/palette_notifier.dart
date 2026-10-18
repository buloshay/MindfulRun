import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'palette_tokens.dart';


class PaletteState {
  final PaletteToken current;
  final PaletteToken target;
  final double transitionProgress; // 0.0 ~ 1.0
  final bool isAuto;
  final bool isRaining;

  const PaletteState({
    required this.current,
    required this.target,
    this.transitionProgress = 1.0,
    this.isAuto = true,
    this.isRaining = false,
  });

  PaletteToken get active => PaletteToken.lerp(current, target, transitionProgress);

  PaletteState copyWith({
    PaletteToken? current,
    PaletteToken? target,
    double? transitionProgress,
    bool? isAuto,
    bool? isRaining,
  }) {
    return PaletteState(
      current: current ?? this.current,
      target: target ?? this.target,
      transitionProgress: transitionProgress ?? this.transitionProgress,
      isAuto: isAuto ?? this.isAuto,
      isRaining: isRaining ?? this.isRaining,
    );
  }
}

class PaletteNotifier extends StateNotifier<PaletteState> {
  PaletteNotifier()
      : super(
          PaletteState(
            current: PaletteToken.resolveByTime(),
            target: PaletteToken.resolveByTime(),
          ),
        );

  /// 切换到指定色板
  void selectPalette(PaletteToken palette) {
    if (state.target.id == palette.id && !state.isAuto) return;
    state = state.copyWith(
      current: state.active,
      target: palette,
      transitionProgress: 0.0,
      isAuto: false,
    );
  }

  /// 恢复随时间/天气自动流转
  void enableAutoMode() {
    final autoPalette = PaletteToken.resolveByTime(isRaining: state.isRaining);
    state = state.copyWith(
      current: state.active,
      target: autoPalette,
      transitionProgress: 0.0,
      isAuto: true,
    );
  }

  /// 模拟或更新下雨状态
  void setRaining(bool raining) {
    final autoPalette = PaletteToken.resolveByTime(isRaining: raining);
    state = state.copyWith(
      current: state.active,
      target: autoPalette,
      transitionProgress: 0.0,
      isRaining: raining,
    );
  }

  /// 更新插值步进
  void updateProgress(double progress) {
    state = state.copyWith(transitionProgress: progress.clamp(0.0, 1.0));
  }
}

final paletteProvider = StateNotifierProvider<PaletteNotifier, PaletteState>((ref) {
  return PaletteNotifier();
});
