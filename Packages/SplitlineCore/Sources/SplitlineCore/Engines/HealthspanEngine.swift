import Foundation

// MARK: - Healthspan Scoreboard & Forgiving Streak Wins

public struct HealthWinItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let icon: String
    public let badge: String
    public let title: String
    public let detail: String
    public let accentKind: String // "mint", "cyan", "volt", "ember"

    public init(
        id: String,
        icon: String,
        badge: String,
        title: String,
        detail: String,
        accentKind: String
    ) {
        self.id = id
        self.icon = icon
        self.badge = badge
        self.title = title
        self.detail = detail
        self.accentKind = accentKind
    }
}

public struct HealthspanSnapshot: Hashable, Codable, Sendable {
    public let weeklyAerobicMinutes: Int
    public let aerobicGoalMinutes: Int
    public let weeklyStrengthSessions: Int
    public let strengthGoalSessions: Int
    public let longevitySweetSpotPercent: Int
    public let restingHRCurrent: Int
    public let restingHRDelta: Int?
    public let vo2MaxCurrent: Double?
    public let cardioFitnessLabel: String
    public let monthlyActiveMinutes: Int
    public let monthlySessionsCount: Int
    public let hasUsedRestPassThisWeek: Bool
    public let restPassesRemainingThisMonth: Int
    public let healthWins: [HealthWinItem]

    public init(
        weeklyAerobicMinutes: Int,
        aerobicGoalMinutes: Int,
        weeklyStrengthSessions: Int,
        strengthGoalSessions: Int,
        longevitySweetSpotPercent: Int,
        restingHRCurrent: Int,
        restingHRDelta: Int?,
        vo2MaxCurrent: Double?,
        cardioFitnessLabel: String,
        monthlyActiveMinutes: Int,
        monthlySessionsCount: Int,
        hasUsedRestPassThisWeek: Bool,
        restPassesRemainingThisMonth: Int,
        healthWins: [HealthWinItem]
    ) {
        self.weeklyAerobicMinutes = weeklyAerobicMinutes
        self.aerobicGoalMinutes = aerobicGoalMinutes
        self.weeklyStrengthSessions = weeklyStrengthSessions
        self.strengthGoalSessions = strengthGoalSessions
        self.longevitySweetSpotPercent = longevitySweetSpotPercent
        self.restingHRCurrent = restingHRCurrent
        self.restingHRDelta = restingHRDelta
        self.vo2MaxCurrent = vo2MaxCurrent
        self.cardioFitnessLabel = cardioFitnessLabel
        self.monthlyActiveMinutes = monthlyActiveMinutes
        self.monthlySessionsCount = monthlySessionsCount
        self.hasUsedRestPassThisWeek = hasUsedRestPassThisWeek
        self.restPassesRemainingThisMonth = restPassesRemainingThisMonth
        self.healthWins = healthWins
    }
}

public enum HealthspanEngine: Sendable {
    private struct WeekKey: Hashable {
        let year: Int
        let week: Int

        init(_ date: Date, calendar: Calendar) {
            let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
            self.year = comps.yearForWeekOfYear ?? 0
            self.week = comps.weekOfYear ?? 0
        }
    }

    public static func evaluate(
        profile: AthleteProfile,
        sessions: [RaceSession],
        bodyHistory: [BodyMetricEntry],
        load: ConcurrentLoadSnapshot,
        restPassDates: [Date],
        recentHealthRunMinutes7d: Double = 0,
        recentHealthStrengthMinutes7d: Double = 0,
        recentHealthRunMinutesWeekToDate: Double? = nil,
        recentHealthStrengthMinutesWeekToDate: Double? = nil,
        recentHealthRunMinutes28d: Double? = nil,
        recentHealthStrengthMinutes28d: Double? = nil,
        now: Date = Date()
    ) -> HealthspanSnapshot {
        var cal = Calendar(identifier: .iso8601)
        cal.firstWeekday = 2
        let currentWeek = WeekKey(now, calendar: cal)
        let thirtyDaysAgo = cal.date(byAdding: .day, value: -30, to: now) ?? now

        let realSessions = sessions.filter { !$0.isDemoData && $0.date <= now }
        let thisWeekSessions = realSessions.filter { WeekKey($0.date, calendar: cal) == currentWeek }
        let monthSessions = realSessions.filter { $0.date >= thirtyDaysAgo }

        let weekHealthCardio = recentHealthRunMinutesWeekToDate ?? recentHealthRunMinutes7d
        let weekHealthStrength = recentHealthStrengthMinutesWeekToDate ?? recentHealthStrengthMinutes7d

        let loggedWeekCardioMins = thisWeekSessions.reduce(0.0) { $0 + ($1.totalDuration / 60.0) }
        let totalCardioMins = Int((loggedWeekCardioMins + weekHealthCardio).rounded())
        let aerobicGoal = 150

        let loggedStrengthCount = thisWeekSessions.filter { sess in
            sess.segments.contains { $0.kind.isStation }
        }.count
        let healthStrengthBonus = Int((weekHealthStrength / 25.0).rounded(.down))
        let totalStrength = min(7, loggedStrengthCount + healthStrengthBonus)
        let strengthGoal = 2

        let aerobicFrac = min(1.0, Double(totalCardioMins) / Double(aerobicGoal))
        let strengthFrac = min(1.0, Double(totalStrength) / Double(strengthGoal))
        let sweetSpotPct = Int((((aerobicFrac * 0.65) + (strengthFrac * 0.35)) * 100.0).rounded())

        let sortedRHR = bodyHistory.compactMap { entry -> (Date, Int)? in
            guard let hr = entry.restingHeartRate, entry.date <= now else { return nil }
            return (entry.date, hr)
        }.sorted { $0.0 < $1.0 }
        let liveRHR = (load.latestRHR != nil && load.latestRHR != profile.restingHeartRate) ? load.latestRHR : nil
        let rhrCurrent = liveRHR ?? sortedRHR.last?.1 ?? load.latestRHR ?? profile.restingHeartRate
        let rhrDelta: Int? = sortedRHR.first.flatMap { earliest in
            let delta = rhrCurrent - earliest.1
            return (sortedRHR.count >= 2 || delta != 0) ? delta : nil
        }

        let vo2 = load.latestVO2Max ?? profile.vo2Max
        let vo2Label: String
        if let vo2 {
            if vo2 >= 54 {
                vo2Label = "Elite (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 46 {
                vo2Label = "Strong (\(String(format: "%.1f", vo2)))"
            } else if vo2 >= 39 {
                vo2Label = "Healthy (\(String(format: "%.1f", vo2)))"
            } else {
                vo2Label = "Building (\(String(format: "%.1f", vo2)))"
            }
        } else {
            vo2Label = "Sync Apple Health"
        }

        let monthHealthCardio = recentHealthRunMinutes28d ?? recentHealthRunMinutes7d
        let monthHealthStrength = recentHealthStrengthMinutes28d ?? recentHealthStrengthMinutes7d
        let monthActiveMins = Int((monthSessions.reduce(0.0) { $0 + ($1.totalDuration / 60.0) } + monthHealthCardio + monthHealthStrength).rounded())

        let hasRestThisWeek = restPassDates.contains { WeekKey($0, calendar: cal) == currentWeek }
        let passesUsedThisMonth = restPassDates.filter { cal.isDate($0, equalTo: now, toGranularity: .month) }.count
        let passesLeft = max(0, 2 - passesUsedThisMonth)

        var wins: [HealthWinItem] = []

        if let rhrDelta, rhrDelta < 0 {
            wins.append(
                HealthWinItem(
                    id: "win-rhr",
                    icon: "heart.fill",
                    badge: "HEART EFFICIENCY",
                    title: "Resting Heart Rate Dropped \(abs(rhrDelta)) bpm",
                    detail: "Down to \(rhrCurrent) bpm from your earliest check-in—a direct sign of stronger cardiovascular health.",
                    accentKind: "mint"
                )
            )
        } else {
            wins.append(
                HealthWinItem(
                    id: "win-rhr-steady",
                    icon: "heart.fill",
                    badge: "HEART HEALTH",
                    title: "Resting Heart Rate: \(rhrCurrent) bpm",
                    detail: "Consistent weekly cardio lowers resting heart rate and cuts everyday fatigue.",
                    accentKind: "mint"
                )
            )
        }

        if sweetSpotPct >= 80 {
            wins.append(
                HealthWinItem(
                    id: "win-who",
                    icon: "checkmark.seal.fill",
                    badge: "LONGEVITY SWEET SPOT",
                    title: "\(sweetSpotPct)% of Weekly Health Target Hit",
                    detail: "You are hitting the evidence-backed balance of cardio endurance and functional muscle strength.",
                    accentKind: "volt"
                )
            )
        } else {
            let minsLeft = max(0, aerobicGoal - totalCardioMins)
            wins.append(
                HealthWinItem(
                    id: "win-who-next",
                    icon: "figure.walk",
                    badge: "THIS WEEK'S GOAL",
                    title: "\(minsLeft) Min Cardio Left for 150-Min Target",
                    detail: "Brisk walks, 10-min habit workouts, or run/walk sessions all count toward the longevity zone.",
                    accentKind: "cyan"
                )
            )
        }

        wins.append(
            HealthWinItem(
                id: "win-month",
                icon: "flame.fill",
                badge: "30-DAY CONSISTENCY",
                title: "\(monthActiveMins) Active Minutes · \(monthSessions.count) Sessions",
                detail: hasRestThisWeek
                    ? "Recovery Pass active this week—resting on purpose keeps your long-term habit safe."
                    : "Every 10-minute session protects joint density, insulin sensitivity, and daily energy.",
                accentKind: "ember"
            )
        )

        return HealthspanSnapshot(
            weeklyAerobicMinutes: totalCardioMins,
            aerobicGoalMinutes: aerobicGoal,
            weeklyStrengthSessions: totalStrength,
            strengthGoalSessions: strengthGoal,
            longevitySweetSpotPercent: sweetSpotPct,
            restingHRCurrent: rhrCurrent,
            restingHRDelta: rhrDelta,
            vo2MaxCurrent: vo2,
            cardioFitnessLabel: vo2Label,
            monthlyActiveMinutes: monthActiveMins,
            monthlySessionsCount: monthSessions.count,
            hasUsedRestPassThisWeek: hasRestThisWeek,
            restPassesRemainingThisMonth: passesLeft,
            healthWins: wins
        )
    }

    private static func startOfWeek(for date: Date, calendar: Calendar) -> Date {
        let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: comps) ?? calendar.startOfDay(for: date)
    }
}
