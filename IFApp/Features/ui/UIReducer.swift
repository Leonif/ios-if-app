//
//  UIReducer.swift
//  IFApp
//

import Redux

func uiReducer(state: UIState, action: Action) -> UIState {
    var newState = state

    switch action as? UIAction {
    case .planEditorOpened: newState.planEditorOpen = true
    case .planEditorClosed: newState.planEditorOpen = false
    case .mealPickerOpened: newState.mealPickerOpen = true
    case .mealPickerClosed: newState.mealPickerOpen = false
    case .streakMilestoneOpened: newState.streakMilestoneOpen = true
    case .streakMilestoneClosed: newState.streakMilestoneOpen = false
    case .resetConfirmOpened: newState.resetConfirmOpen = true
    case .resetConfirmClosed, .resetConfirmDismissed: newState.resetConfirmOpen = false
    case .endEatingConfirmOpened: newState.endEatingConfirmOpen = true
    case .endEatingConfirmClosed, .endEatingConfirmDismissed: newState.endEatingConfirmOpen = false
    case .none: break
    }

    return newState
}
