//
//  HistoryLink.swift
//  IFApp
//

import SwiftUI

struct HistoryLink: View {
    @Environment(\.historyIsBeside) private var historyIsBeside
    let title: String
    let theme: ThemeTokens
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                if !historyIsBeside {
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 9, weight: .semibold))
                }
            }
            .font(.hanken(13.5, .semibold))
            .foregroundColor(theme.deep)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(identifier)
    }
}
