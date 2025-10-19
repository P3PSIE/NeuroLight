import SwiftUI
// CoreNFC disabled for free developer account compatibility
// import CoreNFC

struct LinkingMenuView: View {
    @StateObject private var dataService = DataService.shared
    @StateObject private var multipeerService = MultipeerService.shared
    @StateObject private var qrService = QRService.shared
    @StateObject private var nfcService = NFCService.shared

    @State private var showQRScanner = false
    @State private var showQRDisplay = false
    @State private var showNearbyUsers = false
    @State private var showLinkCodeInput = false
    @State private var showLinkCodeDisplay = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        Text("Choose how to link with another user")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)

                        // QR Code
                        LinkingOptionButton(
                            icon: "qrcode",
                            title: "QR Code",
                            description: "Scan or show QR code",
                            color: Theme.Colors.green
                        ) {
                            showQRDisplay = true
                        }

                        // Nearby
                        LinkingOptionButton(
                            icon: "wave.3.right",
                            title: "Nearby",
                            description: "Find users on same network",
                            color: Theme.Colors.orange
                        ) {
                            multipeerService.startAdvertising()
                            multipeerService.startBrowsing()
                            showNearbyUsers = true
                        }

                        // NFC
                        if nfcService.isAvailable {
                            LinkingOptionButton(
                                icon: "wave.3.right.circle",
                                title: "NFC",
                                description: "Tap devices together",
                                color: Theme.Colors.red
                            ) {
                                nfcService.startScanning()
                            }
                        }

                        // Link Code - Show
                        LinkingOptionButton(
                            icon: "link",
                            title: "Share Link Code",
                            description: "Show your code to others",
                            color: Theme.Colors.green
                        ) {
                            showLinkCodeDisplay = true
                        }

                        // Link Code - Enter
                        LinkingOptionButton(
                            icon: "link.circle",
                            title: "Enter Link Code",
                            description: "Enter a 6-digit code",
                            color: Theme.Colors.orange
                        ) {
                            showLinkCodeInput = true
                        }

                        Spacer(minLength: 40)

                        // Linked Users
                        if !dataService.linkedUsers.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Linked Users")
                                    .font(Theme.Fonts.subtitle())
                                    .foregroundColor(Theme.Colors.text)
                                    .padding(.horizontal, 20)

                                ForEach(dataService.linkedUsers) { user in
                                    LinkedUserRow(user: user) {
                                        dataService.removeLinkedUser(user)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Link Contacts")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showQRDisplay) {
                QRCodeDisplayView()
            }
            .sheet(isPresented: $showQRScanner) {
                QRScannerView(scannedCode: $qrService.scannedCode)
            }
            .sheet(isPresented: $showNearbyUsers) {
                NearbyUsersView()
            }
            .sheet(isPresented: $showLinkCodeDisplay) {
                LinkCodeDisplayView()
            }
            .sheet(isPresented: $showLinkCodeInput) {
                LinkCodeInputView()
            }
        }
    }
}

struct LinkingOptionButton: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundColor(color)
                    .frame(width: 50, height: 50)
                    .background(color.opacity(0.15))
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(Theme.Fonts.subtitle())
                        .foregroundColor(Theme.Colors.text)

                    Text(description)
                        .font(Theme.Fonts.caption())
                        .foregroundColor(Theme.Colors.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(Theme.Colors.textSecondary)
                    .font(.system(size: 14, weight: .semibold))
            }
            .padding(16)
            .background(Theme.Colors.cardBackground)
            .cornerRadius(12)
        }
        .padding(.horizontal, 20)
        .accessibilityLabel("\(title): \(description)")
    }
}
