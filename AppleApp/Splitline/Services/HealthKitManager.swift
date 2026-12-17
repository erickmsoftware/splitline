import Foundation
import HealthKit
import Observation
import SplitlineCore

@MainActor
@Observable
final class HealthKitManager {
    private static let authFlagKey = "splitline_hk_authorized_v1"

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    var isAuthorized: Bool = false
    var statusLabel: String = HKHealthStore.isHealthDataAvailable() ? "Not Connected" : "Unavailable on This Device"
    var latestHRV: Double?
    var latestRHR: Int?
    var hrvBaseline30d: Double?
    var hrvStdDev30d: Double?
    var rhrBaseline30d: Double?
    var latestSleepHours: Double?
    var latestVO2Max: Double?
    var latestWeightKg: Double?
    var latestHeightCm: Double?
    var latestRespiratoryRate: Double?
    var biologicalSex: BiologicalSexReference?
    var recentRunMinutes7d: Double = 0
    var recentStrengthMinutes7d: Double = 0
    var recentRunMinutesWeekToDate: Double = 0
    var recentStrengthMinutesWeekToDate: Double = 0
    var recentRunMinutes28d: Double = 0
    var recentStrengthMinutes28d: Double = 0
    var zoneMinutes7d: (low: Double, mid: Double, high: Double)?

    private let store = HKHealthStore()

    init() {
        restoreAuthorizationState()
    }

    func restoreAuthorizationState() {
        guard isAvailable else {
            isAuthorized = false
            statusLabel = "Unavailable on This Device"
            return
        }
        let authStatus = store.authorizationStatus(for: .workoutType())
        let savedFlag = UserDefaults.standard.bool(forKey: Self.authFlagKey)
        if authStatus == .sharingAuthorized {
            isAuthorized = true
            statusLabel = "Connected · Apple Health"
        } else if authStatus == .sharingDenied {
            isAuthorized = false
            UserDefaults.standard.set(false, forKey: Self.authFlagKey)
            statusLabel = "Permissions Off in Apple Health"
        } else if savedFlag {
            isAuthorized = true
            statusLabel = "Read Access Active · Apple Health"
        }
    }

    func requestAuthorizationAndRefresh(profile: AthleteProfile? = nil) async {
        guard isAvailable else {
            statusLabel = "Unavailable on This Device"
            return
        }

        var readTypes: Set<HKObjectType> = [
            HKObjectType.workoutType()
        ]
        if let hr = HKObjectType.quantityType(forIdentifier: .heartRate) { readTypes.insert(hr) }
        if let hrv = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) { readTypes.insert(hrv) }
        if let rhr = HKObjectType.quantityType(forIdentifier: .restingHeartRate) { readTypes.insert(rhr) }
        if let vo2 = HKObjectType.quantityType(forIdentifier: .vo2Max) { readTypes.insert(vo2) }
        if let mass = HKObjectType.quantityType(forIdentifier: .bodyMass) { readTypes.insert(mass) }
        if let height = HKObjectType.quantityType(forIdentifier: .height) { readTypes.insert(height) }
        if let resp = HKObjectType.quantityType(forIdentifier: .respiratoryRate) { readTypes.insert(resp) }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { readTypes.insert(sleep) }
        if let sex = HKObjectType.characteristicType(forIdentifier: .biologicalSex) { readTypes.insert(sex) }

        let shareTypes: Set<HKSampleType> = [
            HKObjectType.workoutType()
        ]

        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            let authStatus = store.authorizationStatus(for: .workoutType())
            if authStatus == .sharingDenied {
                UserDefaults.standard.set(false, forKey: Self.authFlagKey)
                isAuthorized = false
                statusLabel = "Permissions Off in Apple Health"
            } else {
                UserDefaults.standard.set(true, forKey: Self.authFlagKey)
                isAuthorized = true
                statusLabel = authStatus == .sharingAuthorized
                    ? "Connected · Apple Health"
                    : "Read Access Active · Apple Health"
                await refreshRecentMetrics(profile: profile)
            }
        } catch {
            statusLabel = "Permission Declined"
        }
    }

    func refreshRecentMetrics(profile: AthleteProfile? = nil) async {
        guard isAvailable else { return }
        let msUnit = HKUnit.secondUnit(with: .milli)
        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        let vo2Unit = HKUnit.literUnit(with: .milli).unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute()))

        let now = Date()
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        let twentyEightDaysAgo = Calendar.current.date(byAdding: .day, value: -28, to: now) ?? now
        var iso = Calendar(identifier: .iso8601)
        iso.firstWeekday = 2
        let weekComps = iso.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        let weekStart = iso.date(from: weekComps) ?? iso.startOfDay(for: now)

        async let hrvStats = fetchQuantityStats30d(identifier: .heartRateVariabilitySDNN, unit: msUnit)
        async let rhrStats = fetchQuantityStats30d(identifier: .restingHeartRate, unit: bpmUnit)
        async let sleepHrs = fetchLastNightSleepHours()
        async let vo2Val = fetchLatestQuantity(identifier: .vo2Max, unit: vo2Unit)
        async let weightVal = fetchLatestQuantity(identifier: .bodyMass, unit: .gramUnit(with: .kilo))
        async let heightVal = fetchLatestQuantity(identifier: .height, unit: .meterUnit(with: .centi))
        async let respVal = fetchLatestQuantity(identifier: .respiratoryRate, unit: bpmUnit)
        async let workouts7d = fetchWorkoutMinutes(since: sevenDaysAgo, to: now)
        async let workoutsWTD = fetchWorkoutMinutes(since: weekStart, to: now)
        async let workouts28d = fetchWorkoutMinutes(since: twentyEightDaysAgo, to: now)
        async let hrZones7d = fetchWorkoutZoneMinutes7d(profile: profile, since: sevenDaysAgo, to: now)

        let hrvRes = await hrvStats
        latestHRV = hrvRes.latest
        hrvBaseline30d = hrvRes.mean
        hrvStdDev30d = hrvRes.stdDev

        let rhrRes = await rhrStats
        if let rhrVal = rhrRes.latest {
            latestRHR = Int(rhrVal.rounded())
        }
        rhrBaseline30d = rhrRes.mean

        latestSleepHours = await sleepHrs
        latestVO2Max = await vo2Val
        latestWeightKg = await weightVal
        latestHeightCm = await heightVal
        latestRespiratoryRate = await respVal

        let (run7, strength7) = await workouts7d
        recentRunMinutes7d = run7
        recentStrengthMinutes7d = strength7

        let (runWTD, strengthWTD) = await workoutsWTD
        recentRunMinutesWeekToDate = runWTD
        recentStrengthMinutesWeekToDate = strengthWTD

        let (run28, strength28) = await workouts28d
        recentRunMinutes28d = run28
        recentStrengthMinutes28d = strength28

        zoneMinutes7d = await hrZones7d

        if let hkSex = try? store.biologicalSex().biologicalSex {
            switch hkSex {
            case .male: biologicalSex = .male
            case .female: biologicalSex = .female
            default: break
            }
        }
    }

    func saveHybridWorkout(session: RaceSession) async {
        guard isAvailable && isAuthorized && session.totalDuration >= 1 else { return }
        guard store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else { return }
        let start = session.date.addingTimeInterval(-session.totalDuration)
        let config = HKWorkoutConfiguration()
        config.activityType = .mixedCardio
        config.locationType = .indoor

        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: start)
            try await builder.endCollection(at: session.date)
            _ = try await builder.finishWorkout()
        } catch {
            // Non-fatal if user revoked write access
        }
    }

    private func fetchLatestQuantity(identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard let qType = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: qType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    private func fetchQuantityStats30d(
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit
    ) async -> (latest: Double?, mean: Double?, stdDev: Double?) {
        guard let qType = HKObjectType.quantityType(forIdentifier: identifier) else { return (nil, nil, nil) }
        let start = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictEndDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: qType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
                let values = (samples as? [HKQuantitySample] ?? []).map { $0.quantity.doubleValue(for: unit) }
                guard let latest = values.first else {
                    continuation.resume(returning: (nil, nil, nil))
                    return
                }
                let mean = values.reduce(0, +) / Double(values.count)
                let variance = values.reduce(0.0) { $0 + pow($1 - mean, 2) } / Double(max(1, values.count))
                continuation.resume(returning: (latest, mean, sqrt(variance)))
            }
            store.execute(query)
        }
    }

    private func fetchLastNightSleepHours() async -> Double? {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let start = Calendar.current.date(byAdding: .hour, value: -24, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictEndDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue
                ]
                var intervals: [(Date, Date)] = (samples as? [HKCategorySample] ?? [])
                    .filter { asleepValues.contains($0.value) && $0.endDate > $0.startDate }
                    .map { ($0.startDate, $0.endDate) }
                guard !intervals.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                intervals.sort { $0.0 < $1.0 }
                var merged: [(Date, Date)] = [intervals[0]]
                for current in intervals.dropFirst() {
                    if current.0 <= merged[merged.count - 1].1 {
                        merged[merged.count - 1].1 = max(merged[merged.count - 1].1, current.1)
                    } else {
                        merged.append(current)
                    }
                }
                // Group into sleep bouts separated by >3h awake gap and select the primary/most recent overnight bout
                var bouts: [[(Date, Date)]] = [[merged[0]]]
                for seg in merged.dropFirst() {
                    let prevEnd = bouts[bouts.count - 1].last!.1
                    if seg.0.timeIntervalSince(prevEnd) > (3 * 3600) {
                        bouts.append([seg])
                    } else {
                        bouts[bouts.count - 1].append(seg)
                    }
                }
                let primaryBout = bouts.max(by: { lhs, rhs in
                    let lDur = lhs.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) }
                    let rDur = rhs.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) }
                    return lDur < rDur
                }) ?? merged
                let totalSeconds = primaryBout.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) }
                continuation.resume(returning: totalSeconds > 900 ? totalSeconds / 3600.0 : nil)
            }
            store.execute(query)
        }
    }

    private func fetchWorkoutMinutes(since start: Date, to end: Date) async -> (Double, Double) {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                var cardioMins = 0.0
                var strengthMins = 0.0
                for sample in (samples as? [HKWorkout]) ?? [] {
                    let bundleID = sample.sourceRevision.source.bundleIdentifier.lowercased()
                    // Exclude Splitline-authored workouts to avoid double counting logged Splitline sessions
                    if bundleID.hasPrefix("com.erickmurillo.splitline") { continue }

                    let mins = sample.duration / 60.0
                    switch sample.workoutActivityType {
                    case .running, .trackAndField, .walking, .cycling, .rowing, .hiking, .elliptical, .stairClimbing, .swimming:
                        cardioMins += mins
                    case .traditionalStrengthTraining, .functionalStrengthTraining, .crossTraining, .mixedCardio, .highIntensityIntervalTraining, .coreTraining:
                        strengthMins += mins
                    default:
                        break
                    }
                }
                continuation.resume(returning: (cardioMins, strengthMins))
            }
            store.execute(query)
        }
    }

    private func fetchWorkoutZoneMinutes7d(
        profile: AthleteProfile?,
        since start: Date,
        to end: Date
    ) async -> (low: Double, mid: Double, high: Double)? {
        guard let hrType = HKObjectType.quantityType(forIdentifier: .heartRate),
              let zones = profile?.heartRateZones else {
            return nil
        }
        let z2Top = Double(zones.first(where: { $0.zone == 2 })?.upperBPM ?? 148)
        let z3Top = Double(zones.first(where: { $0.zone == 3 })?.upperBPM ?? 162)

        let workoutPred = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let workouts: [HKWorkout] = await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: workoutPred, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
            }
            store.execute(q)
        }
        guard !workouts.isEmpty else { return nil }

        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        var lowMins = 0.0
        var midMins = 0.0
        var highMins = 0.0

        for workout in workouts.prefix(12) {
            let hrPred = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate, options: .strictStartDate)
            let samples: [HKQuantitySample] = await withCheckedContinuation { continuation in
                let q = HKSampleQuery(sampleType: hrType, predicate: hrPred, limit: HKObjectQueryNoLimit, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]) { _, res, _ in
                    continuation.resume(returning: (res as? [HKQuantitySample]) ?? [])
                }
                store.execute(q)
            }
            guard !samples.isEmpty else { continue }
            let durMins = workout.duration / 60.0
            let perSampleMins = durMins / Double(samples.count)
            for s in samples {
                let bpm = s.quantity.doubleValue(for: bpmUnit)
                if bpm <= z2Top {
                    lowMins += perSampleMins
                } else if bpm <= z3Top {
                    midMins += perSampleMins
                } else {
                    highMins += perSampleMins
                }
            }
        }

        return (lowMins + midMins + highMins) >= 10 ? (lowMins, midMins, highMins) : nil
    }
}
