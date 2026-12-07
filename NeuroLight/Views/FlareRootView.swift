//
//  FlareRootView.swift
//  Flare (Native iOS) — Main Shell, Live 4s Cloud Polling, Local Notifications & Deep-Link Router
//

import SwiftUI
import Combine
import UserNotifications

@MainActor
final class FlareDeepLinkRouter: ObservableObject {
    static let shared = FlareDeepLinkRouter()
    @Published var pendingColor: FlareColor?
    @Published var pendingPairCode: String?
    @Published var openCaregiverBoard = false

    private init() {}

    func handle(url: URL) {
        guard url.scheme?.lowercased() == "flare" else { return }
        let host = (url.host ?? "").lowercased()
        let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = comps?.queryItems ?? []

        switch host {
        case "red":
            pendingColor = .red
        case "orange", "amber":
            pendingColor = .orange
        case "green":
            pendingColor = .green
        case "caregiver", "carer":
            openCaregiverBoard = true
        case "send":
            if let c = queryItems.first(where: { $0.name == "color" })?.value?.lowercased(),
               let parsed = FlareColor(rawValue: c) {
                pendingColor = parsed
            }
        case "pair":
            if let code = queryItems.first(where: { $0.name == "code" })?.value {
                pendingPairCode = code.filter(\.isNumber)
            }
        default:
            break
        }
    }
}

struct FlareRootView: View {
    @StateObject private var store = FlareStore.shared
    @StateObject private var subs = FlareSubscriptionService.shared
    @StateObject private var router = FlareDeepLinkRouter.shared

    @State private var currentMode: FlareMode = FlareStore.shared.profile.defaultMode
    @State private var checkInColor: FlareColor?
    @State private var showActiveBeacon = false
    @State private var showPairing = false
    @State private var pairCodeForSheet: String?
    @State private var showHistory = false
    @State private var showSettings = false
    @State private var showPlusSheet = false

    @State private var lastNotifiedFlareID: String?
    @State private var pollTask: Task<Void, Never>?

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        ZStack(alignment: .top) {
            theme.background.ignoresSafeArea()

            if !store.profile.hasChosenMode {
                firstLaunchRolePicker
            } else {
                Group {
                    if currentMode == .sender {
                        FlareTrafficLightView(
                            store: store,
                            subs: subs,
                            onSelectColor: { color in checkInColor = color },
                            onOpenActiveBeacon: { showActiveBeacon = true },
                            onOpenPairing: { pairCodeForSheet = nil; showPairing = true },
                            onOpenHistory: { showHistory = true },
                            onOpenSettings: { showSettings = true },
                            onSwitchToCaregiver: { withAnimation { currentMode = .caregiver } }
                        )
                    } else {
                        FlareCaregiverView(
                            store: store,
                            subs: subs,
                            onOpenPairing: { pairCodeForSheet = nil; showPairing = true },
                            onOpenHistory: { showHistory = true },
                            onOpenSettings: { showSettings = true },
                            onOpenPlus: { showPlusSheet = true },
                            onSwitchToSender: { withAnimation { currentMode = .sender } }
                        )
                    }
                }
            }

            // Global Floating Live Incoming Flare Alert Banner (visible while in Sender mode)
            if currentMode == .sender, store.profile.hasChosenMode, let incoming = store.activeIncomingFlare {
                incomingFloatingBanner(incoming)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .preferredColorScheme(theme.colorScheme)
        .onAppear {
            currentMode = store.profile.defaultMode
            requestLocalNotifications()
            startGlobalCloudPolling()
            consumePendingDeepLinks()
        }
        .onDisappear {
            pollTask?.cancel()
            pollTask = nil
        }
        .onChange(of: router.pendingColor) { _ in consumePendingDeepLinks() }
        .onChange(of: router.pendingPairCode) { _ in consumePendingDeepLinks() }
        .onChange(of: router.openCaregiverBoard) { _ in consumePendingDeepLinks() }
        .sheet(item: $checkInColor) { color in
            FlareCheckInFlowView(
                color: color,
                store: store,
                subs: subs,
                onOpenPairing: {
                    checkInColor = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showPairing = true
                    }
                },
                onOpenPlus: {
                    showPlusSheet = true
                },
                onDismiss: {
                    checkInColor = nil
                }
            )
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showActiveBeacon) {
            if let active = store.activeSentFlare {
                NavigationStack {
                    ZStack {
                        theme.background.ignoresSafeArea()
                        FlareActiveBeaconView(flare: active, store: store, subs: subs) {
                            showActiveBeacon = false
                        }
                    }
                    .navigationTitle("Active Flare")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Close") { showActiveBeacon = false }
                                .foregroundStyle(theme.accent)
                        }
                    }
                }
                .preferredColorScheme(theme.colorScheme)
            }
        }
        .sheet(isPresented: $showPairing) {
            FlarePairingView(
                store: store,
                subs: subs,
                initialPairCode: pairCodeForSheet,
                onOpenPlus: { showPlusSheet = true },
                onDismiss: { showPairing = false; pairCodeForSheet = nil }
            )
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showHistory) {
            FlareHistoryInsightsView(
                store: store,
                subs: subs,
                onOpenPlus: { showPlusSheet = true },
                onDismiss: { showHistory = false }
            )
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showSettings) {
            FlareSettingsView(
                store: store,
                subs: subs,
                onOpenPlus: { showPlusSheet = true },
                onDismiss: { showSettings = false }
            )
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showPlusSheet) {
            FlarePlusSheetView(store: store, subs: subs) {
                showPlusSheet = false
            }
            .preferredColorScheme(theme.colorScheme)
        }
    }

    // MARK: - First Launch Role Picker
    private var firstLaunchRolePicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🚦").font(.system(size: 56))
            VStack(spacing: 8) {
                Text("Welcome to Flare")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Text("Calm, low-demand communication for when words feel too heavy. You can switch modes anytime.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }

            VStack(spacing: 14) {
                roleChoiceCard(
                    emoji: "✨",
                    title: "Express Myself",
                    subtitle: "Send 1-tap Red, Amber & Green check-ins to trusted people.",
                    mode: .sender,
                    tint: FlareColor.green.tint
                )
                roleChoiceCard(
                    emoji: "❤️",
                    title: "Carer & Supporter",
                    subtitle: "Receive live alerts and send instant 1-tap reassurances.",
                    mode: .caregiver,
                    tint: theme.accent
                )
            }
            .padding(.horizontal, 20)

            Spacer()
        }
    }

    private func roleChoiceCard(emoji: String, title: String, subtitle: String, mode: FlareMode, tint: Color) -> some View {
        Button {
            store.profile.defaultMode = mode
            store.profile.hasChosenMode = true
            store.persistProfile()
            currentMode = mode
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            Task { await FlareAPIService.shared.syncProfile(store.profile) }
        } label: {
            HStack(spacing: 16) {
                Text(emoji)
                    .font(.system(size: 32))
                    .frame(width: 56, height: 56)
                    .background(tint.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(tint)
            }
            .padding(18)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(tint.opacity(0.45), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Floating Live Alert Banner
    private func incomingFloatingBanner(_ flare: FlareRecord) -> some View {
        HStack(spacing: 12) {
            Text(flare.avatarEmoji ?? "🦊").font(.system(size: 26))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(flare.userName): \(flare.color.displayName)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(flare.feelings.first.map { "\($0.emoji) \($0.label)" } ?? flare.color.subtext)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
            }
            Spacer()
            Button("Care ❤️") {
                withAnimation { currentMode = .caregiver }
            }
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(flare.color.tint)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.white)
            .clipShape(Capsule())
        }
        .padding(14)
        .background(flare.color.tint)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: flare.color.tint.opacity(0.45), radius: 14, y: 6)
    }

    // MARK: - Deep Link Consumer
    private func consumePendingDeepLinks() {
        if let color = router.pendingColor {
            router.pendingColor = nil
            store.profile.hasChosenMode = true
            store.persistProfile()
            currentMode = .sender
            checkInColor = color
        }
        if let code = router.pendingPairCode {
            router.pendingPairCode = nil
            store.profile.hasChosenMode = true
            store.persistProfile()
            pairCodeForSheet = code
            showPairing = true
        }
        if router.openCaregiverBoard {
            router.openCaregiverBoard = false
            store.profile.hasChosenMode = true
            store.persistProfile()
            currentMode = .caregiver
        }
    }

    // MARK: - Global 4s Cloud Polling & Local Notifications
    private func requestLocalNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func postLocalNotification(for flare: FlareRecord) {
        let content = UNMutableNotificationContent()
        content.title = "\(flare.color.emoji) \(flare.userName): \(flare.color.displayName)"
        let feelingsStr = flare.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: ", ")
        content.body = feelingsStr.isEmpty ? flare.color.subtext : feelingsStr
        content.sound = .default
        let req = UNNotificationRequest(identifier: "flare_\(flare.id)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    private func startGlobalCloudPolling() {
        pollTask?.cancel()
        pollTask = Task {
            await FlareAPIService.shared.syncProfile(store.profile)
            var tick = 0
            while !Task.isCancelled {
                // Poll active flares every 4 seconds
                if let result = try? await FlareAPIService.shared.getActiveFlares(userId: store.profile.userId) {
                    if let incoming = result.incoming {
                        let isNew = incoming.id != lastNotifiedFlareID
                        store.activeIncomingFlare = incoming
                        store.recordReceivedFlare(incoming)
                        if isNew {
                            lastNotifiedFlareID = incoming.id
                            FlareAudioService.shared.playAlert(
                                soundEnabled: store.settings.soundEnabled,
                                hapticsEnabled: store.settings.hapticsEnabled,
                                pack: store.activeChimePack(isPlus: subs.isPlus)
                            )
                            postLocalNotification(for: incoming)
                        }
                    } else {
                        store.activeIncomingFlare = nil
                    }

                    if let own = result.own {
                        if let existing = store.activeSentFlare,
                           own.reassurances.count > existing.reassurances.count {
                            FlareAudioService.shared.playReassurance(
                                soundEnabled: store.settings.soundEnabled,
                                hapticsEnabled: store.settings.hapticsEnabled,
                                pack: store.activeChimePack(isPlus: subs.isPlus)
                            )
                        }
                        store.recordSentFlare(own)
                    }
                }

                // Sync reciprocal contacts every 3rd tick (~12 seconds)
                if tick % 3 == 0 {
                    if let linked = try? await FlareAPIService.shared.getLinkedContacts(userId: store.profile.userId) {
                        for c in linked {
                            store.upsertContact(c)
                        }
                    }
                }

                tick += 1
                try? await Task.sleep(nanoseconds: 4_000_000_000)
            }
        }
    }
}
