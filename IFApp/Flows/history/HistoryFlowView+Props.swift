//
//  HistoryFlowView+Props.swift
//  IFApp
//

import Foundation

extension HistoryFlowView {
    struct Props: Equatable {
        let records: [FastRecord]
        let streak: StreakStatus
        let isRunning: Bool
        let isPro: Bool
        let isExporting: Bool
        let isExportBusy: Bool

        init(state: AppState) {
            records = state.historyState.records
            streak = state.streak
            isRunning = state.timerState.isRunning
            isPro = state.proState.isPro
            isExporting = state.historyState.isExporting
            isExportBusy = state.historyState.isExportBusy
        }
    }
}
