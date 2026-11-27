//
//  WideMetrics.swift
//  IFApp
//

import SwiftUI

enum WideMetrics {
    static let ringStroke: CGFloat = 10
    static let ring: CGFloat = 248 - ringStroke
    static let ringLarge: CGFloat = 220 - ringStroke
    static let numerals: CGFloat = 58
    static let numeralsLarge: CGFloat = 52
    static let seconds: CGFloat = 26
    static let secondsLarge: CGFloat = 23
    static let startButton: CGFloat = 131
    static let startButtonLarge: CGFloat = 117
    static let eatingDisk: CGFloat = 248
    static let eatingNumerals: CGFloat = 44
    static let stripNumerals: CGFloat = 52
    static let stripNumeralsLarge: CGFloat = 46
    static let stripWidth: CGFloat = 340
    static let headerCenter: CGFloat = 38
    static let ringTop: CGFloat = 72
    static let stripTop: CGFloat = 66
    static let contentSide: CGFloat = 21

    static func isLarge(_ size: DynamicTypeSize) -> Bool {
        size >= .xxLarge
    }
}
