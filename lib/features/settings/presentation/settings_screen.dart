import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/palette_tokens.dart';
import '../../../core/theme/typography_tokens.dart';
import '../../../core/utils/haptics_helper.dart';
import '../../health_sync/application/health_sync_service.dart';
import '../../monetization/presentation/gentle_paywall_sheet.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import '../../soundscapes/application/sanctuary_timer_notifier.dart';
import '../application/user_settings_notifier.dart';
import '../domain/user_settings_model.dart';
import 'cadence_calibration_dialog.dart';

/// 全量设置与声学校准中心 (Full Settings & Calibration Architecture)
class SettingsScreen extends ConsumerWidget {
  final PaletteToken palette;

  const SettingsScreen({super.key, required this.palette});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);
    final sanctuaryTimer = ref.watch(sanctuaryTimerProvider);

    return Scaffold(
      backgroundColor: palette.baseColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: palette.accentText, size: 20),
          tooltip: '返回印记馆',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '设置与声学调校',
          style: TypographyTokens.sheetTitle(palette.accentText),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // 顶部快捷护盾卡片：休眠静养模式 (Gentle Pause)
            _buildGentlePauseShieldCard(context, settings, notifier),

            const SizedBox(height: 24),

            // 一、习惯节律与目标契约 (Habit & Rhythm)
            _buildSectionHeader('一、习惯节律与目标契约 (Habit & Rhythm)'),
            _buildCardContainer([
              // 1. 每周出门目标
              _buildChoiceRow<int>(
                title: '每周出门目标',
                subtitle: '弹性目标，达成即获共鸣能量石',
                currentValue: settings.weeklyGoalCount,
                options: const [2, 3, 4],
                labels: const ['2 次 / 周', '3 次 / 周', '4 次 / 周'],
                onSelected: notifier.setWeeklyGoalCount,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 2. 单次有效计入时长
              _buildChoiceRow<int>(
                title: '单次有效计入时长',
                subtitle: '满额即生长音景并凝结水滴',
                currentValue: settings.minValidDurationMinutes,
                options: const [5, 8, 12, 15],
                labels: const ['5 分钟', '8 分钟', '12 分钟', '15 分钟'],
                onSelected: notifier.setMinValidDurationMinutes,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 3. 习惯生活锚点时段
              _buildChoiceRow<String>(
                title: '习惯生活锚点时段',
                subtitle: '智能结合当地天气与日落计算温和提醒',
                currentValue: settings.habitAnchorTime,
                options: const ['07:00', '18:30', '20:30'],
                labels: const ['🌅 晨起清醒', '🌇 下班日落', '🌙 晚饭散步'],
                onSelected: (val) {
                  final label = val == '07:00'
                      ? '晨起清醒后'
                      : (val == '18:30' ? '下班日落时' : '晚饭散步后');
                  notifier.setHabitAnchor(time: val, label: label);
                },
              ),
              const Divider(height: 1, thickness: 0.5),

              // 4. 智能情境提醒
              _buildSwitchRow(
                title: '智能情境提醒',
                subtitle: '好天气与晚霞黄金时刻弹出温柔邀请',
                value: settings.smartWeatherNudgeEnabled,
                onChanged: notifier.setSmartWeatherNudge,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 5. 疲惫/深夜 3分钟微习惯保底
              _buildSwitchRow(
                title: '疲惫/深夜自动切换「3分钟微习惯保底」',
                subtitle: '疲惫或雨天自动降级为散步或窗边呼吸保底',
                value: settings.microFallbackEnabled,
                onChanged: notifier.setMicroFallbackEnabled,
              ),
            ]),

            const SizedBox(height: 24),

            // 二、自适应音频与步频引擎校准 (Audio & Cadence)
            _buildSectionHeader('二、自适应音频与步频引擎校准 (Audio & Cadence)'),
            _buildCardContainer([
              // 6. 律动节拍触发步频预设
              _buildChoiceRow<CadencePreset>(
                title: '律动节拍触发步频',
                subtitle: '步频达到该阈值时点亮全部乐器轨',
                currentValue: settings.cadencePreset,
                options: const [
                  CadencePreset.walkFriendly,
                  CadencePreset.standardJog,
                  CadencePreset.briskRun,
                ],
                labels: const ['健走 105', '慢跑 130', '轻快 145'],
                onSelected: notifier.setCadencePreset,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 7. 10 秒原地踏步手动校准器
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.speed_rounded, color: palette.orbPrimary),
                title: Text(
                  '10 秒原地踏步步频校准器',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                subtitle: Text(
                  settings.cadencePreset == CadencePreset.custom
                      ? '当前已应用校准值: ${settings.customEnterSpm.toStringAsFixed(0)} SPM'
                      : '原地踏步或点击踩点，测定专属心流节律',
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
                trailing: TextButton.icon(
                  onPressed: () {
                    CadenceCalibrationDialog.show(context, palette);
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('开始测定'),
                ),
              ),
              const Divider(height: 1, thickness: 0.5),

              // 8. 降速宽容缓冲时间
              _buildChoiceRow<int>(
                title: '降速宽容缓冲时间',
                subtitle: '等红绿灯停下时声音平滑淡出缓冲时长',
                currentValue: settings.slowDownGraceSeconds,
                options: const [3, 5, 8, 10],
                labels: const ['3 秒', '5 秒 (温和)', '8 秒', '10 秒'],
                onSelected: notifier.setSlowDownGraceSeconds,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 9. 耳机声场与安全通透模式
              _buildSwitchRow(
                title: '户外安全通透 EQ',
                subtitle: '柔和陷波衰减 1.2k~3.2kHz，鸣笛环境声清晰可闻',
                value: settings.outdoorSafetyEqEnabled,
                onChanged: notifier.setOutdoorSafetyEq,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 10. 里程碑风铃泛音间隔
              _buildChoiceRow<int>(
                title: '里程碑风铃泛音间隔',
                subtitle: '定时间隔触发五声音阶祝贺清脆风铃',
                currentValue: settings.milestoneChimeMinutes,
                options: const [0, 5, 10, 15],
                labels: const ['关闭', '5 分钟', '10 分钟', '15 分钟'],
                onSelected: notifier.setMilestoneChimeMinutes,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 11. 外部播客/音乐共存模式
              _buildSwitchRow(
                title: '外部播客/音乐共存混音',
                subtitle: '开启 mixWithOthers，与小宇宙/Apple Podcasts 叠加伴奏',
                value: settings.mixWithExternalAudio,
                onChanged: notifier.setMixWithExternalAudio,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 12. 离线音景曲包管理
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.cloud_done_rounded, color: palette.orbPrimary),
                title: Text(
                  '离线音景高解析曲包',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                subtitle: Text(
                  '已缓存 ${settings.cachedThemeCount} 个主题无损图层包 (暮色森林/日落沙丘/静谧深海)',
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
                trailing: Text(
                  '184 MB',
                  style: TypographyTokens.navLabel(palette.accentText),
                ),
              ),
            ]),

            const SizedBox(height: 24),

            // 三、专注与助眠纯享模式 (Pure Soundscape Mode)
            _buildSectionHeader('三、专注与助眠纯享模式 (Pure Soundscape Mode)'),
            _buildCardContainer([
              // 13. 非运动时段定时伴眠
              _buildChoiceRow<int>(
                title: '非运动时段白噪音定时伴眠',
                subtitle: sanctuaryTimer.isActive
                    ? '纯享伴眠正在运行中 (剩余 ${sanctuaryTimer.remainingSeconds ~/ 60} 分钟)'
                    : '日常专注/助眠白噪音播放，结束前 60s 渐弱淡出',
                currentValue: settings.sanctuaryTimerDefaultMinutes,
                options: const [0, 15, 30, 45, 60],
                labels: const ['关闭', '15 分钟', '30 分钟', '45 分钟', '60 分钟'],
                onSelected: (minutes) {
                  notifier.setSanctuaryTimerDefaultMinutes(minutes);
                  if (minutes > 0) {
                    ref
                        .read(sanctuaryTimerProvider.notifier)
                        .startTimer(minutes: minutes);
                  } else {
                    ref.read(sanctuaryTimerProvider.notifier).cancelTimer();
                  }
                },
              ),
            ]),

            const SizedBox(height: 24),

            // 四、健康生态与隐私轨迹 (Health & Privacy)
            _buildSectionHeader('四、健康生态与隐私轨迹 (Health & Privacy)'),
            _buildCardContainer([
              // 14. 健康数据同步
              _buildSwitchRow(
                title: 'Apple Health / Health Connect 同步',
                subtitle: '自动写入“正念时间”与运动步数，闭合健康圆环',
                value: settings.syncHealthKitMindful,
                onChanged: (enabled) async {
                  notifier.setSyncHealthKitMindful(enabled);
                  if (enabled) {
                    final granted = await ref
                        .read(healthSyncServiceProvider)
                        .requestPermissions();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            granted
                                ? '🌿 已开启健康数据同步，跑后将记录正念分钟数'
                                : '⚠️ 未获得系统健康权限，请在系统设置中允许访问',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  }
                },
              ),
              const Divider(height: 1, thickness: 0.5),

              // 15. 穿戴设备心率过高平复引导
              _buildChoiceRow<int>(
                title: '心率过高平复引导',
                subtitle: '心率过高时声音转为深长呼吸引导慢走',
                currentValue: settings.calmHeartRateThreshold,
                options: const [150, 160, 165, 175],
                labels: const ['>150 BPM', '>160 BPM', '>165 BPM', '>175 BPM'],
                onSelected: notifier.setCalmHeartRateThreshold,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 16. 轨迹绘制模式
              _buildChoiceRow<TrajectoryStyle>(
                title: '轨迹绘制模式',
                subtitle: '选择日签卡片中的轨迹艺术呈现方式',
                currentValue: settings.trajectoryStyle,
                options: const [
                  TrajectoryStyle.artisticCurve,
                  TrajectoryStyle.acousticRings,
                ],
                labels: const ['艺术抽象曲线', '纯步频声波年轮 (零GPS)'],
                onSelected: notifier.setTrajectoryStyle,
              ),
            ]),

            const SizedBox(height: 24),

            // 五、感官、视觉与无障碍 (Sensory & Visuals)
            _buildSectionHeader('五、感官、视觉与无障碍 (Sensory & Visuals)'),
            _buildCardContainer([
              // 17. 弥散背景色彩模式
              _buildSwitchRow(
                title: '弥散背景随天色流转',
                subtitle: settings.autoDynamicPalette
                    ? '根据真实时间与当地天气自动过渡五套色板'
                    : '已锁定手动色板: ${settings.lockedPaletteId}',
                value: settings.autoDynamicPalette,
                onChanged: notifier.setAutoDynamicPalette,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 18. 触觉马达反馈强度
              _buildChoiceRow<double>(
                title: '触觉马达反馈强度 (Haptics)',
                subtitle: '起跑蓄力、手势调节与里程碑微震动质感',
                currentValue: settings.hapticsIntensity,
                options: const [0.0, 0.5, 0.8, 1.0],
                labels: const ['关闭', '轻柔', '细腻', '饱满'],
                onSelected: notifier.setHapticsIntensity,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 19. 起跑后自动进入「无数字纯光影模式」
              _buildChoiceRow<int>(
                title: '起跑后自动进入「无数字 Zero-UI」',
                subtitle: '自动隐藏数字，仅留流体光影与呼吸律动',
                currentValue: settings.autoZeroUiSeconds,
                options: const [0, 15, 30, 60],
                labels: const ['关闭', '15 秒后', '30 秒后', '60 秒后'],
                onSelected: notifier.setAutoZeroUiSeconds,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 20. 高帧率流体着色器省电模式
              _buildChoiceRow<String>(
                title: '流体着色器帧率与能效',
                subtitle: '动态权衡 Impeller 弥散光斑渲染与电池功耗',
                currentValue: settings.powerSavingShaderMode,
                options: const ['adaptive', '60fps', '30fps'],
                labels: const ['智能自适应', '锁定 60fps', '锁定 30fps 省电'],
                onSelected: notifier.setPowerSavingShaderMode,
              ),
            ]),

            const SizedBox(height: 24),

            // 六、数据资产与 MindfulRun Plus 会员 (Data & Plus)
            _buildSectionHeader('六、数据资产与 MindfulRun Plus 会员'),
            _buildCardContainer([
              // 21. 云端自动备份
              _buildSwitchRow(
                title: '云端自动备份 (iCloud / Google Drive)',
                subtitle: '安全同步历史会话、水滴资产与音景解锁状态',
                value: settings.cloudBackupEnabled,
                onChanged: notifier.setCloudBackupEnabled,
              ),
              const Divider(height: 1, thickness: 0.5),

              // 22. 批量导出历史「频率日签」与混音切片
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.ios_share_rounded, color: palette.orbPrimary),
                title: Text(
                  '批量导出历史频率日签与混音切片',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                subtitle: Text(
                  '支持无损 PNG 图片包与 15s 高光音频打包',
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
                trailing: TextButton(
                  onPressed: () {
                    HapticsHelper.lightTap();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('已打包历史日签与混音切片至系统分享夹'),
                        backgroundColor: palette.baseColor,
                      ),
                    );
                  },
                  child: const Text('导出'),
                ),
              ),
              const Divider(height: 1, thickness: 0.5),

              // 23. MindfulRun Plus 会员权益
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: const Icon(Icons.workspace_premium_rounded,
                    color: Color(0xFFE9C46A)),
                title: Text(
                  'MindfulRun Plus 终身支持会员',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                subtitle: Text(
                  settings.isPlusMember
                      ? '已激活所有 4 阶图层无损音景与天时彩蛋'
                      : '解锁全部音景 4 阶图层自由混音与 6 枚天时彩蛋',
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
                onTap: () {
                  HapticsHelper.lightTap();
                  showGentlePaywallSheet(context, triggerSource: 'settings');
                },
                trailing: TextButton(
                  key: const ValueKey('settings_plus_action_button'),
                  onPressed: () {
                    HapticsHelper.lightTap();
                    showGentlePaywallSheet(context, triggerSource: 'settings');
                  },
                  child: Text(settings.isPlusMember ? '已激活' : '管理权益'),
                ),
              ),
              const Divider(height: 1, thickness: 0.5),

              // 24. 重新体验 4 步冷启动契约引导
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.spa_outlined, color: palette.orbPrimary),
                title: Text(
                  '重新体验 4 步冷启动契约引导',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                subtitle: Text(
                  '重温初心、情绪初衷选择与步伐校准仪式',
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
                trailing: TextButton(
                  onPressed: () {
                    HapticsHelper.lightTap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(
                          onCompleted: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('重温初心'),
                ),
              ),
            ]),

            const SizedBox(height: 48),

            // 底部版本与正念理念微注
            Center(
              child: Text(
                'MindfulRun · 呼吸与步伐的共鸣回响\nv1.0.0 (Build 5)',
                textAlign: TextAlign.center,
                style: TypographyTokens.ambientStatus(
                    palette.accentText.withOpacity(0.4)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// 顶部快捷护盾卡片：休眠静养模式 (Gentle Pause)
  Widget _buildGentlePauseShieldCard(
    BuildContext context,
    UserSettingsModel settings,
    UserSettingsNotifier notifier,
  ) {
    final isPause = settings.isGentlePauseActive;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isPause
            ? const Color(0xFFD4A373).withOpacity(palette.isDark ? 0.16 : 0.22)
            : (palette.isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.04)),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isPause
              ? const Color(0xFFE9C46A).withOpacity(0.65)
              : palette.accentText.withOpacity(0.12),
          width: isPause ? 1.2 : 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: isPause
                ? const Color(0xFFE9C46A).withOpacity(0.14)
                : Colors.transparent,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.spa_rounded,
                color: isPause ? const Color(0xFFE9C46A) : palette.orbPrimary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '🌿 休眠静养模式 (Gentle Pause)',
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
              ),
              Switch.adaptive(
                value: isPause,
                activeColor: const Color(0xFFE9C46A),
                onChanged: (val) {
                  HapticsHelper.lightTap();
                  notifier.setGentlePause(val, durationDays: settings.gentlePauseDays);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isPause
                ? '已开启静养护盾。周节律水滴与音景演化 100% 琥珀封存，暂停打扰通知。好好休息也是正念的一部分。'
                : '生病、忙碌或极端天气时一键开启，100% 琥珀封存周目标与音景生长进度，免除断签负罪感。',
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          if (isPause) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text('封存时长：',
                    style: TypographyTokens.navLabel(palette.accentText)),
                const SizedBox(width: 8),
                _buildDayChip(3, '3 天', settings, notifier),
                const SizedBox(width: 6),
                _buildDayChip(7, '7 天 (推荐)', settings, notifier),
                const SizedBox(width: 6),
                _buildDayChip(14, '14 天', settings, notifier),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayChip(
    int days,
    String label,
    UserSettingsModel settings,
    UserSettingsNotifier notifier,
  ) {
    final isSelected = settings.gentlePauseDays == days;
    return GestureDetector(
      onTap: () {
        HapticsHelper.lightTap();
        notifier.setGentlePause(true, durationDays: days);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFE9C46A).withOpacity(0.3)
              : palette.accentText.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFE9C46A)
                : Colors.transparent,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? const Color(0xFFE9C46A) : palette.accentText,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TypographyTokens.navLabel(palette.accentText.withOpacity(0.65)),
      ),
    );
  }

  Widget _buildCardContainer(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: palette.isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.035),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.accentText.withOpacity(0.09),
          width: 0.8,
        ),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TypographyTokens.sheetSongTitle(palette.accentText),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TypographyTokens.ambientStatus(palette.accentText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeColor: palette.orbPrimary,
            onChanged: (val) {
              HapticsHelper.lightTap();
              onChanged(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceRow<T>({
    required String title,
    required String subtitle,
    required T currentValue,
    required List<T> options,
    required List<String> labels,
    required ValueChanged<T> onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TypographyTokens.sheetSongTitle(palette.accentText),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TypographyTokens.ambientStatus(palette.accentText),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(options.length, (index) {
                final opt = options[index];
                final isSelected = opt == currentValue;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      HapticsHelper.lightTap();
                      onSelected(opt);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.orbPrimary.withOpacity(0.28)
                            : palette.accentText.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? palette.orbPrimary
                              : Colors.transparent,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        labels[index],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected
                              ? palette.accentText
                              : palette.accentText.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
