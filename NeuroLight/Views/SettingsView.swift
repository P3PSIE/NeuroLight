//
//  SettingsView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var dataService = DataService.shared
    @StateObject private var notificationService = NotificationService.shared
    @StateObject private var multipeerService = MultipeerService.shared

    @State private var showingLinkingMenu = false
    @State private var showingStatusLog = false
    @State private var showClearDataAlert = false
    @State private var showTestNotificationSent = false

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: Theme.Spacing.large) {
                        // Linking Section
                        SettingsSection(title: "Linked Contacts") {
                            Button(action: { showingLinkingMenu = true }) {
                                SettingsRow(
                                    icon: "link",
                                    title: "Add Contact",
                                    color: Theme.Colors.green
                                )
                            }

                            if !dataService.linkedUsers.isEmpty {
                                ForEach(dataService.linkedUsers) { user in
                                    LinkedUserRow(user: user) {
                                        dataService.deleteLinkedUser(user)
                                    }
                                }
                            }
                        }

                        // Customization Section
                        SettingsSection(title: "Customization") {
                            NavigationLink {
                                CustomEmojiSettingsView()
                            } label: {
                                SettingsRow(
                                    icon: "face.smiling",
                                    title: "Custom Emojis",
                                    color: Theme.Colors.green
                                )
                            }

                            NavigationLink {
                                CustomReasonsSettingsView()
                            } label: {
                                SettingsRow(
                                    icon: "list.bullet.clipboard",
                                    title: "Custom Triggers",
                                    color: Theme.Colors.orange
                                )
                            }
                        }

                        // Status History Section
                        SettingsSection(title: "History") {
                            NavigationLink {
                                StatusLogView()
                            } label: {
                                SettingsRow(
                                    icon: "clock.arrow.circlepath",
                                    title: "View Status Log",
                                    color: Theme.Colors.orange
                                )
                            }
                        }

                        // Notifications Section
                        SettingsSection(title: "Notifications") {
                            Toggle(isOn: $notificationService.vibrationEnabled) {
                                SettingsRow(
                                    icon: "iphone.radiowaves.left.and.right",
                                    title: "Vibration",
                                    color: Theme.Colors.orange
                                )
                            }
                            .tint(Theme.Colors.green)

                            Button(action: {
                                notificationService.sendTestNotification()
                                HapticManager.shared.success()
                                showTestNotificationSent = true
                            }) {
                                SettingsRow(
                                    icon: "bell.badge",
                                    title: "Test Notification",
                                    color: Theme.Colors.orange
                                )
                            }
                        }

                        // Data Section
                        SettingsSection(title: "Data") {
                            Button(action: { showClearDataAlert = true }) {
                                SettingsRow(
                                    icon: "trash",
                                    title: "Clear History",
                                    color: Theme.Colors.red
                                )
                            }
                        }

                        // About Section
                        SettingsSection(title: "About") {
                            HStack {
                                Text("Version")
                                    .font(Theme.Fonts.body())
                                    .foregroundColor(Theme.Colors.text)
                                Spacer()
                                Text("1.0.0")
                                    .font(Theme.Fonts.body())
                                    .foregroundColor(Theme.Colors.text.opacity(0.7))
                            }
                            .padding(Theme.Spacing.medium)

                            VStack(alignment: .leading, spacing: Theme.Spacing.small) {
                                Text("Privacy Notice")
                                    .font(Theme.Fonts.body())
                                    .foregroundColor(Theme.Colors.text)

                                Text("All data is stored locally on your device. Communications are encrypted peer-to-peer.")
                                    .font(Theme.Fonts.caption())
                                    .foregroundColor(Theme.Colors.text.opacity(0.7))
                            }
                            .padding(Theme.Spacing.medium)
                        }

                        Spacer(minLength: Theme.Spacing.xlarge)
                    }
                    .padding(Theme.Spacing.large)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.Colors.text)
                    }
                }
            }
            .sheet(isPresented: $showingLinkingMenu) {
                LinkingMenuView()
            }
            .alert("Clear All History?", isPresented: $showClearDataAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Clear", role: .destructive) {
                    dataService.clearStatusHistory()
                }
            } message: {
                Text("This will permanently delete all your status history. This action cannot be undone.")
            }
            .alert("Test Notification Sent", isPresented: $showTestNotificationSent) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("A test notification has been sent. If you don't see it, please check your notification permissions in Settings.")
            }
        }
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Text(title)
                .font(Theme.Fonts.headline())
                .foregroundColor(Theme.Colors.text)
                .padding(.horizontal, Theme.Spacing.medium)

            VStack(spacing: 0) {
                content
            }
            .background(Theme.Colors.cardBackground)
            .cornerRadius(Theme.CornerRadius.medium)
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: Theme.Spacing.medium) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 30)

            Text(title)
                .font(Theme.Fonts.body())
                .foregroundColor(Theme.Colors.text)

            Spacer()
        }
        .padding(Theme.Spacing.medium)
        .frame(minHeight: Theme.TouchTarget.minimum)
    }
}

struct LinkedUserRow: View {
    let user: LinkedUserModel
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.tiny) {
                Text(user.name)
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.text)

                Text(user.connectionType.rawValue)
                    .font(Theme.Fonts.caption())
                    .foregroundColor(Theme.Colors.text.opacity(0.7))
            }

            Spacer()

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(Theme.Colors.red)
            }
            .frame(width: Theme.TouchTarget.minimum, height: Theme.TouchTarget.minimum)
        }
        .padding(Theme.Spacing.medium)
    }
}

#Preview {
    SettingsView()
}
