//
//  TimerScreenAnalyticsTests.swift
//  IFAppTests
//

import XCTest
import Redux
@testable import IFApp

final class TimerScreenAnalyticsTests: XCTestCase {

    private final class TrackerSpy: AnalyticsTrackerProtocol {
        var events: [AnalyticsEvent] = []
        func log(_ event: AnalyticsEvent) { events.append(event) }
        func setUserProperty(_ value: String?, forName name: String) {}

        func named(_ name: String) -> [AnalyticsEvent] { events.filter { $0.name == name } }
        func values(_ key: String, of name: String) -> [String] {
            named(name).compactMap { $0.parameters[key] as? String }
        }
    }

    private let noDispatch = DispatchFunction(dispatchAction: { _ in }, dispatchThunk: { _ in })

    private func logged(_ actions: [Action], state: AppState = AppState()) -> TrackerSpy {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        for action in actions {
            middleware.handle(action: action, state: state, dispatch: noDispatch)
        }
        return tracker
    }

    private func closingTheWindow(_ reasons: [EatingEndReason], wasOpen: Bool = true) -> TrackerSpy {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        middleware.handle(action: TimerAction.startFastTapped, state: wasOpen ? eating : AppState(), dispatch: noDispatch)
        for reason in reasons {
            middleware.handle(action: TimerAction.eatingEnded(reason: reason), state: AppState(), dispatch: noDispatch)
        }
        return tracker
    }

    private func result(elapsedHours: Double) -> AppState {
        var state = AppState()
        state.timerState.goalHours = 16
        state.timerState.stagedElapsed = elapsedHours * 3600
        return state
    }

    private var running: AppState {
        var state = AppState()
        state.timerState.isRunning = true
        state.timerState.goalHours = 16
        state.timerState.fastStartTimestamp = 1_000
        return state
    }

    private var eating: AppState {
        var state = AppState()
        state.timerState.isEating = true
        state.timerState.eatingStartTimestamp = 1_000
        return state
    }

    // MARK: - eating_window_ended

    func testEachWayTheWindowEndsReportsItself() {
        for reason in ["confirmed", "skipped", "lapsed"] {
            let tracker = closingTheWindow([EatingEndReason(rawValue: reason)!])
            XCTAssertEqual(tracker.values("how", of: "eating_window_ended"), [reason])
        }
    }

    func testTheLapseRepeatedByTheScreenIsOneEvent() {
        let tracker = closingTheWindow([.lapsed, .lapsed])
        XCTAssertEqual(tracker.values("how", of: "eating_window_ended"), ["lapsed"])
    }

    func testEndingAWindowThatIsNotOpenIsSilent() {
        let tracker = closingTheWindow([.lapsed, .skipped, .confirmed], wasOpen: false)
        XCTAssertTrue(tracker.named("eating_window_ended").isEmpty)
        XCTAssertTrue(tracker.named("sheet_result").isEmpty)
    }

    // MARK: - sheet_shown

    func testTheEndFastSheetReportsHowItWasEntered() {
        let entries: [EndFastEntry] = [.ordinary, .nearGoal(minutesLeft: 5), .overtime(secondsPastGoal: 90_000)]
        let tracker = logged(entries.map {
            EndFastAction.opened(entry: $0, endTimestamp: 2, fastStartTimestamp: 1, earliest: 1, latest: 2)
        })
        XCTAssertEqual(tracker.values("sheet", of: "sheet_shown"), ["end_fast", "end_fast", "end_fast"])
        XCTAssertEqual(tracker.values("entry", of: "sheet_shown"), ["ordinary", "near_goal", "overtime"])
        XCTAssertTrue(tracker.values("source", of: "sheet_shown").isEmpty)
    }

    func testTheLastMealSheetReportsWhetherTheWindowHadClosed() {
        let idle = logged([UIAction.mealPickerOpened])
        let closed = logged([UIAction.mealPickerOpened], state: eating)
        XCTAssertEqual(idle.values("sheet", of: "sheet_shown"), ["last_meal"])
        XCTAssertEqual(idle.values("source", of: "sheet_shown"), ["idle"])
        XCTAssertEqual(closed.values("source", of: "sheet_shown"), ["window_closed"])
    }

    func testTheTwoConfirmationsReportTheirShow() {
        let tracker = logged([UIAction.resetConfirmOpened, UIAction.endEatingConfirmOpened])
        XCTAssertEqual(tracker.values("sheet", of: "sheet_shown"), ["reset_confirm", "end_eating_confirm"])
        XCTAssertTrue(tracker.named("sheet_shown").allSatisfy { $0.parameters.count == 1 })
    }

    // MARK: - sheet_result

    func testTheEndFastSheetTellsItsFourExitsApart() {
        let tracker = logged([
            TimerAction.stopped(elapsed: 3_600, qualifiesAsCompleted: false, backdatedMinutes: 0),
            EndFastAction.keepFastTapped,
            EndFastAction.closeTapped,
            AppLifecycleAction.historyOpened(source: .endFastOverlap),
        ])
        XCTAssertEqual(tracker.values("result", of: "sheet_result"),
                       ["confirm", "keep_fast", "close", "conflict_history"])
        XCTAssertEqual(Set(tracker.values("sheet", of: "sheet_result")), ["end_fast"])
    }

    func testClosingTheSheetAfterAnExitIsNotASecondResult() {
        let tracker = logged([EndFastAction.refusalWithdrawn, EndFastAction.closed,
                              UIAction.resetConfirmClosed, UIAction.endEatingConfirmClosed,
                              UIAction.mealPickerClosed])
        XCTAssertTrue(tracker.named("sheet_result").isEmpty)
    }

    func testHistoryFromAnotherDoorIsNotAnEndFastResult() {
        let tracker = logged([AppLifecycleAction.historyOpened(source: .completeCard)])
        XCTAssertTrue(tracker.named("sheet_result").isEmpty)
    }

    func testTheLastMealSheetReportsConfirmAndClose() {
        let tracker = logged([MealAction.pickerConfirmed, MealAction.pickerDismissed])
        XCTAssertEqual(Set(tracker.values("sheet", of: "sheet_result")), ["last_meal"])
        XCTAssertEqual(tracker.values("result", of: "sheet_result"), ["confirm", "close"])
    }

    func testTheResetConfirmationReportsConfirmOnlyOverARunningFast() {
        let confirmed = logged([TimerAction.resetTapped], state: running)
        let cancelled = logged([UIAction.resetConfirmDismissed])
        XCTAssertEqual(confirmed.values("sheet", of: "sheet_result"), ["reset_confirm"])
        XCTAssertEqual(confirmed.values("result", of: "sheet_result"), ["confirm"])
        XCTAssertEqual(cancelled.values("result", of: "sheet_result"), ["cancel"])
        XCTAssertTrue(confirmed.named("fast_result_action").isEmpty)
    }

    func testTheEndEatingConfirmationReportsConfirmAndCancel() {
        let tracker = closingTheWindow([.confirmed])
        tracker.events += logged([UIAction.endEatingConfirmDismissed]).events
        XCTAssertEqual(Set(tracker.values("sheet", of: "sheet_result")), ["end_eating_confirm"])
        XCTAssertEqual(tracker.values("result", of: "sheet_result"), ["confirm", "cancel"])
    }

    func testOnlyTheConfirmedEndingClosesTheConfirmation() {
        let tracker = closingTheWindow([.skipped, .lapsed])
        XCTAssertTrue(tracker.named("sheet_result").isEmpty)
    }

    // MARK: - fast_result_shown

    func testTheResultScreenReportsTheGoalAndWhetherItWasRestored() {
        let reached = logged([TimerAction.resultShown(restored: false)], state: result(elapsedHours: 17))
        let short = logged([TimerAction.resultShown(restored: true)], state: result(elapsedHours: 2))
        XCTAssertEqual(reached.values("goal_reached", of: "fast_result_shown"), ["true"])
        XCTAssertEqual(reached.values("restored", of: "fast_result_shown"), ["false"])
        XCTAssertEqual(short.values("goal_reached", of: "fast_result_shown"), ["false"])
        XCTAssertEqual(short.values("restored", of: "fast_result_shown"), ["true"])
    }

    func testEndingAFastShowsTheResultLast() async {
        let now = Date().timeIntervalSince1970
        var state = running
        state.timerState.fastStartTimestamp = now - 17 * 3600
        state.endFastState = EndFastState(isOpen: true, endTimestamp: now,
                                          fastStartTimestamp: now - 17 * 3600,
                                          earliest: now - 17 * 3600 + 60, latest: now)
        var dispatched: [Action] = []
        await ConfirmEndFastThunk().execute(state: state) { dispatched.append($0) }
        guard case let .resultShown(restored)? = dispatched.last as? TimerAction else {
            return XCTFail("\(dispatched)")
        }
        XCTAssertFalse(restored)
        XCTAssertTrue(dispatched.first is TimerAction)
    }

    // MARK: - fast_result_action

    func testTheResultScreenButtonsReportThemselves() {
        let tracker = logged([TimerAction.resumeTapped, TimerAction.startEatingTapped, TimerAction.resetTapped],
                             state: result(elapsedHours: 17))
        XCTAssertEqual(tracker.values("button", of: "fast_result_action"), ["resume", "start_eating", "decline"])
        XCTAssertEqual(Set(tracker.values("goal_reached", of: "fast_result_action")), ["true"])
        XCTAssertTrue(tracker.named("sheet_result").isEmpty)
    }

    func testTheSameTapsOffTheResultScreenAreSilent() {
        let idle = logged([TimerAction.resumeTapped, TimerAction.startEatingTapped, TimerAction.resetTapped])
        let window = logged([TimerAction.resetTapped], state: eating)
        XCTAssertTrue(idle.events.isEmpty)
        XCTAssertTrue(window.events.isEmpty)
    }

    // MARK: - home_viewed

    func testTheScreenStateIsReportedWithTheLaunch() {
        let tracker = logged([AppLifecycleAction.screenStateRead(state: .eatingOver, launch: .warm),
                              AppLifecycleAction.screenStateRead(state: .goalReached, launch: .cold)])
        XCTAssertEqual(tracker.values("state", of: "home_viewed"), ["eating_over", "goal_reached"])
        XCTAssertEqual(tracker.values("launch", of: "home_viewed"), ["warm", "cold"])
    }

    func testReadingTheScreenStateTakesItFromTheClock() async {
        let now = Date().timeIntervalSince1970
        var state = running
        state.timerState.fastStartTimestamp = now - 17 * 3600
        var dispatched: [Action] = []
        await ReadScreenStateThunk(launch: .warm).execute(state: state) { dispatched.append($0) }
        guard case let .screenStateRead(screen, launch)? = dispatched.first as? AppLifecycleAction else {
            return XCTFail("\(dispatched)")
        }
        XCTAssertEqual(screen, .goalReached)
        XCTAssertEqual(launch, .warm)
        XCTAssertEqual(dispatched.count, 1)
    }

    func testForegroundingItselfIsSilent() {
        XCTAssertTrue(logged([AppLifecycleAction.appEnteredForeground]).events.isEmpty)
    }

    // MARK: - vocabularies

    func testValueVocabulariesAreFixed() {
        let states: [TimerScreenState] = [.idle, .active, .goalReached, .complete, .eating, .eatingOver]
        XCTAssertEqual(states.map(\.analyticsValue),
                       ["idle", "active", "goal_reached", "complete", "eating", "eating_over"])
        XCTAssertEqual([AppLaunch.cold, .warm].map(\.rawValue), ["cold", "warm"])
        XCTAssertEqual([EatingEndReason.confirmed, .skipped, .lapsed].map(\.rawValue),
                       ["confirmed", "skipped", "lapsed"])
        XCTAssertEqual([FastResultButton.resume, .startEating, .decline].map(\.rawValue),
                       ["resume", "start_eating", "decline"])
        XCTAssertEqual([AnalyticsSheet.endFast, .lastMeal, .resetConfirm, .endEatingConfirm].map(\.rawValue),
                       ["end_fast", "last_meal", "reset_confirm", "end_eating_confirm"])
        XCTAssertEqual([AnalyticsSheetResult.confirm, .keepFast, .close, .conflictHistory, .cancel].map(\.rawValue),
                       ["confirm", "keep_fast", "close", "conflict_history", "cancel"])
        XCTAssertEqual([LastMealSheetSource.idle, .windowClosed].map(\.rawValue), ["idle", "window_closed"])
        XCTAssertEqual(EndFastEntry.ordinary.analyticsValue, "ordinary")
        XCTAssertEqual(EndFastEntry.nearGoal(minutesLeft: 3).analyticsValue, "near_goal")
        XCTAssertEqual(EndFastEntry.overtime(secondsPastGoal: 1).analyticsValue, "overtime")
    }
}
