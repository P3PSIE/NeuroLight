//
//  FlareSettingsView.swift
//  Flare (Native iOS) — Profile, Support Flare & Plus, Sensory Themes, Chime Packs,
//  Custom Feelings/Factors, Cloud Sync & Offline Backup, Smart Automations & NFC Sticker Links
//

import SwiftUI
import UIKit

struct FlareSettingsView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onOpenPlus: () -> Void
    let onDismiss: () -> Void

    @State private var restoreKeyInput: String = ""
    @State private var backupStatus: String?
    @State private var isSyncingCloud = false
    @State private var copiedNFC: String?

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        profileSection
                        supportFlareSection
                        sensorySection
                        customizationSection
                        backupSection
                        automationsSection
                        nfcStickersSection
                        serverSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        store.persistProfile()
                        store.persistSettings()
                        Task { await FlareAPIService.shared.syncProfile(store.profile) }
                        onDismiss()
                    }
                    .foregroundStyle(theme.accent)
                }
            }
        }
    }

    // MARK: - Profile & Avatar
    private var profileSection: some View {
        settingsCard(title: "Profile & Mode") {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Your display name", text: $store.profile.name)
                    .padding(12)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                    .onChange(of: store.profile.name) { _ in store.persistProfile() }

                Text("Avatar")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textSecondary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(FlareProfile.presetAvatars, id: \.self) { emoji in
                        let selected = store.profile.avatarEmoji == emoji
                        Button {
                            store.profile.avatarEmoji = emoji
                            store.persistProfile()
                            FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        } label: {
                            Text(emoji)
                                .font(.system(size: 22))
                                .frame(maxWidth: .infinity, minHeight: 38)
                                .background(selected ? theme.accent.opacity(0.25) : theme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(selected ? theme.accent : theme.border, lineWidth: selected ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Picker("Default Launch Mode", selection: $store.profile.defaultMode) {
                    ForEach(FlareMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: store.profile.defaultMode) { _ in store.persistProfile() }
            }
        }
    }

    // MARK: - Support Flare & Flare Plus
    private var supportFlareSection: some View {
        Button {
            onOpenPlus()
        } label: {
            HStack(spacing: 14) {
                Text("✨")
                    .font(.system(size: 28))
                    .frame(width: 48, height: 48)
                    .background(theme.accent.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Support Flare & Flare Plus")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text(subs.isPlus ? "Active: \(subs.activePlanLabel)" : "Unlock themes, unlimited contacts, insights & automations")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(subs.isPlus ? Color(hex: "#22C55E") : theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(16)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.accent.opacity(0.45), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sensory Themes, Chime Packs, Sound & Haptics
    private var sensorySection: some View {
        settingsCard(title: "Sensory Preferences") {
            VStack(alignment: .leading, spacing: 14) {
                Toggle("Gentle Sound Chimes", isOn: $store.settings.soundEnabled)
                    .tint(theme.accent)
                    .foregroundStyle(theme.textPrimary)
                    .onChange(of: store.settings.soundEnabled) { _ in store.persistSettings() }

                Toggle("Tactile Haptic Feedback", isOn: $store.settings.hapticsEnabled)
                    .tint(theme.accent)
                    .foregroundStyle(theme.textPrimary)
                    .onChange(of: store.settings.hapticsEnabled) { _ in store.persistSettings() }

                Divider().background(theme.border)

                Text("Sensory Theme")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textSecondary)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(FlareSensoryTheme.allCases) { item in
                        let locked = !item.isFree && !subs.isPlus
                        let active = store.activeTheme(isPlus: subs.isPlus) == item
                        Button {
                            if locked {
                                onOpenPlus()
                            } else {
                                store.settings.sensoryTheme = item
                                store.persistSettings()
                                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.swatch)
                                    .frame(width: 22, height: 22)
                                    .overlay(Circle().stroke(item.border, lineWidth: 1.5))
                                Text(item.title)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                if locked {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.textSecondary)
                                } else if active {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(theme.accent)
                                }
                            }
                            .padding(11)
                            .background(active ? theme.accent.opacity(0.15) : theme.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? theme.accent : theme.border, lineWidth: active ? 1.5 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().background(theme.border)

                Text("Gentle Chime Pack (Tap to Preview)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textSecondary)

                VStack(spacing: 8) {
                    ForEach(FlareChimePack.allCases) { pack in
                        let locked = !pack.isFree && !subs.isPlus
                        let active = store.activeChimePack(isPlus: subs.isPlus) == pack
                        Button {
                            FlareAudioService.shared.previewPack(pack)
                            if locked {
                                onOpenPlus()
                            } else {
                                store.settings.chimePack = pack
                                store.persistSettings()
                            }
                        } label: {
                            HStack {
                                Image(systemName: "waveform")
                                    .foregroundStyle(theme.accent)
                                Text(pack.title)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                Spacer()
                                if locked {
                                    Text("PLUS")
                                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                                        .foregroundStyle(theme.accent)
                                } else if active {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(theme.accent)
                                }
                            }
                            .padding(12)
                            .background(active ? theme.accent.opacity(0.15) : theme.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? theme.accent : theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Custom Feelings & Factors
    private var customizationSection: some View {
        settingsCard(title: "Custom Feelings & Factors") {
            VStack(spacing: 10) {
                NavigationLink {
                    FlareCustomItemsManagerView(store: store, subs: subs, mode: .feelings, onOpenPlus: onOpenPlus)
                } label: {
                    HStack {
                        Text("🫧 Manage Feelings (\(store.feelings.count))")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(theme.textSecondary)
                    }
                    .padding(12)
                    .background(theme.background)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                NavigationLink {
                    FlareCustomItemsManagerView(store: store, subs: subs, mode: .factors, onOpenPlus: onOpenPlus)
                } label: {
                    HStack {
                        Text("🎧 Manage Contributing Factors (\(store.factors.count))")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(theme.textSecondary)
                    }
                    .padding(12)
                    .background(theme.background)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    // MARK: - Backup & Cloud Sync
    private var backupSection: some View {
        settingsCard(title: "Backup & Cloud Sync") {
            VStack(alignment: .leading, spacing: 12) {
                if let jsonStr = encodedBackupJSON() {
                    ShareLink(item: jsonStr, subject: Text("Flare Offline Backup JSON")) {
                        Label("Export Offline Backup (Always Free)", systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(theme.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                    }
                }

                Divider().background(theme.border)

                HStack {
                    Text("Cloud Sync Key (Plus)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                    Spacer()
                    Button("Copy Key") {
                        UIPasteboard.general.string = store.syncKey
                        backupStatus = "✓ Copied \(store.syncKey)"
                    }
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.accent)
                }

                Text(store.syncKey)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.textPrimary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.background)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Button {
                    if !subs.isPlus { onOpenPlus() }
                    else { Task { await saveCloudBackup() } }
                } label: {
                    HStack {
                        if isSyncingCloud { ProgressView().tint(.white) }
                        Text(subs.isPlus ? "Save Cloud Backup Now" : "Unlock Cloud Sync (Flare Plus)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(isSyncingCloud)
                .buttonStyle(.plain)

                HStack(spacing: 8) {
                    TextField("Enter key to restore (FLARE-...)", text: $restoreKeyInput)
                        .textInputAutocapitalization(.characters)
                        .font(.system(size: 13, design: .monospaced))
                        .padding(10)
                        .background(theme.background)
                        .foregroundStyle(theme.textPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))

                    Button("Restore") {
                        if !subs.isPlus { onOpenPlus() }
                        else { Task { await restoreCloudBackup() } }
                    }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color(hex: "#22C55E"))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .disabled(isSyncingCloud || restoreKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if let backupStatus {
                    Text(backupStatus)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }
        }
    }

    // MARK: - Smart Automations (Home Assistant & Telegram)
    private var automationsSection: some View {
        settingsCard(title: "Smart Automations (Flare Plus)") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Trigger smart lights (Home Assistant / IFTTT / Make) or send a Telegram message automatically whenever you send a Flare.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)

                TextField("Webhook URL (https://...)", text: $store.settings.webhookURL)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(11)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
                    .disabled(!subs.isPlus)
                    .onChange(of: store.settings.webhookURL) { _ in store.persistSettings() }

                TextField("Telegram Bot Token (optional)", text: $store.settings.telegramBotToken)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(11)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
                    .disabled(!subs.isPlus)
                    .onChange(of: store.settings.telegramBotToken) { _ in store.persistSettings() }

                TextField("Telegram Chat ID (optional)", text: $store.settings.telegramChatId)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(11)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
                    .disabled(!subs.isPlus)
                    .onChange(of: store.settings.telegramChatId) { _ in store.persistSettings() }

                if !subs.isPlus {
                    Button("Unlock Smart Automations in Flare Plus") { onOpenPlus() }
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }
        }
    }

    // MARK: - NFC Sticker URL Triggers (Works on Free Apple ID!)
    private var nfcStickersSection: some View {
        settingsCard(title: "NFC Sticker Quick Triggers") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Write any URL below to a cheap NTAG215 NFC sticker using the free NFC Tools app. Tapping your iPhone to the sticker opens Flare straight into that check-in — works even without a paid Apple Developer account!")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)

                nfcLinkRow("🔴 Red (Overwhelmed)", url: "flare://red")
                nfcLinkRow("🟠 Amber (Struggling)", url: "flare://orange")
                nfcLinkRow("🟢 Green (Stable)", url: "flare://green")
                nfcLinkRow("❤️ Carer Board", url: "flare://caregiver")

                if let copiedNFC {
                    Text("✓ Copied \(copiedNFC)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(hex: "#22C55E"))
                }
            }
        }
    }

    private func nfcLinkRow(_ label: String, url: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Text(url)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Button("Copy") {
                UIPasteboard.general.string = url
                copiedNFC = url
                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
            }
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(theme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(theme.background)
            .clipShape(Capsule())
        }
        .padding(10)
        .background(theme.background.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Cloud Server URL
    private var serverSection: some View {
        settingsCard(title: "Flare Cloud Server") {
            VStack(alignment: .leading, spacing: 8) {
                TextField("https://flareapp.org", text: $store.settings.apiBaseURL)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(11)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.border, lineWidth: 1))
                    .onChange(of: store.settings.apiBaseURL) { _ in store.persistSettings() }

                Text("Default: https://flareapp.org · Device ID: \(store.profile.userId.prefix(8))…")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    // MARK: - Helpers
    private func settingsCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(theme.textPrimary)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.border, lineWidth: 1))
    }

    private func encodedBackupJSON() -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(store.exportBundle()) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func saveCloudBackup() async {
        isSyncingCloud = true
        defer { isSyncingCloud = false }
        do {
            try await FlareAPIService.shared.saveCloudBackup(syncKey: store.syncKey, bundle: store.exportBundle())
            backupStatus = "✓ Saved encrypted cloud backup to Flare Cloud"
        } catch {
            backupStatus = "Backup failed: \(error.localizedDescription)"
        }
    }

    private func restoreCloudBackup() async {
        isSyncingCloud = true
        defer { isSyncingCloud = false }
        do {
            let bundle = try await FlareAPIService.shared.loadCloudBackup(syncKey: restoreKeyInput)
            store.importBundle(bundle)
            store.setSyncKey(restoreKeyInput)
            restoreKeyInput = ""
            backupStatus = "✓ Restored profile, contacts & history!"
        } catch {
            backupStatus = "Restore failed: \(error.localizedDescription)"
        }
    }
}

// MARK: - Sub-View for Managing Custom Feelings & Factors
struct FlareCustomItemsManagerView: View {
    enum Mode { case feelings, factors }

    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let mode: Mode
    let onOpenPlus: () -> Void

    @State private var emoji: String = "🫧"
    @State private var label: String = ""
    @State private var color: FlareColor = .orange
    @State private var category: FlareFactorCategory = .sensory

    var body: some View {
        List {
            Section(mode == .feelings ? "Add Custom Feeling" : "Add Custom Factor") {
                if mode == .feelings {
                    TextField("Emoji", text: $emoji)
                }
                TextField(mode == .feelings ? "Label (e.g. Masking)" : "Factor (e.g. Flickering lights)", text: $label)
                Picker("Traffic Light", selection: $color) {
                    ForEach(FlareColor.allCases) { c in
                        Text("\(c.emoji) \(c.displayName)").tag(c)
                    }
                }
                if mode == .factors {
                    Picker("Category", selection: $category) {
                        ForEach(FlareFactorCategory.allCases) { cat in
                            Text("\(cat.icon) \(cat.title)").tag(cat)
                        }
                    }
                }
                Button(subs.isPlus ? "Add" : "Unlock Custom Items (Flare Plus)") {
                    if !subs.isPlus {
                        onOpenPlus()
                    } else {
                        if mode == .feelings {
                            store.addFeeling(emoji: emoji, label: label, colors: [color])
                        } else {
                            store.addFactor(text: label, category: category, colors: [color])
                        }
                        label = ""
                    }
                }
                .disabled(subs.isPlus && label.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            Section(mode == .feelings ? "All Feelings" : "All Factors") {
                if mode == .feelings {
                    ForEach(store.feelings) { item in
                        HStack {
                            Text("\(item.emoji) \(item.label)")
                            Spacer()
                            if item.isCustom {
                                Text("Custom").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { idxs in
                        for i in idxs { store.deleteFeeling(id: store.feelings[i].id) }
                    }
                } else {
                    ForEach(store.factors) { item in
                        HStack {
                            Text("\(item.category.icon) \(item.text)")
                            Spacer()
                            if item.isCustom {
                                Text("Custom").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { idxs in
                        for i in idxs { store.deleteFactor(id: store.factors[i].id) }
                    }
                }
            }

            Section {
                Button("Reset to Defaults", role: .destructive) {
                    if mode == .feelings { store.resetFeelings() }
                    else { store.resetFactors() }
                }
            }
        }
        .navigationTitle(mode == .feelings ? "Feelings" : "Factors")
    }
}
