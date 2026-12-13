import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID: String = StoreKitManager.annualProductID

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerBlock
                    featureMatrix
                    pricingOptions
                    ctaBlock
                    #if DEBUG
                    debugToggle
                    #endif
                }
                .padding(16)
            }
            .background(SplitlineTheme.obsidian.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
        }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("SPLITLINE PRO", color: SplitlineTheme.volt)
            Text("Race-day execution across Apple Watch & Garmin.")
                .font(.title2.weight(.bold))
                .foregroundStyle(SplitlineTheme.chalk)
            Text("Everything you need to cut Roxzone waste, pace compromised runs accurately, and unify Garmin + Apple telemetry.")
                .font(.subheadline)
                .foregroundStyle(SplitlineTheme.slate)
        }
    }

    private var featureMatrix: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                featureRow("Compromised Run Drift Analytics", "Pinpoint exact stations causing late-race pace fade")
                HairlineDivider()
                featureRow("Dual-Watch Plan Sync", "Push split targets to Apple Watch & Garmin Connect IQ")
                HairlineDivider()
                featureRow("Binary Garmin .FIT Import & Export", "Round-trip lap telemetry without Garmin Connect+")
                HairlineDivider()
                featureRow("Concurrent Load Prescription", "Balance 7-day aerobic & muscular fatigue before race day")
            }
        }
    }

    private func featureRow(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(SplitlineTheme.volt)
                .padding(.top, 3)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
            }
        }
    }

    private var pricingOptions: some View {
        VStack(spacing: 10) {
            if appState.storeKit.products.isEmpty {
                planTile(
                    id: StoreKitManager.annualProductID,
                    title: "Annual Pro",
                    price: "$79.99 / year",
                    badge: "7-DAY FREE TRIAL · BEST VALUE"
                )
                planTile(
                    id: StoreKitManager.monthlyProductID,
                    title: "Monthly Pro",
                    price: "$12.99 / month",
                    badge: "FLEXIBLE"
                )
            } else {
                ForEach(appState.storeKit.products, id: \.id) { product in
                    let isAnnual = product.id == StoreKitManager.annualProductID
                    planTile(
                        id: product.id,
                        title: product.displayName,
                        price: product.displayPrice + (isAnnual ? " / year" : " / month"),
                        badge: isAnnual ? "7-DAY FREE TRIAL · BEST VALUE" : "MONTHLY"
                    )
                }
            }
        }
    }

    private func planTile(id: String, title: String, price: String, badge: String) -> some View {
        let selected = selectedProductID == id
        return Button {
            selectedProductID = id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge)
                        .font(SplitlineTheme.chronoDigits(9.5, weight: .bold))
                        .foregroundStyle(selected ? SplitlineTheme.volt : SplitlineTheme.slate)
                    Text(title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SplitlineTheme.chalk)
                }
                Spacer()
                Text(price)
                    .font(SplitlineTheme.chronoDigits(15, weight: .bold))
                    .foregroundStyle(SplitlineTheme.chalk)
            }
            .padding(14)
            .background(selected ? SplitlineTheme.surfaceElevated : SplitlineTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(selected ? SplitlineTheme.volt : SplitlineTheme.hairline, lineWidth: selected ? 1.5 : 0.75)
            )
        }
        .buttonStyle(.plain)
    }

    private var ctaBlock: some View {
        VStack(spacing: 10) {
            HardwareVoltButton(title: appState.storeKit.isLoading ? "Processing..." : "Continue") {
                Task {
                    if let product = appState.storeKit.products.first(where: { $0.id == selectedProductID }) {
                        let ok = await appState.storeKit.purchase(product)
                        if ok { dismiss() }
                    } else {
                        await appState.storeKit.loadProducts()
                    }
                }
            }

            Button("Restore Purchases") {
                Task {
                    await appState.storeKit.restorePurchases()
                    if appState.storeKit.effectiveProAccess { dismiss() }
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(SplitlineTheme.slate)

            if !appState.storeKit.statusMessage.isEmpty {
                Text(appState.storeKit.statusMessage)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.amber)
            }
        }
    }

    #if DEBUG
    private var debugToggle: some View {
        ChronoPanel {
            Toggle("DEBUG: Simulate Pro Entitlement", isOn: Bindable(appState.storeKit).debugSimulatePro)
                .font(.caption.weight(.semibold))
                .foregroundStyle(SplitlineTheme.amber)
                .tint(SplitlineTheme.volt)
        }
    }
    #endif
}
