//
//  CompletePhaseStrip.swift
//  IFApp
//

import SwiftUI

struct CompletePhaseStrip: View {
    let elapsed: TimeInterval
    let currentPhase: Phase
    let goalReached: Bool
    let numeralSize: CGFloat
    let width: CGFloat
    let theme: ThemeTokens

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                if goalReached {
                    Circle()
                        .fill(Phase.autophagy.color)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                        )
                        .accessibilityHidden(true)
                }
                Text(strings.Timer.fastComplete)
                    .font(.hanken(12, .semibold))
                    .overlineTracking(1.9)
                    .foregroundColor(theme.deep)
                    .lineLimit(1)
            }

            Text(elapsed.clockNumerals)
                .font(.bricolage(numeralSize))
                .monospacedDigit()
                .foregroundColor(theme.ink)
                .lineLimit(1)
                .environment(\.layoutDirection, .leftToRight)

            HStack(spacing: 6) {
                ForEach(Phase.allCases, id: \.self) { phase in
                    segment(phase)
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: width)
        .padding(.top, 6)
    }

    private func segment(_ phase: Phase) -> some View {
        let isCurrent = phase == currentPhase
        let isFilled = goalReached || phase.rawValue <= currentPhase.rawValue
        return VStack(spacing: 7) {
            RoundedRectangle(cornerRadius: 4)
                .fill(isFilled ? phase.color : theme.ringTrack)
                .frame(height: 8)
            Text(phase.label)
                .font(.hanken(10.5, isCurrent ? .bold : .semibold))
                .foregroundColor(isCurrent ? phase.color : theme.mut)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}
