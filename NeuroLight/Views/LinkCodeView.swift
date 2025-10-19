//
//  LinkCodeView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import SwiftUI

struct LinkCodeDisplayView: View {
    @StateObject private var linkCodeService = LinkCodeService.shared
    @State private var userName = "My Device"
    @State private var showCopied = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer()

                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "link.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(Theme.Colors.green)

                        Text("Your Link Code")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        Text("Share this code with others to link your devices")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // Link Code Display
                    VStack(spacing: 16) {
                        Text(displayLinkCode())
                            .font(.system(size: 56, weight: .bold, design: .monospaced))
                            .foregroundColor(Theme.Colors.text)
                            .tracking(8)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 24)
                            .background(Theme.Colors.cardBackground)
                            .cornerRadius(16)

                        Text("Code expires in 1 hour")
                            .font(Theme.Fonts.caption())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }

                    // Action Buttons
                    VStack(spacing: 12) {
                        Button {
                            copyCodeToClipboard()
                        } label: {
                            HStack {
                                Image(systemName: "doc.on.doc")
                                Text(showCopied ? "Copied!" : "Copy Code")
                            }
                            .font(Theme.Fonts.button())
                            .foregroundColor(Theme.Colors.background)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Theme.Colors.green)
                            .cornerRadius(16)
                        }

                        Button {
                            refreshCode()
                        } label: {
                            HStack {
                                Image(systemName: "arrow.clockwise")
                                Text("Generate New Code")
                            }
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.text)
                        }
                    }
                    .padding(.horizontal, 32)

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(Theme.Colors.text)
                }
            }
        }
        .onAppear {
            generateCodeIfNeeded()
        }
    }

    private func displayLinkCode() -> String {
        return linkCodeService.myLinkCode.isEmpty ? "------" : linkCodeService.myLinkCode
    }

    private func generateCodeIfNeeded() {
        if linkCodeService.myLinkCode.isEmpty {
            _ = linkCodeService.shareLinkCode(userName: userName)
        }
    }

    private func refreshCode() {
        _ = linkCodeService.refreshMyLinkCode(userName: userName)
        HapticManager.shared.success()
    }

    private func copyCodeToClipboard() {
        UIPasteboard.general.string = linkCodeService.myLinkCode
        showCopied = true
        HapticManager.shared.success()

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            showCopied = false
        }
    }
}

struct LinkCodeInputView: View {
    @StateObject private var linkCodeService = LinkCodeService.shared
    @StateObject private var dataService = DataService.shared
    @State private var code = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showSuccess = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer()

                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "link.circle")
                            .font(.system(size: 60))
                            .foregroundColor(Theme.Colors.orange)

                        Text("Enter Link Code")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        Text("Enter the 6-digit code from another device")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // Code Input
                    VStack(spacing: 16) {
                        TextField("", text: $code)
                            .font(.system(size: 56, weight: .bold, design: .monospaced))
                            .foregroundColor(Theme.Colors.text)
                            .tracking(8)
                            .multilineTextAlignment(.center)
                            .keyboardType(.numberPad)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 24)
                            .background(Theme.Colors.cardBackground)
                            .cornerRadius(16)
                            .onChange(of: code) { newValue in
                                // Limit to 6 digits
                                let filtered = newValue.filter { $0.isNumber }
                                if filtered.count > 6 {
                                    code = String(filtered.prefix(6))
                                } else {
                                    code = filtered
                                }
                            }

                        Text("6-digit code")
                            .font(Theme.Fonts.caption())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                    .padding(.horizontal, 32)

                    // Link Button
                    Button {
                        validateAndLink()
                    } label: {
                        Text("Link Device")
                            .font(Theme.Fonts.button())
                            .foregroundColor(Theme.Colors.background)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(code.count == 6 ? Theme.Colors.green : Theme.Colors.textSecondary)
                            .cornerRadius(16)
                    }
                    .disabled(code.count != 6)
                    .padding(.horizontal, 32)

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Theme.Colors.textSecondary)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .alert("Device Linked!", isPresented: $showSuccess) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("You are now connected with this device.")
            }
        }
    }

    private func validateAndLink() {
        linkCodeService.validateCode(code) { result in
            switch result {
            case .success(let codeInfo):
                // Create linked user
                let newUser = LinkedUserModel(
                    name: codeInfo.userName,
                    connectionType: .linkCode
                )
                dataService.addLinkedUser(newUser)
                HapticManager.shared.success()
                showSuccess = true

            case .failure(let error):
                errorMessage = error.localizedDescription
                showError = true
                HapticManager.shared.error()
            }
        }
    }
}

#Preview("Display") {
    LinkCodeDisplayView()
}

#Preview("Input") {
    LinkCodeInputView()
}
