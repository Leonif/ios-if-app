//
//  UIAction.swift
//  IFApp
//

import Redux

enum UIAction: Action {
    case planEditorOpened
    case planEditorClosed
    case mealPickerOpened
    case mealPickerClosed
    case streakMilestoneOpened
    case streakMilestoneClosed
    case resetConfirmOpened
    case resetConfirmClosed
    case resetConfirmDismissed
    case endEatingConfirmOpened
    case endEatingConfirmClosed
    case endEatingConfirmDismissed
}
