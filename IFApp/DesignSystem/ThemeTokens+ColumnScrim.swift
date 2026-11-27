//
//  ThemeTokens+ColumnScrim.swift
//  IFApp
//

import SwiftUI

extension ThemeTokens {
    var columnScrim: Color {
        isDark ? Color.black.opacity(0.5) : Color(.sRGB, red: 32 / 255, green: 30 / 255, blue: 26 / 255, opacity: 0.32)
    }
}
