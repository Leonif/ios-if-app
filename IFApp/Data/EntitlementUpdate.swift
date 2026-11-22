//
//  EntitlementUpdate.swift
//  IFApp
//

enum EntitlementUpdate: Equatable, Sendable {
    case changed(Entitlement)
    case pendingPurchaseApproved
}
