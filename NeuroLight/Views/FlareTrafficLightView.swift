//
//  FlareTrafficLightView.swift
//  Flare (Native iOS) — Web-Matched Obsidian & Radiant Glow Traffic Light Hero View
//

import SwiftUI

struct FlareTrafficLightView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService

    let onSelectColor: (FlareColor) -> Void
    let onOpenActiveBeacon: () -> Void
    let onOpenPairing: () -> Void
    let onOpenHistory: () -> Void
    let onOpenSettings: () -> Void
    let onSwitchToCaregiver: () -> Void

    @State private var showGuide = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Web-Matched App Header
                headerBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)

                // Active Flare Banner (if active sent flare exists)
                if let active = store.activeSentFlare {
                    activeSentBanner(active)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                }

                // Centered Hero Traffic Light Housing (Exact Web Layout)
                Spacer(minLength: 6)

                VStack(spacing: 16) {
                    ForEach(FlareColor.allCases) { color in
                        webTrafficLightCard(color)
                    }
                }
                .frame(maxWidth: 336)
                .padding(.horizontal, 20)

                // Subtle Switch to Carer Board Link (Exact Web Style)
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    onSwitchToCaregiver()
                } label: {
                    HStack(spacing: 6) {
                        if store.activeIncomingFlare != nil {
                            Circle()
                                .fill(Color(hex: "#EF4444"))
                                .frame(width: 8, height: 8)
                                .shadow(color: Color(hex: "#EF4444").opacity(0.8), radius: 5)
                        }
                        Text(store.activeIncomingFlare != nil ? "Live Flare on Carer Board →" : "Switch to Carer Board →")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(store.activeIncomingFlare != nil ? Color(hex: "#EF4444") : theme.textSecondary)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                }
                .buttonStyle(.plain)
                .padding(.top, 14)

                Spacer(minLength: 8)

                // Bottom Legend Footer (Exact Web Legend Row)
                HStack(spacing: 20) {
                    legendItem(color: .green, label: "Stable")
                    legendItem(color: .orange, label: "Struggling")
                    legendItem(color: .red, label: "Overwhelmed")
                }
                .padding(.vertical, 10)
                .padding(.bottom, 4)
            }
        }
        .sheet(isPresented: $showGuide) {
            FlareGuideSheet(theme: theme) { showGuide = false }
                .preferredColorScheme(theme.colorScheme)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            FlareWordmark(isPlus: subs.isPlus)

            Spacer()

            // ❓ Guide button
            webIconButton(emoji: "❓", action: { showGuide = true })

            // Circular Profile Avatar button (opens Settings)
            Button {
                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                onOpenSettings()
            } label: {
                Text(store.profile.avatarEmoji)
                    .font(.system(size: 20))
                    .frame(width: 40, height: 40)
                    .background(theme.card)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            // + Link Pill OR Contacts Icon w/ Orange Badge
            if store.contacts.isEmpty {
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    onOpenPairing()
                } label: {
                    Text("+ Link")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: "#60A5FA"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(hex: "#3B82F6").opacity(0.15))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color(hex: "#3B82F6").opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                ZStack(alignment: .topTrailing) {
                    webIconButton(emoji: "👥", action: onOpenPairing)
                    Text("\(store.contacts.count)")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 18, height: 18)
                        .background(Color(hex: "#F97316"))
                        .clipShape(Circle())
                        .offset(x: 3, y: -3)
                }
            }

            webIconButton(emoji: "📜", action: onOpenHistory)
            webIconButton(emoji: "⚙️", action: onOpenSettings)
        }
    }

    private func webIconButton(emoji: String, action: @escaping () -> Void) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            action()
        } label: {
            Text(emoji)
                .font(.system(size: 18))
                .frame(width: 40, height: 40)
                .background(theme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func activeSentBanner(_ flare: FlareRecord) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onOpenActiveBeacon()
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(flare.color.tint)
                    .frame(width: 10, height: 10)
                    .shadow(color: flare.color.tint.opacity(0.85), radius: 5)

                HStack(spacing: 0) {
                    Text("Active Flare: ")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                    Text(flare.color.rawValue.uppercased())
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(flare.color.tint)
                }

                if !flare.reassurances.isEmpty {
                    Text("· ❤️ \(flare.reassurances.count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.accent)
                }

                Spacer()

                Text("View Status →")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(flare.color.tint.opacity(0.45), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func webTrafficLightCard(_ color: FlareColor) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onSelectColor(color)
        } label: {
            ZStack {
                // Base obsidian card
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(theme.card)

                // Exact web radial inner sensory glow (.tl-glow)
                RadialGradient(
                    colors: [color.tint.opacity(0.24), .clear],
                    center: .center,
                    startRadius: 4,
                    endRadius: 150
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                VStack(spacing: 4) {
                    Text(color.emoji)
                        .font(.system(size: 46))
                        .padding(.bottom, 2)

                    Text(color.displayName)
                        .font(.system(size: 22, weight: .heavy))
                        .tracking(-0.3)
                        .foregroundStyle(color.tint)

                    Text(color.subtext)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(color.tint.opacity(theme == .highContrast ? 0.9 : 0.42), lineWidth: 2)
            )
            .shadow(color: color.tint.opacity(0.30), radius: 18, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }

    private func legendItem(color: FlareColor, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color.tint)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.textSecondary)
        }
    }
}
