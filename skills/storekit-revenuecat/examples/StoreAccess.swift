import StoreKit

enum FeatureAccess: Equatable {
    case active
    case inactive
    case indeterminate
}

// A native snapshot only. Supply the feature's non-consumable or auto-renewable IDs.
// Take a new snapshot when transactions change and bind it to the same signed-in user.
func currentAccess(productIDs: Set<String>) async throws -> FeatureAccess {
    guard !productIDs.isEmpty else { return .indeterminate }
    var verificationFailed = false
    for await result in Transaction.currentEntitlements {
        try Task.checkCancellation()
        switch result {
        case .verified(let transaction):
            guard productIDs.contains(transaction.productID),
                  transaction.productType == .nonConsumable || transaction.productType == .autoRenewable,
                  transaction.revocationDate == nil,
                  !transaction.isUpgraded else { continue }
            return .active
        case .unverified:
            // Never grant access from an unverified transaction.
            verificationFailed = true
        }
    }
    try Task.checkCancellation()
    return verificationFailed ? .indeterminate : .inactive
}
