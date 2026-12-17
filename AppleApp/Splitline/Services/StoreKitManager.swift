import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class StoreKitManager {
    static let annualProductID = "com.erickmurillo.splitline.pro.annual"
    static let monthlyProductID = "com.erickmurillo.splitline.pro.monthly"

    var products: [Product] = []
    var eligibleIntroProductIDs: Set<String> = []
    var isProUnlocked: Bool = false
    var activeProductID: String?
    var isLoading: Bool = false
    var statusMessage: String = ""

    #if DEBUG
    var debugSimulatePro: Bool = false
    #endif

    var effectiveProAccess: Bool {
        #if DEBUG
        if debugSimulatePro { return true }
        #endif
        return isProUnlocked
    }

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            await self?.listenForTransactions()
        }
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refreshEntitlements()
        }
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: [Self.annualProductID, Self.monthlyProductID])
            products = loaded.sorted { $0.price > $1.price }
            var eligible: Set<String> = []
            for product in products {
                if let sub = product.subscription, await sub.isEligibleForIntroOffer {
                    eligible.insert(product.id)
                }
            }
            eligibleIntroProductIDs = eligible
        } catch {
            statusMessage = "StoreKit catalog unavailable offline"
        }
    }

    func purchase(_ product: Product) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                statusMessage = "Splitline Pro active"
                return true
            case .userCancelled:
                statusMessage = "Purchase cancelled"
                return false
            case .pending:
                statusMessage = "Purchase pending approval"
                return false
            @unknown default:
                return false
            }
        } catch {
            statusMessage = "Purchase failed: \(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = effectiveProAccess ? "Purchases restored" : "No active subscription found"
        } catch {
            statusMessage = "Restore failed: \(error.localizedDescription)"
        }
    }

    func refreshEntitlements() async {
        var unlocked = false
        var activeID: String?
        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result) {
                if transaction.productID == Self.annualProductID || transaction.productID == Self.monthlyProductID {
                    unlocked = true
                    activeID = transaction.productID
                }
            }
        }
        isProUnlocked = unlocked
        activeProductID = activeID
    }

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            if let transaction = try? checkVerified(result) {
                await transaction.finish()
                await refreshEntitlements()
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreKitError.notEntitled
        case .verified(let signed):
            return signed
        }
    }
}
