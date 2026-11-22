//
//  SettingsAnalyticsTests.swift
//  IFAppTests
//

import XCTest
import Redux
import UserNotifications
@testable import IFApp

final class SettingsAnalyticsTests: XCTestCase {

    private final class TrackerSpy: AnalyticsTrackerProtocol {
        var events: [AnalyticsEvent] = []
        func log(_ event: AnalyticsEvent) { events.append(event) }
        func setUserProperty(_ value: String?, forName name: String) {}

        func named(_ name: String) -> [AnalyticsEvent] { events.filter { $0.name == name } }
        func values(_ key: String, of name: String) -> [String] {
            named(name).compactMap { $0.parameters[key] as? String }
        }
    }

    private final class Notifications: NotificationSchedulerProtocol {
        var statuses: [UNAuthorizationStatus]
        var asked = 0
        init(_ statuses: [UNAuthorizationStatus]) { self.statuses = statuses }
        func enableForegroundPresentation() {}
        func requestAuthorization() async -> Bool { asked += 1; return false }
        func authorizationStatus() async -> UNAuthorizationStatus {
            statuses.count > 1 ? statuses.removeFirst() : statuses[0]
        }
        func removeLegacyDailyReminders() {}
        func scheduleGoalNotification(after seconds: TimeInterval) {}
        func cancelGoalNotification() {}
        func scheduleEatingEndNotification(after seconds: TimeInterval) {}
        func cancelEatingEndNotification() {}
    }

    private let noDispatch = DispatchFunction(dispatchAction: { _ in }, dispatchThunk: { _ in })

    private func logged(_ steps: [(Action, AppState)]) -> TrackerSpy {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        for (action, state) in steps {
            middleware.handle(action: action, state: state, dispatch: noDispatch)
        }
        return tracker
    }

    private func sunnah(weekly: Bool, whiteDays: Bool, minute: Int = 20 * 60) -> AppState {
        var state = AppState()
        state.sunnahState.settings.weekly = weekly
        state.sunnahState.settings.whiteDays = whiteDays
        state.sunnahState.settings.minuteOfDay = minute
        return state
    }

    private func change(to state: AppState) -> (Action, AppState) {
        (SunnahAction.settingsChanged(state.sunnahState.settings), state)
    }

    private func offer(_ trigger: PaywallTrigger?) -> AppState {
        var state = AppState()
        state.proState.trigger = trigger
        return state
    }

    private func notice(_ notice: ProNotice?) -> AppState {
        var state = AppState()
        state.proState.notice = notice
        return state
    }

    // MARK: - sunnah_mode_changed / sunnah_disabled

    func testSwitchingTheScheduleOnAnArmedReminderReportsBothModes() {
        let tracker = logged([
            (SunnahAction.refresh, sunnah(weekly: true, whiteDays: false)),
            change(to: sunnah(weekly: true, whiteDays: true)),
            change(to: sunnah(weekly: false, whiteDays: true)),
        ])
        XCTAssertEqual(tracker.values("mode", of: "sunnah_mode_changed"), ["both", "white_days"])
        XCTAssertEqual(tracker.values("previous_mode", of: "sunnah_mode_changed"), ["weekly", "both"])
        XCTAssertTrue(tracker.named("sunnah_disabled").isEmpty)
    }

    func testSwitchingEverythingOffReportsTheModeThatWasOn() {
        let tracker = logged([
            (SunnahAction.refresh, sunnah(weekly: true, whiteDays: true)),
            change(to: sunnah(weekly: false, whiteDays: false)),
        ])
        XCTAssertEqual(tracker.values("previous_mode", of: "sunnah_disabled"), ["both"])
        XCTAssertTrue(tracker.named("sunnah_mode_changed").isEmpty)
    }

    func testTheFirstSwitchingOnIsNeitherAChangeNorADisable() {
        let tracker = logged([
            (SunnahAction.refresh, sunnah(weekly: false, whiteDays: false)),
            change(to: sunnah(weekly: true, whiteDays: false)),
        ])
        XCTAssertTrue(tracker.named("sunnah_mode_changed").isEmpty)
        XCTAssertTrue(tracker.named("sunnah_disabled").isEmpty)
    }

    func testMovingTheReminderHourIsSilent() {
        let tracker = logged([
            (SunnahAction.refresh, sunnah(weekly: true, whiteDays: false)),
            change(to: sunnah(weekly: true, whiteDays: false, minute: 21 * 60)),
            change(to: sunnah(weekly: true, whiteDays: false, minute: 22 * 60)),
        ])
        XCTAssertTrue(tracker.named("sunnah_mode_changed").isEmpty)
        XCTAssertTrue(tracker.named("sunnah_disabled").isEmpty)
    }

    // MARK: - privacy_policy_opened

    func testEachPrivacyLinkReportsItsScreen() {
        let tracker = logged([
            (AppLifecycleAction.privacyPolicyTapped(source: .about), AppState()),
            (AppLifecycleAction.privacyPolicyTapped(source: .paywall), offer(.home)),
        ])
        XCTAssertEqual(tracker.values("source", of: "privacy_policy_opened"), ["about", "paywall"])
    }

    // MARK: - restore_started / restore_nothing_found

    func testRestoreFromTheOfferReportsThePaywallAndItsDoor() {
        let tracker = logged([
            (ProAction.restoreStarted, offer(.fastFinished)),
            (ProAction.restoreFoundNothing, offer(.fastFinished)),
        ])
        XCTAssertEqual(tracker.values("source", of: "restore_started"), ["paywall"])
        XCTAssertEqual(tracker.values("trigger", of: "restore_started"), ["fast_finished"])
        XCTAssertEqual(tracker.values("source", of: "restore_nothing_found"), ["paywall"])
    }

    func testRestoreFromAboutReportsNoDoor() {
        let tracker = logged([
            (ProAction.restoreStarted, offer(nil)),
            (ProAction.restoreFoundNothing, offer(nil)),
        ])
        XCTAssertEqual(tracker.values("source", of: "restore_started"), ["about"])
        XCTAssertEqual(tracker.values("trigger", of: "restore_started"), ["none"])
        XCTAssertEqual(tracker.values("source", of: "restore_nothing_found"), ["about"])
    }

    func testAFailedRestoreStaysAPurchaseFailure() {
        let tracker = logged([(ProAction.restoreFailed(.other), offer(nil))])
        XCTAssertEqual(tracker.events.map(\.name), ["purchase_failed"])
    }

    // MARK: - push_prompt_shown / push_prompt_answered

    func testThePromptAndItsAnswerReportTheirSource() {
        let tracker = logged([
            (AppLifecycleAction.pushPromptShown(source: .fastStart), AppState()),
            (AppLifecycleAction.pushAuthorizationResolved(source: .fastStart, status: .authorized), AppState()),
            (AppLifecycleAction.pushPromptShown(source: .sunnah), AppState()),
            (AppLifecycleAction.pushAuthorizationResolved(source: .sunnah, status: .denied), AppState()),
        ])
        XCTAssertEqual(tracker.values("source", of: "push_prompt_shown"), ["fast_start", "sunnah"])
        XCTAssertEqual(tracker.values("source", of: "push_prompt_answered"), ["fast_start", "sunnah"])
        XCTAssertEqual(tracker.values("result", of: "push_prompt_answered"), ["allowed", "denied"])
    }

    func testAnswerVocabularyIsFixed() {
        XCTAssertEqual(PushPromptResult(.authorized).rawValue, "allowed")
        XCTAssertEqual(PushPromptResult(.ephemeral).rawValue, "allowed")
        XCTAssertEqual(PushPromptResult(.denied).rawValue, "denied")
        XCTAssertEqual(PushPromptResult(.provisional).rawValue, "provisional")
        XCTAssertEqual(PushPromptResult(.notDetermined).rawValue, "no_answer")
        XCTAssertEqual(PushPromptSource.fastStart.rawValue, "fast_start")
        XCTAssertEqual(PushPromptSource.sunnah.rawValue, "sunnah")
    }

    func testTheAskReportsTheShowBeforeAskingAndTheAnswerAfter() async {
        var dispatched: [Action] = []
        let notifications = Notifications([.notDetermined, .provisional])
        let asked = await SyncPushStatusThunk.requestIfUndetermined(
            source: .sunnah, notifications: notifications, dispatch: { dispatched.append($0) })

        XCTAssertTrue(asked)
        XCTAssertEqual(notifications.asked, 1)
        guard case let AppLifecycleAction.pushPromptShown(shownSource)? = dispatched.first else {
            return XCTFail("the show must be the first action, before the dialog")
        }
        XCTAssertEqual(shownSource, .sunnah)
        guard case let AppLifecycleAction.pushAuthorizationResolved(source, status)? = dispatched.last else {
            return XCTFail("the answer must be the last action")
        }
        XCTAssertEqual(source, .sunnah)
        XCTAssertEqual(status, .provisional)
    }

    func testNoDialogMeansNoShow() async {
        var dispatched: [Action] = []
        let asked = await SyncPushStatusThunk.requestIfUndetermined(
            source: .fastStart, notifications: Notifications([.denied]), dispatch: { dispatched.append($0) })

        XCTAssertFalse(asked)
        XCTAssertTrue(dispatched.isEmpty)
    }

    // MARK: - pro_notice_shown / pro_notice_dismissed

    func testANoticeReportsItsShowAndItsDismissalByKind() {
        let tracker = logged([
            (SunnahAction.refresh, notice(nil)),
            (ProAction.noticeShown(.goalChanged(fallbackHours: 16)), notice(.goalChanged(fallbackHours: 16))),
            (ProAction.noticeDismissed, notice(nil)),
            (ProAction.noticeShown(.entitlementRevoked), notice(.entitlementRevoked)),
            (ProAction.noticeDismissed, notice(nil)),
        ])
        XCTAssertEqual(tracker.values("kind", of: "pro_notice_shown"), ["goal_changed", "entitlement_revoked"])
        XCTAssertEqual(tracker.values("kind", of: "pro_notice_dismissed"), ["goal_changed", "entitlement_revoked"])
    }

    func testANoticeOverAnotherIsNotASecondShow() {
        let tracker = logged([
            (SunnahAction.refresh, notice(.entitlementRevoked)),
            (ProAction.noticeShown(.goalChanged(fallbackHours: 16)), notice(.goalChanged(fallbackHours: 16))),
        ])
        XCTAssertTrue(tracker.named("pro_notice_shown").isEmpty)
    }

    func testDismissingWithNoNoticeUpIsSilent() {
        let tracker = logged([
            (SunnahAction.refresh, notice(nil)),
            (ProAction.noticeDismissed, notice(nil)),
        ])
        XCTAssertTrue(tracker.named("pro_notice_dismissed").isEmpty)
    }
}
