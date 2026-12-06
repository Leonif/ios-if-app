//
//  TimerFlowView.swift
//  IFApp
//

import SwiftUI
import UIKit
import Redux

struct TimerFlowView: View {
    private let store: Store<AppState>
    private static let phoneRing: CGFloat = 280
    private static let phoneRingFloor: CGFloat = 180
    private static let phoneCompleteRingFloor: CGFloat = 164
    private static let phoneStartButton: CGFloat = 154
    private static let phoneDisk: CGFloat = 232
    private static let phoneDiskNumerals: CGFloat = 42

    private let wide: WideLayout?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var props: Props
    @State private var showSunnah = false
    @State private var sunnahRequestedFromAbout = false
    @State private var showSources = false
    @State private var showHistory = false
    @State private var historyFocus: HistoryFlowView.FocusRequest?
    @State private var historyExpandedID: UUID?
    @State private var historyPendingDelete: FastRecord?
    @State private var historyScrollAnchor: String?

    @State private var goalSealScale: CGFloat = 0
    @State private var goalHaloOpacity: Double = 0
    @State private var goalSweepAngle: Double = 0
    @State private var goalSweepOpacity: Double = 0
    @State private var goalMomentPlayed = false
    @State private var returnsFromBackground = false
    @State private var footerHeight: CGFloat = 0
    @State private var middleHeight: CGFloat = 0
    @State private var middleRing: CGFloat = 0
    @State private var timelineHeight: CGFloat = 0
    @State private var middleEditorial = true
    @State private var middleTimeline = true
    @State private var editorialHeight: CGFloat = 0

    init(store: Store<AppState>, wide: WideLayout?) {
        self.store = store
        self.wide = wide
        _props = State(initialValue: Props(state: store.getCurrentState()))
    }

    var body: some View {
        let theme = ThemeTokens.resolve(colorScheme)
        HStack(spacing: wide == nil ? 0 : WideLayout.gap) {
            Group {
                if props.isRunning || props.isEating {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        screen(theme: theme, now: ctx.date)
                    }
                } else {
                    screen(theme: theme, now: Date())
                }
            }
            .frame(width: wide?.column)
            .frame(maxWidth: wide == nil ? .infinity : nil, maxHeight: .infinity)

            if let wide {
                history(.column)
                    .frame(width: wide.column)
            }
        }
        .padding(.leading, wide?.leadingPad ?? 0)
        .padding(.trailing, wide?.trailingPad ?? 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.historyIsBeside, wide != nil)
        .background(backgroundLayer(theme: theme))
        .overlay {
            overlays(theme: theme)
                .animation(.easeOut(duration: 0.3), value: props.streakMilestoneOpen)
                .animation(.easeOut(duration: 0.3), value: props.resetConfirmOpen)
                .animation(.easeOut(duration: 0.3), value: props.endEatingConfirmOpen)
                .animation(.easeOut(duration: 0.3), value: props.notice != nil)
                .animation(.easeOut(duration: 0.3), value: historyPendingDelete?.id)
        }
        .sheet(isPresented: Binding(
            get: { props.exportFile != nil },
            set: { if !$0 { store.dispatch(HistoryAction.exportFinished(shared: false)) } }
        )) {
            if let file = props.exportFile {
                ShareSheet(file: file) { completed in
                    store.dispatch(HistoryAction.exportFinished(shared: completed))
                }
            }
        }
        .sheet(isPresented: $showSunnah) { SunnahFlowView(store: store) }
        .sheet(isPresented: $showSources, onDismiss: openSunnahIfRequested) {
            AboutFlowView(store: store, onSunnah: requestSunnahFromAbout)
                .presentationDragIndicator(.visible)
        }
        .onChange(of: props.offerOpen) { _, isOpen in
            if isOpen {
                sunnahRequestedFromAbout = false
                showSources = false
                showSunnah = false
            }
        }
        .onChange(of: noticeMoment) { _, moment in
            if moment { presentRevocationIfNeutral() }
        }
        .onChange(of: props.isEating) { _, isEating in
            if isEating { scheduleEatingWindowSettled() }
        }
        .navigationDestination(isPresented: $showHistory) {
            history(.pushed)
        }
        .onChange(of: wide != nil) { _, isWide in
            guard isWide else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { showHistory = false }
        }
        .onChange(of: showHistory) { wasShown, isShown in
            guard wasShown, !isShown, wide == nil else { return }
            historyExpandedID = nil
            historyScrollAnchor = nil
            historyPendingDelete = nil
        }
        .toolbar(.hidden, for: .navigationBar)
        .connect(to: store, mapState: { Props(state: $0) }, onPropsChange: { props = $0 })
        .onAppear {
            store.dispatch(AppLifecycleAction.themeActive(dark: colorScheme == .dark))
            store.dispatch(AppLifecycleAction.appBecameActive)
            syncGoalMoment(to: props.currentScreenState())
            reconcileEating(props.currentScreenState())
            presentRevocationIfNeutral()
        }
        .onChange(of: colorScheme) { _, new in
            store.dispatch(AppLifecycleAction.themeActive(dark: new == .dark))
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { returnsFromBackground = true }
            guard phase == .active else { return }
            if returnsFromBackground {
                returnsFromBackground = false
                store.dispatch(AppLifecycleAction.appEnteredForeground)
            }
            store.dispatch(AppLifecycleAction.appBecameActive)
            syncGoalMoment(to: props.currentScreenState())
            reconcileEating(props.currentScreenState())
        }
    }

    // MARK: - Background (phase-reactive)

    @ViewBuilder
    private func backgroundLayer(theme: ThemeTokens) -> some View {
        let state = props.currentScreenState()
        if state == .eating || state == .eatingOver {
            theme.eatingWindowBackground.ignoresSafeArea()
        } else {
            let progress = PhaseProgress.compute(elapsed: props.elapsed(at: Date()), goalHours: props.goalHours)
            theme.phaseBackground(progress.phase.color).ignoresSafeArea()
        }
    }

    // MARK: - Main screen

    @ViewBuilder
    private func screen(theme: ThemeTokens, now: Date) -> some View {
        let elapsed = props.elapsed(at: now)
        let progress = PhaseProgress.compute(elapsed: elapsed, goalHours: props.goalHours)
        let state = props.screenState(at: now)
        let nowMinute = Clock.minuteOfDay(now)

        let isWide = wide != nil
        let large = WideMetrics.isLarge(dynamicTypeSize)
        let baseRing: CGFloat = isWide ? (large ? WideMetrics.ringLarge : WideMetrics.ring) : Self.phoneRing
        let showsStrip = isWide && state == .complete

        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let headerTop: CGFloat = isWide ? WideMetrics.headerCenter - 22 : 14
            let headerHeight: CGFloat = 34
            let headerGap: CGFloat = 24
            let ringInset: CGFloat = state == .eating || state == .eatingOver || showsStrip ? 0 : WideMetrics.ringStroke / 2
            let contentTop: CGFloat = isWide ? WideMetrics.ringTop - 6 + ringInset : headerTop + headerHeight + headerGap
            let widerThanPhone = proxy.size.width + insets.leading + insets.trailing > ContentLayout.maxWidth
            let viewport = proxy.size.height + insets.bottom
            let ringFloor = isWide ? WideMetrics.ringLarge
                : state == .complete && !widerThanPhone ? Self.phoneCompleteRingFloor
                : Self.phoneRingFloor
            let showsDisk = state == .eating || state == .eatingOver
            let showsTimeline = !showsStrip && !showsDisk
            let heroBase = showsDisk ? (isWide ? WideMetrics.eatingDisk : Self.phoneDisk) : baseRing
            let ring = isWide || widerThanPhone || state == .complete
                ? fittedRing(base: heroBase, floor: ringFloor, viewport: viewport, contentTop: contentTop)
                : heroBase
            let diskValueSize = (isWide ? WideMetrics.eatingNumerals : Self.phoneDiskNumerals) * min(ring, heroBase) / heroBase
            let fitsCompleteEditorial = state == .complete
            let showsEditorial = !fitsCompleteEditorial
                || completeEditorialFits(strip: showsStrip, ringFloor: ringFloor,
                                         viewport: viewport, contentTop: contentTop)
            let contentSide: CGFloat = isWide ? WideMetrics.contentSide : 24
            let chromeSide: CGFloat = isWide ? 0 : 24

            ScrollView(.vertical, showsIndicators: false) {
                Group {
                    if state == .eating {
                        VStack(spacing: 20) {
                            EatingWindowCard(remaining: props.eatingRemaining(at: now),
                                             closesAt: clockTime(props.eatingEndTimestamp),
                                             theme: theme,
                                             diameter: ring,
                                             valueSize: floor(diskValueSize))
                                .padding(.vertical, 6)

                            EditorialSentence(text: strings.Editorial.windowOpen, theme: theme)
                        }
                    } else if state == .eatingOver {
                        VStack(spacing: 20) {
                            EatingOverCard(sinceClose: props.eatingOverElapsed(at: now), theme: theme,
                                           diameter: ring,
                                           valueSize: floor(diskValueSize))
                                .padding(.vertical, 6)

                            EditorialSentence(text: strings.Editorial.windowClosed, theme: theme)

                            LastMealPill(
                                valueText: mealValue(nowMinute: nowMinute),
                                subline: mealSubline(nowMinute: nowMinute),
                                theme: theme,
                                onTap: openMealPicker
                            )
                        }
                    } else {
                        VStack(spacing: 20) {
                            if showsStrip {
                                CompletePhaseStrip(elapsed: elapsed, currentPhase: progress.phase,
                                                   goalReached: progress.isComplete,
                                                   numeralSize: large
                                                       ? WideMetrics.stripNumeralsLarge : WideMetrics.stripNumerals,
                                                   width: WideMetrics.stripWidth, theme: theme)
                            } else {
                                ZStack {
                                    PhaseRing(progress: progress.fraction, currentPhase: progress.phase,
                                              isComplete: progress.isComplete, theme: theme,
                                              diameter: ring,
                                              sealDiameter: state == .goalReached
                                                  ? GoalMomentView.sealDiameter : 0,
                                              showsHeadDot: state != .complete)
                                    if state == .goalReached {
                                        GoalMomentView(sealScale: goalSealScale, haloOpacity: goalHaloOpacity,
                                                       sweepAngle: goalSweepAngle, sweepOpacity: goalSweepOpacity,
                                                       theme: theme, diameter: ring)
                                    }
                                    ringCenter(state: state, elapsed: elapsed, progress: progress, ring: ring, theme: theme)
                                }
                                .anchorPreference(key: RingAnchorKey.self, value: .bounds) { $0 }
                                .padding(.vertical, 6)
                            }

                            if showsEditorial {
                                EditorialSentence(text: editorial(state: state, progress: progress, elapsed: elapsed),
                                                  theme: theme)
                            }

                            if state == .active, let next = progress.nextPhase {
                                NextPhaseChip(next: next, secondsToNext: progress.secondsToNext, theme: theme)
                            }

                            if state == .goalReached {
                                StaticPhaseChip(phase: .autophagy, text: strings.Timer.deepAutophagy, theme: theme)
                            }

                            if state == .idle {
                                LastMealPill(
                                    valueText: mealValue(nowMinute: nowMinute),
                                    subline: mealSubline(nowMinute: nowMinute),
                                    theme: theme,
                                    onTap: openMealPicker
                                )
                            }

                            if !showsStrip {
                                PhaseTimeline(currentPhase: progress.phase,
                                              currentFill: progress.fraction * 4 - Double(progress.phase.rawValue),
                                              isComplete: progress.isComplete,
                                              theme: theme)
                                    .padding(.top, 2)
                                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { height in
                                        timelineHeight = height + 20
                                    })
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    if fitsCompleteEditorial {
                        EditorialSentence(text: editorial(state: state, progress: progress, elapsed: elapsed),
                                          theme: theme)
                            .hidden()
                            .accessibilityHidden(true)
                            .onGeometryChange(for: CGSize.self, of: { $0.size }, action: { size in
                                editorialHeight = size.height + 20
                            })
                    }
                }
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { height in
                    middleHeight = height
                    middleRing = ring
                    middleEditorial = showsEditorial
                    middleTimeline = showsTimeline
                })
                .padding(.horizontal, contentSide)
                .contentWidth()
                .padding(.top, contentTop)
                .padding(.bottom, 12 + footerHeight)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .top) {
                TimerHeader(
                    plan: props.plan,
                    streak: props.streak.display(at: now),
                    hasRecords: props.hasRecords,
                    showsPro: showsProEntry(state: state),
                    theme: theme,
                    onEditPlan: { store.dispatch(UIAction.planEditorOpened) },
                    onHistory: { openHistory(from: .streakBadge) },
                    onPro: { store.dispatch(ProAction.offerOpened(trigger: .home)) },
                    onSettings: openSources
                )
                .padding(.top, headerTop)
                .padding(.horizontal, chromeSide)
                .contentWidth()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                footer(state: state, elapsed: elapsed, theme: theme)
                    .padding(.horizontal, chromeSide)
                    .contentWidth()
                    .padding(.bottom, isWide ? WideLayout.cardBottom : max(insets.bottom, 32))
                    .frame(maxWidth: .infinity)
                    .background(theme.backgroundBase)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { height in
                        footerHeight = height
                    })
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .onChange(of: state) { _, newState in
            syncGoalMoment(to: newState)
            reconcileEating(newState)
        }
        .onAppear {
            syncGoalMoment(to: state)
            reconcileEating(state)
        }
    }

    // MARK: - Ring center

    @ViewBuilder
    private func ringCenter(state: TimerScreenState, elapsed: TimeInterval, progress: PhaseProgress, ring: CGFloat, theme: ThemeTokens) -> some View {
        let numerals = ringNumerals(ring: ring)
        switch state {
        case .idle:
            RingCenterIdle(theme: theme, diameter: startButtonDiameter(ring: ring),
                           onStart: { store.dispatch(TimerAction.startFastTapped) })
        case .active:
            RingCenterActive(elapsed: elapsed, phase: progress.phase, theme: theme,
                             numerals: numerals.hm, seconds: numerals.ss, fit: ringCenterFit(ring: ring))
        case .goalReached:
            RingCenterGoalReached(elapsed: elapsed, goalSeconds: props.goalHours * 3600, theme: theme,
                                  numerals: numerals.hm, seconds: numerals.ss, fit: ringCenterFit(ring: ring))
        case .complete:
            RingCenterComplete(elapsed: elapsed, goalReached: progress.isComplete, theme: theme,
                               scale: wide == nil ? min(ring, Self.phoneRing) / Self.phoneRing : 1)
        case .eating, .eatingOver:
            EmptyView()
        }
    }

    private func ringNumerals(ring: CGFloat) -> (hm: Font, ss: Font) {
        guard wide != nil else {
            guard ring < Self.phoneRing else { return (Typography.timerNumerals, Typography.timerSeconds) }
            let scale = ring / Self.phoneRing
            return (.bricolage(floor(Typography.timerNumeralsSize * scale)),
                    .bricolage(floor(Typography.timerSecondsSize * scale)))
        }
        let large = WideMetrics.isLarge(dynamicTypeSize)
        return (.bricolage(large ? WideMetrics.numeralsLarge : WideMetrics.numerals),
                .bricolage(large ? WideMetrics.secondsLarge : WideMetrics.seconds))
    }

    private func ringCenterFit(ring: CGFloat) -> CGFloat? {
        guard wide == nil, ring < Self.phoneRing else { return nil }
        return ring / Self.phoneRing
    }

    private func fittedRing(base: CGFloat, floor least: CGFloat, viewport: CGFloat, contentTop: CGFloat) -> CGFloat {
        guard middleHeight > 0 else { return base }
        let rest = middleHeight - middleRing - (middleTimeline ? timelineHeight : 0)
        let room = floor(viewport - contentTop - 12 - footerHeight - rest)
        return min(base, max(least, room))
    }

    private func completeEditorialFits(strip: Bool, ringFloor: CGFloat, viewport: CGFloat, contentTop: CGFloat) -> Bool {
        guard middleHeight > 0, editorialHeight > 0 else { return true }
        let measured = strip ? middleHeight : middleHeight - middleRing - timelineHeight + ringFloor
        let withoutEditorial = measured - (middleEditorial ? editorialHeight : 0)
        return withoutEditorial + editorialHeight <= viewport - contentTop - 12 - footerHeight
    }

    private func startButtonDiameter(ring: CGFloat) -> CGFloat {
        guard wide != nil else { return floor(Self.phoneStartButton * min(ring, Self.phoneRing) / Self.phoneRing) }
        return WideMetrics.isLarge(dynamicTypeSize) ? WideMetrics.startButtonLarge : WideMetrics.startButton
    }

    // MARK: - Footer

    @ViewBuilder
    private func footer(state: TimerScreenState, elapsed: TimeInterval, theme: ThemeTokens) -> some View {
        switch state {
        case .idle:
            EmptyView()
        case .active:
            ActiveFooterCard(
                startedAt: clockTime(props.fastStartTimestamp),
                elapsed: hoursMinutes(elapsed),
                goalLabel: strings.Duration.goalHours(Int(props.goalHours)),
                goalAt: clockTime(props.fastStartTimestamp + props.goalHours * 3600),
                theme: theme,
                isEndFastEnabled: !props.endFast.isOpen,
                onEndFast: { store.dispatch(EndFastAction.openTapped) }
            )
        case .goalReached:
            GoalReachedFooterCard(
                fasted: hoursMinutes(elapsed),
                goal: hoursMinutes(props.goalHours * 3600),
                over: "+" + overtimeShort(elapsed - props.goalHours * 3600),
                theme: theme,
                isEndFastEnabled: !props.endFast.isOpen,
                onReset: { store.dispatch(UIAction.resetConfirmOpened) },
                onEndFast: { store.dispatch(EndFastAction.openTapped) }
            )
        case .complete:
            CompleteFooterCard(
                fasted: hoursMinutes(elapsed),
                windowOpens: strings.Meal.now,
                consequence: consequenceLine(elapsed: elapsed),
                theme: theme,
                onResume: { store.dispatch(TimerAction.resumeTapped) },
                onSkip: { store.dispatch(TimerAction.resetTapped) },
                onStartEating: { store.dispatch(TimerAction.startEatingTapped) },
                onHistory: { openHistory(from: .completeCard) }
            )
        case .eating:
            EatingFooterCard(
                lastFast: props.lastFastDuration.map(hoursMinutes),
                theme: theme,
                onSkip: { store.dispatch(UIAction.endEatingConfirmOpened) },
                onStartFast: { store.dispatch(TimerAction.startFastTapped) },
                onHistory: { openHistory(from: .eatingWindow) }
            )
        case .eatingOver:
            EatingOverFooterCard(
                theme: theme,
                onSkip: {
                    store.dispatch(TimerAction.eatingEnded(reason: .skipped))
                    store.dispatch(MealAction.cleared)
                },
                onContinue: { store.dispatch(TimerAction.continueFastingTapped) }
            )
        }
    }

    private func consequenceLine(elapsed: TimeInterval) -> String {
        guard !PhaseProgress.compute(elapsed: elapsed, goalHours: props.goalHours).isComplete else {
            return strings.Footer.consequenceDefault
        }
        return strings.Footer.consequenceNearGoal(hoursMinutes(elapsed))
    }

    // MARK: - Pro

    private var screenIsClear: Bool {
        props.notice == nil
            && !props.offerOpen
            && !showSources
            && !showSunnah
            && !showHistory
            && !props.planEditorOpen
            && !props.mealPickerOpen
            && !props.streakMilestoneOpen
            && !props.resetConfirmOpen
            && !props.endEatingConfirmOpen
            && !props.endFast.isOpen
            && historyPendingDelete == nil
            && props.exportFile == nil
    }

    private var noticeMoment: Bool {
        props.revocationPending && screenIsClear && props.currentScreenState() == .idle
    }

    private func showsProEntry(state: TimerScreenState) -> Bool {
        props.isVerifiedFree && state != .goalReached && state != .complete
    }

    private func openSources() {
        store.dispatch(AppLifecycleAction.sourcesOpened)
        showSources = true
    }

    private func requestSunnahFromAbout() {
        sunnahRequestedFromAbout = true
        showSources = false
    }

    private func openSunnahIfRequested() {
        guard sunnahRequestedFromAbout else { return }
        sunnahRequestedFromAbout = false
        store.dispatch(AppLifecycleAction.sunnahOpened(source: .about))
        showSunnah = true
    }

    private static let autoOfferDelay: TimeInterval = 0.42

    private func scheduleEatingWindowSettled() {
        guard props.currentScreenState() == .eating else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.autoOfferDelay) {
            guard scenePhase == .active,
                  props.currentScreenState() == .eating,
                  screenIsClear
            else { return }
            if props.autoOfferPending {
                store.dispatch(ProAction.offerOpened(trigger: .fastFinished))
            } else {
                store.dispatch(AppLifecycleAction.eatingWindowSettled)
            }
        }
    }

    private func confirmPlan(hours: Int) {
        guard Plan(hours: hours).allowed(isPro: props.isPro) else {
            store.dispatch(ProAction.offerOpened(trigger: .planCustom))
            return
        }
        store.dispatch(PlanAction.selected(hours: hours))
        store.dispatch(UIAction.planEditorClosed)
    }

    private func presentRevocationIfNeutral() {
        guard noticeMoment else { return }
        store.dispatch(ProAction.noticeShown(.entitlementRevoked))
    }

    private func openHistory(from source: HistoryEntrySource, focusing recordID: UUID? = nil) {
        store.dispatch(AppLifecycleAction.historyOpened(source: source))
        historyFocus = HistoryFlowView.FocusRequest(source: source, recordID: recordID)
        if wide == nil { showHistory = true }
    }

    private func history(_ presentation: HistoryFlowView.Presentation) -> some View {
        HistoryFlowView(store: store, presentation: presentation, focus: historyFocus,
                        expandedID: $historyExpandedID,
                        pendingDelete: $historyPendingDelete,
                        scrollAnchor: $historyScrollAnchor,
                        onFocusConsumed: { historyFocus = nil },
                        onConfirmDelete: confirmHistoryDelete,
                        onStartFast: { store.dispatch(TimerAction.startFastTapped) })
    }

    private func confirmHistoryDelete() {
        guard let record = historyPendingDelete else { return }
        if historyExpandedID == record.id { historyExpandedID = nil }
        withAnimation(.easeOut(duration: 0.25)) {
            store.dispatch(HistoryAction.deleted(id: record.id))
        }
        historyPendingDelete = nil
    }

    // MARK: - Overlays (sheets)

    @ViewBuilder
    private func overlays(theme: ThemeTokens) -> some View {
        if props.planEditorOpen {
            PlanEditorSheet(
                plan: props.plan,
                isPro: props.isPro,
                theme: theme,
                onSelect: { store.dispatch(PlanAction.selected(hours: $0)) },
                onDone: confirmPlan,
                onClose: { store.dispatch(UIAction.planEditorClosed) },
                onSunnah: {
                    store.dispatch(UIAction.planEditorClosed)
                    store.dispatch(AppLifecycleAction.sunnahOpened(source: .planEditor))
                    showSunnah = true
                },
                column: wide?.timerColumn
            )
            .zIndex(1)
        }
        if props.mealPickerOpen {
            let nowMinute = Clock.minuteOfDay()
            let mins = props.minutesAgo
            let moment = MealMath.moment(minutesAgo: mins, nowMinuteOfDay: nowMinute)
            LastMealPickerSheet(
                minutesAgo: mins,
                nowMinuteOfDay: nowMinute,
                readout: MealMath.agoLabel(minutesAgo: mins),
                absoluteLabel: MealMath.absoluteLabel(ateDay: moment.ateDay, ateMin: moment.ateMin),
                overline: props.currentScreenState() == .eatingOver ? strings.Meal.windowClosedOverline : nil,
                selectedChip: props.chipIdx,
                theme: theme,
                onChip: { store.dispatch(MealAction.chipTapped($0)) },
                onScrub: { store.dispatch(MealAction.scrubbed(minutesAgo: $0)) },
                onFeedback: { store.dispatch(MealAction.scrubFeedbackRequested($0)) },
                onExactTime: { store.dispatch(MealAction.exactTimeChosen($0)) },
                onConfirm: { store.dispatch(MealAction.confirmTapped) },
                onClose: {
                    store.dispatch(MealAction.pickerDismissed)
                    store.dispatch(UIAction.mealPickerClosed)
                },
                column: wide?.timerColumn
            )
            .zIndex(1)
        }
        if props.endFast.isOpen {
            EndFastSheet(
                state: props.endFast,
                now: Clock.now().timeIntervalSince1970,
                theme: theme,
                onChip: { store.dispatch(EndFastAction.chipTapped($0)) },
                onStep: { store.dispatch(EndFastAction.stepTapped(minutes: $0)) },
                onConfirm: { store.dispatch(EndFastAction.confirmTapped) },
                onKeepFast: { store.dispatch(EndFastAction.keepFastTapped) },
                onPickAnotherTime: { store.dispatch(EndFastAction.refusalWithdrawn) },
                onOpenConflict: { record in
                    store.dispatch(EndFastAction.closed)
                    openHistory(from: .endFastOverlap, focusing: record.id)
                },
                onClose: { store.dispatch(EndFastAction.closeTapped) },
                column: wide?.timerColumn
            )
            .zIndex(1)
        }
        StreakMilestoneSheet(
            isOpen: props.streakMilestoneOpen,
            days: props.streak.count,
            theme: theme,
            onDismiss: { store.dispatch(UIAction.streakMilestoneClosed) },
            column: wide?.timerColumn
        )
        .zIndex(2)
        ResetConfirmSheet(
            isOpen: props.resetConfirmOpen,
            theme: theme,
            onConfirm: {
                store.dispatch(TimerAction.resetTapped)
                store.dispatch(UIAction.resetConfirmClosed)
            },
            onDismiss: { store.dispatch(UIAction.resetConfirmDismissed) },
            column: wide?.timerColumn
        )
        .zIndex(3)
        if wide != nil || !showHistory {
            DeleteFastSheet(
                isOpen: historyPendingDelete != nil,
                theme: theme,
                onConfirm: confirmHistoryDelete,
                onDismiss: { historyPendingDelete = nil },
                column: wide?.historyColumn
            )
            .zIndex(3)
        }
        EndEatingConfirmSheet(
            isOpen: props.endEatingConfirmOpen,
            theme: theme,
            onConfirm: {
                store.dispatch(TimerAction.eatingEnded(reason: .confirmed))
                store.dispatch(UIAction.endEatingConfirmClosed)
            },
            onDismiss: { store.dispatch(UIAction.endEatingConfirmDismissed) },
            column: wide?.timerColumn
        )
        .zIndex(3)
        ProNoticeSheet(
            notice: props.notice,
            theme: theme,
            onDismiss: { store.dispatch(ProAction.noticeDismissed) },
            column: wide?.timerColumn
        )
        .zIndex(4)
    }

    // MARK: - Copy / formatting

    private func editorial(state: TimerScreenState, progress: PhaseProgress,
                           elapsed: TimeInterval) -> String {
        switch state {
        case .idle: return PhaseCopy.idle
        case .complete: return PhaseCopy.complete
        case .active: return PhaseCopy.editorial(for: progress.phase)
        case .goalReached:
            let over = elapsed - props.goalHours * 3600
            guard over >= EndFastState.overtimeNeutralThreshold else {
                return strings.Editorial.goalReached(Int(props.goalHours))
            }
            let total = max(0, Int(over))
            return strings.EndFast.timerRanPast(strings.Duration.hm(total / 3600, (total / 60) % 60))
        case .eating: return strings.Editorial.windowOpen
        case .eatingOver: return strings.Editorial.windowClosed
        }
    }

    // MARK: - Goal-reached moment

    private func reconcileEating(_ state: TimerScreenState) {
        if props.endEatingConfirmOpen && state != .eating {
            store.dispatch(UIAction.endEatingConfirmClosed)
        }
        if props.isEating && state != .eating && state != .eatingOver {
            store.dispatch(TimerAction.eatingEnded(reason: .lapsed))
            store.dispatch(MealAction.cleared)
        }
        if state == .eatingOver && props.isMealFresh {
            store.dispatch(MealAction.windowClosedShown)
        }
    }

    private func overtimeShort(_ over: TimeInterval) -> String {
        let total = max(0, Int(over))
        return total < 3600
            ? String(format: "%d:%02d", total / 60, total % 60)
            : String(format: "%d:%02d", total / 3600, (total / 60) % 60)
    }

    private func syncGoalMoment(to state: TimerScreenState) {
        guard state == .goalReached else {
            goalMomentPlayed = false
            return
        }
        guard scenePhase == .active else { return }
        guard !goalMomentPlayed else { return }
        goalMomentPlayed = true
        let haloTarget = colorScheme == .dark ? 0.95 : 0.6

        if props.hasCelebrated {
            goalSealScale = 1
            goalHaloOpacity = haloTarget
            goalSweepOpacity = 0
            goalSweepAngle = 0
            store.dispatch(AppLifecycleAction.goalScreenSettled)
            return
        }

        store.dispatch(TimerAction.goalMomentStarted)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        guard !reduceMotion else {
            goalSealScale = 1
            goalHaloOpacity = haloTarget
            goalSweepOpacity = 0
            store.dispatch(AppLifecycleAction.goalScreenSettled)
            return
        }

        goalSweepAngle = 0
        goalSweepOpacity = 1
        goalSealScale = 0.2
        withAnimation(.easeInOut(duration: 1.15)) { goalSweepAngle = 360 }
        withAnimation(.easeOut(duration: 0.35).delay(1.05)) { goalSweepOpacity = 0 }
        withAnimation(.easeOut(duration: 0.7).delay(0.35)) { goalSealScale = 1 }
        withAnimation(.easeOut(duration: 0.9)) { goalHaloOpacity = haloTarget }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            guard props.currentScreenState() == .goalReached else { return }
            store.dispatch(AppLifecycleAction.goalScreenSettled)
        }
    }

    private func openMealPicker() {
        store.dispatch(MealAction.pickerOpened)
        store.dispatch(UIAction.mealPickerOpened)
    }

    private func mealValue(nowMinute: Int) -> String {
        props.isMealFresh ? strings.Meal.justNow : MealMath.fromLabel(minutesAgo: props.minutesAgo, nowMinuteOfDay: nowMinute)
    }

    private func mealSubline(nowMinute: Int) -> String? {
        guard !props.isMealFresh else { return nil }
        let from = MealMath.fromLabel(minutesAgo: props.minutesAgo, nowMinuteOfDay: nowMinute)
        let note = MealMath.note(minutesAgo: props.minutesAgo)
        return strings.Meal.fastCountsFrom(from, note)
    }

    private func clockTime(_ timestamp: Double) -> String {
        guard timestamp > 0 else { return "--" }
        let f = DateFormatter()
        f.locale = .latinDigits
        f.timeStyle = .short
        f.dateStyle = .none
        return f.string(from: Date(timeIntervalSince1970: timestamp))
    }

    private func hoursMinutes(_ elapsed: TimeInterval) -> String {
        let total = max(0, Int(elapsed))
        return strings.Duration.hm(total / 3600, (total / 60) % 60)
    }
}
