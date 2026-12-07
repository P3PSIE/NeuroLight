//
//  FlareSubscriptionService.swift
//  Flare (Native iOS) — StoreKit 2 Subscriptions + Local Xcode .storekit Testing
//

import Foundation
import StoreKit
import Combine

@MainActor
final class FlareSubscriptionService: ObservableObject {
    static let shared = FlareSubscriptionService()

    static let monthlyProductID = "com.p3psie.flare.plus.monthly"
    static let annualProductID = "com.p3psie.flare.plus.annual"

    @Published var products: [Product] = []
    @Published var purchasedProductIDs: Set<String> = []
    @Published var isLoading = false
    @Published var statusMessage: String?

    #if DEBUG
    @Published var debugOverridePlus: Bool = UserDefaults.standard.bool(forKey: "flare_debug_plus_override") {
        didSet {
            UserDefaults.standard.set(debugOverridePlus, forKey: "flare_debug_plus_override")
        }
    }
    #endif

    private var updatesTask: Task<Void, Never>?

    var isPlus: Bool {
        #if DEBUG
        if debugOverridePlus { return true }
        #endif
        return !purchasedProductIDs.isEmpty
    }

    var activePlanLabel: String {
        #if DEBUG
        if debugOverridePlus && purchasedProductIDs.isEmpty { return "Plus (Local Test Mode)" }
        #endif
        if purchasedProductIDs.contains(Self.annualProductID) { return "Flare Plus Annual" }
        if purchasedProductIDs.contains(Self.monthlyProductID) { return "Flare Plus Monthly" }
        return "Flare Free"
    }

    private init() {
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let storeProducts = try await Product.products(for: [
                Self.annualProductID,
                Self.monthlyProductID
            ])
            products = storeProducts.sorted { $0.price > $1.price }
        } catch {
            // Works offline / without StoreKit scheme selected; fallback UI still renders cleanly
        }
    }

    func refreshEntitlements() async {
        var active: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.revocationDate == nil {
                active.insert(transaction.productID)
            }
        }
        purchasedProductIDs = active
    }

    func purchase(_ product: Product) async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    statusMessage = "🎉 Welcome to Flare Plus!"
                } else {
                    statusMessage = "Purchase could not be verified."
                }
            case .userCancelled:
                break
            case .pending:
                statusMessage = "Purchase pending approval."
            @unknown default:
                break
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        try? await AppStore.sync()
        await refreshEntitlements()
        statusMessage = isPlus ? "✓ Purchases restored!" : "No active subscriptions found."
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }
}
