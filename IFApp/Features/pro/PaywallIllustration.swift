//
//  PaywallIllustration.swift
//  IFApp
//

import SwiftUI

struct PaywallIllustration: View {
    private static let aspect: CGFloat = 1024 / 1536
    private static let focusY: CGFloat = 0.62

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let scale = max(size.width / Self.aspect, size.height)
            let height = scale
            let width = scale * Self.aspect
            Image("paywall-dayarc")
                .resizable()
                .frame(width: width, height: height)
                .offset(x: (size.width - width) / 2, y: (size.height - height) * Self.focusY)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .clipped()
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
