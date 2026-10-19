import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_repository.dart';
import '../../settings/application/user_settings_notifier.dart';
import '../../settings/domain/user_settings_model.dart';

/// 单个周节律水滴状态模型
class WeeklyDropStatus {
  final int index;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isNext;

  const WeeklyDropStatus({
    required this.index,
    required this.isCompleted,
    this.completedAt,
    this.isNext = false,
  });
}

/// 弹性周节律与水滴融合计算结果模型
class WeeklyRhythmProgress {
  final int completedCount;
  final int targetCount;
  final double completionRatio;
  final bool isGoalMet;
  final int bonusResonanceDrops;
  final bool isGentlePauseActive;
  final DateTime? gentlePauseUntil;
  final double fusionProgress;
  final List<WeeklyDropStatus> dropStatuses;
  final DateTime weekStartDate;
  final DateTime weekEndDate;

  const WeeklyRhythmProgress({
    required this.completedCount,
    required this.targetCount,
    required this.completionRatio,
    required this.isGoalMet,
    required this.bonusResonanceDrops,
    required this.isGentlePauseActive,
    this.gentlePauseUntil,
    required this.fusionProgress,
    required this.dropStatuses,
    required this.weekStartDate,
    required this.weekEndDate,
  });

  /// 提示问候语
  String get statusMessage {
    if (isGentlePauseActive) {
      return '休眠静养封存中 · 水滴已琥珀冻结，安心休息也是正念的一部分';
    }
    if (isGoalMet) {
      return '✨ 本周节律圆满达成！已收获 1 枚晨露共鸣晶石';
    }
    final remaining = targetCount - completedCount;
    return '本周出门 $completedCount / $targetCount 滴 · 只要迈出家门就是胜利 (距共鸣还差 $remaining 次)';
  }
}

/// 月度情绪光珠元数据模型
class MoodBead {
  final int sessionId;
  final DateTime date;
  final String preMood;
  final String postMood;
  final Color primaryColor;
  final Color secondaryColor;
  final Color glowColor;
  final double normalizedX; // 瓶内横向坐标 (0.15 ~ 0.85)
  final double normalizedY; // 瓶内纵向坐标 (0.2 ~ 0.85)
  final double radius;

  const MoodBead({
    required this.sessionId,
    required this.date,
    required this.preMood,
    required this.postMood,
    required this.primaryColor,
    required this.secondaryColor,
    required this.glowColor,
    required this.normalizedX,
    required this.normalizedY,
    this.radius = 12.0,
  });

  String get flowDescription => '$preMood ──► $postMood';
}

/// 月度情绪光谱聚合分析模型
class MonthlyMoodSpectrum {
  final DateTime month;
  final int totalSessions;
  final List<MoodBead> beads;
  final Map<String, int> moodTransitionsCount;
  final Color dominantGlowColor;

  const MonthlyMoodSpectrum({
    required this.month,
    required this.totalSessions,
    required this.beads,
    required this.moodTransitionsCount,
    required this.dominantGlowColor,
  });

  factory MonthlyMoodSpectrum.empty(DateTime month) {
    return MonthlyMoodSpectrum(
      month: month,
      totalSessions: 0,
      beads: const [],
      moodTransitionsCount: const {},
      dominantGlowColor: const Color(0xFF4A90E2),
    );
  }
}

/// 全周期习惯养成业务服务 (HabitProgressionService)
class HabitProgressionService {
  final DatabaseRepository _repository;

  HabitProgressionService(this._repository);

  DatabaseRepository get repository => _repository;

  /// 从数据库直接异步加载当前周节律水滴计算结果
  Future<WeeklyRhythmProgress> loadCurrentWeeklyRhythm({
    DateTime? referenceDate,
    UserSettingsModel? settings,
  }) async {
    final sessions = await _repository.getAllSessions();
    return calculateWeeklyRhythm(
      allSessions: sessions,
      referenceDate: referenceDate,
      settings: settings,
    );
  }

  /// 从数据库直接异步加载指定月份情绪光谱聚合结果
  Future<MonthlyMoodSpectrum> loadMonthlyMoodSpectrum({
    DateTime? targetMonth,
  }) async {
    final sessions = await _repository.getAllSessions();
    return aggregateMonthlyMoodSpectrum(
      allSessions: sessions,
      targetMonth: targetMonth,
    );
  }

  // ---------------- 1. 单次有效出门判定 ----------------

  /// 判定单次跑步/漫步会话是否达到有效出门标准
  /// - 标准出门：默认 >= 8 分钟 (480 秒)
  /// - 疲惫微习惯保底：若选择「疲惫倦怠」或开启微习惯保底，3~5 分钟 (180 秒) 即可计入有效出门
  bool isValidOuting(
    int durationSeconds, {
    String? preMood,
    int minValidDurationMinutes = 8,
    bool microFallbackEnabled = true,
  }) {
    final isTiredOrMicro = (preMood != null &&
            (preMood.contains('疲惫') ||
                preMood.contains('tired') ||
                preMood.contains('Micro') ||
                preMood.contains('保底'))) &&
        microFallbackEnabled;

    if (isTiredOrMicro) {
      // 疲惫微习惯保底：满 3 分钟 (180 秒) 即判定有效
      return durationSeconds >= 180;
    }

    // 标准出门时长 (默认 8 分钟 = 480 秒)
    return durationSeconds >= (minValidDurationMinutes * 60);
  }

  /// 判定数据库记录是否为有效出门
  bool isSessionValid(RunSessionRecord record, {UserSettingsModel? settings}) {
    final s = settings ?? const UserSettingsModel();
    return isValidOuting(
      record.durationSeconds,
      preMood: record.preMood,
      minValidDurationMinutes: s.minValidDurationMinutes,
      microFallbackEnabled: s.microFallbackEnabled,
    );
  }

  // ---------------- 2. 弹性周节律水滴计算 ----------------

  /// 计算指定自然周的水滴完成度与融合模型 (周一至周日)
  WeeklyRhythmProgress calculateWeeklyRhythm({
    required List<RunSessionRecord> allSessions,
    DateTime? referenceDate,
    UserSettingsModel? settings,
  }) {
    final s = settings ?? const UserSettingsModel();
    final now = referenceDate ?? DateTime.now();

    // 计算当前自然周的周一 00:00:00 与周日 23:59:59
    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek
        .add(const Duration(days: 7))
        .subtract(const Duration(milliseconds: 1));

    // 筛选本自然周内的有效会话
    final weekValidSessions = allSessions.where((session) {
      final date = session.sessionDate;
      final isInWeek = (date.isAfter(startOfWeek) ||
              date.isAtSameMomentAs(startOfWeek)) &&
          (date.isBefore(endOfWeek) || date.isAtSameMomentAs(endOfWeek));
      if (!isInWeek) return false;

      return isSessionValid(session, settings: s);
    }).toList()
      ..sort((a, b) => a.sessionDate.compareTo(b.sessionDate));

    final completedCount = weekValidSessions.length;
    final targetCount = s.weeklyGoalCount;
    final ratio = (completedCount / targetCount).clamp(0.0, 1.0);
    final isGoalMet = completedCount >= targetCount;
    final bonusDrops = isGoalMet ? 1 : 0;

    // 水滴融合进度：未达标按比例，满标后达到 1.0 满度共鸣
    final fusionProgress = ratio;

    // 生成水滴详细状态列表
    final dropStatuses = <WeeklyDropStatus>[];
    for (int i = 0; i < targetCount; i++) {
      final isCompleted = i < completedCount;
      final sessionForDrop = isCompleted ? weekValidSessions[i] : null;
      final isNext = !isCompleted && i == completedCount;

      dropStatuses.add(WeeklyDropStatus(
        index: i,
        isCompleted: isCompleted,
        completedAt: sessionForDrop?.sessionDate,
        isNext: isNext,
      ));
    }

    return WeeklyRhythmProgress(
      completedCount: completedCount,
      targetCount: targetCount,
      completionRatio: ratio,
      isGoalMet: isGoalMet,
      bonusResonanceDrops: bonusDrops,
      isGentlePauseActive: s.isGentlePauseActive,
      gentlePauseUntil: s.gentlePauseUntil,
      fusionProgress: fusionProgress,
      dropStatuses: dropStatuses,
      weekStartDate: startOfWeek,
      weekEndDate: endOfWeek,
    );
  }

  // ---------------- 3. 月度情绪光谱聚合 ----------------

  /// 统计当月所有跑步记录的情绪流动，生成落入情绪瓶的光珠色彩数组
  MonthlyMoodSpectrum aggregateMonthlyMoodSpectrum({
    required List<RunSessionRecord> allSessions,
    DateTime? targetMonth,
  }) {
    final monthRef = targetMonth ?? DateTime.now();
    final targetYear = monthRef.year;
    final targetMonthInt = monthRef.month;

    // 筛选属于目标年月的跑步会话 (按时间正序落入瓶中)
    final monthSessions = allSessions.where((s) {
      return s.sessionDate.year == targetYear &&
          s.sessionDate.month == targetMonthInt;
    }).toList()
      ..sort((a, b) => a.sessionDate.compareTo(b.sessionDate));

    if (monthSessions.isEmpty) {
      return MonthlyMoodSpectrum.empty(
          DateTime(targetYear, targetMonthInt, 1));
    }

    final beads = <MoodBead>[];
    final transitionsCount = <String, int>{};

    for (int i = 0; i < monthSessions.length; i++) {
      final session = monthSessions[i];
      final preColor = resolvePreMoodColor(session.preMood);
      final postColor = resolvePostMoodColor(session.postMood);

      final transitionKey = '${session.preMood} ──► ${session.postMood}';
      transitionsCount[transitionKey] =
          (transitionsCount[transitionKey] ?? 0) + 1;

      // 为光珠生成稳定美观的瓶内伪随机堆叠坐标
      // 瓶底位于 y=0.85 处，随着光珠增多自然堆叠
      final pseudoSeed = session.id * 31 + session.sessionDate.day * 17 + i * 13;
      final rand = math.Random(pseudoSeed);
      final xSpread = 0.22 + (rand.nextDouble() * 0.56); // 0.22 ~ 0.78 居中

      // y 随次序与微扰动堆叠：较早的在偏下方 (0.60 ~ 0.82)，较晚的在偏上方
      final stackRatio = (i / math.max(1, monthSessions.length)).clamp(0.0, 1.0);
      final baseY = 0.80 - (stackRatio * 0.50);
      final y = (baseY + (rand.nextDouble() * 0.10 - 0.05)).clamp(0.20, 0.85);

      beads.add(MoodBead(
        sessionId: session.id,
        date: session.sessionDate,
        preMood: session.preMood,
        postMood: session.postMood,
        primaryColor: preColor,
        secondaryColor: postColor,
        glowColor: postColor.withOpacity(0.85),
        normalizedX: xSpread,
        normalizedY: y,
        radius: 11.0 + (rand.nextDouble() * 4.0),
      ));
    }

    // 主导光晕色彩由跑后情绪决定
    final dominantColor = beads.isNotEmpty
        ? beads.last.secondaryColor
        : const Color(0xFF4A90E2);

    return MonthlyMoodSpectrum(
      month: DateTime(targetYear, targetMonthInt, 1),
      totalSessions: monthSessions.length,
      beads: beads,
      moodTransitionsCount: transitionsCount,
      dominantGlowColor: dominantColor,
    );
  }

  // ---------------- 情绪色彩映射工具 ----------------

  /// 跑前情绪色彩映射 (偏清冷/纷扰/舒缓)
  static Color resolvePreMoodColor(String preMood) {
    if (preMood.contains('乱') || preMood.contains('messy')) {
      return const Color(0xFF6C7A89); // 焦躁灰 / 雾霾青灰
    }
    if (preMood.contains('疲惫') || preMood.contains('tired')) {
      return const Color(0xFFD4A373); // 暖泥琥珀 / 疲惫暖褐
    }
    if (preMood.contains('风') || preMood.contains('breeze')) {
      return const Color(0xFF88B04B); // 鼠尾草青 / 微风苔绿
    }
    return const Color(0xFF7A8B99);
  }

  /// 跑后情绪色彩映射 (疗愈/明亮/通透/高光)
  static Color resolvePostMoodColor(String postMood) {
    if (postMood.contains('平静') || postMood.contains('舒展')) {
      return const Color(0xFF4A90E2); // 平静深海蔚蓝
    }
    if (postMood.contains('能量') || postMood.contains('充沛')) {
      return const Color(0xFFFFB703); // 曜日光辉暖金
    }
    if (postMood.contains('通透') || postMood.contains('释怀')) {
      return const Color(0xFFE07A5F); // 晚霞暖橘赤陶
    }
    if (postMood.contains('清爽') || postMood.contains('松弛')) {
      return const Color(0xFF57CC99); // 清澈薄荷翡翠
    }
    if (postMood.contains('电量') || postMood.contains('回血')) {
      return const Color(0xFF06D6A0); // 活力碧波青绿
    }
    return const Color(0xFF5B92E5);
  }
}

// ---------------- Riverpod 提供者定义 ----------------

/// 习惯养成业务服务 Provider
final habitProgressionServiceProvider = Provider<HabitProgressionService>((ref) {
  final repo = ref.watch(databaseRepositoryProvider);
  return HabitProgressionService(repo);
});

/// 弹性周节律水滴响应式 Provider (同步计算，随数据库与设置流自动响应更新)
final weeklyRhythmProvider = Provider<WeeklyRhythmProgress>((ref) {
  final service = ref.watch(habitProgressionServiceProvider);
  final settings = ref.watch(userSettingsProvider);
  final sessionsAsync = ref.watch(historySessionsStreamProvider);

  final sessions = sessionsAsync.value ?? [];
  return service.calculateWeeklyRhythm(
    allSessions: sessions,
    settings: settings,
  );
});

/// 弹性周节律水滴 StreamProvider (兼容流式消费接口)
final weeklyRhythmStreamProvider = StreamProvider<WeeklyRhythmProgress>((ref) {
  final rhythm = ref.watch(weeklyRhythmProvider);
  return Stream.value(rhythm);
});

/// 月度情绪光谱聚合响应式 Provider (同步计算，随历史记录响应更新)
final currentMonthMoodSpectrumProvider = Provider<MonthlyMoodSpectrum>((ref) {
  final service = ref.watch(habitProgressionServiceProvider);
  final sessionsAsync = ref.watch(historySessionsStreamProvider);

  final sessions = sessionsAsync.value ?? [];
  return service.aggregateMonthlyMoodSpectrum(
    allSessions: sessions,
    targetMonth: DateTime.now(),
  );
});

/// 月度情绪光谱 StreamProvider (兼容流式消费接口)
final currentMonthMoodSpectrumStreamProvider =
    StreamProvider<MonthlyMoodSpectrum>((ref) {
  final spectrum = ref.watch(currentMonthMoodSpectrumProvider);
  return Stream.value(spectrum);
});
