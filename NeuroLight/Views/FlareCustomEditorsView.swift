//
//  FlareCustomEditorsView.swift
//  Flare (Native iOS) — Full In-Place Emoji/Feelings & Factors Editor + How Flare Works Guide
//

import SwiftUI

// MARK: - Shared Web-Aesthetic Brand Wordmark & Obsidian Helpers
struct FlareWordmark: View {
    var isPlus: Bool = false
    var modeBadge: String? = nil

    var body: some View {
        HStack(spacing: 7) {
            Text("Flare")
                .font(.system(size: 25, weight: .heavy, design: .default))
                .tracking(-0.6)
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, Color(hex: "#CBD5E1")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            if let modeBadge {
                Text(modeBadge)
                    .font(.system(size: 11, weight: .bold, design: .default))
                    .foregroundStyle(Color(hex: "#60A5FA"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: "#3B82F6").opacity(0.16))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color(hex: "#3B82F6").opacity(0.4), lineWidth: 1))
            }

            if isPlus {
                Text("Plus ★")
                    .font(.system(size: 11, weight: .bold, design: .default))
                    .foregroundStyle(Color(hex: "#FBBF24"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: "#F59E0B").opacity(0.16))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color(hex: "#F59E0B").opacity(0.45), lineWidth: 1))
            }
        }
    }
}

// MARK: - Full Feelings & Emojis Manager (Add, Edit Any, Delete Any, Reset)
struct FlareFeelingsEditorSheet: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    var initialFilterColor: FlareColor? = nil
    let onDismiss: () -> Void

    @State private var filterColor: FlareColor? = nil
    @State private var editingFeeling: FlareFeeling? = nil
    @State private var showCreateNew = false
    @State private var showResetConfirm = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var displayedFeelings: [FlareFeeling] {
        guard let fc = filterColor else { return store.feelings }
        return store.feelings.filter { $0.associatedColors.contains(fc) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    // Color Filter Bar
                    HStack(spacing: 8) {
                        filterChip("All (\(store.feelings.count))", color: nil)
                        ForEach(FlareColor.allCases) { c in
                            filterChip("\(c.emoji) \(c.displayName)", color: c)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            Button {
                                showCreateNew = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add New Feeling / Emoji")
                                        .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(theme.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            ForEach(displayedFeelings) { item in
                                HStack(spacing: 12) {
                                    Text(item.emoji)
                                        .font(.system(size: 28))
                                        .frame(width: 44, height: 44)
                                        .background(theme.background)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(item.label)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundStyle(theme.textPrimary)
                                            if item.isCustom {
                                                Text("Custom")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(theme.accent)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(theme.accent.opacity(0.15))
                                                    .clipShape(Capsule())
                                            }
                                        }
                                        HStack(spacing: 6) {
                                            ForEach(item.associatedColors, id: \.self) { c in
                                                Text("\(c.emoji) \(c.displayName)")
                                                    .font(.system(size: 11, weight: .semibold))
                                                    .foregroundStyle(c.tint)
                                            }
                                        }
                                    }

                                    Spacer()

                                    Button {
                                        editingFeeling = item
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                            .frame(width: 34, height: 34)
                                            .background(theme.background)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(theme.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        store.deleteFeeling(id: item.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Color(hex: "#EF4444"))
                                            .frame(width: 34, height: 34)
                                            .background(Color(hex: "#EF4444").opacity(0.12))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(12)
                                .background(theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
                            }

                            Button("Reset All Feelings to Defaults") {
                                showResetConfirm = true
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(hex: "#EF4444"))
                            .padding(.top, 10)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    }
                }
            }
            .navigationTitle("Customize Feelings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .onAppear {
                filterColor = initialFilterColor
            }
            .sheet(item: $editingFeeling) { item in
                FlareFeelingFormSheet(
                    theme: theme,
                    existing: item,
                    defaultColor: filterColor ?? .orange
                ) { emoji, label, colors in
                    store.updateFeeling(id: item.id, emoji: emoji, label: label, colors: colors)
                    editingFeeling = nil
                }
            }
            .sheet(isPresented: $showCreateNew) {
                FlareFeelingFormSheet(
                    theme: theme,
                    existing: nil,
                    defaultColor: filterColor ?? .orange
                ) { emoji, label, colors in
                    store.addFeeling(emoji: emoji, label: label, colors: colors)
                    showCreateNew = false
                }
            }
            .alert("Reset Feelings to Defaults?", isPresented: $showResetConfirm) {
                Button("Reset", role: .destructive) { store.resetFeelings() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func filterChip(_ title: String, color: FlareColor?) -> some View {
        let active = filterColor == color
        return Button {
            filterColor = color
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(active ? .white : theme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(active ? (color?.tint ?? theme.accent) : theme.card)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.border, lineWidth: active ? 0 : 1))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Create / Edit Feeling Form Sheet (Matches Web Modal with Quick Emoji Presets & Color Toggles)
struct FlareFeelingFormSheet: View {
    let theme: FlareSensoryTheme
    let existing: FlareFeeling?
    let defaultColor: FlareColor
    let onSave: (String, String, [FlareColor]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var emoji: String = "🥱"
    @State private var label: String = ""
    @State private var selectedColors: Set<FlareColor> = []

    private let quickEmojis = ["🥱", "🌧️", "💔", "⚡", "🦋", "🧸", "🌪️", "💤", "😶‍🌫️", "🫂", "❤️‍🩹", "🌀"]

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Emoji Icon")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            TextField("e.g. 🥱", text: $emoji)
                                .font(.system(size: 32))
                                .multilineTextAlignment(.center)
                                .frame(width: 72, height: 56)
                                .background(theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                                ForEach(quickEmojis, id: \.self) { e in
                                    Button {
                                        emoji = e
                                        HapticManager.shared.light()
                                    } label: {
                                        Text(e)
                                            .font(.system(size: 24))
                                            .frame(maxWidth: .infinity, minHeight: 42)
                                            .background(emoji == e ? theme.accent.opacity(0.22) : theme.card)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(emoji == e ? theme.accent : theme.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Feeling Name / Label")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            TextField("e.g. Brain Drain or Need Quiet", text: $label)
                                .padding(13)
                                .background(theme.card)
                                .foregroundStyle(theme.textPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Appears in Traffic Light States")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            ForEach(FlareColor.allCases) { c in
                                let on = selectedColors.contains(c)
                                Button {
                                    if on { selectedColors.remove(c) }
                                    else { selectedColors.insert(c) }
                                    HapticManager.shared.light()
                                } label: {
                                    HStack {
                                        Text("\(c.emoji) \(c.displayName)")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                        Spacer()
                                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(on ? c.tint : theme.textSecondary)
                                    }
                                    .padding(13)
                                    .background(on ? c.tint.opacity(0.14) : theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(on ? c.tint : theme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(existing == nil ? "Add Custom Feeling" : "Edit Feeling")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let colors = selectedColors.isEmpty ? [defaultColor] : Array(selectedColors)
                        onSave(emoji, label, colors)
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(theme.accent)
                    .disabled(emoji.trimmingCharacters(in: .whitespaces).isEmpty || label.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    emoji = existing.emoji
                    label = existing.label
                    selectedColors = Set(existing.associatedColors)
                } else {
                    selectedColors = [defaultColor]
                }
            }
        }
    }
}

// MARK: - Full Factors / Reasons Manager (Add, Edit Any, Delete Any, Reset)
struct FlareFactorsEditorSheet: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    var initialCategory: FlareFactorCategory? = nil
    let onDismiss: () -> Void

    @State private var selectedCategory: FlareFactorCategory? = nil
    @State private var editingFactor: FlareFactor? = nil
    @State private var showCreateNew = false
    @State private var showResetConfirm = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var displayedFactors: [FlareFactor] {
        guard let cat = selectedCategory else { return store.factors }
        return store.factors.filter { $0.category == cat }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            catChip("All (\(store.factors.count))", cat: nil)
                            ForEach(FlareFactorCategory.allCases) { cat in
                                catChip("\(cat.icon) \(cat.title)", cat: cat)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.top, 8)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            Button {
                                showCreateNew = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add New Contributing Factor")
                                        .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(theme.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            ForEach(displayedFactors) { item in
                                HStack(spacing: 12) {
                                    Text(item.category.icon)
                                        .font(.system(size: 22))
                                        .frame(width: 40, height: 40)
                                        .background(theme.background)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.text)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(theme.textPrimary)
                                        HStack(spacing: 6) {
                                            Text(item.category.title)
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(theme.textSecondary)
                                            Text("·")
                                                .foregroundStyle(theme.textSecondary)
                                            ForEach(item.associatedColors, id: \.self) { c in
                                                Text(c.emoji).font(.system(size: 11))
                                            }
                                        }
                                    }

                                    Spacer()

                                    Button {
                                        editingFactor = item
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                            .frame(width: 34, height: 34)
                                            .background(theme.background)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(theme.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        store.deleteFactor(id: item.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Color(hex: "#EF4444"))
                                            .frame(width: 34, height: 34)
                                            .background(Color(hex: "#EF4444").opacity(0.12))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(12)
                                .background(theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
                            }

                            Button("Reset All Factors to Defaults") {
                                showResetConfirm = true
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(hex: "#EF4444"))
                            .padding(.top, 10)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    }
                }
            }
            .navigationTitle("Customize Factors")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .onAppear {
                selectedCategory = initialCategory
            }
            .sheet(item: $editingFactor) { item in
                FlareFactorFormSheet(
                    theme: theme,
                    existing: item,
                    defaultCategory: selectedCategory ?? .sensory
                ) { text, category, colors in
                    store.updateFactor(id: item.id, text: text, category: category, colors: colors)
                    editingFactor = nil
                }
            }
            .sheet(isPresented: $showCreateNew) {
                FlareFactorFormSheet(
                    theme: theme,
                    existing: nil,
                    defaultCategory: selectedCategory ?? .sensory
                ) { text, category, colors in
                    store.addFactor(text: text, category: category, colors: colors)
                    showCreateNew = false
                }
            }
            .alert("Reset Factors to Defaults?", isPresented: $showResetConfirm) {
                Button("Reset", role: .destructive) { store.resetFactors() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func catChip(_ title: String, cat: FlareFactorCategory?) -> some View {
        let active = selectedCategory == cat
        return Button {
            selectedCategory = cat
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(active ? .white : theme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? theme.accent : theme.card)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.border, lineWidth: active ? 0 : 1))
        }
        .buttonStyle(.plain)
    }
}

struct FlareFactorFormSheet: View {
    let theme: FlareSensoryTheme
    let existing: FlareFactor?
    let defaultCategory: FlareFactorCategory
    let onSave: (String, FlareFactorCategory, [FlareColor]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String = ""
    @State private var category: FlareFactorCategory = .sensory
    @State private var selectedColors: Set<FlareColor> = [.orange, .red]

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Factor Description")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            TextField("e.g. Flickering lights or Need quiet room", text: $text)
                                .padding(13)
                                .background(theme.card)
                                .foregroundStyle(theme.textPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(FlareFactorCategory.allCases) { cat in
                                    let active = category == cat
                                    Button {
                                        category = cat
                                        HapticManager.shared.light()
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(cat.icon)
                                            Text(cat.title)
                                                .font(.system(size: 14, weight: .bold))
                                        }
                                        .foregroundStyle(active ? .white : theme.textPrimary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(active ? theme.accent : theme.card)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? theme.accent : theme.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Appears in Traffic Light States")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            ForEach(FlareColor.allCases) { c in
                                let on = selectedColors.contains(c)
                                Button {
                                    if on { selectedColors.remove(c) }
                                    else { selectedColors.insert(c) }
                                } label: {
                                    HStack {
                                        Text("\(c.emoji) \(c.displayName)")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                        Spacer()
                                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(on ? c.tint : theme.textSecondary)
                                    }
                                    .padding(13)
                                    .background(on ? c.tint.opacity(0.14) : theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(on ? c.tint : theme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(existing == nil ? "Add Factor" : "Edit Factor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let colors = selectedColors.isEmpty ? [.orange, .red] : Array(selectedColors)
                        onSave(text, category, colors)
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(theme.accent)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    text = existing.text
                    category = existing.category
                    selectedColors = Set(existing.associatedColors)
                } else {
                    category = defaultCategory
                }
            }
        }
    }
}

// MARK: - Full "What Might Help" Suggestions Manager (Add, Edit Any, Delete Any, Reset)
struct FlareHelpSuggestionsEditorSheet: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onDismiss: () -> Void

    @State private var editingItem: FlareHelpSuggestion? = nil
    @State private var showCreateNew = false
    @State private var showResetConfirm = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        Button {
                            showCreateNew = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("Add New Support Suggestion")
                                    .font(.system(size: 15, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        ForEach(store.helpSuggestions) { item in
                            HStack(spacing: 12) {
                                Text(item.icon)
                                    .font(.system(size: 24))
                                    .frame(width: 42, height: 42)
                                    .background(theme.background)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(item.text)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(theme.textPrimary)
                                        if item.isCustom {
                                            Text("Custom")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(theme.accent)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(theme.accent.opacity(0.15))
                                                .clipShape(Capsule())
                                        }
                                    }
                                    HStack(spacing: 6) {
                                        ForEach(item.associatedColors, id: \.self) { c in
                                            Text("\(c.emoji) \(c.displayName)")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(c.tint)
                                        }
                                    }
                                }

                                Spacer()

                                Button {
                                    editingItem = item
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(theme.textPrimary)
                                        .frame(width: 34, height: 34)
                                        .background(theme.background)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(theme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.deleteHelpSuggestion(id: item.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color(hex: "#EF4444"))
                                        .frame(width: 34, height: 34)
                                        .background(Color(hex: "#EF4444").opacity(0.12))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(12)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }

                        Button("Reset All Suggestions to Defaults") {
                            showResetConfirm = true
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: "#EF4444"))
                        .padding(.top, 10)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("Customize What Helps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .sheet(item: $editingItem) { item in
                FlareHelpSuggestionFormSheet(
                    theme: theme,
                    existing: item,
                    defaultColor: .orange
                ) { icon, text, colors in
                    store.updateHelpSuggestion(id: item.id, icon: icon, text: text, colors: colors)
                    editingItem = nil
                }
            }
            .sheet(isPresented: $showCreateNew) {
                FlareHelpSuggestionFormSheet(
                    theme: theme,
                    existing: nil,
                    defaultColor: .orange
                ) { icon, text, colors in
                    store.addHelpSuggestion(icon: icon, text: text, colors: colors)
                    showCreateNew = false
                }
            }
            .alert("Reset Suggestions to Defaults?", isPresented: $showResetConfirm) {
                Button("Reset", role: .destructive) { store.resetHelpSuggestions() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}

struct FlareHelpSuggestionFormSheet: View {
    let theme: FlareSensoryTheme
    let existing: FlareHelpSuggestion?
    let defaultColor: FlareColor
    let onSave: (String, String, [FlareColor]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var icon: String = "🤝"
    @State private var text: String = ""
    @State private var selectedColors: Set<FlareColor> = [.orange, .red]

    private let quickIcons = ["🚪", "🫧", "🤫", "❓", "🫂", "💬", "🎧", "💧", "🚗", "📱", "⏸️", "🧭"]

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Emoji Icon")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            TextField("e.g. 🫧", text: $icon)
                                .font(.system(size: 32))
                                .multilineTextAlignment(.center)
                                .frame(width: 72, height: 56)
                                .background(theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                                ForEach(quickIcons, id: \.self) { e in
                                    Button {
                                        icon = e
                                        HapticManager.shared.light()
                                    } label: {
                                        Text(e)
                                            .font(.system(size: 24))
                                            .frame(maxWidth: .infinity, minHeight: 42)
                                            .background(icon == e ? theme.accent.opacity(0.22) : theme.card)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(icon == e ? theme.accent : theme.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("What Might Help")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            TextField("e.g. I need space or Bring headphones", text: $text)
                                .padding(13)
                                .background(theme.card)
                                .foregroundStyle(theme.textPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Appears in Traffic Light States")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textSecondary)

                            ForEach([FlareColor.red, FlareColor.orange], id: \.self) { c in
                                let on = selectedColors.contains(c)
                                Button {
                                    if on { selectedColors.remove(c) }
                                    else { selectedColors.insert(c) }
                                    HapticManager.shared.light()
                                } label: {
                                    HStack {
                                        Text("\(c.emoji) \(c.displayName)")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(theme.textPrimary)
                                        Spacer()
                                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(on ? c.tint : theme.textSecondary)
                                    }
                                    .padding(13)
                                    .background(on ? c.tint.opacity(0.14) : theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(on ? c.tint : theme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle(existing == nil ? "Add Suggestion" : "Edit Suggestion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let colors = selectedColors.isEmpty ? [.orange, .red] : Array(selectedColors)
                        onSave(icon, text, colors)
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(theme.accent)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    icon = existing.icon
                    text = existing.text
                    selectedColors = Set(existing.associatedColors)
                } else {
                    selectedColors = [.orange, .red]
                }
            }
        }
    }
}

// MARK: - How Flare Works Guide Modal (Matches Web ❓ Guide)
struct FlareGuideSheet: View {
    let theme: FlareSensoryTheme
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        guideCard("🚦", "1. Tap a Traffic Light", "Choose Overwhelmed (Red), Struggling (Amber), or Stable (Green) when words feel too heavy.")
                        guideCard("🫧", "2. Pick Feelings, Factors & What Helps", "Optional low-demand taps — share what's going on and what would help right now (like needing space or leaving), and customize any option anytime.")
                        guideCard("❤️", "3. 2-Way Reassurance Loop", "Your Support Circle gets your live Flare immediately and can reply with 1-tap calming reassurances that appear on your screen.")
                        guideCard("📱", "4. Pair Nearby or Across Any Phone", "Tap Nearby to link two iPhones held close together, or share a 6-digit code / QR to pair with flareapp.org on any device.")
                    }
                    .padding(18)
                }
            }
            .navigationTitle("How Flare Works")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Got it") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
        }
    }

    private func guideCard(_ icon: String, _ title: String, _ desc: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(icon).font(.system(size: 28))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Text(desc)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
    }
}
