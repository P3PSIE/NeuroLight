//
//  FlareCaregiverView.swift
//  Flare (Native iOS) — Web-Matched Obsidian Carer Board + 1-Tap Reassurances & Timeline
//

import SwiftUI

struct FlareCaregiverView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService

    let onOpenPairing: () -> Void
    let onOpenHistory: () -> Void
    let onOpenSettings: () -> Void
    let onOpenPlus: () -> Void
    let onSwitchToSender: () -> Void

    @State private var selectedPresetText: String = SavedReassurancePreset.defaults.first?.text ?? ""
    @State private var customReply: String = ""
    @State private var isSendingReply = false
    @State private var isCheckingLive = false
    @State private var replyFeedback: String?
    @State private var showGuide = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if let incoming = store.activeIncomingFlare {
                            incomingFlareCard(incoming)
                        } else {
                            calmEmptyCard
                        }

                        recentTimelineSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
            }
        }
        .sheet(isPresented: $showGuide) {
            FlareGuideSheet(theme: theme) { showGuide = false }
                .preferredColorScheme(theme.colorScheme)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 7) {
            FlareWordmark(isPlus: false, modeBadge: "Carer")

            Spacer()

            webIconBtn("❓") { showGuide = true }

            Button {
                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                onSwitchToSender()
            } label: {
                Text("⚡ Sender")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(theme.card)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                onOpenPairing()
            } label: {
                Text("+ Link")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(hex: "#60A5FA"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(hex: "#3B82F6").opacity(0.15))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color(hex: "#3B82F6").opacity(0.4), lineWidth: 1))
            }
            .buttonStyle(.plain)

            webIconBtn("📜", action: onOpenHistory)
            webIconBtn("⚙️", action: onOpenSettings)
        }
    }

    private func webIconBtn(_ emoji: String, action: @escaping () -> Void) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            action()
        } label: {
            Text(emoji)
                .font(.system(size: 16))
                .frame(width: 36, height: 36)
                .background(theme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func incomingFlareCard(_ flare: FlareRecord) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("LIVE FLARE")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(flare.color.tint)
                    .clipShape(Capsule())
                Spacer()
                Text(flare.parsedDate.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)
            }

            HStack(spacing: 12) {
                Text(flare.avatarEmoji ?? "🦊")
                    .font(.system(size: 32))
                    .frame(width: 52, height: 52)
                    .background(flare.color.tint.opacity(0.18))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    Text(flare.userName)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(theme.textPrimary)
                    Text("\(flare.color.emoji) \(flare.color.displayName)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(flare.color.tint)
                }
            }

            if !flare.helpSuggestions.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    Text("WHAT MIGHT HELP RIGHT NOW")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(flare.color.tint)
                    ForEach(flare.helpSuggestions) { item in
                        HStack(spacing: 8) {
                            Text(item.icon)
                                .font(.system(size: 16))
                            Text(item.text)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(flare.color.tint.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(flare.color.tint.opacity(0.45), lineWidth: 1)
                        )
                    }
                }
            }

            if !flare.feelings.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Feelings:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.textSecondary)
                    Text(flare.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(theme.textPrimary)
                }
            }

            if !flare.factors.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Contributing Factors:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.textSecondary)
                    Text(flare.factors.map(\.text).joined(separator: "  ·  "))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(theme.textPrimary)
                }
            }

            if let note = flare.message, !note.isEmpty {
                Text("“\(note)”")
                    .font(.system(size: 15, weight: .medium))
                    .italic()
                    .foregroundStyle(theme.textPrimary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.background.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Divider().background(theme.border)

            // Instant Reassurance Box (Exact Web Style)
            VStack(alignment: .leading, spacing: 10) {
                Text("Send Instant Reassurance")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(theme.textPrimary)

                ForEach(store.allReassurancePresets) { preset in
                    let isSelected = customReply.isEmpty && selectedPresetText == preset.text
                    HStack(spacing: 8) {
                        Button {
                            selectedPresetText = preset.text
                            customReply = ""
                            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        } label: {
                            HStack(spacing: 8) {
                                Text(preset.icon)
                                Text(preset.text)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(theme.textPrimary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                if isSelected {
                                    Text("✓").font(.system(size: 13, weight: .heavy)).foregroundStyle(theme.accent)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(isSelected ? theme.accent.opacity(0.16) : theme.background.opacity(0.75))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(isSelected ? theme.accent : theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        if preset.isCustom {
                            Button {
                                store.deleteCustomReassurance(id: preset.id)
                            } label: {
                                Text("✕")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Color(hex: "#EF4444"))
                                    .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                TextField("Or write your own comforting words...", text: $customReply)
                    .padding(11)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                HStack(spacing: 8) {
                    if !customReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button {
                            if subs.isPlus {
                                store.addCustomReassurance(customReply)
                                replyFeedback = "★ Saved as reusable preset"
                            } else {
                                onOpenPlus()
                            }
                        } label: {
                            Text(subs.isPlus ? "★ Save" : "★ Save (Plus)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .background(theme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        let msg = customReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? selectedPresetText
                            : customReply.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !msg.isEmpty else { return }
                        Task {
                            await sendReply(msg, to: flare)
                            customReply = ""
                        }
                    } label: {
                        Text(isSendingReply ? "Sending..." : "Send Care ❤️")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color(hex: "#EC4899"))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(isSendingReply)
                    .buttonStyle(.plain)
                }
            }

            if let replyFeedback {
                Text(replyFeedback)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: "#22C55E"))
            }

            Button {
                store.activeIncomingFlare = nil
                replyFeedback = nil
            } label: {
                Text("✓ Mark as Acknowledged / Clear Alert")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(flare.color.tint, lineWidth: 2))
        .shadow(color: flare.color.tint.opacity(0.25), radius: 16, y: 6)
    }

    private var calmEmptyCard: some View {
        VStack(spacing: 10) {
            Text("🌿").font(.system(size: 42))
            Text("No Active Flares")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(theme.textPrimary)
            Text("All linked contacts are currently at a stable baseline. Any updates or distress flares will alert you immediately.")
                .font(.system(size: 13))
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await manualCheckLive() }
            } label: {
                HStack(spacing: 6) {
                    if isCheckingLive { ProgressView().scaleEffect(0.8).tint(theme.textPrimary) }
                    Text("🔄 Check for Live Flares")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(theme.background)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.border, lineWidth: 1))
            }
            .disabled(isCheckingLive)
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.border, lineWidth: 1))
    }

    private var recentTimelineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Timeline")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                if !store.receivedHistory.isEmpty {
                    Button("View All") { onOpenHistory() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
            }

            if store.receivedHistory.isEmpty {
                Text("Received alerts from your Support Circle will show up here.")
                    .font(.system(size: 13))
                    .foregroundStyle(theme.textSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ForEach(store.receivedHistory.prefix(10)) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("\(item.color.emoji) \(item.color.displayName) · \(item.userName)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(item.color.tint)
                            Spacer()
                            Text(item.parsedDate.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textSecondary)
                        }
                        if !item.feelings.isEmpty {
                            Text(item.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: " • "))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(theme.textPrimary)
                        }
                        if !item.factors.isEmpty {
                            Text(item.factors.map(\.text).joined(separator: ", "))
                                .font(.system(size: 12))
                                .foregroundStyle(theme.textSecondary)
                        }
                        if !item.helpSuggestions.isEmpty {
                            Text("What helps: " + item.helpSuggestions.map { "\($0.icon) \($0.text)" }.joined(separator: " • "))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(item.color.tint)
                        }
                        if let note = item.message, !note.isEmpty {
                            Text("“\(note)”")
                                .font(.system(size: 12))
                                .italic()
                                .foregroundStyle(theme.textPrimary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(item.color.tint.opacity(0.35), lineWidth: 1))
                }
            }
        }
    }

    private func manualCheckLive() async {
        isCheckingLive = true
        defer { isCheckingLive = false }
        if let result = try? await FlareAPIService.shared.getActiveFlares(userId: store.profile.userId) {
            if let incoming = result.incoming {
                store.activeIncomingFlare = incoming
                store.recordReceivedFlare(incoming)
            }
        }
    }

    private func sendReply(_ message: String, to flare: FlareRecord) async {
        isSendingReply = true
        defer { isSendingReply = false }
        do {
            let sent = try await FlareAPIService.shared.sendReassurance(
                flareId: flare.id,
                caregiverId: store.profile.userId,
                caregiverName: store.profile.name.isEmpty ? "Carer" : store.profile.name,
                message: message
            )
            var updated = flare
            updated.reassurances.append(sent)
            store.activeIncomingFlare = updated
            store.recordReceivedFlare(updated)
            replyFeedback = "❤️ Sent: “\(message)”"
            FlareAudioService.shared.playSend(
                soundEnabled: store.settings.soundEnabled,
                hapticsEnabled: store.settings.hapticsEnabled,
                pack: store.activeChimePack(isPlus: subs.isPlus)
            )
        } catch {
            replyFeedback = "Failed to send: \(error.localizedDescription)"
        }
    }
}
