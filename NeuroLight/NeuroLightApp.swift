//
//  NeuroLightApp.swift
//  Flare (Native iOS)
//

import SwiftUI

@main
struct NeuroLightApp: App {
    var body: some Scene {
        WindowGroup {
            FlareRootView()
                .onOpenURL { url in
                    FlareDeepLinkRouter.shared.handle(url: url)
                }
        }
    }
}
