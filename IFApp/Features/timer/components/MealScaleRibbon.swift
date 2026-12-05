//
//  MealScaleRibbon.swift
//  IFApp
//

import SwiftUI

struct MealScaleRibbon: View {
    let minutesAgo: Int
    let nowMinuteOfDay: Int
    let theme: ThemeTokens
    let a11yLabel: String
    let a11yValue: String
    let onScrub: (Int) -> Void
    let onFeedback: (MealScrubFeedback) -> Void

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var offset: CGFloat
    @State private var dragAnchor: CGFloat? = nil
    @State private var lastTranslation: CGFloat = 0
    @State private var reported: Int = -1
    @State private var lastHaptic: TimeInterval = 0
    @State private var wasAtEdge = false

    private let tickBaseline: CGFloat = 19
    private let minorHeight: CGFloat = 10
    private let hourHeight: CGFloat = 17
    private let dayHeight: CGFloat = 22
    private let dayBreakHeight: CGFloat = 28
    private let endCapHeight: CGFloat = 26
    private let dayRowTop: CGFloat = 0
    private let labelRowTop: CGFloat = 40
    private let fadeWidth: CGFloat = 28
    private let grabSlackTop: CGFloat = 10
    private let grabSlackBottom: CGFloat = 6

    init(minutesAgo: Int, nowMinuteOfDay: Int, theme: ThemeTokens, a11yLabel: String, a11yValue: String,
         onScrub: @escaping (Int) -> Void, onFeedback: @escaping (MealScrubFeedback) -> Void) {
        self.minutesAgo = minutesAgo
        self.nowMinuteOfDay = nowMinuteOfDay
        self.theme = theme
        self.a11yLabel = a11yLabel
        self.a11yValue = a11yValue
        self.onScrub = onScrub
        self.onFeedback = onFeedback
        _offset = State(initialValue: MealScale.position(ofMinutes: minutesAgo))
    }

    private var blockHeight: CGFloat { dynamicTypeSize.isAccessibilitySize ? 68 : 60 }
    private var dirSign: CGFloat { layoutDirection == .rightToLeft ? -1 : 1 }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            Canvas { ctx, size in
                draw(in: ctx, size: size)
            }
            .frame(width: width, height: blockHeight)
            .overlay(marker)
            .overlay(edgeFade)
            .overlay(
                Color.clear
                    .frame(height: blockHeight + grabSlackTop + grabSlackBottom)
                    .offset(y: (grabSlackBottom - grabSlackTop) / 2)
                    .contentShape(Rectangle())
                    .gesture(drag(width: width))
            )
        }
        .frame(height: blockHeight)
        .dynamicTypeSize(.large)
        .accessibilityIdentifier("meal.ribbon")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11yLabel)
        .accessibilityValue(a11yValue)
        .accessibilityAdjustableAction { direction in
            let step = MealScale.step(at: minutesAgo)
            let target = direction == .increment ? minutesAgo + step : minutesAgo - step
            onScrub(MealScale.snap(max(0, min(MealScale.maxMinutes, target))))
        }
        .onChange(of: minutesAgo) { _, new in
            guard dragAnchor == nil else { return }
            let target = MealScale.position(ofMinutes: new)
            guard abs(target - offset) > 0.5 else { return }
            if reduceMotion {
                offset = target
            } else {
                withAnimation(.timingCurve(0.22, 0.8, 0.3, 1, duration: 0.32)) { offset = target }
            }
        }
    }

    // MARK: - Gesture

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if dragAnchor == nil {
                    dragAnchor = offset
                    lastTranslation = 0
                    onFeedback(.begin)
                }
                let delta = value.translation.width - lastTranslation
                lastTranslation = value.translation.width
                let raw = offset + dirSign * delta * scrubGain(speed: abs(value.velocity.width))
                offset = reduceMotion ? hardStop(raw) : rubberBand(raw)
                report(fast: abs(value.velocity.width) > 900)
            }
            .onEnded { value in
                dragAnchor = nil
                let releaseSpeed = abs(value.velocity.width)
                let rawInertia = value.predictedEndTranslation.width - value.translation.width
                let inertia = releaseSpeed < 90
                    ? 0
                    : rawInertia * scrubGain(speed: releaseSpeed)
                let projected = reduceMotion
                    ? offset
                    : offset + dirSign * inertia
                let settled = MealScale.position(
                    ofMinutes: MealScale.snappedMinutes(atPosition: hardStop(projected))
                )
                if reduceMotion {
                    offset = settled
                } else {
                    let travel = abs(settled - offset)
                    let dur = min(0.7, max(0.22, Double(travel) / 2600))
                    withAnimation(.easeOut(duration: dur)) { offset = settled }
                }
                report(fast: false)
            }
    }

    private func hardStop(_ p: CGFloat) -> CGFloat { max(0, min(MealScale.length, p)) }

    private func scrubGain(speed: CGFloat) -> CGFloat {
        let lo: CGFloat = 250, hi: CGFloat = 1400
        let t = min(1, max(0, (speed - lo) / (hi - lo)))
        return 0.45 + t * (1.0 - 0.45)
    }

    private func rubberBand(_ p: CGFloat) -> CGFloat {
        if p < 0 { return -min(40, -p * 0.35) }
        if p > MealScale.length { return MealScale.length + min(40, (p - MealScale.length) * 0.35) }
        return p
    }

    private func report(fast: Bool) {
        let mins = MealScale.snappedMinutes(atPosition: offset)
        let atEdge = offset <= 0 || offset >= MealScale.length
        if mins != reported {
            reported = mins
            onScrub(mins)
            let now = Date().timeIntervalSince1970
            if !fast && now - lastHaptic > 0.045 {
                lastHaptic = now
                onFeedback(.step)
            }
        }
        if atEdge && !wasAtEdge { onFeedback(.edge) }
        wasAtEdge = atEdge
    }

    // MARK: - Marker

    private var marker: some View {
        let dragging = dragAnchor != nil
        let stemBottom = blockHeight - tickBaseline
        let stemCenterY = stemBottom - 17 - blockHeight / 2
        let dotCenterY = stemBottom - 34 - blockHeight / 2
        return ZStack {
            if dragging {
                RoundedRectangle(cornerRadius: 12)
                    .fill(theme.accent.opacity(theme.isDark ? 0.12 : 0.09))
                    .frame(width: 54, height: 38)
                    .offset(y: stemCenterY)
            }
            RoundedRectangle(cornerRadius: 2)
                .fill(theme.accent)
                .frame(width: 3, height: 34)
                .offset(y: stemCenterY)
            Circle()
                .fill(theme.accent)
                .frame(width: dragging ? 12 : 10, height: dragging ? 12 : 10)
                .overlay(
                    Circle().stroke(theme.accent.opacity(0.18), lineWidth: dragging ? 5 : 0)
                )
                .offset(y: dotCenterY)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: dragging)
        .allowsHitTesting(false)
    }

    private var edgeFade: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [theme.sheetBg, theme.sheetBg.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: fadeWidth)
            Spacer(minLength: 0)
            LinearGradient(colors: [theme.sheetBg.opacity(0), theme.sheetBg],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: fadeWidth)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Drawing

    private func draw(in ctx: GraphicsContext, size: CGSize) {
        let center = size.width / 2
        let baselineY = size.height - tickBaseline
        let reach = size.width / 2 + MealScale.pitch * 4

        func screenX(_ position: CGFloat) -> CGFloat {
            center - dirSign * (position - offset)
        }

        let lowIdx = max(0, Int(((offset - reach) / MealScale.pitch).rounded(.down)))
        let highIdx = min(MealScale.stepMinutes.count - 1,
                          Int(((offset + reach) / MealScale.pitch).rounded(.up)))
        guard lowIdx <= highIdx else { return }

        for idx in lowIdx...highIdx {
            let minutes = MealScale.stepMinutes[idx]
            let kind = MealScale.tick(at: minutes)
            if kind == .minor && minutes % 5 != 0 { continue }
            let x = screenX(CGFloat(idx) * MealScale.pitch)
            let height: CGFloat
            let width: CGFloat
            let color: Color
            switch kind {
            case .minor: height = minorHeight; width = 1; color = theme.scaleTickMinor
            case .hour: height = hourHeight; width = 1.5; color = theme.scaleTickMajor
            case .day: height = dayHeight; width = 1.5; color = theme.scaleTickMajor
            }
            ctx.fill(Path(CGRect(x: x - width / 2, y: baselineY - height, width: width, height: height)),
                     with: .color(color))

            if let label = MealScale.labelKind(at: minutes) {
                draw(label: text(for: label), at: CGPoint(x: x, y: labelRowTop + 6),
                     in: ctx, font: .hanken(11, .semibold), color: theme.sec, anchor: .center)
            }
        }

        if highIdx == MealScale.stepMinutes.count - 1 {
            let x = screenX(MealScale.length)
            ctx.fill(Path(CGRect(x: x - 1, y: baselineY - endCapHeight, width: 2, height: endCapHeight)),
                     with: .color(theme.mut))
        }

        drawDayBreaks(in: ctx, size: size, baselineY: baselineY, screenX: screenX)
    }

    private func drawDayBreaks(in ctx: GraphicsContext, size: CGSize, baselineY: CGFloat,
                               screenX: (CGFloat) -> CGFloat) {
        var daysBack = 1
        while true {
            let minutes = nowMinuteOfDay + (daysBack - 1) * 1440
            if minutes > MealScale.maxMinutes { break }
            guard minutes > 0 else { daysBack += 1; continue }
            let x = screenX(MealScale.position(ofMinutes: minutes))
            if x > -80 && x < size.width + 80 {
                ctx.fill(
                    Path(CGRect(x: x - 0.75, y: baselineY - dayBreakHeight, width: 1.5, height: dayBreakHeight)),
                    with: .color(theme.scaleTickDayBreak)
                )
                draw(label: MealMath.shortDayLabel(daysAgo: daysBack),
                     at: CGPoint(x: x - dirSign * 5, y: dayRowTop + 7),
                     in: ctx, font: .hanken(10.5, .bold), color: theme.deep,
                     anchor: dirSign > 0 ? .trailing : .leading)
            }
            daysBack += 1
        }
    }

    private func text(for kind: MealScale.LabelKind) -> String {
        switch kind {
        case .now: return strings.Meal.now
        case let .hours(h): return strings.Meal.scaleTickHours(h)
        case let .days(d): return strings.Meal.scaleTickDays(d)
        }
    }

    private func draw(label: String, at point: CGPoint, in ctx: GraphicsContext,
                      font: Font, color: Color, anchor: UnitPoint) {
        var resolved = ctx.resolve(Text(label).font(font))
        resolved.shading = .color(color)
        ctx.draw(resolved, at: point, anchor: anchor)
    }
}
