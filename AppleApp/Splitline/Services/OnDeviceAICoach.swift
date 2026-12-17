import Foundation
import Observation
import SplitlineCore
#if canImport(FoundationModels)
import FoundationModels
#endif

@MainActor
@Observable
final class OnDeviceAICoach {
    var engineBadge: String {
        if isFoundationModelsAvailable {
            return "APPLE INTELLIGENCE BRIEFING"
        }
        return "DAILY COACH BRIEFING"
    }

    var isFoundationModelsAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }

    func generateMorningBriefing(
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot,
        longevity: HybridLongevitySnapshot,
        recentSessions: [RaceSession],
        activeWorkoutTitle: String? = nil,
        preferredLanguage: String = "English"
    ) async -> String {
        let deterministic = deterministicMorningBriefing(profile: profile, load: load, longevity: longevity)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable {
            let sleepString = load.latestSleepHours.map { String(format: "%.1fh", $0) } ?? "unknown"
            let vo2String = longevity.vo2Max.map { String(format: "%.1f", $0) } ?? "n/a"
            let latestSessionSummary = recentSessions.first.map {
                "\($0.title): \(SplitlineFormatters.formatClock($0.totalDuration))"
            } ?? "no recent logged race"
            let plannedTitle = activeWorkoutTitle ?? load.prescribedWorkout.title
            let gearInstruction = profile.equipmentProfile == .officialHyrox
                ? "Official HYROX equipment"
                : "\(profile.equipmentProfile.displayName) adapted equipment swaps (never suggest unavailable sleds or SkiErg)"

            let prompt = """
            Athlete: \(profile.athleteName), \(profile.formattedHeight), \(profile.formattedWeight), Age \(profile.ageYears), Level: \(profile.experienceLevel.displayName), Equipment: \(gearInstruction), Goal: \(profile.trainingMode.displayName), Division: \(profile.division.displayName)
            Readiness: \(load.readinessScore)/100, Recovery vs Normal HRV: \(String(format: "%.1f", load.hrvZScore)), Resting HR: \(load.latestRHR ?? profile.restingHeartRate) bpm, Sleep: \(sleepString)
            Weekly Load Ratio: \(String(format: "%.2f", load.acwr)), Leg Freshness: \(load.eccentricRecoveryScore)%, Weekly Effort Mix Easy/Moderate/Hard: \(load.zoneLowPct)%/\(load.zoneMidPct)%/\(load.zoneHighPct)%
            Cardio Fitness VO2max: \(vo2String), Sled vs Bodyweight: \(String(format: "%.2f", profile.sledPushToBodyweightRatio))x, Latest Workout: \(latestSessionSummary)
            Joint Shield: \(profile.activeJointFlags.isEmpty ? "None" : profile.activeJointFlags.map(\.displayName).joined(separator: ", ")). Planned today: \(plannedTitle). Recovery swap suggested: \(load.adaptiveSwap?.adaptedWorkout.title ?? "None").
            Write exactly 2 clear, encouraging sentences (max 42 words total) in \(preferredLanguage) with zero lab jargon explaining today's readiness and equipment-appropriate focus.
            """

            do {
                let session = LanguageModelSession(
                    instructions: "You are a practical endurance and hybrid race coach. Use clear, plain English grounded in the athlete's numbers."
                )
                let response = try await session.respond(to: prompt)
                let trimmed = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.count >= 24 && trimmed.count <= 320 {
                    return trimmed
                }
            } catch {
                return deterministic
            }
        }
        #endif

        return deterministic
    }

    func enhanceQuickLog(transcript: String, profile: AthleteProfile) async -> ParsedQuickLog {
        var parsed = QuickLogNLPParser.parse(transcript, profile: profile)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable,
           !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let prompt = """
            Extract a short 2-4 word workout title (no quotes, no punctuation clutter) and integer RPE (3 to 10) from this workout note.
            Respond strictly on two lines:
            TITLE: <2-4 words>
            RPE: <3-10>
            Note: \(transcript)
            """
            do {
                let session = LanguageModelSession(
                    instructions: "Extract concise structured training metadata cleanly."
                )
                let response = try await session.respond(to: prompt)
                let lines = response.content.components(separatedBy: .newlines)
                for line in lines {
                    if line.uppercased().hasPrefix("TITLE:") {
                        let candidate = line.dropFirst(6).trimmingCharacters(in: .whitespacesAndNewlines)
                        if candidate.count >= 4 && candidate.count <= 42 {
                            parsed.title = candidate
                        }
                    } else if line.uppercased().hasPrefix("RPE:") {
                        let raw = line.dropFirst(4).trimmingCharacters(in: .whitespacesAndNewlines)
                        let leading = raw.split(separator: "/").first.map(String.init) ?? raw
                        let numeric = leading.filter(\.isNumber)
                        if let val = Int(numeric), (3...10).contains(val) {
                            parsed.rpe = val
                        }
                    }
                }
            } catch {
                return parsed
            }
        }
        #endif

        return parsed
    }

    func generateMultiSessionRootCause(
        sessions: [RaceSession],
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot
    ) async -> String {
        let deterministic = deterministicRootCause(sessions: sessions, profile: profile, load: load)

        let equipmentLabel = profile.equipmentProfile.displayName
        let jointsLabel = profile.activeJointFlags.filter { $0 != .allGood }.map(\.displayName).joined(separator: ", ")
        let contextNote = [equipmentLabel, jointsLabel.isEmpty ? nil : "Joint Shield: \(jointsLabel)"].compactMap { $0 }.joined(separator: " · ")

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable, !sessions.isEmpty {
            let compact = sessions.prefix(5).map { session in
                let decoupling = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: session)
                return "\(session.title): \(SplitlineFormatters.formatClock(session.totalDuration)), \(decoupling.bottleneckType.badge), Rox \(SplitlineFormatters.formatClock(session.totalRoxzoneDuration)), RPE \(session.rpe ?? 0)"
            }.joined(separator: " | ")

            let prompt = """
            Write a clear 2-sentence training focus (<= 48 words) in plain, motivating language for this athlete (\(profile.division.displayName), \(contextNote), Weekly Load Ratio \(String(format: "%.2f", load.acwr)), Easy \(load.zoneLowPct)%, Moderate \(load.zoneMidPct)%, Leg Freshness \(load.eccentricRecoveryScore)%):
            Recent sessions: \(compact)
            Highlight their biggest opportunity to save time over the next 14 days respecting their equipment setup and without dense sports jargon.
            """

            do {
                let session = LanguageModelSession(
                    instructions: "You are a practical, evidence-based hybrid coach. Use clear everyday language, no hype or emojis."
                )
                let response = try await session.respond(to: prompt)
                let trimmed = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.count >= 25 && trimmed.count <= 340 {
                    return trimmed
                }
            } catch {
                return deterministic
            }
        }
        #endif

        return deterministic
    }

    private func deterministicMorningBriefing(
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot,
        longevity: HybridLongevitySnapshot
    ) -> String {
        let z2Upper = profile.heartRateZones.first(where: { $0.zone == 2 })?.upperBPM ?? 148
        let gearNote = profile.equipmentProfile == .officialHyrox ? "" : " (\(profile.equipmentProfile.displayName) swaps active)"
        let jointNote = profile.activeJointFlags.isEmpty ? "" : " with Joint Shield protection"
        if let swap = load.adaptiveSwap {
            return "\(swap.summary) Keep easy cardio below \(z2Upper) bpm so recovery rebounds cleanly."
        }
        if load.zoneMidPct >= 30 {
            return "Readiness is \(load.readinessScore)% (load ratio \(String(format: "%.2f", load.acwr))), with \(load.zoneMidPct)% in the moderate middle zone. Keep today's easy pace under \(z2Upper) bpm\(gearNote)."
        }
        return "Readiness \(load.readinessScore)% · Leg freshness \(load.eccentricRecoveryScore)% · Load ratio \(String(format: "%.2f", load.acwr)). Green light for \(load.prescribedWorkout.title)\(gearNote)\(jointNote)."
    }

    private func deterministicRootCause(
        sessions: [RaceSession],
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot
    ) -> String {
        let recent = Array(sessions.filter { !$0.isDemoData }.prefix(3))
        let targetSessions = recent.isEmpty ? Array(sessions.prefix(3)) : recent
        guard let latest = targetSessions.first else {
            return "Log a Race Sim or Station + Run workout to unlock cardio vs. leg fade insights and time-saving tips."
        }
        let decoupling = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: latest)
        let roi = FirstPrinciplesDiagnosticsEngine.analyzeTimeGainROI(
            session: latest,
            division: profile.division,
            useMetricUnits: profile.useMetricUnits
        )
        let topItem = roi.items.first?.title ?? "Steady race-day pacing"
        let scope = targetSessions.count > 1 ? "across last \(targetSessions.count) sessions" : "from latest session"
        let equipTag = profile.equipmentProfile == .officialHyrox ? "" : " (\(profile.equipmentProfile.shortBadge))"
        return "\(decoupling.bottleneckType.badge) \(scope) with a \(String(format: "%.2f", load.acwr)) load ratio\(equipTag). Top 14-day focus: \(topItem) to save ~\(SplitlineFormatters.formatClock(roi.totalRecoverableSeconds))."
    }
}
