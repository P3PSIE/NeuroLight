import SwiftUI

struct ReasonsView: View {
    let color: StatusColor
    let selectedEmojis: [String]
    @State private var selectedReasons: Set<String> = []
    @State private var selectedCategory: ReasonOption.ReasonCategory? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 12) {
                Text("What's making you feel \(color.displayName.lowercased())?")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)

                if !selectedEmojis.isEmpty {
                    Text(selectedEmojis.joined(separator: " "))
                        .font(.system(size: 32))
                }

                Text("Select any reasons that apply")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
            }
            .padding(.top, 24)
            .padding(.bottom, 16)

            ScrollView {
                VStack(spacing: 16) {
                    if selectedCategory == nil {
                        // Category Selection Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(ReasonOption.ReasonCategory.allCases, id: \.self) { category in
                                CategoryCard(
                                    category: category,
                                    color: color,
                                    onTap: {
                                        HapticManager.shared.medium()
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            selectedCategory = category
                                        }
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                    } else {
                        // Reasons Grid for Selected Category
                        ReasonCategoryGrid(
                            category: selectedCategory!,
                            color: color,
                            selectedReasons: $selectedReasons,
                            onBack: {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    selectedCategory = nil
                                }
                            }
                        )
                    }
                }
                .padding(.bottom, 100)
            }

            Spacer()

            // Bottom buttons
            HStack(spacing: Theme.Spacing.medium) {
                // Skip Button (Left)
                NavigationLink {
                    SendInsightView(
                        color: color,
                        emojis: selectedEmojis,
                        reasons: []
                    )
                } label: {
                    Text("Skip")
                        .font(Theme.Fonts.body())
                        .foregroundColor(Theme.Colors.textSecondary)
                        .frame(height: 50)
                        .frame(minWidth: 80)
                }
                .accessibilityHint("Skip reasons selection")

                Spacer()

                // Continue Button (Right)
                NavigationLink {
                    SendInsightView(
                        color: color,
                        emojis: selectedEmojis,
                        reasons: Array(selectedReasons)
                    )
                } label: {
                    HStack(spacing: 8) {
                        Text("Continue")
                            .font(Theme.Fonts.button())
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(Theme.Colors.background)
                    .padding(.horizontal, 24)
                    .frame(height: 50)
                    .background(color.themeColor)
                    .cornerRadius(Theme.CornerRadius.medium)
                }
                .accessibilityHint("Proceed to send update")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Category Card - shown in main grid
struct CategoryCard: View {
    let category: ReasonOption.ReasonCategory
    let color: StatusColor
    let onTap: () -> Void

    private var categoryIcon: String {
        switch category {
        case .sensory: return "eye.fill"
        case .emotional: return "heart.fill"
        case .cognitive: return "brain.head.profile"
        case .physical: return "figure.walk"
        }
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                Image(systemName: categoryIcon)
                    .font(.system(size: 40))
                    .foregroundColor(color.themeColor)

                Text(category.rawValue)
                    .font(Theme.Fonts.subtitle())
                    .foregroundColor(Theme.Colors.text)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 140)
            .background(Theme.Colors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(color.themeColor.opacity(0.3), lineWidth: 2)
            )
        }
        .accessibilityLabel("\(category.rawValue) category")
        .accessibilityHint("Double tap to view \(category.rawValue.lowercased()) reasons")
    }
}

// Reason Category Grid - shown when category is selected
struct ReasonCategoryGrid: View {
    let category: ReasonOption.ReasonCategory
    let color: StatusColor
    @Binding var selectedReasons: Set<String>
    let onBack: () -> Void
    @StateObject private var reasonManager = CustomReasonManager.shared

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var categoryReasons: [ReasonOption] {
        reasonManager.getAllReasons(for: category)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Back button and category title
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Back")
                            .font(Theme.Fonts.body())
                    }
                    .foregroundColor(color.themeColor)
                }

                Spacer()

                Text(category.rawValue)
                    .font(Theme.Fonts.headline())
                    .foregroundColor(Theme.Colors.text)

                Spacer()

                // Invisible spacer for balance
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Back")
                        .font(Theme.Fonts.body())
                }
                .opacity(0)
            }
            .padding(.horizontal, 20)

            // Reasons grid
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(categoryReasons) { reason in
                    ReasonCard(
                        reason: reason,
                        color: color,
                        isSelected: selectedReasons.contains(reason.text),
                        onTap: {
                            HapticManager.shared.light()
                            if selectedReasons.contains(reason.text) {
                                selectedReasons.remove(reason.text)
                            } else {
                                selectedReasons.insert(reason.text)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 20)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }
}

// Individual Reason Card
struct ReasonCard: View {
    let reason: ReasonOption
    let color: StatusColor
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Text(reason.text)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(isSelected ? Theme.Colors.background : Theme.Colors.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .padding(.horizontal, 12)
            .background(
                isSelected
                    ? color.themeColor
                    : Theme.Colors.cardBackground
            )
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? color.themeColor : Theme.Colors.cardBackground.opacity(0.5),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .accessibilityLabel(reason.text)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
