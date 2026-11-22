//
//  AnalyticsMiddleware.swift
//  IFApp
//

import Foundation
import Redux

final class AnalyticsMiddleware: Middleware {
    private let tracker: AnalyticsTrackerProtocol
    private var reportedPlan: Plan?
    private var reportedEntitlement: Entitlement?
    private var previousPro: ProState?
    private var previousSunnah: SunnahState?
    private var previousEating: Bool?
    private var armingAwaitingAnswer = false

    init(tracker: AnalyticsTrackerProtocol = container.inject()) {
        self.tracker = tracker
    }

    func handle<State: Equatable>(thunk: Thunk, state: State) {}

    func handle<State: Equatable>(action: Action, state: State, dispatch: DispatchFunction) {
        let app = state as? AppState
        defer {
            if let app {
                previousPro = app.proState
                previousSunnah = app.sunnahState
                previousEating = app.timerState.isEating
            }
        }
        switch action {
        case let lifecycle as AppLifecycleAction:
            if case .appOpened = lifecycle, let app { reportCurrentPlan(app.planState.plan) }
            handle(lifecycle)
        case let timer as TimerAction:
            handle(timer, goalHours: app?.activeGoalHours ?? Plan.default.fastHours)
            if let app { handleResult(timer, app: app) }
        case is PlanAction:
            if let app { handlePlanSelected(app.planState.plan) }
        case let ui as UIAction:
            if case .planEditorClosed = ui, let app {
                let plan = app.planState.plan
                tracker.log(.planConfirmed(plan: plan.analyticsLabel, goalHours: plan.hours))
            }
            handle(ui, isEating: app?.timerState.isEating ?? false)
        case let meal as MealAction:
            handle(meal)
        case let history as HistoryAction:
            handle(history)
        case let pro as ProAction:
            handle(pro, trigger: trigger(after: app))
            if let app {
                handleRestoreAndNotice(pro, pro: app.proState)
                reportProStatus(app.proState.entitlement)
            }
        case let endFast as EndFastAction:
            handle(endFast)
        case let sunnah as SunnahAction:
            if let app { handle(sunnah, settings: app.sunnahState.settings) }
            if case .settingsChanged = sunnah, let app, let previous = previousSunnah?.settings {
                reportScheduleChange(from: previous, to: app.sunnahState.settings)
            }
        default:
            break
        }
    }

    private func handle(_ action: SunnahAction, settings: SunnahSettings) {
        switch action {
        case .settingsChanged:
            if !settings.enabled {
                armingAwaitingAnswer = false
            } else if previousSunnah?.settings.enabled == false {
                armingAwaitingAnswer = true
            }
        case let .deliveryUpdated(delivery, _):
            guard armingAwaitingAnswer else { return }
            armingAwaitingAnswer = false
            tracker.log(.sunnahEnabled(mode: settings.analyticsMode,
                                       pushAllowed: delivery != .denied))
        case .refresh, .systemSettingsTapped:
            break
        }
    }

    private func reportScheduleChange(from previous: SunnahSettings, to settings: SunnahSettings) {
        guard previous.enabled else { return }
        if !settings.enabled {
            tracker.log(.sunnahDisabled(previousMode: previous.analyticsMode))
        } else if settings.analyticsMode != previous.analyticsMode {
            tracker.log(.sunnahModeChanged(mode: settings.analyticsMode, previousMode: previous.analyticsMode))
        }
    }

    private func handle(_ action: EndFastAction) {
        switch action {
        case let .opened(entry, _, _, _, _):
            tracker.log(.sheetShown(sheet: AnalyticsSheet.endFast.rawValue,
                                    entry: entry.analyticsValue, source: nil))
        case let .refused(_, unavoidable):
            tracker.log(.endFastRefused(unavoidable: unavoidable))
        case .keepFastTapped:
            logSheetResult(.endFast, .keepFast)
        case .closeTapped:
            logSheetResult(.endFast, .close)
        case .chipPicked, .timeStepped, .refusalWithdrawn, .closed,
             .openTapped, .chipTapped, .stepTapped, .confirmTapped:
            break
        }
    }

    private func handle(_ action: UIAction, isEating: Bool) {
        switch action {
        case .mealPickerOpened:
            let source: LastMealSheetSource = isEating ? .windowClosed : .idle
            tracker.log(.sheetShown(sheet: AnalyticsSheet.lastMeal.rawValue,
                                    entry: nil, source: source.rawValue))
        case .resetConfirmOpened:
            tracker.log(.sheetShown(sheet: AnalyticsSheet.resetConfirm.rawValue, entry: nil, source: nil))
        case .resetConfirmDismissed:
            logSheetResult(.resetConfirm, .cancel)
        case .endEatingConfirmOpened:
            tracker.log(.sheetShown(sheet: AnalyticsSheet.endEatingConfirm.rawValue, entry: nil, source: nil))
        case .endEatingConfirmDismissed:
            logSheetResult(.endEatingConfirm, .cancel)
        case .planEditorOpened, .planEditorClosed, .mealPickerClosed, .streakMilestoneOpened,
             .streakMilestoneClosed, .resetConfirmClosed, .endEatingConfirmClosed:
            break
        }
    }

    private func handle(_ action: MealAction) {
        switch action {
        case .pickerConfirmed:
            logSheetResult(.lastMeal, .confirm)
        case .pickerDismissed:
            logSheetResult(.lastMeal, .close)
        case .initialized, .scrubbed, .chipPicked, .exactTimePicked, .cleared, .pickerOpened,
             .chipTapped, .scrubFeedbackRequested, .exactTimeChosen, .confirmTapped, .windowClosedShown:
            break
        }
    }

    private func logSheetResult(_ sheet: AnalyticsSheet, _ result: AnalyticsSheetResult) {
        tracker.log(.sheetResult(sheet: sheet.rawValue, result: result.rawValue))
    }

    private func handleResult(_ action: TimerAction, app: AppState) {
        let timer = app.timerState
        let goalReached = PhaseProgress.compute(elapsed: timer.stagedElapsed,
                                                goalHours: app.activeGoalHours).isComplete
        switch action {
        case let .resultShown(restored):
            tracker.log(.fastResultShown(goalReached: goalReached, restored: restored))
        case .resumeTapped where timer.showsResult:
            tracker.log(.fastResultAction(button: FastResultButton.resume.rawValue, goalReached: goalReached))
        case .startEatingTapped where timer.showsResult:
            tracker.log(.fastResultAction(button: FastResultButton.startEating.rawValue, goalReached: goalReached))
        case .resetTapped where timer.showsResult:
            tracker.log(.fastResultAction(button: FastResultButton.decline.rawValue, goalReached: goalReached))
        case .resetTapped where timer.isRunning:
            logSheetResult(.resetConfirm, .confirm)
        default:
            break
        }
    }

    private func handle(_ action: HistoryAction) {
        switch action {
        case .deleted:
            tracker.log(.historyRecordDeleted)
        case let .exportFinished(shared):
            if shared { tracker.log(.historyExported) }
        case .recorded, .exportTapped, .exportStarted, .exportFailed, .exportPrepared:
            break
        }
    }

    private func handle(_ action: ProAction, trigger: String) {
        switch action {
        case .offerOpened:
            tracker.log(.paywallShown(trigger: trigger))
        case .offerClosed:
            tracker.log(.paywallDismissed(trigger: trigger))
        case .purchaseStarted:
            tracker.log(.purchaseStarted(trigger: trigger, product: ProCatalog.productID))
        case .purchaseCompleted:
            tracker.log(.purchaseCompleted(trigger: trigger, product: ProCatalog.productID,
                                           flow: PurchaseFlow.direct.rawValue))
        case .pendingPurchaseApproved:
            tracker.log(.purchaseCompleted(trigger: trigger, product: ProCatalog.productID,
                                           flow: PurchaseFlow.deferred.rawValue))
        case .purchasePending:
            tracker.log(.purchaseFailed(trigger: trigger, reason: PurchaseFailure.pending.rawValue))
        case let .purchaseFailed(reason), let .restoreFailed(reason):
            tracker.log(.purchaseFailed(trigger: trigger, reason: reason.rawValue))
        case .restoreCompleted:
            tracker.log(.restoreCompleted)
        case .restoreStarted, .restoreFoundNothing, .storeResolved, .entitlementChanged,
             .nothingToRestoreExpired, .noticeShown, .noticeDismissed,
             .autoOfferArmed, .autoOfferCancelled, .purchaseTapped, .restoreTapped:
            break
        }
    }

    private func handleRestoreAndNotice(_ action: ProAction, pro: ProState) {
        let surface: ProSurface = pro.isOfferOpen ? .paywall : .about
        switch action {
        case .restoreStarted:
            tracker.log(.restoreStarted(source: surface.rawValue, trigger: pro.trigger?.rawValue ?? "none"))
        case .restoreFoundNothing:
            tracker.log(.restoreNothingFound(source: surface.rawValue))
        case let .noticeShown(notice) where previousPro?.notice == nil:
            tracker.log(.proNoticeShown(kind: notice.analyticsValue))
        case .noticeDismissed:
            if let notice = previousPro?.notice { tracker.log(.proNoticeDismissed(kind: notice.analyticsValue)) }
        default:
            break
        }
    }

    private func trigger(after app: AppState?) -> String {
        (app?.proState.trigger ?? previousPro?.trigger ?? .unknown).rawValue
    }

    private func reportProStatus(_ entitlement: Entitlement) {
        guard entitlement != reportedEntitlement else { return }
        reportedEntitlement = entitlement
        tracker.setUserProperty(entitlement.analyticsValue, forName: "pro_status")
    }

    private func handle(_ action: AppLifecycleAction) {
        switch action {
        case .appOpened: tracker.log(.appOpened)
        case .sourcesOpened: tracker.log(.sourcesOpened)
        case let .sourceArticleOpened(articleID):
            tracker.log(.sourceArticleOpened(articleID: articleID))
        case let .sourceOriginalOpened(articleID, _):
            tracker.log(.sourceOriginalOpened(articleID: articleID))
        case let .sourceArticleClosed(articleID, reachedEnd):
            tracker.log(.sourceArticleClosed(articleID: articleID, reachedEnd: reachedEnd))
        case let .sunnahOpened(source): tracker.log(.sunnahOpened(source: source.rawValue))
        case let .historyOpened(source):
            tracker.log(.historyOpened(source: source.rawValue))
            if source == .endFastOverlap { logSheetResult(.endFast, .conflictHistory) }
        case let .reviewPrompted(trigger): tracker.log(.reviewPrompted(trigger: trigger.rawValue))
        case let .streakMilestone(days): tracker.log(.streakMilestone(days: days))
        case .appBecameActive, .appEnteredForeground: break
        case let .screenStateRead(state, launch):
            tracker.log(.homeViewed(state: state.analyticsValue, launch: launch.rawValue))
        case .goalScreenSettled: break
        case .eatingWindowSettled: break
        case let .pushPromptShown(source):
            tracker.log(.pushPromptShown(source: source.rawValue))
        case let .pushAuthorizationResolved(source, status):
            tracker.log(.pushPromptAnswered(source: source.rawValue, result: PushPromptResult(status).rawValue))
        case let .privacyPolicyTapped(source):
            tracker.log(.privacyPolicyOpened(source: source.rawValue))
        case let .pushStatusRead(label):
            tracker.setUserProperty(label, forName: "push_status")
        case let .lastMealLogged(backdated, minutesAgo, inputMethod):
            tracker.log(.lastMealLogged(backdated: backdated, minutesAgo: minutesAgo,
                                        inputMethod: inputMethod))
        case .fastChained:
            tracker.log(.fastChained)
        case let .themeActive(dark):
            tracker.log(.themeActive(dark: dark))
        }
    }

    private func handle(_ action: TimerAction, goalHours: Double) {
        switch action {
        case .started:
            tracker.log(.fastStarted(goalHours: goalHours))
        case let .stopped(elapsed, qualifies, backdatedMinutes):
            let phase = PhaseProgress.compute(elapsed: elapsed, goalHours: goalHours).phase
            tracker.log(.fastStopped(
                durationSeconds: Int(elapsed),
                completed: qualifies,
                stage: phase.analyticsValue,
                backdatedMinutes: backdatedMinutes
            ))
            logSheetResult(.endFast, .confirm)
        case .stopUndone:
            tracker.log(.fastStopUndone)
        case let .reset(elapsed):
            tracker.log(.fastReset(elapsedMinutes: Int(elapsed / 60)))
        case .eatingStarted:
            tracker.log(.eatingWindowStarted)
        case let .eatingEnded(reason):
            guard previousEating == true else { break }
            tracker.log(.eatingWindowEnded(how: reason.rawValue))
            if reason == .confirmed { logSheetResult(.endEatingConfirm, .confirm) }
        case .startFastTapped, .resumeTapped, .resetTapped, .startEatingTapped,
             .continueFastingTapped, .goalMomentStarted, .resultShown:
            break
        case .goalCelebrated:
            tracker.log(.goalReached(goalHours: goalHours))
        }
    }

    private func handlePlanSelected(_ plan: Plan) {
        guard plan != reportedPlan else { return }
        tracker.log(.planSelected(plan: plan.analyticsLabel, goalHours: plan.hours))
        reportCurrentPlan(plan)
    }

    private func reportCurrentPlan(_ plan: Plan) {
        reportedPlan = plan
        tracker.setUserProperty(plan.analyticsLabel, forName: "current_plan")
    }
}
