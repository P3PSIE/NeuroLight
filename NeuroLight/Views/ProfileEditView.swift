import SwiftUI

struct ProfileEditView: View {
    @StateObject private var profileManager = UserProfileManager.shared
    @State private var username: String = ""
    @State private var selectedIcon: String = ""
    @State private var selectedColor: String = ""
    @Environment(\.dismiss) var dismiss

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    private let colorColumns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Preview
                        VStack(spacing: 16) {
                            Image(systemName: selectedIcon)
                                .font(.system(size: 80))
                                .foregroundColor(displayColor)

                            Text(username.isEmpty ? "Your Name" : username)
                                .font(Theme.Fonts.title())
                                .foregroundColor(Theme.Colors.text)
                        }
                        .padding(.top, 24)

                        // Username
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Username")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            TextField("Enter your name", text: $username)
                                .font(Theme.Fonts.body())
                                .foregroundColor(Theme.Colors.text)
                                .padding(16)
                                .background(Theme.Colors.cardBackground)
                                .cornerRadius(12)
                        }
                        .padding(.horizontal, 20)

                        // Icon Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Icon")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(UserProfile.availableIcons, id: \.self) { icon in
                                    Button(action: {
                                        HapticManager.shared.light()
                                        selectedIcon = icon
                                    }) {
                                        Image(systemName: icon)
                                            .font(.system(size: 28))
                                            .foregroundColor(selectedIcon == icon ? displayColor : Theme.Colors.text)
                                            .frame(width: 60, height: 60)
                                            .background(selectedIcon == icon ? displayColor.opacity(0.2) : Theme.Colors.cardBackground)
                                            .cornerRadius(12)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(selectedIcon == icon ? displayColor : Color.clear, lineWidth: 2)
                                            )
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // Color Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Color")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            LazyVGrid(columns: colorColumns, spacing: 16) {
                                ForEach(UserProfile.availableColors, id: \.name) { colorOption in
                                    Button(action: {
                                        HapticManager.shared.light()
                                        selectedColor = colorOption.name
                                    }) {
                                        Circle()
                                            .fill(colorOption.color)
                                            .frame(width: 70, height: 70)
                                            .overlay(
                                                Circle()
                                                    .stroke(selectedColor == colorOption.name ? Theme.Colors.text : Color.clear, lineWidth: 3)
                                            )
                                            .overlay(
                                                selectedColor == colorOption.name ?
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 20, weight: .bold))
                                                    .foregroundColor(.white)
                                                : nil
                                            )
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                    }
                }

                // Save Button
                VStack {
                    Spacer()

                    Button(action: saveProfile) {
                        Text("Save Changes")
                            .font(Theme.Fonts.button())
                            .foregroundColor(Theme.Colors.background)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(username.isEmpty ? Theme.Colors.textSecondary : Theme.Colors.green)
                            .cornerRadius(16)
                    }
                    .disabled(username.isEmpty)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                    .background(
                        LinearGradient(
                            colors: [Theme.Colors.background.opacity(0), Theme.Colors.background],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 120)
                    )
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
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
        }
        .onAppear {
            if let profile = profileManager.userProfile {
                username = profile.username
                selectedIcon = profile.icon
                selectedColor = profile.iconColor
            }
        }
    }

    private var displayColor: Color {
        UserProfile.availableColors.first { $0.name == selectedColor }?.color ?? .blue
    }

    private func saveProfile() {
        let profile = UserProfile(
            id: profileManager.userProfile?.id ?? UUID(),
            username: username,
            icon: selectedIcon,
            iconColor: selectedColor,
            createdDate: profileManager.userProfile?.createdDate ?? Date()
        )
        profileManager.saveUserProfile(profile)
        HapticManager.shared.success()
        dismiss()
    }
}
