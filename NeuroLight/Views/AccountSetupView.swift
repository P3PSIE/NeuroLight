import SwiftUI

struct AccountSetupView: View {
    @StateObject private var profileManager = UserProfileManager.shared
    @State private var username: String = ""
    @State private var selectedIcon: String = "person.circle.fill"
    @State private var selectedColor: String = "blue"
    @State private var currentStep: SetupStep = .welcome
    @Environment(\.dismiss) var dismiss

    enum SetupStep {
        case welcome
        case username
        case icon
        case color
        case complete
    }

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress indicator
                if currentStep != .welcome {
                    HStack(spacing: 8) {
                        ForEach(0..<4) { index in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(index < stepIndex ? Theme.Colors.green : Theme.Colors.cardBackground)
                                .frame(height: 4)
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                }

                Spacer()

                // Content based on step
                Group {
                    switch currentStep {
                    case .welcome:
                        WelcomeStep(onContinue: {
                            withAnimation {
                                currentStep = .username
                            }
                        })
                    case .username:
                        UsernameStep(username: $username, onContinue: {
                            withAnimation {
                                currentStep = .icon
                            }
                        })
                    case .icon:
                        IconStep(selectedIcon: $selectedIcon, onContinue: {
                            withAnimation {
                                currentStep = .color
                            }
                        })
                    case .color:
                        ColorStep(selectedColor: $selectedColor, onContinue: {
                            completeSetup()
                        })
                    case .complete:
                        CompleteStep(
                            username: username,
                            icon: selectedIcon,
                            color: selectedColor,
                            onFinish: {
                                profileManager.completeSetup()
                                dismiss()
                            }
                        )
                    }
                }

                Spacer()

                // Back button (except on welcome and complete)
                if currentStep != .welcome && currentStep != .complete {
                    Button(action: goBack) {
                        HStack {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Back")
                                .font(Theme.Fonts.body())
                        }
                        .foregroundColor(Theme.Colors.textSecondary)
                    }
                    .padding(.bottom, 32)
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private var stepIndex: Int {
        switch currentStep {
        case .welcome: return 0
        case .username: return 1
        case .icon: return 2
        case .color: return 3
        case .complete: return 4
        }
    }

    private func goBack() {
        withAnimation {
            switch currentStep {
            case .username:
                currentStep = .welcome
            case .icon:
                currentStep = .username
            case .color:
                currentStep = .icon
            default:
                break
            }
        }
        HapticManager.shared.light()
    }

    private func completeSetup() {
        let profile = UserProfile(
            username: username,
            icon: selectedIcon,
            iconColor: selectedColor
        )
        profileManager.saveUserProfile(profile)

        withAnimation {
            currentStep = .complete
        }
        HapticManager.shared.success()
    }
}

// MARK: - Welcome Step

struct WelcomeStep: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 16) {
                Image(systemName: "sparkles")
                    .font(.system(size: 80))
                    .foregroundColor(Theme.Colors.green)

                Text("Welcome to NeuroLight")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)
                    .multilineTextAlignment(.center)

                Text("Let's create your profile")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            Button(action: {
                HapticManager.shared.medium()
                onContinue()
            }) {
                Text("Get Started")
                    .font(Theme.Fonts.button())
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.Colors.green)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 40)
        }
    }
}

// MARK: - Username Step

struct UsernameStep: View {
    @Binding var username: String
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 16) {
                Text("What's your name?")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)

                Text("This is how you'll appear to linked contacts")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            TextField("Enter your name", text: $username)
                .font(Theme.Fonts.body())
                .foregroundColor(Theme.Colors.text)
                .padding(16)
                .background(Theme.Colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal, 40)

            Button(action: {
                HapticManager.shared.medium()
                onContinue()
            }) {
                Text("Continue")
                    .font(Theme.Fonts.button())
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(username.isEmpty ? Theme.Colors.textSecondary : Theme.Colors.green)
                    .cornerRadius(16)
            }
            .disabled(username.isEmpty)
            .padding(.horizontal, 40)
        }
    }
}

// MARK: - Icon Step

struct IconStep: View {
    @Binding var selectedIcon: String
    let onContinue: () -> Void

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 16) {
                Text("Choose your icon")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)

                Text("Pick an icon that represents you")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(UserProfile.availableIcons, id: \.self) { icon in
                        Button(action: {
                            HapticManager.shared.light()
                            selectedIcon = icon
                        }) {
                            Image(systemName: icon)
                                .font(.system(size: 32))
                                .foregroundColor(selectedIcon == icon ? Theme.Colors.green : Theme.Colors.text)
                                .frame(width: 70, height: 70)
                                .background(selectedIcon == icon ? Theme.Colors.green.opacity(0.2) : Theme.Colors.cardBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(selectedIcon == icon ? Theme.Colors.green : Color.clear, lineWidth: 2)
                                )
                        }
                    }
                }
                .padding(.horizontal, 40)
            }
            .frame(maxHeight: 400)

            Button(action: {
                HapticManager.shared.medium()
                onContinue()
            }) {
                Text("Continue")
                    .font(Theme.Fonts.button())
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.Colors.green)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 40)
        }
    }
}

// MARK: - Color Step

struct ColorStep: View {
    @Binding var selectedColor: String
    let onContinue: () -> Void

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 16) {
                Text("Pick your color")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)

                Text("Choose your favorite color")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(UserProfile.availableColors, id: \.name) { colorOption in
                    Button(action: {
                        HapticManager.shared.light()
                        selectedColor = colorOption.name
                    }) {
                        Circle()
                            .fill(colorOption.color)
                            .frame(width: 80, height: 80)
                            .overlay(
                                Circle()
                                    .stroke(selectedColor == colorOption.name ? Theme.Colors.text : Color.clear, lineWidth: 3)
                            )
                            .overlay(
                                selectedColor == colorOption.name ?
                                Image(systemName: "checkmark")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                                : nil
                            )
                    }
                }
            }
            .padding(.horizontal, 40)

            Button(action: {
                HapticManager.shared.medium()
                onContinue()
            }) {
                Text("Continue")
                    .font(Theme.Fonts.button())
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.Colors.green)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 40)
        }
    }
}

// MARK: - Complete Step

struct CompleteStep: View {
    let username: String
    let icon: String
    let color: String
    let onFinish: () -> Void

    private var displayColor: Color {
        UserProfile.availableColors.first { $0.name == color }?.color ?? .blue
    }

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 24) {
                Image(systemName: icon)
                    .font(.system(size: 80))
                    .foregroundColor(displayColor)

                Text("All set, \(username)!")
                    .font(Theme.Fonts.title())
                    .foregroundColor(Theme.Colors.text)
                    .multilineTextAlignment(.center)

                Text("You can change these anytime in Settings")
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            Button(action: {
                HapticManager.shared.success()
                onFinish()
            }) {
                Text("Start Using NeuroLight")
                    .font(Theme.Fonts.button())
                    .foregroundColor(Theme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.Colors.green)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 40)
        }
    }
}
