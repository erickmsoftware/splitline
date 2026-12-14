import Foundation
import HealthKit
import Observation
import SplitlineCore

@MainActor
@Observable
final class HealthKitManager {
    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    var isAuthorized: Bool = false
    var statusLabel: String = HKHealthStore.isHealthDataAvailable() ? "Not Connected" : "Unavailable on Simulator"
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
    var recentRunMinutes7d: Double = 0
    var recentStrengthMinutes7d: Double = 0
    var recentRunMinutes28d: Double = 0
    var recentStrengthMinutes28d: Double = 0

    private let store = HKHealthStore()

    var zoneMinutes7d: (low: Double, mid: Double, high: Double)? {
        nil
    }

    func requestAuthorizationAndRefresh() async {
        guard isAvailable else {
            statusLabel = "Simulator (Simulated Metrics)"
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

        let shareTypes: Set<HKSampleType> = [
            HKObjectType.workoutType()
        ]

        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            isAuthorized = true
            statusLabel = "Connected · Apple Health"
            await refreshRecentMetrics()
        } catch {
            statusLabel = "Permission Declined"
        }
    }

    func refreshRecentMetrics() async {
        guard isAvailable else { return }
        let msUnit = HKUnit.secondUnit(with: .milli)
        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        let vo2Unit = HKUnit.literUnit(with: .milli).unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute()))

        async let hrvStats = fetchQuantityStats30d(identifier: .heartRateVariabilitySDNN, unit: msUnit)
        async let rhrStats = fetchQuantityStats30d(identifier: .restingHeartRate, unit: bpmUnit)
        async let sleepHrs = fetchLastNightSleepHours()
        async let vo2Val = fetchLatestQuantity(identifier: .vo2Max, unit: vo2Unit)
        async let weightVal = fetchLatestQuantity(identifier: .bodyMass, unit: .gramUnit(with: .kilo))
        async let heightVal = fetchLatestQuantity(identifier: .height, unit: .meterUnit(with: .centi))
        async let respVal = fetchLatestQuantity(identifier: .respiratoryRate, unit: bpmUnit)
        async let workouts7d = fetchWorkoutMinutes(daysBack: 7)
        async let workouts28d = fetchWorkoutMinutes(daysBack: 28)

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

        let (run28, strength28) = await workouts28d
        recentRunMinutes28d = run28
        recentStrengthMinutes28d = strength28
    }

    func saveHybridWorkout(session: RaceSession) async {
        guard isAvailable && isAuthorized && session.totalDuration >= 1 else { return }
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
            let query = HKSampleQuery(sampleType: qType, predicate: predicate, limit: 240, sortDescriptors: [sort]) { _, samples, _ in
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
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: 100, sortDescriptors: [sort]) { _, samples, _ in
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
                let totalSeconds = merged.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) }
                continuation.resume(returning: totalSeconds > 900 ? totalSeconds / 3600.0 : nil)
            }
            store.execute(query)
        }
    }

    private func fetchWorkoutMinutes(daysBack: Int) async -> (Double, Double) {
        let start = Calendar.current.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: 200, sortDescriptors: nil) { _, samples, _ in
                var runMins = 0.0
                var strengthMins = 0.0
                for sample in (samples as? [HKWorkout]) ?? [] {
                    let mins = sample.duration / 60.0
                    switch sample.workoutActivityType {
                    case .running, .trackAndField:
                        runMins += mins
                    case .traditionalStrengthTraining, .functionalStrengthTraining, .crossTraining, .mixedCardio:
                        strengthMins += mins
                    default:
                        break
                    }
                }
                continuation.resume(returning: (runMins, strengthMins))
            }
            store.execute(query)
        }
    }
}
