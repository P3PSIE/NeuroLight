import SwiftUI

struct StatusLogView: View {
    @StateObject private var dataService = DataService.shared
    @StateObject private var multipeerService = MultipeerService.shared
    @State private var selectedInsight: StatusInsight?
    @State private var showResendConfirmation = false
    @State private var showClearHistoryAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                if dataService.statusHistory.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 60))
                            .foregroundColor(Theme.Colors.textSecondary)

                        Text("No Status History")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        Text("Your sent status updates will appear here")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 40)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(dataService.statusHistory) { insight in
                                StatusHistoryCard(
                                    insight: insight,
                                    onResend: {
                                        selectedInsight = insight
                                        showResendConfirmation = true
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if !dataService.statusHistory.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            showClearHistoryAlert = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundColor(Theme.Colors.red)
                        }
                    }
                }
            }
            .alert("Resend Update?", isPresented: $showResendConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Resend") {
                    if let insight = selectedInsight {
                        resendInsight(insight)
                    }
                }
            } message: {
                Text("This will send your status update to all linked contacts again.")
            }
            .alert("Clear All History?", isPresented: $showClearHistoryAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Clear", role: .destructive) {
                    dataService.clearStatusHistory()
                    HapticManager.shared.success()
                }
            } message: {
                Text("This will permanently delete all your status history. This action cannot be undone.")
            }
        }
    }

    private func resendInsight(_ insight: StatusInsight) {
        multipeerService.sendInsight(insight)
    }
}

struct StatusHistoryCard: View {
    let insight: StatusInsight
    let onResend: () -> Void
    @State private var showEmojiLabels = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with color and timestamp
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(insight.color.themeColor)
                        .frame(width: 16, height: 16)

                    Text(insight.color.rawValue.capitalized)
                        .font(Theme.Fonts.subtitle())
                        .foregroundColor(Theme.Colors.text)
                }

                Spacer()

                Text(insight.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(Theme.Fonts.caption())
                    .foregroundColor(Theme.Colors.textSecondary)
            }

            // Emojis
            if !insight.emojis.isEmpty {
                VStack(spacing: 8) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showEmojiLabels.toggle()
                        }
                        HapticManager.shared.light()
                    } label: {
                        Text(insight.emojis.joined(separator: " "))
                            .font(.system(size: 28))
                    }

                    // Show associated feelings when tapped
                    if showEmojiLabels {
                        let feelings = insight.emojis.compactMap { EmojiOption.feeling(for: $0) }
                        if !feelings.isEmpty {
                            Text(feelings.joined(separator: ", "))
                                .font(Theme.Fonts.body())
                                .foregroundColor(Theme.Colors.textSecondary)
                                .italic()
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                    }
                }
            }

            // Reasons
            if !insight.reasons.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(insight.reasons, id: \.self) { reason in
                        HStack(alignment: .top, spacing: 6) {
                            Text("•")
                                .foregroundColor(Theme.Colors.textSecondary)
                            Text(reason)
                                .font(Theme.Fonts.body())
                                .foregroundColor(Theme.Colors.text)
                        }
                    }
                }
            }

            // Message
            if let message = insight.message, !message.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.Colors.textSecondary)
                        Text("Message:")
                            .font(Theme.Fonts.caption())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                    Text(message)
                        .font(Theme.Fonts.body())
                        .foregroundColor(Theme.Colors.text)
                        .italic()
                }
            }

            // Resend button
            Button(action: onResend) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Resend")
                }
                .font(Theme.Fonts.caption())
                .foregroundColor(insight.color.themeColor)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Theme.Colors.cardBackground)
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Status: \(insight.color.rawValue), sent \(insight.timestamp.formatted())")
    }
}
