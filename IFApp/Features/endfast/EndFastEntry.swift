//
//  EndFastEntry.swift
//  IFApp
//

import Foundation

enum EndFastEntry: Equatable, Sendable {
    case ordinary
    case nearGoal(minutesLeft: Int)
    case overtime(secondsPastGoal: TimeInterval)

    var analyticsValue: String {
        switch self {
        case .ordinary: return "ordinary"
        case .nearGoal: return "near_goal"
        case .overtime: return "overtime"
        }
    }
}
