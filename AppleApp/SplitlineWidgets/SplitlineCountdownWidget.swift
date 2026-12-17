import SplitlineCore
import SwiftUI
import WidgetKit

struct SplitlineCountdownEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct SplitlineCountdownProvider: TimelineProvider {
    private static let appGroupID = "group.com.splitline.app"
    private static let snapshotKey = "splitline_widget_snapshot_v1"

    func placeholder(in context: Context) -> SplitlineCountdownEntry {
        SplitlineCountdownEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SplitlineCountdownEntry) -> Void) {
        completion(SplitlineCountdownEntry(date: Date(), snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SplitlineCountdownEntry>) -> Void) {
        let now = Date()
        let entry = SplitlineCountdownEntry(date: now, snapshot: loadSnapshot())
        let fourHours = Calendar.current.date(byAdding: .hour, value: 4, to: now) ?? now
        let midnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 5),
            matchingPolicy: .nextTime
        ) ?? fourHours
        let nextRefresh = min(fourHours, midnight)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> WidgetSnapshot {
        if let groupData = UserDefaults(suiteName: Self.appGroupID)?.data(forKey: Self.snapshotKey),
           let decoded = try? JSONDecoder().decode(WidgetSnapshot.self, from: groupData) {
            return decoded
        }
        if let localData = UserDefaults.standard.data(forKey: Self.snapshotKey),
           let decoded = try? JSONDecoder().decode(WidgetSnapshot.self, from: localData) {
            return decoded
        }
        return .placeholder
    }
}

struct SplitlineCountdownWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: SplitlineCountdownEntry

    private let obsidian = Color(red: 0.031, green: 0.035, blue: 0.047)
    private let volt = Color(red: 0.839, green: 1.000, blue: 0.165)
    private let ember = Color(red: 1.000, green: 0.420, blue: 0.290)
    private let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)
    private let mint = Color(red: 0.204, green: 0.827, blue: 0.600)
    private let amber = Color(red: 0.961, green: 0.718, blue: 0.192)
    private let chalk = Color(red: 0.945, green: 0.953, blue: 0.969)
    private let slate = Color(red: 0.580, green: 0.620, blue: 0.690)

    private var liveDays: Int {
        entry.snapshot.liveDaysToRace(from: entry.date)
    }

    private var readinessColor: Color {
        if entry.snapshot.readinessScore >= 75 { return mint }
        if entry.snapshot.readinessScore >= 55 { return amber }
        return ember
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumLayout
            default:
                smallLayout
            }
        }
        .containerBackground(obsidian, for: .widget)
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Rectangle().fill(volt).frame(width: 2.5, height: 10)
                Text("SPLITLINE")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.4)
                    .foregroundStyle(chalk)
                Spacer()
                Text(entry.snapshot.divisionCode)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(volt)
            }

            Spacer()

            Text("T-\(liveDays)D")
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(chalk)

            Text(entry.snapshot.raceName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(slate)
                .lineLimit(1)

            HStack {
                Text("GOAL")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(slate)
                Spacer()
                Text(SplitlineFormatters.formatClock(entry.snapshot.goalSeconds, alwaysIncludeHours: entry.snapshot.goalSeconds >= 3600))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(volt)
            }
        }
        .padding(2)
    }

    private var mediumLayout: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Rectangle().fill(volt).frame(width: 2.5, height: 10)
                    Text("SPLITLINE")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.4)
                        .foregroundStyle(chalk)
                }

                Spacer()

                Text("T-\(liveDays)D")
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(chalk)

                Text(entry.snapshot.raceName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(slate)
                    .lineLimit(1)

                Text("GOAL \(SplitlineFormatters.formatClock(entry.snapshot.goalSeconds, alwaysIncludeHours: entry.snapshot.goalSeconds >= 3600))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(volt)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 1)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("READINESS")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(slate)
                    Spacer()
                    Text("\(entry.snapshot.readinessScore)")
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(readinessColor)
                }

                miniBar(label: "RUN", value: entry.snapshot.runLoad7d, color: cyan)
                miniBar(label: "STRENGTH", value: entry.snapshot.strengthLoad7d, color: ember)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(2)
    }

    private func miniBar(label: String, value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(slate)
                Spacer()
                Text("\(value)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: geo.size.width * min(1.0, Double(value) / 100.0))
                }
            }
            .frame(height: 6)
        }
    }
}

struct SplitlineCountdownWidget: Widget {
    let kind: String = "SplitlineCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SplitlineCountdownProvider()) { entry in
            SplitlineCountdownWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Splitline Race Readiness")
        .description("Race-day countdown, goal finish clock, and 7-day concurrent strain.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
