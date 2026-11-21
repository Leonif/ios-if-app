//
//  TimerScreenState.swift
//  IFApp
//

enum TimerScreenState {
    case idle, active, goalReached, complete, eating, eatingOver

    var analyticsValue: String {
        switch self {
        case .idle: return "idle"
        case .active: return "active"
        case .goalReached: return "goal_reached"
        case .complete: return "complete"
        case .eating: return "eating"
        case .eatingOver: return "eating_over"
        }
    }
}
