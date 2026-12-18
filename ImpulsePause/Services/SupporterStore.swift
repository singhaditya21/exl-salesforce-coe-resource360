import Foundation
import StoreKit

@MainActor
@Observable
final class SupporterStore {
    static let shared = SupporterStore()

    enum ProductID {
        static let coffeeTip = "com.adityasingh.ImpulsePause.tip.coffee"
        static let boostTip = "com.adityasingh.ImpulsePause.tip.boost"
        static let lifetimeSupporter = "com.adityasingh.ImpulsePause.supporter.lifetime"

        static let all: [String] = [coffeeTip, boostTip, lifetimeSupporter]
    }

    enum StorageKey {
        static let supporterUnlocked = "impulsePause.supporter.lifetimeUnlocked"
        static let tipCount = "impulsePause.supporter.tipCount"
    }

    private(set) var products: [Product] = []
    private(set) var isLoadingProducts: Bool = false
    private(set) var purchaseInFlightID: String?
    private(set) var hasLifetimeSupporterBadge: Bool
    private(set) var totalTipsSent: Int
    var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, startListener: Bool = true) {
        self.hasLifetimeSupporterBadge = defaults.bool(forKey: StorageKey.supporterUnlocked)
        self.totalTipsSent = defaults.integer(forKey: StorageKey.tipCount)

        if startListener {
            updatesTask = Task { [weak self] in
                for await verification in Transaction.updates {
                    guard let self else { return }
                    await self.handle(verificationResult: verification)
                }
            }
        }
    }

    func loadProductsAndEntitlements() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }

        do {
            let fetched = try await Product.products(for: ProductID.all)
            products = fetched.sorted { $0.price < $1.price }
        } catch {
            products = []
        }

        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var unlocked = UserDefaults.standard.bool(forKey: StorageKey.supporterUnlocked)
        for await result in Transaction.currentEntitlements {
            if case let .verified(transaction) = result,
               transaction.productID == ProductID.lifetimeSupporter,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        hasLifetimeSupporterBadge = unlocked
        UserDefaults.standard.set(unlocked, forKey: StorageKey.supporterUnlocked)
    }

    func purchase(_ product: Product) async {
        purchaseInFlightID = product.id
        statusMessage = nil
        defer { purchaseInFlightID = nil }

        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verification):
                await handle(verificationResult: verification)
            case .pending:
                statusMessage = "Purchase is pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = "Purchase could not be completed: \(error.localizedDescription)"
        }
    }

    func restorePurchases() async {
        statusMessage = nil
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = hasLifetimeSupporterBadge
                ? "Lifetime Supporter Badge restored!"
                : "No previous Supporter purchases found on this Apple Account."
        } catch {
            statusMessage = "Could not sync with App Store: \(error.localizedDescription)"
        }
    }

    private func handle(verificationResult: VerificationResult<Transaction>) async {
        guard case let .verified(transaction) = verificationResult else {
            statusMessage = "Transaction verification failed."
            return
        }

        if transaction.productID == ProductID.lifetimeSupporter {
            let active = transaction.revocationDate == nil
            hasLifetimeSupporterBadge = active
            UserDefaults.standard.set(active, forKey: StorageKey.supporterUnlocked)
            statusMessage = "Thank you! Lifetime Indie Supporter Badge unlocked."
        } else {
            totalTipsSent += 1
            UserDefaults.standard.set(totalTipsSent, forKey: StorageKey.tipCount)
            statusMessage = "Thank you so much for supporting independent offline software!"
        }

        await transaction.finish()
    }
}
