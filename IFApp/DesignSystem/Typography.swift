//
//  Typography.swift
//  IFApp
//

import SwiftUI

enum Typography {
    static let timerNumeralsSize: CGFloat = 66
    static let timerSecondsSize: CGFloat = 29
    static let timerNumerals = Font.bricolage(timerNumeralsSize)
    static let timerSeconds = Font.bricolage(timerSecondsSize)
    static let completeNumeralsSize: CGFloat = 50
    static let completeNumerals = Font.bricolage(completeNumeralsSize)
    static let screenTitle = Font.bricolage(19)
    static let sheetTitle = Font.bricolage(20)
    static let phaseName = Font.hanken(16, .semibold)
    static let editorial = Font.hanken(16.5, .regular)
    static let buttonLabel = Font.hanken(17, .bold)
    static let statValue = Font.hanken(15, .bold)
    static let statOverline = Font.hanken(10.5, .semibold)
    static let chip = Font.hanken(13, .semibold)
    static let timelineLabel = Font.hanken(10.5, .semibold)
    static let planRatio = Font.hanken(15, .bold)
    static let planCaption = Font.hanken(13, .medium)
}
