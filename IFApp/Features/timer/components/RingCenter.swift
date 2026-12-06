//
//  RingCenter.swift
//  IFApp
//

import SwiftUI

private func secondsSuffix(_ elapsed: TimeInterval) -> String {
    String(format: ":%02d", max(0, Int(elapsed)) % 60)
}

private struct LiveDot: View {
    let color: Color
    @State private var dimmed = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .opacity(dimmed ? 0.32 : 1)
            .scaleEffect(dimmed ? 0.78 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                    dimmed = true
                }
            }
    }
}

struct RingCenterActive: View {
    let elapsed: TimeInterval
    let phase: Phase
    let theme: ThemeTokens
    var numerals: Font = Typography.timerNumerals
    var seconds: Font = Typography.timerSeconds
    var fit: CGFloat?

    private var elapsedNumerals: AttributedString {
        var hm = AttributedString(elapsed.clockNumerals)
        hm.font = numerals
        hm.foregroundColor = theme.ink
        var ss = AttributedString(secondsSuffix(elapsed))
        ss.font = seconds
        ss.foregroundColor = theme.mut
        return hm + ss
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                LiveDot(color: theme.accent)
                Text(strings.Timer.elapsedCaption)
                    .font(.hanken(12, .semibold))
                    .overlineTracking(1.9)
                    .foregroundColor(theme.mut)
            }

            Text(elapsedNumerals)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: fit.map { floor(fullWidth * $0) } ?? fullWidth)

            HStack(spacing: 7) {
                Circle()
                    .fill(phase.color)
                    .frame(width: 8, height: 8)
                Text(phase.label)
                    .font(.hanken(16, .semibold))
                    .foregroundColor(theme.ink)
            }
        }
    }
}

private func overtimeLabel(_ over: TimeInterval) -> String {
    let total = max(0, Int(over))
    return total < 3600
        ? String(format: "%d:%02d", total / 60, total % 60)
        : String(format: "%d:%02d", total / 3600, (total / 60) % 60)
}

struct RingCenterGoalReached: View {
    let elapsed: TimeInterval
    let goalSeconds: TimeInterval
    let theme: ThemeTokens
    var numerals: Font = Typography.timerNumerals
    var seconds: Font = Typography.timerSeconds
    var fit: CGFloat?

    private var elapsedNumerals: AttributedString {
        var hm = AttributedString(elapsed.clockNumerals)
        hm.font = numerals
        hm.foregroundColor = theme.ink
        var ss = AttributedString(secondsSuffix(elapsed))
        ss.font = seconds
        ss.foregroundColor = theme.mut
        return hm + ss
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(strings.Timer.goalReached)
                .font(.hanken(12, .semibold))
                .overlineTracking(1.9)
                .foregroundColor(theme.deep)

            Text(elapsedNumerals)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: fit.map { floor(fullWidth * $0) } ?? fullWidth)

            Text(strings.Timer.goalOvertime(goalSeconds.clockNumerals, overtimeLabel(max(0, elapsed - goalSeconds))))
                .font(.hanken(12.5, .bold))
                .monospacedDigit()
                .foregroundColor(theme.deep)
                .fitting(fit.map { floor(fullWidth * $0 * 0.87) - 24 })
                .padding(.vertical, 5)
                .padding(.horizontal, 12)
                .background(
                    Capsule().fill(theme.accent.opacity(0.16))
                        .overlay(Capsule().stroke(theme.accent.opacity(0.34), lineWidth: 1))
                )
        }
    }
}

struct RingCenterComplete: View {
    let elapsed: TimeInterval
    let goalReached: Bool
    let theme: ThemeTokens
    var scale: CGFloat = 1

    var body: some View {
        VStack(spacing: 8) {
            if goalReached {
                Circle()
                    .fill(theme.primaryButtonBg)
                    .frame(width: floor(54 * scale), height: floor(54 * scale))
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: floor(24 * scale), weight: .bold))
                            .foregroundColor(theme.primaryButtonText)
                    )
            }

            Text(strings.Timer.fastComplete)
                .font(.hanken(12, .semibold))
                .overlineTracking(1.9)
                .foregroundColor(theme.mut)

            Text(elapsed.clockNumerals)
                .font(scale < 1 ? .bricolage(floor(Typography.completeNumeralsSize * scale)) : Typography.completeNumerals)
                .monospacedDigit()
                .foregroundColor(theme.ink)
        }
    }
}

private let fullWidth: CGFloat = 200

private extension View {
    @ViewBuilder
    func fitting(_ width: CGFloat?) -> some View {
        if let width {
            lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: width)
        } else {
            self
        }
    }
}
