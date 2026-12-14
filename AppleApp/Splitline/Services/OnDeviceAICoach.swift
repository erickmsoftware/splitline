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
            return "APPLE INTELLIGENCE · ON-DEVICE"
        }
        return "FIRST-PRINCIPLES ENGINE · ON-DEVICE"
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
        recentSessions: [RaceSession]
    ) async -> String {
        let deterministic = deterministicMorningBriefing(profile: profile, load: load, longevity: longevity)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable {
            let sleepString = load.latestSleepHours.map { String(format: "%.1fh", $0) } ?? "unknown"
            let vo2String = longevity.vo2Max.map { String(format: "%.1f", $0) } ?? "n/a"
            let latestSessionSummary = recentSessions.first.map {
                "\($0.title): \(SplitlineFormatters.formatClock($0.totalDuration))"
            } ?? "no recent logged race"

            let prompt = """
            Athlete: \(profile.athleteName), \(profile.formattedHeight), \(profile.formattedWeight), Age \(profile.ageYears), Mode: \(profile.trainingMode.displayName), Division: \(profile.division.displayName)
            Readiness: \(load.readinessScore)/100, HRV Z-Score: \(String(format: "%.2f", load.hrvZScore)), RHR: \(load.latestRHR ?? profile.restingHeartRate) bpm, Sleep: \(sleepString)
            ACWR: \(String(format: "%.2f", load.acwr)), Eccentric Quad Recovery: \(load.eccentricRecoveryScore)%, Weekly Zones Z1-2/Z3/Z4-5: \(load.zoneLowPct)%/\(load.zoneMidPct)%/\(load.zoneHighPct)%
            VO2max: \(vo2String), Sled BW Ratio: \(String(format: "%.2f", profile.sledPushToBodyweightRatio))x, Latest Session: \(latestSessionSummary)
            Prescribed today: \(load.prescribedWorkout.title). Adaptive swap suggested: \(load.adaptiveSwap?.adaptedWorkout.title ?? "None").
            Write exactly 2 crisp clinical sentences (max 42 words total, zero fluff, cite concrete numbers) explaining today's physiology verdict and optimal pacing focus.
            """

            do {
                let session = LanguageModelSession(
                    instructions: "You are a clinical endurance and HYROX sports physiologist. Ground every word strictly in the metrics provided."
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
                        let digits = line.dropFirst(4).trimmingCharacters(in: .whitespacesAndNewlines)
                        if let val = Int(digits), (3...10).contains(val) {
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

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable, !sessions.isEmpty {
            let compact = sessions.prefix(5).map { session in
                let decoupling = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: session)
                return "\(session.title): \(SplitlineFormatters.formatClock(session.totalDuration)), \(decoupling.bottleneckType.badge), Rox \(SplitlineFormatters.formatClock(session.totalRoxzoneDuration)), RPE \(session.rpe ?? 0)"
            }.joined(separator: " | ")

            let prompt = """
            Synthesize a 2-sentence micro-block root-cause prescription (<= 48 words) for this athlete (\(profile.division.displayName), ACWR \(String(format: "%.2f", load.acwr)), Z1-2 \(load.zoneLowPct)%, Z3 \(load.zoneMidPct)%, Quad Rec \(load.eccentricRecoveryScore)%):
            Recent sessions: \(compact)
            Focus on their highest-ROI bottleneck over the next 14 days.
            """

            do {
                let session = LanguageModelSession(
                    instructions: "You are an evidence-based hybrid coaching analyst. No hype or emojis."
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
        if let swap = load.adaptiveSwap {
            return "\(swap.summary) Keep aerobic output below \(z2Upper) bpm so HRV and quad fibers rebound cleanly."
        }
        if load.zoneMidPct >= 30 {
            return "Readiness is \(load.readinessScore)% (ACWR \(String(format: "%.2f", load.acwr))), with \(load.zoneMidPct)% Zone 3 gray-zone load. Polarize today's easy pace strictly below \(z2Upper) bpm."
        }
        return "Readiness \(load.readinessScore)% · Quad recovery \(load.eccentricRecoveryScore)% · ACWR \(String(format: "%.2f", load.acwr)). Green light for \(load.prescribedWorkout.title) with \(profile.division.shortCode) splits."
    }

    private func deterministicRootCause(
        sessions: [RaceSession],
        profile: AthleteProfile,
        load: ConcurrentLoadSnapshot
    ) -> String {
        guard let latest = sessions.first else {
            return "Log a Race Sim or Brick workout to unlock multi-session cardiac decoupling and bottleneck synthesis."
        }
        let decoupling = FirstPrinciplesDiagnosticsEngine.analyzeCardiacDecoupling(session: latest)
        let roi = FirstPrinciplesDiagnosticsEngine.analyzeTimeGainROI(
            session: latest,
            division: profile.division,
            useMetricUnits: profile.useMetricUnits
        )
        let topItem = roi.items.first?.title ?? "Threshold pacing discipline"
        return "\(decoupling.bottleneckType.badge) across recent runs with ACWR \(String(format: "%.2f", load.acwr)). Priority 14-day focus: \(topItem) to reclaim \(SplitlineFormatters.formatClock(roi.totalRecoverableSeconds))."
    }
}
