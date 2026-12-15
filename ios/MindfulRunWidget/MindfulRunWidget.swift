import WidgetKit
import SwiftUI

/// 桌面小组件时间线实体模型 (MindfulRunEntry)
struct MindfulRunEntry: TimelineEntry {
    let date: Date
    let sunsetTime: String
    let sunsetMinutesRemaining: Int
    let sunsetStatus: String
    let weatherCondition: String
    let temperatureString: String
    let contextGreeting: String
    let weeklyCompletedDrops: Int
    let weeklyGoalCount: Int
    let weeklyDropletString: String
    let weeklyRatio: Double
    let weeklyStatusMessage: String
    let latestSoundscapeTitle: String
    let latestSoundscapeStage: Int
    let isPlusMember: Bool
    let runIsActive: Bool
    let runElapsedSeconds: Int
    let runCadenceSpm: Double
    let runStateLabel: String

    static var placeholder: MindfulRunEntry {
        MindfulRunEntry(
            date: Date(),
            sunsetTime: "18:30",
            sunsetMinutesRemaining: 25,
            sunsetStatus: "距离日落还有 25 分钟",
            weatherCondition: "微风",
            temperatureString: "19°C",
            contextGreeting: "晚风吹散杂念，是时候去见见落日了",
            weeklyCompletedDrops: 2,
            weeklyGoalCount: 3,
            weeklyDropletString: "💧💧◦ (2/3)",
            weeklyRatio: 0.67,
            weeklyStatusMessage: "已达成 2/3，步履轻盈",
            latestSoundscapeTitle: "暮色森林",
            latestSoundscapeStage: 3,
            isPlusMember: false,
            runIsActive: false,
            runElapsedSeconds: 0,
            runCadenceSpm: 0.0,
            runStateLabel: "静待出发"
        )
    }
}

/// 时间线提供者：从 App Group 共享 UserDefaults 读取 Flutter 端持久化数据
struct MindfulRunTimelineProvider: TimelineProvider {
    static let appGroupId = "group.com.mindfulrun.app"

    func placeholder(in context: Context) -> MindfulRunEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (MindfulRunEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MindfulRunEntry>) -> Void) {
        let entry = readEntry()
        // 默认每 15 分钟或通过 HomeWidget.updateWidget 刷新
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func readEntry() -> MindfulRunEntry {
        guard let userDefaults = UserDefaults(suiteName: MindfulRunTimelineProvider.appGroupId) else {
            return .placeholder
        }

        let sunsetTime = userDefaults.string(forKey: "widget_sunset_time") ?? "18:30"
        let sunsetMinutesRemaining = userDefaults.integer(forKey: "widget_sunset_minutes_remaining")
        let sunsetStatus = userDefaults.string(forKey: "widget_sunset_status") ?? "晚霞静候步伐"
        let weatherCondition = userDefaults.string(forKey: "widget_weather_condition") ?? "微风"
        let temperatureString = userDefaults.string(forKey: "widget_temperature_string") ?? "19°C"
        let contextGreeting = userDefaults.string(forKey: "widget_context_greeting") ?? "呼吸随风，脚步轻缓"
        let weeklyCompleted = userDefaults.integer(forKey: "widget_weekly_completed_drops")
        let rawGoal = userDefaults.integer(forKey: "widget_weekly_goal_count")
        let weeklyGoal = rawGoal > 0 ? rawGoal : 3
        let weeklyDroplets = userDefaults.string(forKey: "widget_weekly_droplet_string") ?? "◦◦◦ (0/3)"
        let rawRatio = userDefaults.double(forKey: "widget_weekly_ratio")
        let weeklyRatio = rawRatio > 0 ? rawRatio : Double(weeklyCompleted) / Double(weeklyGoal)
        let weeklyMsg = userDefaults.string(forKey: "widget_weekly_status_message") ?? "只要迈出家门就是胜利"
        let themeTitle = userDefaults.string(forKey: "widget_latest_soundscape_title") ?? "暮色森林"
        let rawStage = userDefaults.integer(forKey: "widget_latest_soundscape_stage")
        let themeStage = rawStage > 0 ? rawStage : 1
        let isPlus = userDefaults.bool(forKey: "widget_is_plus_member")
        let runActive = userDefaults.bool(forKey: "widget_run_is_active")
        let runElapsed = userDefaults.integer(forKey: "widget_run_elapsed_seconds")
        let runCadence = userDefaults.double(forKey: "widget_run_cadence_spm")
        let runLabel = userDefaults.string(forKey: "widget_run_state_label") ?? "静待出发"

        return MindfulRunEntry(
            date: Date(),
            sunsetTime: sunsetTime,
            sunsetMinutesRemaining: sunsetMinutesRemaining,
            sunsetStatus: sunsetStatus,
            weatherCondition: weatherCondition,
            temperatureString: temperatureString,
            contextGreeting: contextGreeting,
            weeklyCompletedDrops: weeklyCompleted,
            weeklyGoalCount: weeklyGoal,
            weeklyDropletString: weeklyDroplets,
            weeklyRatio: weeklyRatio,
            weeklyStatusMessage: weeklyMsg,
            latestSoundscapeTitle: themeTitle,
            latestSoundscapeStage: themeStage,
            isPlusMember: isPlus,
            runIsActive: runActive,
            runElapsedSeconds: runElapsed,
            runCadenceSpm: runCadence,
            runStateLabel: runLabel
        )
    }
}

/// 环形水滴进度环视图 (DropletRingView)
struct DropletRingView: View {
    let completed: Int
    let goal: Int
    let ratio: Double
    var ringSize: CGFloat = 58
    var lineWidth: CGFloat = 6.0

    var body: some View {
        ZStack {
            // 背景底环
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: lineWidth)

            // 渐变进度环
            Circle()
                .trim(from: 0.0, to: CGFloat(min(1.0, max(0.04, ratio))))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color(red: 0.35, green: 0.72, blue: 0.88),
                            Color(red: 0.95, green: 0.62, blue: 0.42),
                            Color(red: 0.35, green: 0.72, blue: 0.88)
                        ]),
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            // 中心进度数值与水滴徽标
            VStack(spacing: 0) {
                Text("💧")
                    .font(.system(size: ringSize * 0.22))
                Text("\(completed)/\(goal)")
                    .font(.system(size: ringSize * 0.22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .frame(width: ringSize, height: ringSize)
    }
}

/// 小组件主视图
struct MindfulRunWidgetEntryView: View {
    var entry: MindfulRunTimelineProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        ZStack {
            // 极简弥散背景渐变 (深邃夜幕 / 晚霞微光)
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.10, blue: 0.16),
                    Color(red: 0.12, green: 0.16, blue: 0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            switch family {
            case .systemSmall:
                smallWidgetView
            case .systemMedium:
                mediumWidgetView
            #if os(iOS)
            case .accessoryCircular:
                accessoryCircularView
            case .accessoryRectangular:
                accessoryRectangularView
            #endif
            default:
                mediumWidgetView
            }
        }
    }

    /// 小型小组件 (systemSmall): 晚霞状态 + 水滴环
    private var smallWidgetView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "sunset.fill")
                        .font(.system(size: 13))
                        .foregroundColor(Color(red: 0.98, green: 0.65, blue: 0.42))
                    Text(entry.sunsetStatus)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.92))
                        .lineLimit(1)
                }
                Spacer()
            }

            Spacer()

            HStack {
                Spacer()
                DropletRingView(
                    completed: entry.weeklyCompletedDrops,
                    goal: entry.weeklyGoalCount,
                    ratio: entry.weeklyRatio,
                    ringSize: 62,
                    lineWidth: 6.5
                )
                Spacer()
            }

            Spacer()

            HStack {
                Text(entry.weeklyDropletString)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.65, green: 0.85, blue: 0.95))
                Spacer()
                Text(entry.latestSoundscapeTitle)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .padding(14)
    }

    /// 中型小组件 (systemMedium): 晚霞倒计时 + 正念问候 + 周水滴环
    private var mediumWidgetView: some View {
        HStack(spacing: 16) {
            // 左半区：自然情境与正念觉察句
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "sunset.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Color(red: 0.98, green: 0.65, blue: 0.42))
                    Text(entry.sunsetStatus)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                }

                HStack(spacing: 6) {
                    Text("\(entry.weatherCondition) · \(entry.temperatureString)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color(red: 0.72, green: 0.84, blue: 0.92))
                }

                Spacer()

                Text("“\(entry.contextGreeting)”")
                    .font(.system(size: 11.5, weight: .regular, design: .serif))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(2)
                    .lineSpacing(2)

                HStack(spacing: 4) {
                    Text("当前音景 · \(entry.latestSoundscapeTitle) (Stage \(entry.latestSoundscapeStage)/4)")
                        .font(.system(size: 9.5))
                        .foregroundColor(.white.opacity(0.5))
                }
            }

            Divider()
                .background(Color.white.opacity(0.12))

            // 右半区：每周习惯水滴环与节律反馈
            VStack(spacing: 8) {
                Text("本周节律")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))

                DropletRingView(
                    completed: entry.weeklyCompletedDrops,
                    goal: entry.weeklyGoalCount,
                    ratio: entry.weeklyRatio,
                    ringSize: 64,
                    lineWidth: 6.5
                )

                Text(entry.weeklyDropletString)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(red: 0.45, green: 0.80, blue: 0.96))

                Text(entry.weeklyStatusMessage)
                    .font(.system(size: 9.5, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
            }
            .frame(width: 104)
        }
        .padding(14)
    }

    #if os(iOS)
    /// 锁屏圆形小组件 (iOS 16+ accessoryCircular)
    private var accessoryCircularView: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.2), lineWidth: 3.5)
            Circle()
                .trim(from: 0.0, to: CGFloat(min(1.0, max(0.05, entry.weeklyRatio))))
                .stroke(Color.white, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("💧")
                    .font(.system(size: 10))
                Text("\(entry.weeklyCompletedDrops)/\(entry.weeklyGoalCount)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
            }
        }
    }

    /// 锁屏矩形小组件 (iOS 16+ accessoryRectangular)
    private var accessoryRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "sunset.fill")
                    .font(.system(size: 11))
                Text(entry.sunsetStatus)
                    .font(.system(size: 12, weight: .bold))
            }
            Text(entry.contextGreeting)
                .font(.system(size: 10.5))
                .lineLimit(1)
            Text(entry.weeklyDropletString)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
    }
    #endif
}

/// MindfulRun 桌面小组件规范定义
struct MindfulRunWidget: Widget {
    let kind: String = "MindfulRunWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MindfulRunTimelineProvider()) { entry in
            MindfulRunWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("MindfulRun 当下与习惯")
        .description("在桌面上静候今日晚霞，跟随弹性周节律水滴环轻盈出门。")
        #if os(iOS)
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular
        ])
        #else
        .supportedFamilies([
            .systemSmall,
            .systemMedium
        ])
        #endif
    }
}
