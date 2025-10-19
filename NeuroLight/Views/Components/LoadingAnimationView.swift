//
//  LoadingAnimationView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import SwiftUI

struct LoadingAnimationView: View {
    @State private var currentLight = 0
    @Binding var isLoading: Bool

    private let lights: [(color: Color, emoji: String, name: String)] = [
        (Theme.Colors.green, "🟢", "Stable"),
        (Theme.Colors.orange, "🟠", "Struggling"),
        (Theme.Colors.red, "🔴", "Overwhelmed")
    ]

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: Theme.Spacing.xlarge) {
                // App Title
                Text("NeuroLight")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.Colors.text)

                // Traffic Lights Animation
                VStack(spacing: Theme.Spacing.large) {
                    ForEach(0..<3) { index in
                        Circle()
                            .fill(lights[index].color)
                            .frame(width: 80, height: 80)
                            .opacity(currentLight >= index ? 1.0 : 0.3)
                            .scaleEffect(currentLight == index ? 1.1 : 1.0)
                            .shadow(
                                color: currentLight >= index ? lights[index].color.opacity(0.6) : Color.clear,
                                radius: 20,
                                x: 0,
                                y: 10
                            )
                            .overlay(
                                Text(lights[index].emoji)
                                    .font(.system(size: 40))
                                    .opacity(currentLight >= index ? 1.0 : 0.3)
                            )
                            .animation(.easeInOut(duration: 0.5), value: currentLight)
                    }
                }

                Text("Loading...")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.text.opacity(0.7))
            }
        }
        .onAppear {
            startAnimation()
        }
    }

    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
            if isLoading {
                currentLight = (currentLight + 1) % 4
                if currentLight == 3 {
                    currentLight = 0
                }
            } else {
                timer.invalidate()
            }
        }
    }
}

#Preview {
    LoadingAnimationView(isLoading: .constant(true))
}
