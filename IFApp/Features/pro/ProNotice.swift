//
//  ProNotice.swift
//  IFApp
//

enum ProNotice: Equatable, Sendable {
    case entitlementRevoked
    case goalChanged(fallbackHours: Int)

    var analyticsValue: String {
        switch self {
        case .entitlementRevoked: return "entitlement_revoked"
        case .goalChanged: return "goal_changed"
        }
    }
}
