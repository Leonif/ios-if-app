//
//  PaywallFlowView.swift
//  IFApp
//

import Redux
import SwiftUI

struct PaywallFlowView: View {
    private let store: Store<AppState>
    private let phaseColor: Color
    private let wide: WideLayout?

    @State private var props: Props
    @State private var appeared = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(store: Store<AppState>, phaseColor: Color, wide: WideLayout?) {
        self.store = store
        self.phaseColor = phaseColor
        self.wide = wide
        _props = State(initialValue: Props(state: store.getCurrentState()))
    }

    var body: some View {
        let theme = ThemeTokens.resolve(colorScheme)
        ZStack {
            if wide == nil {
                Color(.sRGB, red: 24/255, green: 20/255, blue: 14/255, opacity: 0.18)
                    .ignoresSafeArea()
                    .opacity(appeared ? 1 : 0)
            }

            ZStack {
                PaywallBackdrop(phaseColor: phaseColor, theme: theme)
                    .zIndex(0)

                if let wide {
                    PaywallIllustration()
                        .frame(width: wide.timerSideWidth)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .ignoresSafeArea()
                        .zIndex(0)
                }

                placed(PaywallView(
                    state: props.state,
                    price: props.price,
                    trigger: props.trigger,
                    theme: theme,
                    showsNothingToRestore: props.showsNothingToRestore,
                    onBuy: { store.dispatch(ProAction.purchaseTapped) },
                    onRestore: { store.dispatch(ProAction.restoreTapped) },
                    onPrivacy: { store.dispatch(AppLifecycleAction.privacyPolicyTapped(source: .paywall)) },
                    onClose: { store.dispatch(ProAction.offerClosed) },
                    isWide: wide != nil
                ))
                .id(props.state)
                .transition(.opacity)
                .zIndex(1)
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 28)
        }
        .animation(.easeInOut(duration: 0.18), value: props.state)
        .animation(.easeInOut(duration: 0.18), value: props.showsNothingToRestore)
        .onAppear {
            withAnimation(reduceMotion
                          ? .easeOut(duration: 0.24)
                          : .timingCurve(0.22, 0.8, 0.3, 1, duration: 0.42)) {
                appeared = true
            }
        }
        .connect(to: store, mapState: { Props(state: $0) }, onPropsChange: { next in
            guard next.isOpen else { return }
            props = next
        })
    }

    @ViewBuilder
    private func placed(_ paywall: PaywallView) -> some View {
        if let wide {
            paywall
                .frame(width: wide.column)
                .padding(.leading, wide.historyColumn.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            paywall.contentWidth()
        }
    }
}
