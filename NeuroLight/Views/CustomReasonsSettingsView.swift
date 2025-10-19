//
//  CustomReasonsSettingsView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import SwiftUI

struct CustomReasonsSettingsView: View {
    @StateObject private var reasonManager = CustomReasonManager.shared
    @State private var showingAddReason = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                if reasonManager.customReasons.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "list.bullet.clipboard")
                            .font(.system(size: 60))
                            .foregroundColor(Theme.Colors.textSecondary)

                        Text("No Custom Triggers")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        Text("Tap the + button to add your own custom triggers and sensory reasons")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(Array(reasonManager.customReasons.enumerated()), id: \.element.id) { index, reason in
                                CustomReasonRow(
                                    reason: reason,
                                    onDelete: {
                                        reasonManager.deleteCustomReason(at: index)
                                        HapticManager.shared.light()
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                }
            }
        }
        .navigationTitle("Custom Triggers")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingAddReason = true
                    HapticManager.shared.light()
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(Theme.Colors.green)
                }
            }
        }
        .sheet(isPresented: $showingAddReason) {
            AddCustomReasonView()
        }
    }
}

struct CustomReasonRow: View {
    let reason: ReasonOption
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Icon for category
            Image(systemName: categoryIcon(reason.category))
                .font(.system(size: 24))
                .foregroundColor(Theme.Colors.text)
                .frame(width: 40)

            // Text and category
            VStack(alignment: .leading, spacing: 4) {
                Text(reason.text)
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.text)

                Text(reason.category.rawValue)
                    .font(Theme.Fonts.caption())
                    .foregroundColor(Theme.Colors.textSecondary)
            }

            Spacer()

            // Delete button
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(Theme.Colors.red)
                    .frame(width: Theme.TouchTarget.minimum, height: Theme.TouchTarget.minimum)
            }
        }
        .padding(16)
        .background(Theme.Colors.cardBackground)
        .cornerRadius(12)
    }

    private func categoryIcon(_ category: ReasonOption.ReasonCategory) -> String {
        switch category {
        case .sensory:
            return "waveform"
        case .physical:
            return "figure.walk"
        case .emotional:
            return "heart"
        case .cognitive:
            return "brain"
        }
    }
}

struct AddCustomReasonView: View {
    @StateObject private var reasonManager = CustomReasonManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var reasonText = ""
    @State private var selectedCategory: ReasonOption.ReasonCategory = .sensory
    @State private var showValidationError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Reason Text Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Trigger/Reason")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            TextField("e.g., Bright fluorescent lights", text: $reasonText)
                                .font(Theme.Fonts.body())
                                .padding()
                                .background(Theme.Colors.cardBackground)
                                .cornerRadius(12)
                                .autocapitalization(.sentences)
                        }

                        // Category Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Category")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            Text("Choose which category this trigger/reason belongs to")
                                .font(Theme.Fonts.caption())
                                .foregroundColor(Theme.Colors.textSecondary)

                            ForEach(ReasonOption.ReasonCategory.allCases, id: \.self) { category in
                                Button {
                                    selectedCategory = category
                                    HapticManager.shared.light()
                                } label: {
                                    HStack {
                                        Image(systemName: categoryIcon(category))
                                            .font(.system(size: 20))
                                            .foregroundColor(Theme.Colors.text)
                                            .frame(width: 30)

                                        Text(category.rawValue)
                                            .font(Theme.Fonts.body())
                                            .foregroundColor(Theme.Colors.text)

                                        Spacer()

                                        if selectedCategory == category {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(Theme.Colors.green)
                                                .font(.system(size: 20))
                                        } else {
                                            Image(systemName: "circle")
                                                .foregroundColor(Theme.Colors.textSecondary)
                                                .font(.system(size: 20))
                                        }
                                    }
                                    .padding()
                                    .background(selectedCategory == category ? Theme.Colors.green.opacity(0.15) : Theme.Colors.cardBackground)
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Add Custom Trigger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Theme.Colors.textSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveCustomReason()
                    }
                    .foregroundColor(Theme.Colors.green)
                    .bold()
                }
            }
            .alert("Validation Error", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func saveCustomReason() {
        // Validation
        guard !reasonText.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter a trigger/reason"
            showValidationError = true
            return
        }

        // Save
        reasonManager.addCustomReason(
            text: reasonText.trimmingCharacters(in: .whitespaces),
            category: selectedCategory
        )

        HapticManager.shared.success()
        dismiss()
    }

    private func categoryIcon(_ category: ReasonOption.ReasonCategory) -> String {
        switch category {
        case .sensory:
            return "waveform"
        case .physical:
            return "figure.walk"
        case .emotional:
            return "heart"
        case .cognitive:
            return "brain"
        }
    }
}

#Preview {
    NavigationStack {
        CustomReasonsSettingsView()
    }
}
