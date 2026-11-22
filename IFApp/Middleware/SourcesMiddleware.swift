//
//  SourcesMiddleware.swift
//  IFApp
//

import Foundation
import Redux

final class SourcesMiddleware: Middleware {
    func handle<State: Equatable>(thunk: Thunk, state: State) {}

    func handle<State: Equatable>(action: Action, state: State, dispatch: DispatchFunction) {
        switch action {
        case let AppLifecycleAction.sourceOriginalOpened(_, url):
            dispatch(OpenExternalLinkThunk(url: url))
        case AppLifecycleAction.privacyPolicyTapped:
            dispatch(OpenExternalLinkThunk(url: SiteLinks.privacyPolicy))
        default:
            break
        }
    }
}
