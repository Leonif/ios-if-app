//
//  HistoryFlowView+FocusRequest.swift
//  IFApp
//

import Foundation

extension HistoryFlowView {
    struct FocusRequest: Equatable {
        let token = UUID()
        let source: HistoryEntrySource
        let recordID: UUID?
    }
}
