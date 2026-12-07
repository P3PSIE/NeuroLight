//
//  FlareCheckInFlowView.swift
//  Flare (Native iOS) — 3-Step Check-In (Feelings → Factors → Review & Send) + Active Beacon
//

import SwiftUI
import UIKit

struct FlareCheckInFlowView: View {
    let color: FlareColor
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onOpenPairing: () -> Void
    let onOpenPlus: () -> Void
    let onDismiss: () -> Void

    @State private var step: Int = 1 // 1 = Feelings, 2 = Factors, 3 = Review, 4 = Active Beacon
    @State private var selectedFeelingIDs: Set<String> = []
    @State private var selectedFactorIDs: Set<String> = []
    @State private var customNote: String = ""
    @State private var selectedRecipientIDs: Set<String> = []
    @State private var isSending = false
    @State private var errorMessage: String?
    @State private var sentFlare: FlareRecord?

    // Quick-add custom item modals (Plus)
    @State private var showAddFeelingSheet = false
    @State private var newFeelingEmoji = "🫧"
    @State private var newFeelingLabel = ""

    @State private var showAddFactorSheet = false
    @State private var newFactorText = ""
    @State private var newFactorCategory: FlareFactorCategory = .sensory

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var filteredFeelings: [FlareFeeling] {
        let matching = store.feelings.filter { $0.associatedColors.contains(color) }
        return matching.isEmpty ? store.feelings : matching
    }

    private var filteredFactors: [FlareFactor] {
        store.factors.filter { $0.associatedColors.contains(color) }
    }

    private var selectedFeelings: [FlareFeeling] {
        store.feelings.filter { selectedFeelingIDs.contains($0.id) }
    }

    private var selectedFactors: [FlareFactor] {
        store.factors.filter { selectedFactorIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                if step == 4, let active = sentFlare ?? store.activeSentFlare {
                    FlareActiveBeaconView(
                        flare: active,
                        store: store,
                        subs: subs,
                        onClose: onDismiss
                    )
                } else {
                    VStack(spacing: 0) {
                        stepProgressHeader

                        ScrollView(showsIndicators: false) {
                            Group {
                                if step == 1 {
                                    feelingsStepView
                                } else if step == 2 {
                                    factorsStepView
                                } else {
                                    reviewSendStepView
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 12)
                            .padding(.bottom, 28)
                        }

                        bottomActionBar
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(step == 1 || step == 4 ? "Close" : "Back") {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        if step == 1 || step == 4 {
                            onDismiss()
                        } else {
                            withAnimation(.easeInOut(duration: 0.2)) { step -= 1 }
                        }
                    }
                    .foregroundStyle(theme.textPrimary)
                }

                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(color.tint)
                            .frame(width: 10, height: 10)
                        Text(color.displayName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                    }
                }
            }
            .onAppear {
                selectedRecipientIDs = Set(store.contacts.map(\.id))
            }
            .sheet(isPresented: $showAddFeelingSheet) {
                addFeelingModal
            }
            .sheet(isPresented: $showAddFactorSheet) {
                addFactorModal
            }
        }
    }

    private var stepProgressHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(1...3, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= step ? color.tint : theme.border)
                        .frame(height: 5)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)

            HStack {
                Text(step == 1 ? "1 of 3 · How does it feel?" : step == 2 ? "2 of 3 · What's contributing?" : "3 of 3 · Review & Send")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                if step < 3 {
                    Button("Skip to Send") {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        withAnimation { step = 3 }
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(color.tint)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 6)
        }
    }

    // MARK: - Step 1: Feelings Grid
    private var feelingsStepView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Select any that fit (optional)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Button {
                    if subs.isPlus {
                        showAddFeelingSheet = true
                    } else {
                        onOpenPlus()
                    }
                } label: {
                    Label(subs.isPlus ? "Add Custom" : "Custom (Plus)", systemImage: "plus.circle.fill")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 10)], spacing: 10) {
                ForEach(filteredFeelings) { feeling in
                    let isSelected = selectedFeelingIDs.contains(feeling.id)
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        if isSelected {
                            selectedFeelingIDs.remove(feeling.id)
                        } else {
                            selectedFeelingIDs.insert(feeling.id)
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Text(feeling.emoji)
                                .font(.system(size: 32))
                            Text(feeling.label)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 88)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 8)
                        .background(isSelected ? color.tint.opacity(0.22) : theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? color.tint : theme.border, lineWidth: isSelected ? 2 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Step 2: Categorized Contributing Factors
    private var factorsStepView: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(color == .green ? "What's helping right now?" : "What's contributing? (optional)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Button {
                    if subs.isPlus {
                        showAddFactorSheet = true
                    } else {
                        onOpenPlus()
                    }
                } label: {
                    Label(subs.isPlus ? "Add Factor" : "Custom (Plus)", systemImage: "plus.circle.fill")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }

            ForEach(FlareFactorCategory.allCases) { category in
                let items = filteredFactors.filter { $0.category == category }
                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("\(category.icon) \(category.title)")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                            ForEach(items) { factor in
                                let isSelected = selectedFactorIDs.contains(factor.id)
                                Button {
                                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                                    if isSelected {
                                        selectedFactorIDs.remove(factor.id)
                                    } else {
                                        selectedFactorIDs.insert(factor.id)
                                    }
                                } label: {
                                    Text(factor.text)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(isSelected ? .white : theme.textPrimary)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? color.tint : theme.card)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(isSelected ? color.tint : theme.border, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Step 3: Review & Send
    private var reviewSendStepView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Summary Card
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(color.emoji)
                        .font(.system(size: 24))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(color.displayName)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Text(color.subtext)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                    }
                }

                if !selectedFeelings.isEmpty {
                    Text(selectedFeelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }

                if !selectedFactors.isEmpty {
                    Text("Factors: " + selectedFactors.map(\.text).joined(separator: ", "))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(color.tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(color.tint.opacity(0.5), lineWidth: 1.5))

            // Optional Note
            VStack(alignment: .leading, spacing: 8) {
                Text("Optional Note")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)

                TextField("Anything else you want to share? (optional)", text: $customNote, axis: .vertical)
                    .lineLimit(2...5)
                    .padding(12)
                    .background(theme.card)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
            }

            // Recipients
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Notify Support Circle")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Button("+ Pair Contact") {
                        onOpenPairing()
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent)
                }

                if store.contacts.isEmpty {
                    Text("No paired contacts yet — you can still log this check-in privately or send it via iMessage / SMS below.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
                        ForEach(store.contacts) { contact in
                            let chosen = selectedRecipientIDs.contains(contact.id)
                            Button {
                                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                                if chosen { selectedRecipientIDs.remove(contact.id) }
                                else { selectedRecipientIDs.insert(contact.id) }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(contact.avatarEmoji)
                                    Text(contact.name)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .lineLimit(1)
                                    Spacer()
                                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(chosen ? color.tint : theme.textSecondary)
                                }
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(chosen ? color.tint.opacity(0.16) : theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(chosen ? color.tint : theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 1-Tap iMessage / SMS Fallback
            Button {
                openSMSDraft(for: buildDraftRecord())
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "message.fill")
                    Text("Open in iMessage / SMS")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(hex: "#EF4444"))
            }
        }
    }

    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            Divider().background(theme.border)
            HStack(spacing: 12) {
                if step < 3 {
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        withAnimation(.easeInOut(duration: 0.2)) { step += 1 }
                    } label: {
                        Text(step == 1 ? "Continue to Factors" : "Continue to Review")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(color.tint)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        Task { await sendFlareNow() }
                    } label: {
                        HStack(spacing: 8) {
                            if isSending {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                            }
                            Text(isSending ? "Sending Flare..." : "Send Flare Now")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(color.tint)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .disabled(isSending)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(theme.background)
        }
    }

    private func buildDraftRecord() -> FlareRecord {
        let chosenContacts = store.contacts.filter { selectedRecipientIDs.contains($0.id) }
        let refs = chosenContacts.map { FlareRecipientRef(id: $0.id, targetUserId: $0.targetUserId, name: $0.name) }
        let trimmed = customNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return FlareRecord(
            id: "fl_\(UUID().uuidString.prefix(12).lowercased())",
            userId: store.profile.userId,
            userName: store.profile.name.isEmpty ? "Flare User" : store.profile.name,
            avatarEmoji: store.profile.avatarEmoji,
            color: color,
            feelings: selectedFeelings,
            factors: selectedFactors,
            message: trimmed.isEmpty ? nil : trimmed,
            timestamp: ISO8601DateFormatter().string(from: Date()),
            recipients: refs,
            reassurances: []
        )
    }

    private func sendFlareNow() async {
        isSending = true
        errorMessage = nil
        let record = buildDraftRecord()

        var integrations: [String: String]? = nil
        if subs.isPlus {
            var map: [String: String] = [:]
            if !store.settings.webhookURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                map["webhookUrl"] = store.settings.webhookURL.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if !store.settings.telegramBotToken.isEmpty && !store.settings.telegramChatId.isEmpty {
                map["telegramBotToken"] = store.settings.telegramBotToken
                map["telegramChatId"] = store.settings.telegramChatId
            }
            if !map.isEmpty { integrations = map }
        }

        // Always persist locally right away so offline check-ins never get lost
        store.recordSentFlare(record)
        sentFlare = record

        do {
            _ = try await FlareAPIService.shared.sendFlare(record, integrations: integrations)
        } catch {
            // Still move to active beacon; user can resend or share via SMS if offline
            errorMessage = "Saved locally (offline or server busy): \(error.localizedDescription)"
        }

        FlareAudioService.shared.playSend(
            soundEnabled: store.settings.soundEnabled,
            hapticsEnabled: store.settings.hapticsEnabled,
            pack: store.activeChimePack(isPlus: subs.isPlus)
        )
        isSending = false
        withAnimation(.easeInOut(duration: 0.25)) {
            step = 4
        }
    }

    private func openSMSDraft(for flare: FlareRecord) {
        let phones = store.contacts
            .filter { selectedRecipientIDs.contains($0.id) && !$0.phone.isEmpty }
            .map(\.phone)
            .joined(separator: ",")
        let body = FlareAPIService.shared.smsBody(for: flare)
        let encoded = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "sms:\(phones)&body=\(encoded)") {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Quick-Add Custom Feeling / Factor Modals
    private var addFeelingModal: some View {
        NavigationStack {
            Form {
                Section("Custom Feeling") {
                    TextField("Emoji (e.g. 🫧)", text: $newFeelingEmoji)
                    TextField("Label (e.g. Masking)", text: $newFeelingLabel)
                }
            }
            .navigationTitle("Add Feeling")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddFeelingSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addFeeling(emoji: newFeelingEmoji, label: newFeelingLabel, colors: [color])
                        newFeelingLabel = ""
                        showAddFeelingSheet = false
                    }
                    .disabled(newFeelingLabel.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var addFactorModal: some View {
        NavigationStack {
            Form {
                Section("Custom Contributing Factor") {
                    TextField("e.g. Flickering lights", text: $newFactorText)
                    Picker("Category", selection: $newFactorCategory) {
                        ForEach(FlareFactorCategory.allCases) { cat in
                            Text("\(cat.icon) \(cat.title)").tag(cat)
                        }
                    }
                }
            }
            .navigationTitle("Add Factor")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddFactorSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addFactor(text: newFactorText, category: newFactorCategory, colors: [color])
                        newFactorText = ""
                        showAddFactorSheet = false
                    }
                    .disabled(newFactorText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Reusable Active Flare Beacon View (2-Way Reassurance Loop)
struct FlareActiveBeaconView: View {
    @State var flare: FlareRecord
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onClose: () -> Void

    @State private var pulse = false
    @State private var statusNote: String?
    @State private var isResending = false
    @State private var pollTask: Task<Void, Never>?

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Pulsing Beacon
                ZStack {
                    Circle()
                        .fill(flare.color.tint.opacity(0.18))
                        .frame(width: 150, height: 150)
                        .scaleEffect(pulse ? 1.18 : 0.92)
                        .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: pulse)

                    Circle()
                        .fill(flare.color.tint)
                        .frame(width: 92, height: 92)
                        .shadow(color: flare.color.tint.opacity(0.6), radius: 18)

                    Text(flare.color.emoji)
                        .font(.system(size: 38))
                }
                .padding(.top, 12)

                VStack(spacing: 6) {
                    Text("Flare Active: \(flare.color.displayName)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)

                    Text(flare.recipients.isEmpty
                         ? "Logged safely on this device"
                         : "Sent to " + flare.recipients.map(\.name).joined(separator: ", "))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                // Incoming Reassurances
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Reassurances")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text("Live · 4s")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.accent)
                    }

                    if flare.reassurances.isEmpty {
                        HStack(spacing: 10) {
                            ProgressView().tint(theme.accent)
                            Text("Waiting for a loved one to send a reassurance...")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.textSecondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        ForEach(flare.reassurances) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("❤️ \(item.caregiverName)")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(theme.accent)
                                    Spacer()
                                }
                                Text(item.message)
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.accent.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.accent.opacity(0.4), lineWidth: 1))
                        }
                    }
                }
                .padding(.top, 4)

                if let statusNote {
                    Text(statusNote)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }

                // Actions
                VStack(spacing: 12) {
                    Button {
                        Task { await resend() }
                    } label: {
                        HStack(spacing: 8) {
                            if isResending { ProgressView().tint(theme.textPrimary) }
                            else { Image(systemName: "bell.badge.fill") }
                            Text("Ping Support Circle Again")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(theme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
                    }
                    .disabled(isResending)
                    .buttonStyle(.plain)

                    Button {
                        let body = FlareAPIService.shared.smsBody(for: flare)
                        let encoded = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        if let url = URL(string: "sms:&body=\(encoded)") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "message.fill")
                            Text("Share via iMessage / SMS")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(theme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task {
                            await FlareAPIService.shared.resolveFlare(id: flare.id)
                            store.setActiveSentFlare(nil)
                            FlareAudioService.shared.playSend(
                                soundEnabled: store.settings.soundEnabled,
                                hapticsEnabled: store.settings.hapticsEnabled,
                                pack: store.activeChimePack(isPlus: subs.isPlus)
                            )
                            onClose()
                        }
                    } label: {
                        Text("I'm Safe Now · Resolve Flare")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color(hex: "#22C55E"))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 32)
        }
        .onAppear {
            pulse = true
            startPolling()
        }
        .onDisappear {
            pollTask?.cancel()
            pollTask = nil
        }
    }

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if Task.isCancelled { break }
                if let latest = try? await FlareAPIService.shared.getFlare(id: flare.id) {
                    if latest.reassurances.count > flare.reassurances.count {
                        FlareAudioService.shared.playReassurance(
                            soundEnabled: store.settings.soundEnabled,
                            hapticsEnabled: store.settings.hapticsEnabled,
                            pack: store.activeChimePack(isPlus: subs.isPlus)
                        )
                    }
                    flare = latest
                    store.recordSentFlare(latest)
                }
            }
        }
    }

    private func resend() async {
        isResending = true
        defer { isResending = false }
        do {
            try await FlareAPIService.shared.resendFlare(id: flare.id)
            statusNote = "✓ Alert re-sent to your circle"
        } catch {
            statusNote = "Could not resend: \(error.localizedDescription)"
        }
    }
}
