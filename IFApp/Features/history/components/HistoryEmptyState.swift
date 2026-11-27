//
//  HistoryEmptyState.swift
//  IFApp
//

import SwiftUI

struct HistoryEmptyState: View {
    let theme: ThemeTokens
    let action: HistoryEmptyAction?
    var ghostDiameter: CGFloat = 148
    var titleGap: CGFloat = 34
    var bodyGap: CGFloat = 12
    var titleLineLimit: Int?
    var artwork: Image?
    var bodyLeading: CGFloat = 15.5 * 0.55
    let onTap: () -> Void

    var body: some View {
        let scale = ghostDiameter / 148
        VStack(spacing: 0) {
            if let artwork {
                artwork
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .accessibilityHidden(true)
            } else {
                ghostRings(scale: scale)
            }

            Text(strings.History.emptyTitle)
                .font(.bricolage(25))
                .foregroundColor(theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(titleLineLimit)
                .padding(.top, titleGap)

            Text(strings.History.emptyBody)
                .font(.hanken(15.5))
                .lineSpacing(bodyLeading)
                .foregroundColor(theme.sec)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 294)
                .padding(.top, bodyGap)

            if let action {
                button(action)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func button(_ action: HistoryEmptyAction) -> some View {
        Button(action: onTap) {
            Text(action.title)
                .font(.hanken(15, .bold))
                .foregroundColor(theme.primaryButtonText)
                .multilineTextAlignment(.center)
                .padding(.vertical, 15)
                .padding(.horizontal, 30)
                .background(RoundedRectangle(cornerRadius: 15).fill(theme.primaryButtonBg))
                .shadow(color: theme.buttonShadow, radius: 14, x: 0, y: 8)
        }
        .buttonStyle(.pressable)
        .padding(.top, 26)
        .accessibilityIdentifier(action.identifier)
    }

    private func ghostRings(scale: CGFloat) -> some View {
        ZStack {
            ring(148 * scale)
            ring(104 * scale)
            ring(62 * scale)
            Circle()
                .fill(theme.accent)
                .frame(width: 8, height: 8)
                .offset(y: -ghostDiameter / 2)
        }
        .frame(width: ghostDiameter, height: ghostDiameter)
        .accessibilityHidden(true)
    }

    private func ring(_ diameter: CGFloat) -> some View {
        Circle()
            .stroke(theme.historyGhostLine, lineWidth: 1)
            .frame(width: diameter, height: diameter)
    }
}
