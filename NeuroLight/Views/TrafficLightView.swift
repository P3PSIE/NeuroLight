//
//  TrafficLightView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import SwiftUI

struct TrafficLightView: View {
    @State private var showingSettings = false
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: Theme.Spacing.large) {
                    Spacer()

                    // Three traffic light buttons
                    ForEach(StatusColor.allCases, id: \.self) { color in
                        Button {
                            HapticManager.shared.medium()
                            navigationPath.append(color)
                        } label: {
                            TrafficLightButton(color: color)
                        }
                        .buttonStyle(TrafficLightButtonStyle())
                        .accessibilityLabel("\(color.displayName) button")
                        .accessibilityHint("Double tap to select \(color.displayName) status")
                    }

                    Spacer()

                    // Legend at bottom
                    HStack(spacing: Theme.Spacing.large) {
                        LegendItem(color: .green, label: "Okay")
                        LegendItem(color: .orange, label: "Struggling")
                        LegendItem(color: .red, label: "Overwhelmed")
                    }
                    .padding(.bottom, Theme.Spacing.medium)
                }
                .padding(Theme.Spacing.large)

                // Settings button in top-right
                VStack {
                    HStack {
                        Spacer()
                        Button(action: { showingSettings = true }) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 24))
                                .foregroundColor(Theme.Colors.text)
                                .frame(width: Theme.TouchTarget.minimum, height: Theme.TouchTarget.minimum)
                        }
                        .accessibilityLabel("Settings")
                    }
                    .padding()
                    Spacer()
                }
            }
            .navigationDestination(for: StatusColor.self) { color in
                EmojiGridView(selectedColor: color)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("DismissToRoot"))) { _ in
                navigationPath = NavigationPath()
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct TrafficLightButton: View {
    let color: StatusColor

    var body: some View {
        Circle()
            .fill(color.color)
            .frame(width: 140, height: 140)
            .shadow(color: color.color.opacity(0.3), radius: 15, x: 0, y: 8)
            .overlay(
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                color.color.opacity(0.8),
                                color.color
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                Text(color.emoji)
                    .font(.system(size: 60))
            )
    }
}

struct LegendItem: View {
    let color: StatusColor
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color.color)
                .frame(width: 16, height: 16)
            Text(label)
                .font(Theme.Fonts.caption())
                .foregroundColor(Theme.Colors.text)
        }
    }
}

struct TrafficLightButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .shadow(
                color: configuration.isPressed ? .white.opacity(0.5) : .clear,
                radius: configuration.isPressed ? 20 : 0,
                x: 0,
                y: 0
            )
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    TrafficLightView()
}
