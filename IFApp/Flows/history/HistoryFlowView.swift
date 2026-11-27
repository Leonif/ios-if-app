//
//  HistoryFlowView.swift
//  IFApp
//

import SwiftUI
import UIKit
import Redux

struct HistoryFlowView: View {
    private let store: Store<AppState>
    let presentation: Presentation
    let focus: FocusRequest?
    @Binding var expandedID: UUID?
    @Binding var pendingDelete: FastRecord?
    @Binding var scrollAnchor: String?
    let onFocusConsumed: () -> Void
    let onConfirmDelete: () -> Void
    let onStartFast: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @State private var props: Props
    @State private var topInset: CGFloat = 0
    @State private var highlightedID: UUID?
    @State private var pulseCount = 0
    @State private var pendingRecordID: UUID?
    @State private var arrivedRecordID: UUID?
    @State private var restoreAnchor: String?

    private static let topID = "history.top"

    init(store: Store<AppState>, presentation: Presentation, focus: FocusRequest?,
         expandedID: Binding<UUID?>, pendingDelete: Binding<FastRecord?>, scrollAnchor: Binding<String?>,
         onFocusConsumed: @escaping () -> Void, onConfirmDelete: @escaping () -> Void,
         onStartFast: @escaping () -> Void) {
        self.store = store
        self.presentation = presentation
        self.focus = focus
        _expandedID = expandedID
        _pendingDelete = pendingDelete
        _scrollAnchor = scrollAnchor
        self.onFocusConsumed = onFocusConsumed
        self.onConfirmDelete = onConfirmDelete
        self.onStartFast = onStartFast
        _props = State(initialValue: Props(state: store.getCurrentState()))
        _restoreAnchor = State(initialValue: scrollAnchor.wrappedValue)
    }

    private var isColumn: Bool { presentation == .column }

    var body: some View {
        let theme = ThemeTokens.resolve(colorScheme)
        let stats = HistoryStats.compute(records: props.records)

        VStack(spacing: 0) {
            if isColumn {
                columnTitle(theme: theme)
            } else {
                navRow(theme: theme)
            }

            if props.records.isEmpty {
                ScrollView {
                    emptyState(theme: theme)
                }
                .onAppear { if focus != nil { onFocusConsumed() } }
                .onChange(of: focus) { _, next in if next != nil { onFocusConsumed() } }
            } else {
                content(stats: stats, theme: theme)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self, of: { $0.safeAreaInsets.top }, action: { topInset = $0 })
        .background {
            if !isColumn {
                theme.historyBackground.ignoresSafeArea()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .background(popGesture)
        .connect(to: store, mapState: { Props(state: $0) }, onPropsChange: { props = $0 })
        .overlay {
            if !isColumn {
                DeleteFastSheet(
                    isOpen: pendingDelete != nil,
                    theme: theme,
                    onConfirm: onConfirmDelete,
                    onDismiss: { pendingDelete = nil }
                )
                .animation(.easeOut(duration: 0.3), value: pendingDelete?.id)
            }
        }
    }

    @ViewBuilder
    private var popGesture: some View {
        if !isColumn {
            InteractivePopGesture().frame(width: 0, height: 0)
        }
    }

    @ViewBuilder
    private func emptyState(theme: ThemeTokens) -> some View {
        if isColumn {
            HistoryEmptyState(theme: theme, action: nil, titleGap: 14, bodyGap: 14,
                              titleLineLimit: 2, artwork: Image("history-empty-dawn"),
                              bodyLeading: 4, onTap: {})
                .padding(.top, 12)
        } else {
            HistoryEmptyState(theme: theme,
                              action: props.isRunning ? .backToFast : .startFast) {
                if !props.isRunning { onStartFast() }
                dismiss()
            }
            .padding(.top, 90)
        }
    }

    // MARK: - Nav row

    private func columnTitle(theme: ThemeTokens) -> some View {
        Text(strings.History.title)
            .font(.bricolage(21, .bold))
            .foregroundColor(theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .padding(.top, max(0, 20 - topInset))
            .accessibilityAddTraits(.isHeader)
    }

    private func navRow(theme: ThemeTokens) -> some View {
        HStack(spacing: 12) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.ink)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(theme.secBg)
                            .overlay(Circle().stroke(theme.secLine, lineWidth: 1))
                    )
            }
            .buttonStyle(.pressable)
            .accessibilityIdentifier("history.back")

            Text(strings.History.title)
                .font(.bricolage(28))
                .tracking(-0.28)
                .foregroundColor(theme.ink)

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, max(0, 14 - topInset))
        .padding(.bottom, 10)
        .contentWidth()
    }

    private func exportButton(theme: ThemeTokens) -> some View {
        Button(action: {
            if props.isPro {
                store.dispatch(HistoryAction.exportTapped)
            } else {
                store.dispatch(ProAction.offerOpened(trigger: .historyExport))
            }
        }) {
            LabeledActionRow(title: strings.History.exportTitle,
                             caption: strings.History.exportCaption,
                             theme: theme) {
                Group {
                    if props.isExporting {
                        ProgressView().tint(theme.deep)
                    } else if props.isPro {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(theme.ink)
                            .offset(y: -1)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle().fill(theme.secBg)
                                    .overlay(Circle().stroke(theme.secLine, lineWidth: 1))
                            )
                    } else {
                        HStack(spacing: 6) {
                            Image("pro-lock").renderingMode(.template)
                            Text(verbatim: "PRO")
                                .font(.hanken(12, .semibold))
                                .tracking(0.48)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        .foregroundColor(theme.deep)
                        .padding(.leading, 9)
                        .padding(.trailing, 11)
                        .padding(.vertical, 5)
                        .background(
                            Capsule().fill(theme.accent.opacity(0.14))
                                .overlay(Capsule().stroke(theme.accent.opacity(0.34), lineWidth: 1))
                        )
                    }
                }
                .frame(width: props.isPro ? 44 : 76)
                .accessibilityHidden(true)
            }
            .background(RoundedRectangle(cornerRadius: 16).fill(theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.surfaceLine, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(strings.History.export)
        .accessibilityValue(props.isPro ? "" : strings.Pro.productName)
        .accessibilityHint(props.isPro ? "" : strings.Pro.lockedDestinationHint)
        .accessibilityIdentifier("history.export")
        .disabled(props.isExportBusy)
    }

    // MARK: - List

    private func content(stats: HistoryStats, theme: ThemeTokens) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: isColumn ? 14 : 20) {
                    HistorySummaryCard(
                        display: props.streak.display(at: Clock.now()),
                        stats: stats,
                        showsFirstNote: HistoryStats.showsFirstNote(fastsCount: stats.fastsCount,
                                                                    streakCount: props.streak.count),
                        theme: theme
                    )
                    .padding(.bottom, isColumn ? 0 : 2)
                    .id(Self.topID)

                    exportButton(theme: theme)
                        .id("history.exportRow")

                    ForEach(HistoryStats.monthGroups(records: props.records)) { group in
                        monthGroup(group, theme: theme)
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 20)
                .contentWidth()
                .padding(.top, isColumn ? 12 : 0)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, isColumn ? -20 : 0)
            .scrollPosition(id: $scrollAnchor, anchor: .top)
            .onAppear {
                if focus != nil {
                    applyFocus(focus, proxy: proxy)
                } else if let restoreAnchor {
                    proxy.scrollTo(restoreAnchor, anchor: .top)
                    scrollAnchor = restoreAnchor
                }
            }
            .onChange(of: focus) { _, next in applyFocus(next, proxy: proxy) }
            .onChange(of: arrivedRecordID) { _, arrived in
                guard let arrived, arrived == pendingRecordID else { return }
                centre(arrived, proxy: proxy)
            }
            .onChange(of: scrollAnchor) { _, _ in
                guard let pendingRecordID else { return }
                centre(pendingRecordID, proxy: proxy)
            }
        }
    }

    private func monthGroup(_ group: HistoryMonthGroup, theme: ThemeTokens) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(HistoryFormat.monthTitle(group.month).uppercased())
                    .font(.hanken(11.5, .bold))
                    .overlineTracking(1.6)
                    .foregroundColor(theme.mut)
                Spacer(minLength: 8)
                Text(strings.History.groupMeta(group.records.count,
                                               HistoryFormat.totalHours(group.totalHours)))
                    .font(.hanken(12, .semibold))
                    .foregroundColor(theme.faint)
                    .lineLimit(1)
            }
            .padding(.horizontal, 6)

            VStack(spacing: 0) {
                ForEach(Array(group.records.enumerated()), id: \.element.id) { index, record in
                    if index > 0 {
                        Rectangle().fill(theme.surfaceLine).frame(height: 1)
                    }
                    SwipeToDeleteRow(
                        theme: theme,
                        onDelete: { pendingDelete = record },
                        onTap: { toggle(record) }
                    ) {
                        HistoryRow(record: record, isExpanded: expandedID == record.id, theme: theme)
                            .background(highlight(for: record, theme: theme))
                    }
                    .id(record.id)
                    .onAppear {
                        if record.id == pendingRecordID { arrivedRecordID = record.id }
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(theme.surfaceLine, lineWidth: 1))
                    .shadow(color: theme.cardShadow, radius: 30, x: 0, y: 12)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
    }

    private func highlight(for record: FastRecord, theme: ThemeTokens) -> some View {
        let isTarget = highlightedID == record.id
        return theme.accent.opacity(0.14)
            .overlay(Rectangle().strokeBorder(theme.accent.opacity(0.40), lineWidth: 1.5))
            .keyframeAnimator(initialValue: 0.0, trigger: pulseCount) { content, value in
                content.opacity(isTarget ? value : 0)
            } keyframes: { _ in
                CubicKeyframe(1, duration: 0.15)
                LinearKeyframe(1, duration: 0.35)
                CubicKeyframe(0, duration: 0.5)
            }
            .allowsHitTesting(false)
    }

    private func centre(_ recordID: UUID, proxy: ScrollViewProxy) {
        pendingRecordID = nil
        withAnimation(focusScrollAnimation) { proxy.scrollTo(recordID, anchor: .center) }
    }

    private var focusScrollAnimation: Animation? {
        isColumn && !reduceMotion ? .easeInOut(duration: 0.35) : nil
    }

    // MARK: - Focus

    private func applyFocus(_ request: FocusRequest?, proxy: ScrollViewProxy) {
        guard let request else { return }
        onFocusConsumed()
        let groups = HistoryStats.monthGroups(records: props.records)
        let newest = groups.first?.records.first?.id
        let target: UUID?
        switch presentation {
        case .pushed:
            target = request.recordID ?? (request.source == .eatingWindow ? newest : nil)
        case .column:
            target = request.recordID ?? (request.source == .streakBadge ? nil : newest)
        }
        if let target { expandedID = target }

        let group = request.recordID.flatMap { id in
            groups.first { $0.records.contains { $0.id == id } }
        }
        if let group, let recordID = request.recordID {
            pendingRecordID = recordID
            arrivedRecordID = nil
            proxy.scrollTo(group.id, anchor: .top)
            withAnimation(focusScrollAnimation) { proxy.scrollTo(recordID, anchor: .center) }
            scrollAnchor = group.id
        } else if isColumn {
            withAnimation(focusScrollAnimation) { proxy.scrollTo(Self.topID, anchor: .top) }
            scrollAnchor = Self.topID
        }

        guard isColumn, !reduceMotion, let target,
              groups.contains(where: { $0.records.contains { $0.id == target } }) else { return }
        pulse(target)
    }

    private func pulse(_ id: UUID) {
        highlightedID = id
        pulseCount += 1
    }

    private func toggle(_ record: FastRecord) {
        let animation: Animation? = reduceMotion
            ? nil
            : .timingCurve(0.22, 0.8, 0.3, 1, duration: 0.28)
        withAnimation(animation) {
            expandedID = expandedID == record.id ? nil : record.id
        }
        if !reduceMotion {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
