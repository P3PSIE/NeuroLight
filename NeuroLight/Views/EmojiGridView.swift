//
//  EmojiGridView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import SwiftUI

struct EmojiGridView: View {
    let selectedColor: StatusColor
    @State private var selectedEmojis: Set<String> = []
    @StateObject private var emojiManager = CustomEmojiManager.shared

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    private var contextualEmojis: [EmojiOption] {
        emojiManager.getAllEmojis(for: selectedColor)
    }

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: Theme.Spacing.large) {
                // Header
                VStack(spacing: Theme.Spacing.small) {
                    Text(selectedColor.emoji)
                        .font(.system(size: 60))

                    Text("What are your feelings right now?")
                        .font(Theme.Fonts.title())
                        .foregroundColor(Theme.Colors.text)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.top, Theme.Spacing.large)

                // Emoji Grid
                ScrollView {
                    LazyVGrid(columns: columns, spacing: Theme.Spacing.medium) {
                        ForEach(contextualEmojis) { emoji in
                            EmojiButton(
                                emoji: emoji,
                                isSelected: selectedEmojis.contains(emoji.emoji)
                            ) {
                                toggleEmoji(emoji.emoji)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.large)
                }

                // Bottom buttons
                HStack(spacing: Theme.Spacing.medium) {
                    // Skip Button (Left)
                    NavigationLink {
                        ReasonsView(
                            color: selectedColor,
                            selectedEmojis: []
                        )
                    } label: {
                        Text("Skip")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .frame(height: 50)
                            .frame(minWidth: 80)
                    }
                    .accessibilityHint("Skip emoji selection")

                    Spacer()

                    // Next Button (Right)
                    NavigationLink {
                        ReasonsView(
                            color: selectedColor,
                            selectedEmojis: Array(selectedEmojis)
                        )
                    } label: {
                        HStack(spacing: 8) {
                            Text("Next")
                                .font(Theme.Fonts.button())
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(Theme.Colors.background)
                        .padding(.horizontal, 24)
                        .frame(height: 50)
                        .background(selectedColor.color)
                        .cornerRadius(Theme.CornerRadius.medium)
                    }
                    .accessibilityHint("Proceed to reasons selection")
                }
                .padding(.horizontal, Theme.Spacing.large)
                .padding(.bottom, Theme.Spacing.large)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggleEmoji(_ emoji: String) {
        HapticManager.shared.light()
        if selectedEmojis.contains(emoji) {
            selectedEmojis.remove(emoji)
        } else {
            selectedEmojis.insert(emoji)
        }
    }
}

struct EmojiButton: View {
    let emoji: EmojiOption
    let isSelected: Bool
    let action: () -> Void

    // Get the color from the first associated color
    private var buttonColor: Color {
        emoji.associatedColors.first?.color ?? Theme.Colors.green
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(emoji.emoji)
                    .font(.system(size: 32))

                Text(emoji.label)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(isSelected ? Theme.Colors.background : Theme.Colors.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .padding(.horizontal, 4)
            .background(
                isSelected
                    ? buttonColor
                    : Theme.Colors.cardBackground
            )
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? buttonColor : Theme.Colors.cardBackground.opacity(0.5),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .accessibilityLabel(emoji.label)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    NavigationStack {
        EmojiGridView(selectedColor: .red)
    }
}
