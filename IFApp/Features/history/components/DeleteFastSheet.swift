//
//  DeleteFastSheet.swift
//  IFApp
//

import SwiftUI

struct DeleteFastSheet: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isOpen: Bool
    let theme: ThemeTokens
    let onConfirm: () -> Void
    let onDismiss: () -> Void
    var column: ColumnFrame?

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: column == nil ? .bottom : .bottomLeading) {
                if isOpen {
                    scrim
                        .ignoresSafeArea()
                        .onTapGesture(perform: onDismiss)
                        .transition(.opacity)
                }
                if isOpen {
                    if let column {
                        content.floatingColumnCard(column, theme: theme, bottomInset: proxy.safeAreaInsets.bottom)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    } else {
                        sheet(bottomInset: proxy.safeAreaInsets.bottom)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(isOpen)
        }
    }

    private var scrim: Color {
        column == nil ? Color.black.opacity(theme.isDark ? 0.5 : 0.35) : theme.columnScrim
    }

    private func sheet(bottomInset: CGFloat) -> some View {
        content
            .padding(.horizontal, 24)
            .padding(.top, 26)
            .padding(.bottom, max(22, 40 - bottomInset))
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: ContentLayout.sheetCornerRadius, style: .continuous)
                    .fill(theme.sheetBg)
                    .shadow(color: theme.cardShadow, radius: 24, x: 0, y: -6)
                    .ignoresSafeArea(edges: .bottom)
            )
            .frame(maxWidth: ContentLayout.maxWidth)
    }

    private var content: some View {
        VStack(spacing: 14) {
            Text(strings.History.deleteTitle)
                .font(.bricolage(23))
                .foregroundColor(theme.ink)
            Text(strings.History.deleteBody)
                .font(.hanken(14, .medium))
                .foregroundColor(theme.mut)
                .multilineTextAlignment(.center)

            Button(action: onConfirm) {
                Text(strings.History.delete)
                    .font(.hanken(17, .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 15).fill(Color.red))
            }
            .buttonStyle(.pressable)
            .padding(.top, 6)
            .accessibilityIdentifier("history.delete.confirm")

            SecondaryButton(title: strings.History.cancel, theme: theme, action: onDismiss)
                .accessibilityIdentifier("history.delete.cancel")
        }
    }
}
