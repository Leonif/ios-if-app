//
//  WideLayout.swift
//  IFApp
//

import SwiftUI

struct WideLayout: Equatable {
    static let threshold: CGFloat = 800
    static let gap: CGFloat = 28
    static let edgeMargin: CGFloat = 24
    static let foldClearance: CGFloat = 4
    static let cardBottom: CGFloat = 28

    let column: CGFloat
    let leadingPad: CGFloat
    let trailingPad: CGFloat
    let leadingInset: CGFloat
    let trailingInset: CGFloat

    static func applies(toSafeWidth width: CGFloat) -> Bool {
        width >= threshold
    }

    init?(safeWidth: CGFloat, insets: EdgeInsets) {
        guard Self.applies(toSafeWidth: safeWidth) else { return nil }
        let strip = max(insets.leading, insets.trailing)
        let window = safeWidth + insets.leading + insets.trailing
        let column = min(ContentLayout.maxWidth,
                         floor(window / 2 - strip - Self.edgeMargin - Self.foldClearance))
        let farPad = safeWidth - Self.edgeMargin - 2 * column - Self.gap
        self.column = column
        if insets.trailing >= insets.leading {
            leadingPad = farPad
            trailingPad = Self.edgeMargin
        } else {
            leadingPad = Self.edgeMargin
            trailingPad = farPad
        }
        leadingInset = insets.leading
        trailingInset = insets.trailing
    }

    var timerColumn: ColumnFrame {
        ColumnFrame(width: column, leading: leadingPad)
    }

    var historyColumn: ColumnFrame {
        ColumnFrame(width: column, leading: leadingPad + column + Self.gap)
    }

    var timerSideWidth: CGFloat {
        leadingInset + leadingPad + column
    }
}
