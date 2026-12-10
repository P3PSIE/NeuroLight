//
//  FlareCheckInFlowView.swift
//  Flare (Native iOS) — Web-Matched 3-Step Check-In Flow (Feelings → Category Reasons → Send Preview) + Active Beacon
//  Includes full in-place Emoji/Feelings & Factors editing (Customize, Edit any, Add custom, Delete, Reset).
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

    @State private var step: Int = 1 // 1 = Feelings, 2 = Reasons, 3 = What Might Help (skipped for Green), 4 = Send Preview, 5 = Active Beacon
    @State private var selectedFeelingIDs: Set<String> = []
    @State private var selectedFactorIDs: Set<String> = []
    @State private var selectedHelpSuggestionIDs: Set<String> = []
    @State private var activeCategory: FlareFactorCategory = .sensory
    @State private var inlineCustomFactorText: String = ""
    @State private var inlineCustomHelpText: String = ""
    @State private var customNote: String = ""
    @State private var selectedRecipientIDs: Set<String> = []
    @State private var isSending = false
    @State private var errorMessage: String?
    @State private var sentFlare: FlareRecord?

    // In-place Customizers & Add/Edit Modals (Web Parity)
    @State private var showAddFeelingForm = false
    @State private var showFeelingsCustomizer = false
    @State private var editingFeelingDirectly: FlareFeeling? = nil
    @State private var showFactorsCustomizer = false
    @State private var showHelpCustomizer = false
    @State private var editingHelpDirectly: FlareHelpSuggestion? = nil

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var filteredFeelings: [FlareFeeling] {
        let matching = store.feelings.filter { $0.associatedColors.contains(color) }
        return matching.isEmpty ? store.feelings : matching
    }

    private var categoryFactors: [FlareFactor] {
        store.factors.filter { $0.category == activeCategory && $0.associatedColors.contains(color) }
    }

    private var filteredHelpSuggestions: [FlareHelpSuggestion] {
        let matching = store.helpSuggestions.filter { $0.associatedColors.contains(color) }
        return matching.isEmpty ? store.helpSuggestions : matching
    }

    private var selectedFeelings: [FlareFeeling] {
        store.feelings.filter { selectedFeelingIDs.contains($0.id) }
    }

    private var selectedFactors: [FlareFactor] {
        store.factors.filter { selectedFactorIDs.contains($0.id) }
    }

    private var selectedHelpSuggestions: [FlareHelpSuggestion] {
        store.helpSuggestions.filter { selectedHelpSuggestionIDs.contains($0.id) }
    }

    private var skipsHelpStep: Bool {
        color == .green
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            if step == 5, let active = sentFlare ?? store.activeSentFlare {
                FlareActiveBeaconView(
                    flare: active,
                    store: store,
                    subs: subs,
                    onClose: onDismiss
                )
            } else {
                VStack(spacing: 0) {
                    webFlowHeader

                    ScrollView(showsIndicators: false) {
                        Group {
                            if step == 1 {
                                feelingsStepView
                            } else if step == 2 {
                                reasonsStepView
                            } else if step == 3 {
                                helpSuggestionsStepView
                            } else {
                                reviewSendStepView
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .padding(.bottom, 24)
                    }

                    webBottomActionBar
                }
            }
        }
        .onAppear {
            activeCategory = color == .green ? .physical : .sensory
            selectedRecipientIDs = Set(store.contacts.map(\.id))
        }
        .sheet(isPresented: $showAddFeelingForm) {
            FlareFeelingFormSheet(theme: theme, existing: nil, defaultColor: color) { emoji, label, colors in
                store.addFeeling(emoji: emoji, label: label, colors: colors)
                if let newlyAdded = store.feelings.first {
                    selectedFeelingIDs.insert(newlyAdded.id)
                }
                showAddFeelingForm = false
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(item: $editingFeelingDirectly) { item in
            FlareFeelingFormSheet(theme: theme, existing: item, defaultColor: color) { emoji, label, colors in
                store.updateFeeling(id: item.id, emoji: emoji, label: label, colors: colors)
                editingFeelingDirectly = nil
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showFeelingsCustomizer) {
            FlareFeelingsEditorSheet(store: store, subs: subs, initialFilterColor: color) {
                showFeelingsCustomizer = false
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showFactorsCustomizer) {
            FlareFactorsEditorSheet(store: store, subs: subs, initialCategory: activeCategory) {
                showFactorsCustomizer = false
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showHelpCustomizer) {
            FlareHelpSuggestionsEditorSheet(store: store, subs: subs) {
                showHelpCustomizer = false
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .sheet(item: $editingHelpDirectly) { item in
            FlareHelpSuggestionFormSheet(theme: theme, existing: item, defaultColor: color) { icon, text, colors in
                store.updateHelpSuggestion(id: item.id, icon: icon, text: text, colors: colors)
                editingHelpDirectly = nil
            }
            .preferredColorScheme(theme.colorScheme)
        }
    }

    // MARK: - Web-Style Top View Header
    private var webFlowHeader: some View {
        HStack {
            Button {
                FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                if step == 1 {
                    onDismiss()
                } else if step == 4 && skipsHelpStep {
                    withAnimation(.easeInOut(duration: 0.2)) { step = 2 }
                } else {
                    withAnimation(.easeInOut(duration: 0.2)) { step -= 1 }
                }
            } label: {
                Text("←")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(theme.card)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Spacer()

            VStack(spacing: 3) {
                if step < 4 {
                    HStack(spacing: 5) {
                        Circle().fill(color.tint).frame(width: 7, height: 7)
                        Text(color.displayName)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(color.tint)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(color.tint.opacity(0.14))
                    .clipShape(Capsule())
                }

                Text(step == 1
                     ? "How does it feel?"
                     : step == 2
                        ? (color == .green ? "What's Helping?" : "Contributing Factors")
                        : step == 3
                            ? "What might help?"
                            : "Ready to Send")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(theme.textPrimary)

                if step == 4 {
                    Text("Review your flare summary")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.textSecondary)
                }
            }

            Spacer()

            if step < 4 {
                Button("Skip") {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    let nextStep = (step == 2 && skipsHelpStep) ? 4 : step + 1
                    withAnimation(.easeInOut(duration: 0.2)) { step = nextStep }
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
                .frame(width: 44, alignment: .trailing)
            } else {
                Color.clear.frame(width: 40, height: 40)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    // MARK: - Step 1: Web Feelings Emoji Grid + In-Place Add & Customize
    private var feelingsStepView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text("Select feelings (long-press any card to edit)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    showFeelingsCustomizer = true
                } label: {
                    Text("⚙️ Customize")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "#60A5FA"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(hex: "#3B82F6").opacity(0.14))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(filteredFeelings) { feeling in
                    let isSelected = selectedFeelingIDs.contains(feeling.id)
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        if isSelected { selectedFeelingIDs.remove(feeling.id) }
                        else { selectedFeelingIDs.insert(feeling.id) }
                    } label: {
                        VStack(spacing: 6) {
                            Text(feeling.emoji)
                                .font(.system(size: 32))
                            Text(feeling.label)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 8)
                        .background(isSelected ? color.tint.opacity(0.20) : theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? color.tint : theme.border, lineWidth: isSelected ? 2 : 1)
                        )
                        .shadow(color: isSelected ? color.tint.opacity(0.28) : .clear, radius: 10, y: 4)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            editingFeelingDirectly = feeling
                        } label: {
                            Label("Edit Emoji / Label", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            selectedFeelingIDs.remove(feeling.id)
                            store.deleteFeeling(id: feeling.id)
                        } label: {
                            Label("Delete Feeling", systemImage: "trash")
                        }
                    }
                }

                // Dashed "+ Add Feeling" card right inside the grid (Exact Web UX!)
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    showAddFeelingForm = true
                } label: {
                    VStack(spacing: 6) {
                        Text("+")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(theme.textSecondary)
                        Text("Add Feeling")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 92)
                    .background(theme.card.opacity(0.55))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.border, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Step 2: Web Category Tabs + Pill Grid + Inline "+ Add" Box
    private var reasonsStepView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text(color == .green
                     ? "What is helping you feel stable right now?"
                     : "What is contributing right now? (optional)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    showFactorsCustomizer = true
                } label: {
                    Text("⚙️ Customize")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "#60A5FA"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(hex: "#3B82F6").opacity(0.14))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            // 4 Category Tabs (Exact Web Layout with per-category count badges!)
            HStack(spacing: 6) {
                ForEach(FlareFactorCategory.allCases) { cat in
                    let isActive = activeCategory == cat
                    let count = selectedFactors.filter { $0.category == cat }.count
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        activeCategory = cat
                    } label: {
                        VStack(spacing: 3) {
                            HStack(spacing: 3) {
                                Text(cat.icon).font(.system(size: 14))
                                if count > 0 {
                                    Text("\(count)")
                                        .font(.system(size: 10, weight: .heavy))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(color.tint)
                                        .clipShape(Capsule())
                                }
                            }
                            Text(cat.title)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(isActive ? theme.textPrimary : theme.textSecondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(isActive ? color.tint.opacity(0.18) : theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isActive ? color.tint : theme.border, lineWidth: isActive ? 1.5 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Pill Grid for Active Category
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 10)], spacing: 10) {
                ForEach(categoryFactors) { factor in
                    let isSelected = selectedFactorIDs.contains(factor.id)
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        if isSelected { selectedFactorIDs.remove(factor.id) }
                        else { selectedFactorIDs.insert(factor.id) }
                    } label: {
                        HStack(spacing: 6) {
                            Text(isSelected ? "✓" : "+")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(isSelected ? .white : color.tint)
                            Text(factor.text)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(isSelected ? .white : theme.textPrimary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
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

            // Inline Custom Factor Add Box (Exact Web UX!)
            HStack(spacing: 8) {
                TextField(
                    color == .green
                        ? "Add a positive factor to \(activeCategory.title.lowercased())..."
                        : "Add a factor to \(activeCategory.title.lowercased())...",
                    text: $inlineCustomFactorText
                )
                .padding(12)
                .background(theme.card)
                .foregroundStyle(theme.textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                Button {
                    let clean = inlineCustomFactorText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    store.addFactor(text: clean, category: activeCategory, colors: [color])
                    if let added = store.factors.last {
                        selectedFactorIDs.insert(added.id)
                    }
                    inlineCustomFactorText = ""
                } label: {
                    Text("+ Add")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                }
                .disabled(inlineCustomFactorText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Step 3: What Might Help? (Orange & Red — Skipped for Green)
    private var helpSuggestionsStepView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text("Let them know what would help right now (optional)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Button {
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    showHelpCustomizer = true
                } label: {
                    Text("⚙️ Customize")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "#60A5FA"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(hex: "#3B82F6").opacity(0.14))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(filteredHelpSuggestions) { item in
                    let isSelected = selectedHelpSuggestionIDs.contains(item.id)
                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        if isSelected { selectedHelpSuggestionIDs.remove(item.id) }
                        else { selectedHelpSuggestionIDs.insert(item.id) }
                    } label: {
                        HStack(alignment: .center, spacing: 9) {
                            Text(item.icon)
                                .font(.system(size: 22))
                            Text(item.text)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(isSelected ? .white : theme.textPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            if isSelected {
                                Text("✓")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(isSelected ? color.tint : theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(isSelected ? color.tint : theme.border, lineWidth: isSelected ? 2 : 1)
                        )
                        .shadow(color: isSelected ? color.tint.opacity(0.28) : .clear, radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            editingHelpDirectly = item
                        } label: {
                            Label("Edit Suggestion", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            selectedHelpSuggestionIDs.remove(item.id)
                            store.deleteHelpSuggestion(id: item.id)
                        } label: {
                            Label("Delete Suggestion", systemImage: "trash")
                        }
                    }
                }
            }

            // Inline Custom Help Suggestion Add Box
            HStack(spacing: 8) {
                TextField("Add your own suggestion (e.g. Bring headphones)...", text: $inlineCustomHelpText)
                    .padding(12)
                    .background(theme.card)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                Button {
                    let clean = inlineCustomHelpText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                    store.addHelpSuggestion(icon: "🤝", text: clean, colors: [.orange, .red])
                    if let added = store.helpSuggestions.last {
                        selectedHelpSuggestionIDs.insert(added.id)
                    }
                    inlineCustomHelpText = ""
                } label: {
                    Text("+ Add")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                }
                .disabled(inlineCustomHelpText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Step 4: Web Ready to Send Preview Card
    private var reviewSendStepView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Glowing Flare Card Preview (.flare-card-preview)
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(theme.card)

                RadialGradient(
                    colors: [color.tint.opacity(0.22), .clear],
                    center: .topTrailing,
                    startRadius: 10,
                    endRadius: 220
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Text(color.emoji).font(.system(size: 36))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(color.displayName)
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundStyle(color.tint)
                            Text(color.subtext)
                                .font(.system(size: 13))
                                .foregroundStyle(theme.textSecondary)
                        }
                    }

                    if !selectedFeelings.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("FEELINGS")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(theme.textSecondary)
                            Text(selectedFeelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(theme.textPrimary)
                        }
                    }

                    if !selectedFactors.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CONTRIBUTING FACTORS")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(theme.textSecondary)
                            ForEach(selectedFactors) { fac in
                                HStack(spacing: 6) {
                                    Text("•").foregroundStyle(color.tint)
                                    Text(fac.text)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(theme.textPrimary)
                                }
                            }
                        }
                    }

                    if !selectedHelpSuggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("WHAT MIGHT HELP")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(color.tint)
                            ForEach(selectedHelpSuggestions) { item in
                                HStack(spacing: 8) {
                                    Text(item.icon)
                                        .font(.system(size: 14))
                                    Text(item.text)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(theme.textPrimary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(color.tint.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(color.tint.opacity(0.35), lineWidth: 1))
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("OPTIONAL NOTE")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.textSecondary)
                        TextField("Add a few words if you want to (or leave blank)...", text: $customNote, axis: .vertical)
                            .lineLimit(2...4)
                            .padding(11)
                            .background(theme.background.opacity(0.8))
                            .foregroundStyle(theme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(color.tint, lineWidth: 1.5))

            // Recipients Section
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Recipients")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    if !store.contacts.isEmpty {
                        Text("\(selectedRecipientIDs.count) of \(store.contacts.count) selected")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(theme.textSecondary)
                    }
                }

                if store.contacts.isEmpty {
                    VStack(spacing: 10) {
                        Text("No contacts linked yet. You can still send via 1-tap SMS or link someone now.")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.textSecondary)
                            .multilineTextAlignment(.center)
                        Button("+ Link a Contact") { onOpenPairing() }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(hex: "#60A5FA"))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color(hex: "#3B82F6").opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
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
                                        .font(.system(size: 13, weight: .semibold))
                                        .lineLimit(1)
                                    Spacer()
                                    if chosen {
                                        Text("✓").font(.system(size: 13, weight: .heavy)).foregroundStyle(color.tint)
                                    }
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

            // 1-Tap iMessage / SMS Card
            Button {
                openSMSDraft(for: buildDraftRecord())
            } label: {
                HStack(spacing: 12) {
                    Text("💬").font(.system(size: 24))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("1-Tap iMessage / SMS")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Opens pre-filled message on your phone")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(14)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: "#EF4444"))
            }
        }
    }

    // MARK: - Web-Matched Floating Bottom Action Bar
    private var webBottomActionBar: some View {
        VStack(spacing: 0) {
            Divider().background(theme.border)
            HStack(spacing: 12) {
                if step == 1 {
                    Text("\(selectedFeelingIDs.count) selected")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .frame(minWidth: 74, alignment: .leading)

                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        withAnimation(.easeInOut(duration: 0.2)) { step = 2 }
                    } label: {
                        Text("Continue to Reasons →")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(color.tint)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else if step == 2 {
                    Text("\(selectedFactorIDs.count) noted")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .frame(minWidth: 70, alignment: .leading)

                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        let nextStep = skipsHelpStep ? 4 : 3
                        withAnimation(.easeInOut(duration: 0.2)) { step = nextStep }
                    } label: {
                        Text(skipsHelpStep ? "Review & Send Flare →" : "Continue to What Helps →")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(color.tint)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else if step == 3 {
                    Text("\(selectedHelpSuggestionIDs.count) chosen")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .frame(minWidth: 74, alignment: .leading)

                    Button {
                        FlareAudioService.shared.playTap(soundEnabled: store.settings.soundEnabled, hapticsEnabled: store.settings.hapticsEnabled)
                        withAnimation(.easeInOut(duration: 0.2)) { step = 4 }
                    } label: {
                        Text("Review & Send Flare →")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(color.tint)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        Task { await sendFlareNow() }
                    } label: {
                        HStack(spacing: 8) {
                            if isSending { ProgressView().tint(.white) }
                            else { Text("⚡") }
                            Text(isSending ? "Sending Flare..." : "Send Flare Now")
                                .font(.system(size: 16, weight: .heavy))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(color.tint)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: color.tint.opacity(0.4), radius: 12, y: 4)
                    }
                    .disabled(isSending)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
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
            helpSuggestions: skipsHelpStep ? [] : selectedHelpSuggestions,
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

        store.recordSentFlare(record)
        sentFlare = record

        do {
            _ = try await FlareAPIService.shared.sendFlare(record, integrations: integrations)
        } catch {
            errorMessage = "Saved locally (offline or server busy): \(error.localizedDescription)"
        }

        FlareAudioService.shared.playSend(
            soundEnabled: store.settings.soundEnabled,
            hapticsEnabled: store.settings.hapticsEnabled,
            pack: store.activeChimePack(isPlus: subs.isPlus)
        )
        isSending = false
        withAnimation(.easeInOut(duration: 0.25)) {
            step = 5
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
}

// MARK: - Web-Matched Active Flare Beacon View
struct FlareActiveBeaconView: View {
    @State var flare: FlareRecord
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onClose: () -> Void

    @State private var pulse = false
    @State private var statusNote: String?
    @State private var isResending = false
    @State private var resendCooldown = 0
    @State private var pollTask: Task<Void, Never>?

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var shareURLString: String {
        let base = store.settings.apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let clean = base.isEmpty ? "https://flareapp.org" : (base.hasSuffix("/") ? String(base.dropLast()) : base)
        return "\(clean)/#flare=\(flare.id)"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar matching active-flare.js
            HStack {
                Button {
                    onClose()
                } label: {
                    Text("⌂")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(theme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(theme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(flare.color.tint)
                        .frame(width: 8, height: 8)
                        .shadow(color: flare.color.tint, radius: 5)
                    Text("Flare Active • \(flare.parsedDate.formatted(date: .omitted, time: .shortened))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(flare.color.tint.opacity(0.16))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(flare.color.tint.opacity(0.45), lineWidth: 1))

                Spacer()

                ShareLink(item: shareURLString) {
                    Text("🔗")
                        .font(.system(size: 18))
                        .frame(width: 40, height: 40)
                        .background(theme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(theme.border, lineWidth: 1))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Main Beacon Card
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(flare.color.tint.opacity(0.22))
                                .frame(width: 112, height: 112)
                                .scaleEffect(pulse ? 1.16 : 0.92)
                                .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: pulse)

                            Circle()
                                .fill(flare.color.tint)
                                .frame(width: 78, height: 78)
                                .shadow(color: flare.color.tint.opacity(0.6), radius: 16)

                            Text(flare.color.emoji).font(.system(size: 36))
                        }

                        Text(flare.color.displayName)
                            .font(.system(size: 24, weight: .heavy))
                            .foregroundStyle(flare.color.tint)
                        Text(flare.color.subtext)
                            .font(.system(size: 13))
                            .foregroundStyle(theme.textSecondary)

                        if !flare.feelings.isEmpty {
                            Text(flare.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(theme.textPrimary)
                                .multilineTextAlignment(.center)
                                .padding(.top, 2)
                        }

                        if !flare.factors.isEmpty {
                            Text(flare.factors.map(\.text).joined(separator: "  ·  "))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }

                        if !flare.helpSuggestions.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("WHAT MIGHT HELP")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(flare.color.tint)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                ForEach(flare.helpSuggestions) { item in
                                    HStack(spacing: 6) {
                                        Text(item.icon)
                                        Text(item.text)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .background(flare.color.tint.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                            .padding(.top, 4)
                        }

                        if let msg = flare.message, !msg.isEmpty {
                            Text("“\(msg)”")
                                .font(.system(size: 14, weight: .medium))
                                .italic()
                                .foregroundStyle(theme.textPrimary)
                                .padding(10)
                                .frame(maxWidth: .infinity)
                                .background(theme.background.opacity(0.7))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(flare.color.tint, lineWidth: 1.5))

                    // Resend Alert & 1-Tap SMS Controls Card
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Need to notify contacts again?")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Dispatches a high-priority alert notification to linked contacts")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textSecondary)

                        HStack(spacing: 8) {
                            Button {
                                Task { await resend() }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(isResending ? "⏳" : "🔔")
                                    Text(isResending ? "Resending..." : (resendCooldown > 0 ? "Resend (\(resendCooldown)s)" : "Resend Alert"))
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(theme.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .disabled(isResending || resendCooldown > 0)
                            .buttonStyle(.plain)

                            Button {
                                let body = FlareAPIService.shared.smsBody(for: flare)
                                let encoded = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                                if let url = URL(string: "sms:&body=\(encoded)") {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Text("💬 1-Tap SMS")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(theme.textPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(theme.background)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }

                        if let statusNote {
                            Text(statusNote)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color(hex: "#22C55E"))
                        }
                    }
                    .padding(16)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))

                    // Care & Reassurance Section
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Care & Reassurance")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                            Spacer()
                            Text("\(flare.reassurances.count) received")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(theme.accent)
                        }

                        if flare.reassurances.isEmpty {
                            HStack(spacing: 10) {
                                ProgressView().tint(theme.accent)
                                Text("Contacts have been alerted. Any reassurances will appear here instantly.")
                                    .font(.system(size: 13))
                                    .foregroundStyle(theme.textSecondary)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
                        } else {
                            ForEach(flare.reassurances) { item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("❤️ \(item.caregiverName)")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(theme.accent)
                                    Text(item.message)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(theme.textPrimary)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(theme.accent.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.accent.opacity(0.4), lineWidth: 1))
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }

            // Bottom Resolve Bar
            VStack(spacing: 0) {
                Divider().background(theme.border)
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
                    HStack(spacing: 8) {
                        Text("🌱")
                        Text("I'm Feeling Better (Clear Flare)")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color(hex: "#22C55E"))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(theme.background)
            }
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
            resendCooldown = 15
            Task {
                while resendCooldown > 0 {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    if resendCooldown > 0 { resendCooldown -= 1 }
                }
            }
        } catch {
            statusNote = "Could not resend: \(error.localizedDescription)"
        }
    }
}
