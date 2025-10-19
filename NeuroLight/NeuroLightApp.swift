//
//  NeuroLightApp.swift
//  NeuroLight
//
//  Created by Leroy Lent on 17/10/2025.
//

import SwiftUI

@main
struct NeuroLightApp: App {
    @StateObject private var dataService = DataService.shared
    @StateObject private var notificationService = NotificationService.shared
    @StateObject private var multipeerService = MultipeerService.shared

    @State private var isLoading = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                if isLoading {
                    LoadingAnimationView(isLoading: $isLoading)
                        .transition(.opacity)
                } else {
                    TrafficLightView()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.5), value: isLoading)
            .onAppear {
                // Show loading screen for 2 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    isLoading = false
                }
            }
        }
    }
}
