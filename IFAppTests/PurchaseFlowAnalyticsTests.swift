//
//  PurchaseFlowAnalyticsTests.swift
//  IFAppTests
//

import XCTest
import Redux
@testable import IFApp

final class PurchaseFlowAnalyticsTests: XCTestCase {

    private final class TrackerSpy: AnalyticsTrackerProtocol {
        var events: [AnalyticsEvent] = []
        func log(_ event: AnalyticsEvent) { events.append(event) }
        func setUserProperty(_ value: String?, forName name: String) {}

        var completions: [[String: String]] {
            events.filter { $0.name == "purchase_completed" }
                .map { $0.parameters.compactMapValues { $0 as? String } }
        }
    }

    private let noDispatch = DispatchFunction(dispatchAction: { _ in }, dispatchThunk: { _ in })

    func testAPurchaseOnTheSheetIsDirect() {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        var state = AppState()
        state.proState.trigger = .manual

        middleware.handle(action: ProAction.purchaseCompleted, state: state, dispatch: noDispatch)

        XCTAssertEqual(tracker.completions, [
            ["trigger": "manual", "product": ProCatalog.productID, "flow": "direct"],
        ])
    }

    func testAnApprovedPendingPurchaseCompletesAsDeferred() {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        var state = AppState()
        state.proState.trigger = .fastFinished

        middleware.handle(action: ProAction.purchasePending, state: state, dispatch: noDispatch)
        state.proState.trigger = nil
        state.proState.entitlement = .pro
        middleware.handle(action: ProAction.entitlementChanged(.pro), state: state, dispatch: noDispatch)
        middleware.handle(action: ProAction.pendingPurchaseApproved, state: state, dispatch: noDispatch)

        XCTAssertEqual(tracker.events.map(\.name), ["purchase_failed", "purchase_completed"])
        XCTAssertEqual(tracker.completions, [
            ["trigger": "unknown", "product": ProCatalog.productID, "flow": "deferred"],
        ])
    }

    func testAnEntitlementArrivingFromElsewhereIsNotAPurchase() {
        let tracker = TrackerSpy()
        let middleware = AnalyticsMiddleware(tracker: tracker)
        var state = AppState()
        state.proState.entitlement = .pro

        middleware.handle(action: ProAction.entitlementChanged(.pro), state: state, dispatch: noDispatch)
        middleware.handle(action: ProAction.storeResolved(entitlement: .pro, product: nil),
                          state: state, dispatch: noDispatch)

        XCTAssertTrue(tracker.completions.isEmpty)
    }

    func testFlowVocabularyIsFixed() {
        XCTAssertEqual(Set([PurchaseFlow.direct, .deferred].map(\.rawValue)), ["direct", "deferred"])
    }
}
