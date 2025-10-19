import SwiftUI

struct QRCodeDisplayView: View {
    @StateObject private var qrService = QRService.shared
    @State private var userID = UUID().uuidString
    @State private var qrImage: UIImage?
    @State private var showScanner = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer()

                    VStack(spacing: 20) {
                        Text("Scan this code")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        if let qrImage = qrImage {
                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 250, height: 250)
                                .padding(20)
                                .background(Color.white)
                                .cornerRadius(16)
                        } else {
                            ProgressView()
                                .frame(width: 250, height: 250)
                        }

                        Text("Have the other person scan this QR code with their NeuroLight app")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }

                    Spacer()

                    // Scan Code Button
                    Button(action: { showScanner = true }) {
                        HStack {
                            Image(systemName: "qrcode.viewfinder")
                            Text("Scan QR Code")
                        }
                        .font(Theme.Fonts.button())
                        .foregroundColor(Theme.Colors.background)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Theme.Colors.green)
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 20)

                    Button(action: { dismiss() }) {
                        Text("Done")
                            .font(Theme.Fonts.button())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("QR Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                generateQRCode()
            }
            .sheet(isPresented: $showScanner) {
                QRScannerView(scannedCode: $qrService.scannedCode)
            }
            .onChange(of: qrService.scannedCode) { newValue in
                if let code = newValue,
                   let userID = qrService.parseQRCode(code) {
                    linkUser(userID: userID)
                }
            }
        }
    }

    private func generateQRCode() {
        qrImage = qrService.generateUserQRCode(userID: userID)
    }

    private func linkUser(userID: String) {
        let newUser = LinkedUserModel(
            name: "User",
            connectionType: .qrCode,
            peerID: userID
        )
        DataService.shared.addLinkedUser(newUser)
        dismiss()
    }
}
