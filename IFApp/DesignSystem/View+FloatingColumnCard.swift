//
//  View+FloatingColumnCard.swift
//  IFApp
//

import SwiftUI

extension View {
    func floatingColumnCard(_ column: ColumnFrame, theme: ThemeTokens, bottomInset: CGFloat) -> some View {
        padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: ContentLayout.sheetCornerRadius, style: .continuous)
                    .fill(theme.sheetBg)
                    .shadow(color: Color(.sRGB, red: 40 / 255, green: 40 / 255, blue: 30 / 255, opacity: 0.18),
                            radius: 22, x: 0, y: 16)
            )
            .columnPlacement(column, bottomInset: bottomInset)
    }

    func columnPlacement(_ column: ColumnFrame, bottomInset: CGFloat) -> some View {
        frame(width: column.width)
            .padding(.leading, column.leading)
            .padding(.bottom, WideLayout.cardBottom - bottomInset)
    }
}
