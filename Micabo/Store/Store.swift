import Foundation
import StoreKit

/// Micabo Premium, sold through the App Store.
///
/// The products are the subscriptions the previous Micabo app already sold, in the same
/// subscription group, so a learner who subscribed there is Premium here without doing anything.
@MainActor
final class Store: ObservableObject {
    static let yearlyID = "com.micabo.app.pro.yearly"
    static let weeklyID = "com.micabo.app.pro.weekly"
    /// Not sold here, but someone who holds it is Premium.
    static let discountID = "com.micabo.app.pro.yearly.discount"

    static let sold = [yearlyID, weeklyID]
    static let premium: Set<String> = [yearlyID, weeklyID, discountID]

    enum Outcome: Equatable {
        case purchased
        case cancelled
        /// Waiting for an approval (Ask to Buy, the bank): Premium opens by itself later.
        case pending
        case failed(String)
    }

    enum Catalog: Equatable {
        case loading
        case ready
        case unavailable
    }

    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var trialEligible: Set<String> = []
    @Published private(set) var catalog: Catalog = .loading
    @Published private(set) var isPremium = false

    private var updates: Task<Void, Never>?

    /// Listens for renewals, refunds and purchases approved outside the app.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refresh()
            }
        }
    }

    /// Reads the prices of this storefront.
    func load() async {
        if catalog == .unavailable { catalog = .loading }
        do {
            let list = try await Product.products(for: Self.sold)
            var found: [String: Product] = [:]
            var eligible: Set<String> = []
            for product in list {
                found[product.id] = product
                if let subscription = product.subscription,
                   subscription.introductoryOffer?.paymentMode == .freeTrial,
                   await subscription.isEligibleForIntroOffer {
                    eligible.insert(product.id)
                }
            }
            products = found
            trialEligible = eligible
            catalog = found.isEmpty ? .unavailable : .ready
        } catch {
            if products.isEmpty { catalog = .unavailable }
        }
    }

    /// Re-reads what the App Store says this Apple account owns.
    func refresh() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement else { continue }
            if Self.premium.contains(transaction.productID), transaction.revocationDate == nil {
                active = true
            }
        }
        isPremium = active
    }

    /// Buys a plan. `account` ties the purchase to the signed-in account when there is one.
    func buy(_ productID: String, account: UUID?) async -> Outcome {
        guard let product = products[productID] else {
            return .failed(String(localized: "This plan is not available right now."))
        }
        var options: Set<Product.PurchaseOption> = []
        if let account {
            options.insert(.appAccountToken(account))
        }
        do {
            let result = try await product.purchase(options: options)
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed(String(localized: "The App Store could not verify this purchase."))
                }
                await transaction.finish()
                await refresh()
                isPremium = true
                return .purchased
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed(String(localized: "The purchase did not go through."))
            }
        } catch {
            if error is URLError {
                return .failed(String(localized: "Check your connection and try again."))
            }
            return .failed(String(localized: "The purchase did not go through. You have not been charged."))
        }
    }

    /// Asks the App Store again for past purchases. True when Premium was found.
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refresh()
        return isPremium
    }

    // MARK: Wording

    func price(_ productID: String) -> String? {
        products[productID]?.displayPrice
    }

    /// The yearly price brought back to one month, in the currency of the storefront.
    var yearlyPerMonth: String? {
        guard let product = products[Self.yearlyID] else { return nil }
        return (product.price / 12).formatted(product.priceFormatStyle)
    }

    /// "3 days", when this Apple account can still have the free trial of the plan.
    func trial(_ productID: String) -> String? {
        guard trialEligible.contains(productID),
              let offer = products[productID]?.subscription?.introductoryOffer else { return nil }
        return Self.length(offer.period)
    }

    private static func length(_ period: Product.SubscriptionPeriod) -> String {
        let count = period.value
        switch period.unit {
        case .day: return count == 1 ? String(localized: "1 day") : String(localized: "\(count) days")
        case .week: return count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
        case .month: return count == 1 ? String(localized: "1 month") : String(localized: "\(count) months")
        case .year: return count == 1 ? String(localized: "1 year") : String(localized: "\(count) years")
        @unknown default: return count == 1 ? String(localized: "1 period") : String(localized: "\(count) periods")
        }
    }
}
