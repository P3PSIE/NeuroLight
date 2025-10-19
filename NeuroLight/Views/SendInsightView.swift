import SwiftUI

struct SendInsightView: View {
    let color: StatusColor
    let emojis: [String]
    let reasons: [String]

    @StateObject private var dataService = DataService.shared
    @StateObject private var multipeerService = MultipeerService.shared
    @StateObject private var messageService = MessageService.shared
    @StateObject private var notificationService = NotificationService.shared

    @State private var isSending = false
    @State private var showSuccess = false
    @State private var selectedEmojiForLabel: String? = nil
    @State private var optionalMessage = ""
    @State private var isMessageExpanded = false
    @Environment(\.dismiss) var dismiss

    var insight: StatusInsight {
        StatusInsight(color: color, emojis: emojis, reasons: reasons, message: optionalMessage.isEmpty ? nil : optionalMessage)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    // Preview Card
                    VStack(alignment: .leading, spacing: 16) {
                        // Traffic light icon centered at top
                        HStack {
                            Spacer()
                            Circle()
                                .fill(color.themeColor)
                                .frame(width: 60, height: 60)
                                .overlay(
                                    Text(color.emoji)
                                        .font(.system(size: 30))
                                )
                            Spacer()
                        }

                        if !emojis.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Feeling:")
                                    .font(Theme.Fonts.subtitle())
                                    .foregroundColor(Theme.Colors.textSecondary)

                                HStack(spacing: 12) {
                                    ForEach(emojis, id: \.self) { emoji in
                                        VStack(spacing: 4) {
                                            Button {
                                                withAnimation(.easeInOut(duration: 0.2)) {
                                                    if selectedEmojiForLabel == emoji {
                                                        selectedEmojiForLabel = nil
                                                    } else {
                                                        selectedEmojiForLabel = emoji
                                                    }
                                                }
                                                HapticManager.shared.light()
                                            } label: {
                                                Text(emoji)
                                                    .font(.system(size: 40))
                                            }

                                            // Show feeling label for this specific emoji when selected
                                            if selectedEmojiForLabel == emoji {
                                                if let feeling = EmojiOption.feeling(for: emoji) {
                                                    Text(feeling)
                                                        .font(Theme.Fonts.caption())
                                                        .foregroundColor(Theme.Colors.textSecondary)
                                                        .italic()
                                                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if !reasons.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Because:")
                                    .font(Theme.Fonts.subtitle())
                                    .foregroundColor(Theme.Colors.textSecondary)

                                ForEach(reasons, id: \.self) { reason in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("•")
                                            .foregroundColor(Theme.Colors.text)
                                        Text(reason)
                                            .font(Theme.Fonts.body())
                                            .foregroundColor(Theme.Colors.text)
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .background(Theme.Colors.cardBackground)
                    .cornerRadius(16)

                    // Optional Message
                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isMessageExpanded.toggle()
                            }
                            HapticManager.shared.light()
                        } label: {
                            HStack {
                                Image(systemName: "text.bubble")
                                    .foregroundColor(Theme.Colors.text)
                                Text("Add a message (optional)")
                                    .font(Theme.Fonts.subtitle())
                                    .foregroundColor(Theme.Colors.text)
                                Spacer()
                                Image(systemName: isMessageExpanded ? "chevron.up" : "chevron.down")
                                    .foregroundColor(Theme.Colors.textSecondary)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }

                        if isMessageExpanded {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Add a personal note")
                                    .font(Theme.Fonts.caption())
                                    .foregroundColor(Theme.Colors.textSecondary)

                                TextField("What's on your mind?", text: $optionalMessage, axis: .vertical)
                                    .font(Theme.Fonts.body())
                                    .foregroundColor(Theme.Colors.text)
                                    .padding(12)
                                    .background(Theme.Colors.background)
                                    .cornerRadius(8)
                                    .lineLimit(3...6)

                                if !optionalMessage.isEmpty {
                                    HStack {
                                        Spacer()
                                        Text("\(optionalMessage.count)/200")
                                            .font(Theme.Fonts.caption())
                                            .foregroundColor(optionalMessage.count > 200 ? Theme.Colors.red : Theme.Colors.textSecondary)
                                    }
                                }
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                    }
                    .padding(20)
                    .background(Theme.Colors.cardBackground)
                    .cornerRadius(16)

                    // Recipients
                    if !dataService.linkedUsers.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Sending to:")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            ForEach(dataService.linkedUsers) { user in
                                HStack {
                                    Image(systemName: iconForConnectionType(user.connectionType))
                                        .foregroundColor(Theme.Colors.textSecondary)
                                    Text(user.name)
                                        .font(Theme.Fonts.body())
                                        .foregroundColor(Theme.Colors.text)
                                    Spacer()
                                }
                                .padding(.vertical, 8)
                            }
                        }
                        .padding(20)
                        .background(Theme.Colors.cardBackground)
                        .cornerRadius(16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 100)
            }

            Spacer()

            // Send Button
            VStack(spacing: 12) {
                Button(action: sendInsight) {
                    HStack {
                        if isSending {
                            ProgressView()
                                .tint(Theme.Colors.background)
                        }
                        Text(isSending ? "Sending..." : "Send Update")
                            .font(Theme.Fonts.button())
                    }
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(color.themeColor)
                    .cornerRadius(16)
                }
                .disabled(isSending)

                Button(action: { dismiss() }) {
                    Text("Cancel")
                        .font(Theme.Fonts.button())
                        .foregroundColor(Theme.Colors.textSecondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("Send Update")
        .alert("Update Sent!", isPresented: $showSuccess) {
            Button("Done") {
                // Post notification to dismiss navigation stack
                NotificationCenter.default.post(name: NSNotification.Name("DismissToRoot"), object: nil)
            }
        } message: {
            let connectedCount = multipeerService.connectedPeers.count
            let linkedCount = dataService.linkedUsers.count

            if connectedCount > 0 {
                Text("Your status update has been sent to \(connectedCount) connected contact\(connectedCount == 1 ? "" : "s") and saved to history.")
            } else if linkedCount > 0 {
                Text("Your status update has been saved to history. No contacts are currently online to receive it.")
            } else {
                Text("Your status update has been saved to history. Link contacts in Settings to share updates.")
            }
        }
    }

    private func sendInsight() {
        isSending = true

        // Save to history
        dataService.saveStatusInsight(insight)

        // Check if there are connected peers
        let hasConnectedPeers = !multipeerService.connectedPeers.isEmpty

        // Send via MultipeerConnectivity if there are connected peers
        if hasConnectedPeers {
            multipeerService.sendInsight(insight)
        }

        // Trigger notification (always, as confirmation)
        notificationService.sendInsightNotification(insight)

        // Simulate send delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isSending = false
            HapticManager.shared.success()
            showSuccess = true
        }
    }

    private func iconForConnectionType(_ type: LinkedUserModel.ConnectionType) -> String {
        switch type {
        case .multipeer: return "wave.3.right"
        case .qrCode: return "qrcode"
        case .nfc: return "wave.3.right.circle"
        case .linkCode: return "link"
        case .iMessage: return "message.fill"
        }
    }
}
