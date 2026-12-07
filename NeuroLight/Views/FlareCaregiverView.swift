//
//  FlareCaregiverView.swift
//  Flare (Native iOS) — Carer & Supporter Live Board + 1-Tap Reassurance Presets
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

    @State private var customReply: String = ""
    @State private var isSendingReply = false
    @State private var replyFeedback: String?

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
                        if let incoming = store.activeIncomingFlare {
                            incomingFlareCard(incoming)
                        } else {
                            calmEmptyCard
                        }

                        if !store.receivedHistory.isEmpty {
                            recentReceivedSection
                        }

                        switchToSenderCard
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
                    Text("Carer Board")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text("Listening for \(store.contacts.count) contact(s)")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
            }

            Spacer()

            iconBtn("person.2.fill", action: onOpenPairing)
            iconBtn("chart.bar.doc.horizontal", action: onOpenHistory)
            iconBtn("gearshape.fill", action: onOpenSettings)
        }
    }

    private func iconBtn(_ name: String, action: @escaping () -> Void) -> some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            action()
        } label: {
            Image(systemName: name)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 40, height: 40)
                .background(theme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func incomingFlareCard(_ flare: FlareRecord) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Text(flare.avatarEmoji ?? "🦊")
                    .font(.system(size: 32))
                    .frame(width: 52, height: 52)
                    .background(flare.color.tint.opacity(0.2))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(flare.userName)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Text(flare.color.displayName.uppercased())
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(flare.color.tint)
                            .clipShape(Capsule())
                    }
                    Text(flare.parsedDate.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
            }

            if !flare.feelings.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Feelings")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                    Text(flare.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }
            }

            if !flare.factors.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Contributing Factors")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                    Text(flare.factors.map(\.text).joined(separator: "  ·  "))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }
            }

            if let note = flare.message, !note.isEmpty {
                Text("\"\(note)\"")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .italic()
                    .foregroundStyle(theme.textPrimary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.background.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Divider().background(theme.border)

            // 1-Tap Instant Reassurances
            VStack(alignment: .leading, spacing: 10) {
                Text("Send Instant Reassurance")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)

                ForEach(store.allReassurancePresets) { preset in
                    HStack(spacing: 8) {
                        Button {
                            Task { await sendReply(preset.text, to: flare) }
                        } label: {
                            HStack(spacing: 8) {
                                Text(preset.icon)
                                Text(preset.text)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "paperplane.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.accent)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(theme.background.opacity(0.75))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }
                        .disabled(isSendingReply)
                        .buttonStyle(.plain)

                        if preset.isCustom {
                            Button {
                                store.deleteCustomReassurance(id: preset.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color(hex: "#EF4444"))
                                    .padding(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Custom Reply + Save Preset (Plus)
                HStack(spacing: 8) {
                    TextField("Write a calm reply...", text: $customReply)
                        .padding(11)
                        .background(theme.background)
                        .foregroundStyle(theme.textPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                    Button {
                        let txt = customReply.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !txt.isEmpty else { return }
                        Task {
                            await sendReply(txt, to: flare)
                            customReply = ""
                        }
                    } label: {
                        Text("Send")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(isSendingReply || customReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .buttonStyle(.plain)
                }

                if !customReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button {
                        if subs.isPlus {
                            store.addCustomReassurance(customReply)
                            replyFeedback = "✓ Saved as reusable reassurance preset"
                        } else {
                            onOpenPlus()
                        }
                    } label: {
                        Label(subs.isPlus ? "Save as reusable preset" : "Save preset (Flare Plus)", systemImage: "bookmark.fill")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            if let replyFeedback {
                Text(replyFeedback)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: "#22C55E"))
            }

            if !flare.reassurances.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Sent Reassurances")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                    ForEach(flare.reassurances) { r in
                        Text("✓ \(r.caregiverName): \(r.message)")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                    }
                }
            }

            Button {
                store.activeIncomingFlare = nil
                replyFeedback = nil
            } label: {
                Text("Dismiss from Live Board")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(flare.color.tint, lineWidth: 2)
        )
    }

    private var calmEmptyCard: some View {
        VStack(spacing: 14) {
            Text("🌿")
                .font(.system(size: 46))
            Text("All Calm Right Now")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(theme.textPrimary)
            Text("Flare automatically checks for incoming alerts from your Support Circle every 4 seconds.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)

            if store.contacts.isEmpty {
                Button {
                    onOpenPairing()
                } label: {
                    Label("Pair a Loved One (Nearby / QR / Code)", systemImage: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .background(theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(theme.border, lineWidth: 1))
    }

    private var recentReceivedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Received")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Button("Full History") { onOpenHistory() }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent)
            }

            ForEach(store.receivedHistory.prefix(5)) { item in
                HStack(spacing: 12) {
                    Circle()
                        .fill(item.color.tint)
                        .frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(item.userName) · \(item.color.displayName)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Text(item.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: ", "))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(item.parsedDate.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(13)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
            }
        }
    }

    private var switchToSenderCard: some View {
        Button {
            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            onSwitchToSender()
        } label: {
            HStack(spacing: 12) {
                Text("🚦").font(.system(size: 20))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Switch to Express Myself")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text("Send your own Traffic Light check-in")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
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
            replyFeedback = "❤️ Sent: \"\(message)\""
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
