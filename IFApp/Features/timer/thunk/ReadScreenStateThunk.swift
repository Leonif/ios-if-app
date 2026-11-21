//
//  ReadScreenStateThunk.swift
//  IFApp
//

import Foundation
import Redux

struct ReadScreenStateThunk: Thunk {
    let launch: AppLaunch

    func execute<State: Equatable>(state: State, dispatch: @escaping (Action) -> Void) async {
        guard let app = state as? AppState else { return }
        let now = Clock.now().timeIntervalSince1970
        dispatch(AppLifecycleAction.screenStateRead(
            state: app.timerState.screenState(at: now, plan: app.activePlan),
            launch: launch
        ))
    }
}
