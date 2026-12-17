import Foundation

// MARK: - First-Principles Longevity: VO2max Cardio Age, Decade-Out Curve & Structural Resilience

public enum CardioLongevityTier: String, Codable, Hashable, Sendable {
    case elite = "ELITE RESERVE"
    case superior = "SUPERIOR BASE"
    case good = "STRONG HEALTH"
    case fair = "STEADY FOUNDATION"
    case building = "BUILDING RESERVE"

    public var badge: String { rawValue }

    public var colorKind: String {
        switch self {
        case .elite: "volt"
        case .superior: "mint"
        case .good: "cyan"
        case .fair: "amber"
        case .building: "ember"
        }
    }
}

public struct DecadeReservePoint: Identifiable, Codable, Hashable, Sendable {
    public let id: Int
    public let age: Int
    public let trainedVO2: Double
    public let sedentaryVO2: Double

    public init(age: Int, trainedVO2: Double, sedentaryVO2: Double) {
        self.id = age
        self.age = age
        self.trainedVO2 = trainedVO2
        self.sedentaryVO2 = sedentaryVO2
    }
}

public struct FunctionalReserveMilestone: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let vo2Threshold: Double
    public let title: String
    public let detail: String
    public let icon: String
    public let isProtectedAt80: Bool

    public init(
        id: String,
        vo2Threshold: Double,
        title: String,
        detail: String,
        icon: String,
        isProtectedAt80: Bool
    ) {
        self.id = id
        self.vo2Threshold = vo2Threshold
        self.title = title
        self.detail = detail
        self.icon = icon
        self.isProtectedAt80 = isProtectedAt80
    }
}

public struct CardioAgeReport: Codable, Hashable, Sendable {
    public let chronologicalAge: Int
    public let cardioAge: Int
    public let ageDeltaYears: Int
    public let vo2Max: Double
    public let isVO2Estimated: Bool
    public let vo2SourceLabel: String
    public let percentileForAge: Int
    public let topPercent: Int
    public let tier: CardioLongevityTier
    public let projectedVO2At80: Double
    public let sedentaryVO2At80: Double
    public let trajectoryPoints: [DecadeReservePoint]
    public let milestones: [FunctionalReserveMilestone]
    public let actionPrescription: String

    public init(
        chronologicalAge: Int,
        cardioAge: Int,
        ageDeltaYears: Int,
        vo2Max: Double,
        isVO2Estimated: Bool,
        vo2SourceLabel: String,
        percentileForAge: Int,
        topPercent: Int,
        tier: CardioLongevityTier,
        projectedVO2At80: Double,
        sedentaryVO2At80: Double,
        trajectoryPoints: [DecadeReservePoint],
        milestones: [FunctionalReserveMilestone],
        actionPrescription: String
    ) {
        self.chronologicalAge = chronologicalAge
        self.cardioAge = cardioAge
        self.ageDeltaYears = ageDeltaYears
        self.vo2Max = vo2Max
        self.isVO2Estimated = isVO2Estimated
        self.vo2SourceLabel = vo2SourceLabel
        self.percentileForAge = percentileForAge
        self.topPercent = topPercent
        self.tier = tier
        self.projectedVO2At80 = projectedVO2At80
        self.sedentaryVO2At80 = sedentaryVO2At80
        self.trajectoryPoints = trajectoryPoints
        self.milestones = milestones
        self.actionPrescription = actionPrescription
    }
}

public struct StructuralResilienceReport: Codable, Hashable, Sendable {
    public let overallScore: Int
    public let tierLabel: String
    public let gripScore: Int
    public let lowerBodyNSI: Int
    public let axialBoneLoadScore: Int
    public let latestDeadHangSeconds: Int?
    public let latestFarmersHoldSummary: String?
    public let latestGripKg: Double?
    public let sledToBodyweightRatio: Double
    public let hyroxCarryoverNote: String
    public let longevityNote: String
    public let hasLoggedBenchmarks: Bool

    public init(
        overallScore: Int,
        tierLabel: String,
        gripScore: Int,
        lowerBodyNSI: Int,
        axialBoneLoadScore: Int,
        latestDeadHangSeconds: Int?,
        latestFarmersHoldSummary: String?,
        latestGripKg: Double?,
        sledToBodyweightRatio: Double,
        hyroxCarryoverNote: String,
        longevityNote: String,
        hasLoggedBenchmarks: Bool
    ) {
        self.overallScore = overallScore
        self.tierLabel = tierLabel
        self.gripScore = gripScore
        self.lowerBodyNSI = lowerBodyNSI
        self.axialBoneLoadScore = axialBoneLoadScore
        self.latestDeadHangSeconds = latestDeadHangSeconds
        self.latestFarmersHoldSummary = latestFarmersHoldSummary
        self.latestGripKg = latestGripKg
        self.sledToBodyweightRatio = sledToBodyweightRatio
        self.hyroxCarryoverNote = hyroxCarryoverNote
        self.longevityNote = longevityNote
        self.hasLoggedBenchmarks = hasLoggedBenchmarks
    }
}

public enum LongevityEngine: Sendable {
    /// Computes FRIEND-normed Cardio Age, age/sex VO2max percentile, and decade-out functional reserve curve.
    public static func evaluateCardioAge(
        profile: AthleteProfile,
        latestHealthKitVO2: Double?,
        latestHealthKitRHR: Int?
    ) -> CardioAgeReport {
        let age = max(18, min(85, profile.ageYears))
        let sex = profile.biologicalSex == .unspecified
            ? BiologicalSexReference.inferred(from: profile.division)
            : profile.biologicalSex

        let resolvedVO2: Double
        let isEstimated: Bool
        let sourceLabel: String

        if let hk = latestHealthKitVO2, hk >= 20, hk <= 85 {
            resolvedVO2 = (hk * 10.0).rounded() / 10.0
            isEstimated = false
            sourceLabel = "APPLE HEALTH"
        } else if let manual = profile.vo2Max, manual >= 20, manual <= 85 {
            resolvedVO2 = (manual * 10.0).rounded() / 10.0
            isEstimated = false
            sourceLabel = "PROFILE LOG"
        } else {
            // Estimate from 10K threshold velocity (Daniels-Gilbert) blended with Uth HR ratio
            let paceSecPerKm = max(180.0, min(540.0, profile.threshold10kPaceSecPerKm))
            let vMetersPerMin = 1000.0 / (paceSecPerKm / 60.0)
            let vo2At10K = -4.60 + 0.182258 * vMetersPerMin + 0.000104 * vMetersPerMin * vMetersPerMin
            let danielsEst = vo2At10K / 0.88

            let rhr = Double(max(38, min(95, latestHealthKitRHR ?? profile.restingHeartRate)))
            let maxHR = Double(max(145, min(215, profile.maxHeartRate)))
            let uthEst = 15.3 * (maxHR / rhr)

            let blended = (danielsEst * 0.65) + (uthEst * 0.35)
            resolvedVO2 = (min(76.0, max(24.0, blended)) * 10.0).rounded() / 10.0
            isEstimated = true
            sourceLabel = "ESTIMATED"
        }

        let normParams: (medianAt25: Double, slopePerYear: Double, sigma: Double) = switch sex {
        case .male: (47.5, 0.38, 7.5)
        case .female: (39.0, 0.33, 6.5)
        case .unspecified: (43.25, 0.355, 7.0)
        }

        let expectedMedianAtAge = normParams.medianAt25 - normParams.slopePerYear * Double(age - 25)
        let solvedAgeRaw = 25.0 + ((normParams.medianAt25 - resolvedVO2) / normParams.slopePerYear)
        let cardioAge = max(18, min(85, Int(solvedAgeRaw.rounded())))
        let ageDelta = cardioAge - age

        let zScore = (resolvedVO2 - expectedMedianAtAge) / normParams.sigma
        let cdf = normalCDF(zScore)
        let percentile = max(1, min(99, Int((cdf * 100.0).rounded())))
        let topPercent = max(1, 100 - percentile)

        let tier: CardioLongevityTier
        if percentile >= 90 {
            tier = .elite
        } else if percentile >= 75 {
            tier = .superior
        } else if percentile >= 55 {
            tier = .good
        } else if percentile >= 35 {
            tier = .fair
        } else {
            tier = .building
        }

        // Decade-out projection in 5-year steps through max(85, age + 20)
        let endAge = max(85, age + 20)
        var points: [DecadeReservePoint] = []
        var cursorAge = age
        while cursorAge <= endAge {
            let decades = Double(cursorAge - age) / 10.0
            let trained = max(12.0, resolvedVO2 * pow(0.945, decades))
            let sedentary = max(10.0, resolvedVO2 * pow(0.90, decades))
            points.append(
                DecadeReservePoint(
                    age: cursorAge,
                    trainedVO2: (trained * 10.0).rounded() / 10.0,
                    sedentaryVO2: (sedentary * 10.0).rounded() / 10.0
                )
            )
            cursorAge += 5
        }
        if points.last?.age != endAge {
            let decades = Double(endAge - age) / 10.0
            let trained = max(12.0, resolvedVO2 * pow(0.945, decades))
            let sedentary = max(10.0, resolvedVO2 * pow(0.90, decades))
            points.append(
                DecadeReservePoint(
                    age: endAge,
                    trainedVO2: (trained * 10.0).rounded() / 10.0,
                    sedentaryVO2: (sedentary * 10.0).rounded() / 10.0
                )
            )
        }

        let decadesTo80 = max(0.0, Double(80 - age) / 10.0)
        let vo2At80 = age >= 80
            ? resolvedVO2
            : ((max(12.0, resolvedVO2 * pow(0.945, decadesTo80)) * 10.0).rounded() / 10.0)
        let sedAt80 = age >= 80
            ? resolvedVO2
            : ((max(10.0, resolvedVO2 * pow(0.90, decadesTo80)) * 10.0).rounded() / 10.0)

        let milestones: [FunctionalReserveMilestone] = [
            FunctionalReserveMilestone(
                id: "ms-hike",
                vo2Threshold: 34.0,
                title: "Hike Steep Trails & Stairs",
                detail: "34+ mL/kg/min at 80",
                icon: "figure.hiking",
                isProtectedAt80: vo2At80 >= 34.0
            ),
            FunctionalReserveMilestone(
                id: "ms-luggage",
                vo2Threshold: 28.0,
                title: "Carry Luggage & Brisk Hills",
                detail: "28+ mL/kg/min at 80",
                icon: "bag.fill",
                isProtectedAt80: vo2At80 >= 28.0
            ),
            FunctionalReserveMilestone(
                id: "ms-walk",
                vo2Threshold: 22.0,
                title: "Active Travel & Daily Play",
                detail: "22+ mL/kg/min at 80",
                icon: "figure.walk",
                isProtectedAt80: vo2At80 >= 22.0
            ),
            FunctionalReserveMilestone(
                id: "ms-indep",
                vo2Threshold: 18.0,
                title: "Independent Living Floor",
                detail: "18+ mL/kg/min threshold",
                icon: "heart.circle.fill",
                isProtectedAt80: vo2At80 >= 18.0
            )
        ]

        let prescription: String
        if vo2At80 < 28.0 || percentile < 65 {
            prescription = "Build 150+ min/wk Zone 2 base plus one 4×4 min high-aerobic interval session weekly to lift your age-80 reserve above \(String(format: "%.0f", vo2At80 + 4)) mL/kg/min."
        } else if ageDelta <= -5 {
            prescription = "Your cardiovascular reserve tracks \(abs(ageDelta)) years younger than your age—keep 2–3 weekly aerobic sessions to lock in steep trail freedom past 80."
        } else {
            prescription = "Consistent weekly Z2 volume plus one threshold brick cuts age-related VO2 decline nearly in half (~5.5% vs ~10% per decade)."
        }

        return CardioAgeReport(
            chronologicalAge: age,
            cardioAge: cardioAge,
            ageDeltaYears: ageDelta,
            vo2Max: resolvedVO2,
            isVO2Estimated: isEstimated,
            vo2SourceLabel: sourceLabel,
            percentileForAge: percentile,
            topPercent: topPercent,
            tier: tier,
            projectedVO2At80: vo2At80,
            sedentaryVO2At80: sedAt80,
            trajectoryPoints: points,
            milestones: milestones,
            actionPrescription: prescription
        )
    }

    /// Evaluates Grip Strength, Normalized Strength Index (NSI), and Axial Bone/Tendon resilience.
    public static func evaluateStructuralResilience(
        profile: AthleteProfile,
        entries: [StructuralResilienceEntry],
        sessions: [RaceSession],
        healthspan: HealthspanSnapshot
    ) -> StructuralResilienceReport {
        let sorted = entries.sorted { $0.date > $1.date }
        let latestHang = sorted.compactMap(\.deadHangSeconds).first
        let latestGripKg = sorted.compactMap(\.gripDynamometerKg).first
        let latestFarmersEntry = sorted.first { $0.farmersHoldSeconds != nil }
        let latestSquatRatio = sorted.compactMap(\.squatToBodyweightRatio).first
        let latestHingeRatio = sorted.compactMap(\.hingeToBodyweightRatio).first

        let sex = profile.biologicalSex == .unspecified
            ? BiologicalSexReference.inferred(from: profile.division)
            : profile.biologicalSex

        // 1. Grip Score (dead hang, dynamometer, or farmers hold)
        var gripCandidates: [Double] = []
        if let hang = latestHang {
            let anchors: (p60: Double, p80: Double, p95: Double) = switch sex {
            case .female: (20, 40, 60)
            case .male: (30, 60, 90)
            case .unspecified: (25, 50, 75)
            }
            gripCandidates.append(interpolatedScore(value: Double(hang), low: anchors.p60, mid: anchors.p80, high: anchors.p95))
        }
        if let kg = latestGripKg {
            let anchors: (p60: Double, p80: Double, p95: Double) = switch sex {
            case .female: (21, 28, 36)
            case .male: (35, 45, 55)
            case .unspecified: (28, 36, 46)
            }
            gripCandidates.append(interpolatedScore(value: kg, low: anchors.p60, mid: anchors.p80, high: anchors.p95))
        }
        var farmersSummary: String?
        if let fSec = latestFarmersEntry?.farmersHoldSeconds {
            let load = latestFarmersEntry?.farmersHoldLoadKgPerHand
            if let load, load > 0 {
                let loadLabel = profile.useMetricUnits
                    ? "2×\(Int(load.rounded())) kg"
                    : "2×\(Int((load * 2.20462).rounded())) lb"
                farmersSummary = "\(fSec)s @ \(loadLabel)"
            } else {
                farmersSummary = "\(fSec)s hold"
            }
            gripCandidates.append(interpolatedScore(value: Double(fSec), low: 35, mid: 60, high: 90))
        }

        let hasLogged = !gripCandidates.isEmpty || latestSquatRatio != nil || latestHingeRatio != nil
        let gripScore = gripCandidates.isEmpty
            ? 55
            : Int(min(99, max(25, (gripCandidates.reduce(0, +) / Double(gripCandidates.count)).rounded())))

        // 2. Lower-Body Normalized Strength Index
        let sledScore = interpolatedScore(value: profile.sledPushToBodyweightRatio, low: 1.4, mid: 2.0, high: 2.6)
        var lowerComponents: [Double] = [sledScore]
        if let sq = latestSquatRatio {
            let targetMid: Double = (sex == .female) ? 1.15 : 1.45
            lowerComponents.append(interpolatedScore(value: sq, low: targetMid * 0.72, mid: targetMid, high: targetMid * 1.32))
        }
        if let hg = latestHingeRatio {
            let targetMid: Double = (sex == .female) ? 1.35 : 1.75
            lowerComponents.append(interpolatedScore(value: hg, low: targetMid * 0.72, mid: targetMid, high: targetMid * 1.30))
        }
        let lowerBodyNSI = Int(min(99, max(30, (lowerComponents.reduce(0, +) / Double(lowerComponents.count)).rounded())))

        // 3. Axial Bone & Tendon Resilience (weekly strength frequency + carries/sleds/lunges in recent 14d)
        let twoWeeksAgo = Date().addingTimeInterval(-14 * 86400)
        let recentLoadedStations = sessions
            .filter { !$0.isDemoData && $0.date >= twoWeeksAgo }
            .flatMap(\.segments)
            .filter {
                if case .station(let st) = $0.kind {
                    return st == .sledPush || st == .sledPull || st == .farmersCarry || st == .sandbagLunges
                }
                return false
            }
            .count
        let freqBase = min(70.0, Double(healthspan.weeklyStrengthSessions) * 32.0)
        let axialBonus = min(28.0, Double(recentLoadedStations) * 4.5 + (latestFarmersEntry != nil ? 10.0 : 0.0))
        let axialBoneLoadScore = Int(min(99, max(35, (freqBase + axialBonus).rounded())))

        let overall = Int((Double(gripScore) * 0.40 + Double(lowerBodyNSI) * 0.35 + Double(axialBoneLoadScore) * 0.25).rounded())
        let tierLabel: String
        if overall >= 85 {
            tierLabel = "IRONCLAD"
        } else if overall >= 72 {
            tierLabel = "RESILIENT"
        } else if overall >= 58 {
            tierLabel = "BUILDING"
        } else {
            tierLabel = "FOUNDATION"
        }

        let carryoverNote: String
        if gripScore < 65 {
            carryoverNote = "Log a 60s dead hang or heavy farmers hold twice weekly to prevent forearm pump on Sled Pull, SkiErg, and Farmers Carry."
        } else if lowerBodyNSI < 70 {
            carryoverNote = "Adding heavy split squats and sled drives protects late-race knee stability on Sandbag Lunges and Runs 6–8."
        } else {
            carryoverNote = "Strong grip and \(String(format: "%.2f", profile.sledPushToBodyweightRatio))× BW sled leverage translate directly into faster Sled Pull & Farmers splits."
        }

        let longevityNote = axialBoneLoadScore >= 75
            ? "Loaded carries and sled work provide ideal mechanical tension for bone mineral density and lifelong fall resilience."
            : "Aim for 2+ weekly loaded strength/carry sessions—grip strength and axial loading are two of the strongest predictors of healthy aging."

        return StructuralResilienceReport(
            overallScore: overall,
            tierLabel: tierLabel,
            gripScore: gripScore,
            lowerBodyNSI: lowerBodyNSI,
            axialBoneLoadScore: axialBoneLoadScore,
            latestDeadHangSeconds: latestHang,
            latestFarmersHoldSummary: farmersSummary,
            latestGripKg: latestGripKg,
            sledToBodyweightRatio: profile.sledPushToBodyweightRatio,
            hyroxCarryoverNote: carryoverNote,
            longevityNote: longevityNote,
            hasLoggedBenchmarks: hasLogged
        )
    }

    // MARK: - Math Helpers

    private static func interpolatedScore(value: Double, low: Double, mid: Double, high: Double) -> Double {
        if value <= low {
            return max(25.0, 58.0 * (value / max(0.01, low)))
        }
        if value <= mid {
            let t = (value - low) / max(0.01, mid - low)
            return 58.0 + t * 22.0
        }
        if value <= high {
            let t = (value - mid) / max(0.01, high - mid)
            return 80.0 + t * 15.0
        }
        return min(99.0, 95.0 + ((value - high) / max(0.01, high)) * 12.0)
    }

    /// Standard Normal CDF via Abramowitz & Stegun approximation.
    private static func normalCDF(_ z: Double) -> Double {
        let sign = z < 0 ? -1.0 : 1.0
        let x = abs(z) / sqrt(2.0)
        let t = 1.0 / (1.0 + 0.3275911 * x)
        let y = 1.0 - (((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t) * exp(-x * x)
        return 0.5 * (1.0 + sign * y)
    }
}
