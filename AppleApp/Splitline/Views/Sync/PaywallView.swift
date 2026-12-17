import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var selectedProductID: String = StoreKitManager.annualProductID
    @State private var showingManageSubscriptions = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerBlock
                    featureMatrix
                    if appState.storeKit.effectiveProAccess {
                        proActiveCard
                        legalLinksRow
                    } else {
                        pricingOptions
                        ctaBlock
                    }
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
                    Button(L10n.t("Close", locale: locale)) { dismiss() }
                        .foregroundStyle(SplitlineTheme.slate)
                }
            }
            .manageSubscriptionsSheet(isPresented: $showingManageSubscriptions)
            .task {
                if appState.storeKit.products.isEmpty && !appState.storeKit.isLoading {
                    await appState.storeKit.loadProducts()
                }
            }
        }
    }

    private var proActiveCard: some View {
        ChronoPanel(elevated: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    MicroLabel("SUBSCRIPTION STATUS", color: SplitlineTheme.mint)
                    Spacer()
                    StatusBadge(text: "PRO ACTIVE", tint: SplitlineTheme.mint, filled: true)
                }
                Text(L10n.t("All Watch Pacing Sync, Station Benchmarks, Voice Logging & Recovery Diagnostics are unlocked.", locale: locale))
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.chalk)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    HardwareGhostButton(title: L10n.t("Manage Plan", locale: locale), systemImage: "gearshape", tint: SplitlineTheme.cyan) {
                        showingManageSubscriptions = true
                    }
                    HardwareVoltButton(title: L10n.t("Done", locale: locale)) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("SPLITLINE PRO", color: SplitlineTheme.volt)
            Text(L10n.t("Race-day execution across Apple Watch & Garmin.", locale: locale))
                .font(.title2.weight(.bold))
                .foregroundStyle(SplitlineTheme.chalk)
            Text(L10n.t("Everything you need to cut Roxzone waste, pace compromised runs accurately, and unify Garmin + Apple telemetry.", locale: locale))
                .font(.subheadline)
                .foregroundStyle(SplitlineTheme.slate)
        }
    }

    private var featureMatrix: some View {
        ChronoPanel {
            VStack(alignment: .leading, spacing: 12) {
                featureRow("Watch Workouts & Ghost Pacer", "Send today's workout, easy-day swaps & race-vs-best pacing to Garmin + Apple Watch")
                HairlineDivider()
                featureRow("Smart Recovery & Time-Saving Insights", "Readiness, leg freshness, cardio vs. leg fade breakdown & fastest ways to shave minutes")
                HairlineDivider()
                featureRow("8-Station Visual Form & Judge Guides", "Illustrated technique guides, Pass vs. No-Rep diagrams & division weight specs")
                HairlineDivider()
                featureRow("Unlimited Logs, Voice Log & Garmin .FIT", "Speak workouts to log them, unlimited race history, .FIT import/export & iCloud backup")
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
                Text(L10n.t(title, locale: locale))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SplitlineTheme.chalk)
                Text(L10n.t(detail, locale: locale))
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.slate)
            }
        }
    }

    private func freeTrialLabel(for product: Product) -> String? {
        guard appState.storeKit.eligibleIntroProductIDs.contains(product.id),
              let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial
        else {
            return nil
        }
        let value = offer.period.value
        switch offer.period.unit {
        case .day:
            return "\(value)-Day Free Trial"
        case .week:
            return value == 1 ? "7-Day Free Trial" : "\(value)-Week Free Trial"
        case .month:
            return value == 1 ? "1-Month Free Trial" : "\(value)-Month Free Trial"
        case .year:
            return value == 1 ? "1-Year Free Trial" : "\(value)-Year Free Trial"
        @unknown default:
            return "Free Trial"
        }
    }

    private var pricingOptions: some View {
        VStack(spacing: 10) {
            if appState.storeKit.products.isEmpty {
                ChronoPanel {
                    VStack(spacing: 12) {
                        if appState.storeKit.isLoading {
                            ProgressView()
                                .tint(SplitlineTheme.volt)
                            Text(L10n.t("Loading App Store plans…", locale: locale))
                                .font(.caption)
                                .foregroundStyle(SplitlineTheme.slate)
                        } else {
                            Image(systemName: "icloud.slash")
                                .font(.title3)
                                .foregroundStyle(SplitlineTheme.amber)
                            Text(L10n.t("App Store pricing unavailable", locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SplitlineTheme.chalk)
                            HardwareGhostButton(title: L10n.t("Retry Loading Plans", locale: locale), systemImage: "arrow.clockwise", tint: SplitlineTheme.cyan) {
                                Task { await appState.storeKit.loadProducts() }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
            } else {
                ForEach(appState.storeKit.products, id: \.id) { product in
                    let isAnnual = product.id == StoreKitManager.annualProductID
                    let trial = freeTrialLabel(for: product)
                    let badge = if let trial {
                        "\(trial.uppercased()) · \(L10n.t("BEST VALUE", locale: locale))"
                    } else if isAnnual {
                        L10n.t("ANNUAL · BEST VALUE", locale: locale)
                    } else {
                        L10n.t("MONTHLY", locale: locale)
                    }
                    let unit = isAnnual ? L10n.t("/ year", locale: locale) : L10n.t("/ month", locale: locale)
                    planTile(
                        id: product.id,
                        title: product.displayName,
                        price: "\(product.displayPrice) \(unit)",
                        badge: badge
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

    private var selectedProduct: Product? {
        appState.storeKit.products.first(where: { $0.id == selectedProductID })
    }

    private var subscriptionDisclosureText: String {
        guard let product = selectedProduct else {
            return L10n.t("Subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Apple Account Settings.", locale: locale)
        }
        let isAnnual = product.id == StoreKitManager.annualProductID
        let periodUnit = isAnnual ? L10n.t("/ year", locale: locale) : L10n.t("/ month", locale: locale)
        let priceText = "\(product.displayPrice) \(periodUnit)"
        let title = product.displayName

        if let trial = freeTrialLabel(for: product) {
            return "\(title): \(trial.lowercased()), then \(priceText). \(L10n.t("Renews automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Apple Account Settings.", locale: locale))"
        } else {
            return "\(title): \(priceText). \(L10n.t("Payment is charged to your Apple Account at confirmation of purchase and renews automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Apple Account Settings.", locale: locale))"
        }
    }

    private var ctaBlock: some View {
        VStack(spacing: 10) {
            let ctaTitle: String = {
                if appState.storeKit.isLoading {
                    return L10n.t("Processing...", locale: locale)
                }
                if let product = selectedProduct {
                    if let trial = freeTrialLabel(for: product) {
                        return "\(L10n.t("Start", locale: locale)) \(trial)"
                    }
                    return product.id == StoreKitManager.annualProductID
                        ? L10n.t("Subscribe Annual", locale: locale)
                        : L10n.t("Subscribe Monthly", locale: locale)
                }
                return L10n.t("Retry Loading Plans", locale: locale)
            }()
            HardwareVoltButton(title: ctaTitle) {
                Task {
                    if let product = selectedProduct {
                        let ok = await appState.storeKit.purchase(product)
                        if ok { dismiss() }
                    } else {
                        await appState.storeKit.loadProducts()
                    }
                }
            }
            .disabled(appState.storeKit.isLoading)

            Button(L10n.t("Restore Purchases", locale: locale)) {
                Task {
                    await appState.storeKit.restorePurchases()
                    if appState.storeKit.effectiveProAccess { dismiss() }
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(SplitlineTheme.slate)
            .disabled(appState.storeKit.isLoading)

            if !appState.storeKit.statusMessage.isEmpty {
                Text(appState.storeKit.statusMessage)
                    .font(.caption)
                    .foregroundStyle(SplitlineTheme.amber)
            }

            Text(subscriptionDisclosureText)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundStyle(SplitlineTheme.slate)
                .padding(.top, 4)

            legalLinksRow
        }
    }

    private var legalLinksRow: some View {
        HStack(spacing: 16) {
            if let termsURL = URL(string: "https://erickmsoftware.github.io/splitline/terms.html") {
                Link(L10n.t("Terms of Use", locale: locale), destination: termsURL)
            }
            if let privacyURL = URL(string: "https://erickmsoftware.github.io/splitline/privacy.html") {
                Link(L10n.t("Privacy Policy", locale: locale), destination: privacyURL)
            }
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(SplitlineTheme.cyan)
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
