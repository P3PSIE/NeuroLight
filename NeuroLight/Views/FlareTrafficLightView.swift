//
//  FlareTrafficLightView.swift
//  Flare (Native iOS) — Primary 3-State Traffic Light Check-In Screen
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

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if let active = store.activeSentFlare {
                            activeSentBanner(active)
                        }

                        VStack(spacing: 6) {
                            Text("How are you right now?")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                            Text("Tap a light to check in or let your circle know.")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 4)

                        VStack(spacing: 16) {
                            ForEach(FlareColor.allCases) { color in
                                trafficLightButton(color)
                            }
                        }
                        .padding(.top, 4)

                        modeSwitchCard
                            .padding(.top, 6)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 32)
                }
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Text(store.profile.avatarEmoji)
                    .font(.system(size: 24))
                    .frame(width: 38, height: 38)
                    .background(theme.card)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(theme.border, lineWidth: 1))

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text("Flare")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        if subs.isPlus {
                            Text("PLUS")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(theme.accent)
                                .clipShape(Capsule())
                        }
                    }
                    Text(store.profile.name.isEmpty ? "Tap to express" : store.profile.name)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            headerIconButton(systemName: "person.2.fill", badge: store.contacts.count > 0 ? "\(store.contacts.count)" : nil, action: onOpenPairing)
            headerIconButton(systemName: "chart.bar.doc.horizontal", badge: nil, action: onOpenHistory)
            headerIconButton(systemName: "gearshape.fill", badge: nil, action: onOpenSettings)
        }
    }

    private func headerIconButton(systemName: String, badge: String?, action: @escaping () -> Void) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            action()
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: systemName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(theme.card)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(theme.border, lineWidth: 1))

                if let badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(theme.accent)
                        .clipShape(Capsule())
                        .offset(x: 4, y: -3)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func activeSentBanner(_ flare: FlareRecord) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onOpenActiveBeacon()
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(flare.color.tint)
                    .frame(width: 12, height: 12)
                    .shadow(color: flare.color.tint.opacity(0.8), radius: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Active Flare: \(flare.color.displayName)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text(flare.reassurances.isEmpty ? "Listening for reassurances · Tap to view" : "❤️ \(flare.reassurances.count) reassurance(s) received · Tap to view")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(14)
            .background(flare.color.tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(flare.color.tint.opacity(0.45), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func trafficLightButton(_ color: FlareColor) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onSelectColor(color)
        } label: {
            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(color.tint.opacity(0.22))
                        .frame(width: 72, height: 72)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [color.tint.opacity(0.95), color.tint],
                                center: .topLeading,
                                startRadius: 6,
                                endRadius: 34
                            )
                        )
                        .frame(width: 54, height: 54)
                        .shadow(color: color.tint.opacity(0.65), radius: 14, x: 0, y: 4)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(color.displayName)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text(color.subtext)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(color.tint.opacity(0.85))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(color.tint.opacity(theme == .highContrast ? 0.9 : 0.32), lineWidth: theme == .highContrast ? 2 : 1.5)
            )
            .shadow(color: color.tint.opacity(0.14), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    private var modeSwitchCard: some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onSwitchToCaregiver()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(theme.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Carer & Supporter Board")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text(store.activeIncomingFlare != nil ? "Live flare incoming right now" : "Check in on your Support Circle")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(store.activeIncomingFlare != nil ? Color(hex: "#EF4444") : theme.textSecondary)
                }

                Spacer()

                if store.activeIncomingFlare != nil {
                    Text("LIVE")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(hex: "#EF4444"))
                        .clipShape(Capsule())
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(16)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
