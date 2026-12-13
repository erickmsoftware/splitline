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
    var recentRunMinutes7d: Double = 0
    var recentStrengthMinutes7d: Double = 0

    private let store = HKHealthStore()

    func requestAuthorizationAndRefresh() async {
        guard isAvailable else {
            statusLabel = "Simulator (Simulated Metrics)"
            return
        }

        let readTypes: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
            HKObjectType.quantityType(forIdentifier: .restingHeartRate)!,
            HKObjectType.workoutType()
        ]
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
        async let hrv = fetchLatestQuantity(identifier: .heartRateVariabilitySDNN, unit: .secondUnit(with: .milli))
        async let rhr = fetchLatestQuantity(identifier: .restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        async let workouts = fetchRecentWorkoutMinutes()

        latestHRV = await hrv
        if let rhrVal = await rhr {
            latestRHR = Int(rhrVal.rounded())
        }
        let (runMins, strengthMins) = await workouts
        recentRunMinutes7d = runMins
        recentStrengthMinutes7d = strengthMins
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

    private func fetchRecentWorkoutMinutes() async -> (Double, Double) {
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: sevenDaysAgo, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: 100, sortDescriptors: nil) { _, samples, _ in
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
