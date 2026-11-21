//
//  AnalyticsEvent.swift
//  IFApp
//

import Foundation

private func code(_ value: Int, width: Int) -> String {
    String(format: "%0\(width)d", value)
}

enum AnalyticsEvent {
    case appOpened
    case fastStarted(goalHours: Double)
    case fastStopped(durationSeconds: Int, completed: Bool, stage: String, backdatedMinutes: Int)
    case fastStopUndone
    case goalReached(goalHours: Double)
    case fastReset(elapsedMinutes: Int)
    case eatingWindowStarted
    case fastChained
    case timeAdjusted
    case endFastRefused(unavoidable: Bool)
    case lastMealLogged(backdated: Bool, minutesAgo: Int, inputMethod: String)
    case sourcesOpened
    case sourceArticleOpened(articleID: Int)
    case sourceOriginalOpened(articleID: Int)
    case sourceArticleClosed(articleID: Int, reachedEnd: Bool)
    case sunnahOpened(source: String)
    case sunnahEnabled(mode: String, pushAllowed: Bool)
    case historyOpened(source: String)
    case historyRecordDeleted
    case historyExported
    case historyLoadFailed(reason: String)
    case reviewPrompted(trigger: String)
    case streakMilestone(days: Int)
    case planSelected(plan: String, goalHours: Int)
    case planConfirmed(plan: String, goalHours: Int)
    case paywallShown(trigger: String)
    case paywallDismissed(trigger: String)
    case purchaseStarted(trigger: String, product: String)
    case purchaseCompleted(trigger: String, product: String, flow: String)
    case purchaseFailed(trigger: String, reason: String)
    case restoreCompleted
    case themeActive(dark: Bool)
    case eatingWindowEnded(how: String)
    case sheetShown(sheet: String, entry: String?, source: String?)
    case sheetResult(sheet: String, result: String)
    case fastResultShown(goalReached: Bool, restored: Bool)
    case fastResultAction(button: String, goalReached: Bool)
    case homeViewed(state: String, launch: String)
    case sunnahModeChanged(mode: String, previousMode: String)
    case sunnahDisabled(previousMode: String)
    case privacyPolicyOpened(source: String)
    case restoreStarted(source: String, trigger: String)
    case restoreNothingFound(source: String)
    case pushPromptShown(source: String)
    case pushPromptAnswered(source: String, result: String)
    case proNoticeShown(kind: String)
    case proNoticeDismissed(kind: String)

    var name: String {
        switch self {
        case .appOpened: return "app_opened"
        case .fastStarted: return "fast_started"
        case .fastStopped: return "fast_stopped"
        case .fastStopUndone: return "fast_stop_undone"
        case .goalReached: return "goal_reached"
        case .fastReset: return "fast_reset"
        case .eatingWindowStarted: return "eating_window_started"
        case .fastChained: return "fast_chained"
        case .timeAdjusted: return "time_adjusted"
        case .endFastRefused: return "end_fast_refused"
        case .lastMealLogged: return "last_meal_logged"
        case .sourcesOpened: return "sources_opened"
        case .sourceArticleOpened: return "source_article_opened"
        case .sourceOriginalOpened: return "source_original_opened"
        case .sourceArticleClosed: return "source_article_closed"
        case .sunnahOpened: return "sunnah_opened"
        case .sunnahEnabled: return "sunnah_enabled"
        case .historyOpened: return "history_opened"
        case .historyRecordDeleted: return "history_record_deleted"
        case .historyExported: return "history_exported"
        case .historyLoadFailed: return "history_load_failed"
        case .reviewPrompted: return "review_prompted"
        case .streakMilestone: return "streak_milestone"
        case .planSelected: return "plan_selected"
        case .planConfirmed: return "plan_confirmed"
        case .paywallShown: return "paywall_shown"
        case .paywallDismissed: return "paywall_dismissed"
        case .purchaseStarted: return "purchase_started"
        case .purchaseCompleted: return "purchase_completed"
        case .purchaseFailed: return "purchase_failed"
        case .restoreCompleted: return "restore_completed"
        case .themeActive: return "theme_active"
        case .eatingWindowEnded: return "eating_window_ended"
        case .sheetShown: return "sheet_shown"
        case .sheetResult: return "sheet_result"
        case .fastResultShown: return "fast_result_shown"
        case .fastResultAction: return "fast_result_action"
        case .homeViewed: return "home_viewed"
        case .sunnahModeChanged: return "sunnah_mode_changed"
        case .sunnahDisabled: return "sunnah_disabled"
        case .privacyPolicyOpened: return "privacy_policy_opened"
        case .restoreStarted: return "restore_started"
        case .restoreNothingFound: return "restore_nothing_found"
        case .pushPromptShown: return "push_prompt_shown"
        case .pushPromptAnswered: return "push_prompt_answered"
        case .proNoticeShown: return "pro_notice_shown"
        case .proNoticeDismissed: return "pro_notice_dismissed"
        }
    }

    var parameters: [String: Any] {
        switch self {
        case let .fastStarted(goalHours):
            return ["goal_hours": code(Int(goalHours.rounded()), width: 2)]
        case let .goalReached(goalHours):
            return ["goal_hours": code(Int(goalHours.rounded()), width: 2)]
        case let .fastStopped(durationSeconds, completed, stage, backdatedMinutes):
            return [
                "duration_seconds": durationSeconds,
                "duration_hours": code(durationSeconds / 3600, width: 3),
                "completed": completed ? "true" : "false",
                "stage": stage,
                "end_backdated_minutes": code(backdatedMinutes, width: 4),
            ]
        case let .fastReset(elapsedMinutes):
            return ["elapsed_minutes": code(elapsedMinutes, width: 4)]
        case let .lastMealLogged(backdated, minutesAgo, inputMethod):
            return [
                "backdated": backdated ? "true" : "false",
                "minutes_ago": code(minutesAgo, width: 4),
                "input_method": inputMethod,
            ]
        case let .themeActive(dark):
            return ["theme": dark ? "dark" : "light"]
        case let .endFastRefused(unavoidable):
            return ["unavoidable": unavoidable ? "1" : "0"]
        case let .reviewPrompted(trigger):
            return ["trigger": trigger]
        case let .streakMilestone(days):
            return ["days": code(days, width: 2)]
        case let .historyOpened(source):
            return ["source": source]
        case let .sunnahOpened(source):
            return ["source": source]
        case let .sourceArticleOpened(articleID), let .sourceOriginalOpened(articleID):
            return ["article": code(articleID, width: 2)]
        case let .sourceArticleClosed(articleID, reachedEnd):
            return [
                "article": code(articleID, width: 2),
                "reached_end": reachedEnd ? "true" : "false",
            ]
        case let .sunnahEnabled(mode, pushAllowed):
            return [
                "mode": mode,
                "push_allowed": pushAllowed ? "true" : "false",
            ]
        case let .historyLoadFailed(reason):
            return ["reason": reason]
        case let .planSelected(plan, goalHours),
             let .planConfirmed(plan, goalHours):
            return [
                "plan": plan,
                "goal_hours": code(goalHours, width: 2),
            ]
        case let .paywallShown(trigger), let .paywallDismissed(trigger):
            return ["trigger": trigger]
        case let .purchaseStarted(trigger, product):
            return [
                "trigger": trigger,
                "product": product,
            ]
        case let .purchaseCompleted(trigger, product, flow):
            return [
                "trigger": trigger,
                "product": product,
                "flow": flow,
            ]
        case let .purchaseFailed(trigger, reason):
            return [
                "trigger": trigger,
                "reason": reason,
            ]
        case let .eatingWindowEnded(how):
            return ["how": how]
        case let .sheetShown(sheet, entry, source):
            var parameters = ["sheet": sheet]
            parameters["entry"] = entry
            parameters["source"] = source
            return parameters
        case let .sheetResult(sheet, result):
            return [
                "sheet": sheet,
                "result": result,
            ]
        case let .fastResultShown(goalReached, restored):
            return [
                "goal_reached": goalReached ? "true" : "false",
                "restored": restored ? "true" : "false",
            ]
        case let .fastResultAction(button, goalReached):
            return [
                "button": button,
                "goal_reached": goalReached ? "true" : "false",
            ]
        case let .homeViewed(state, launch):
            return [
                "state": state,
                "launch": launch,
            ]
        case let .sunnahModeChanged(mode, previousMode):
            return [
                "mode": mode,
                "previous_mode": previousMode,
            ]
        case let .sunnahDisabled(previousMode):
            return ["previous_mode": previousMode]
        case let .privacyPolicyOpened(source), let .restoreNothingFound(source),
             let .pushPromptShown(source):
            return ["source": source]
        case let .restoreStarted(source, trigger):
            return [
                "source": source,
                "trigger": trigger,
            ]
        case let .pushPromptAnswered(source, result):
            return [
                "source": source,
                "result": result,
            ]
        case let .proNoticeShown(kind), let .proNoticeDismissed(kind):
            return ["kind": kind]
        case .appOpened, .eatingWindowStarted, .fastChained, .timeAdjusted, .sourcesOpened,
             .historyRecordDeleted, .historyExported, .restoreCompleted, .fastStopUndone:
            return [:]
        }
    }
}
