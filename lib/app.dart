import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/palette_notifier.dart';
import 'core/theme/palette_tokens.dart';
import 'core/theme/typography_tokens.dart';
import 'core/utils/haptics_helper.dart';
import 'features/flow_runner/application/flow_session_notifier.dart';
import 'features/flow_runner/domain/run_session_state.dart';
import 'features/flow_runner/presentation/flow_home_screen.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/sanctuary/presentation/sanctuary_screen.dart';
import 'features/settings/application/user_settings_notifier.dart';
import 'features/soundscapes/presentation/soundscapes_screen.dart';

class MindfulRunApp extends ConsumerWidget {
  final bool? forceShowOnboarding;

  const MindfulRunApp({super.key, this.forceShowOnboarding});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final showOnboarding = forceShowOnboarding ?? !settings.isOnboardingCompleted;

    return MaterialApp(
      title: 'MindfulRun',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF141B29),
      ),
      home: showOnboarding
          ? OnboardingScreen(
              onCompleted: () {
                // Notifier updates state, triggering automatic transition
              },
            )
          : const MainNavigationShell(),
    );
  }
}

class MainNavigationShell extends ConsumerStatefulWidget {
  const MainNavigationShell({super.key});

  @override
  ConsumerState<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<MainNavigationShell>
    with SingleTickerProviderStateMixin {
  int _currentTabIndex = 0;
  final Set<int> _visitedTabs = {0};
  late final AnimationController _paletteLerpController;

  @override
  void initState() {
    super.initState();
    _paletteLerpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..addListener(() {
        ref.read(paletteProvider.notifier).updateProgress(_paletteLerpController.value);
      });
  }

  @override
  void dispose() {
    _paletteLerpController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_currentTabIndex == index) return;
    HapticsHelper.selection();
    setState(() {
      _currentTabIndex = index;
      _visitedTabs.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final paletteState = ref.watch(paletteProvider);
    final palette = paletteState.active;
    final sessionState = ref.watch(flowSessionProvider);
    final isIdle = sessionState.step == FlowStep.idle;

    // 当目标色板改变且插值未完成时启动平滑过渡
    ref.listen(paletteProvider, (prev, next) {
      if (next.transitionProgress == 0.0) {
        _paletteLerpController.forward(from: 0.0);
      }
    });

    return Scaffold(
      backgroundColor: palette.baseColor,
      extendBody: true,
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          const FlowHomeScreen(),
          _visitedTabs.contains(1)
              ? SoundscapesScreen(palette: palette)
              : const SizedBox.shrink(),
          _visitedTabs.contains(2)
              ? SanctuaryScreen(palette: palette)
              : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: _buildFrostedGlassNavBar(palette, isIdle),
    );
  }

  /// 底部悬浮毛玻璃三屏导航栏 (跑步伴跑中自然下沉隐藏)
  Widget _buildFrostedGlassNavBar(PaletteToken palette, bool isIdle) {
    return AnimatedSlide(
      offset: isIdle ? Offset.zero : const Offset(0, 1.8),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeInOutCubic,
      child: AnimatedOpacity(
        opacity: isIdle ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: IgnorePointer(
          ignoring: !isIdle,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 18, right: 18, bottom: 18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: palette.isDark
                          ? Colors.black.withOpacity(0.35)
                          : Colors.white.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: palette.accentText.withOpacity(0.12),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNavItem(0, '起跑 Flow', Icons.directions_run_rounded, palette),
                        _buildNavItem(1, '声音 Scapes', Icons.headphones_rounded, palette),
                        _buildNavItem(2, '记录 Sanctuary', Icons.collections_bookmark_rounded, palette),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData icon, PaletteToken palette) {
    final isSelected = _currentTabIndex == index;

    return Flexible(
      child: GestureDetector(
        onTap: () => _onTabSelected(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? palette.orbPrimary.withOpacity(palette.isDark ? 0.25 : 0.28)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected
                      ? palette.accentText
                      : palette.accentText.withOpacity(0.48),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TypographyTokens.navLabel(palette.accentText, isSelected: isSelected),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
