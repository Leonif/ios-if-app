//
//  PushPromptResult.swift
//  IFApp
//

import UserNotifications

enum PushPromptResult: String {
    case allowed
    case denied
    case provisional
    case noAnswer = "no_answer"

    init(_ status: UNAuthorizationStatus) {
        switch status {
        case .authorized, .ephemeral: self = .allowed
        case .denied: self = .denied
        case .provisional: self = .provisional
        case .notDetermined: self = .noAnswer
        @unknown default: self = .noAnswer
        }
    }
}
