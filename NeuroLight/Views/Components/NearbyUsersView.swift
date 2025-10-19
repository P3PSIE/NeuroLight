import SwiftUI

struct NearbyUsersView: View {
    @StateObject private var multipeerService = MultipeerService.shared
    @StateObject private var dataService = DataService.shared
    @State private var showConnectionSuccess = false
    @State private var connectedPeerName = ""
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: 20) {
                    if multipeerService.availablePeers.isEmpty {
                        Spacer()

                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(Theme.Colors.green)

                            Text("Looking for nearby users...")
                                .font(Theme.Fonts.title())
                                .foregroundColor(Theme.Colors.text)

                            Text("Make sure the other person has NeuroLight open and is on the same network")
                                .font(Theme.Fonts.body())
                                .foregroundColor(Theme.Colors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }

                        Spacer()
                    } else {
                        Text("Nearby Users")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)
                            .padding(.top, 20)

                        Text("Tap to connect")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)

                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(multipeerService.availablePeers, id: \.displayName) { peer in
                                    NearbyUserRow(
                                        peerName: peer.displayName,
                                        isConnected: multipeerService.connectedPeers.contains(peer)
                                    ) {
                                        multipeerService.invitePeer(peer)
                                        linkUser(peer: peer)
                                        connectedPeerName = peer.displayName
                                        HapticManager.shared.success()

                                        // Show success after short delay
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                            showConnectionSuccess = true
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        Spacer()
                    }

                    Button(action: { dismiss() }) {
                        Text("Cancel")
                            .font(Theme.Fonts.button())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Nearby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        multipeerService.stopBrowsing()
                        multipeerService.stopAdvertising()
                        dismiss()
                    }
                }
            }
            .onDisappear {
                multipeerService.stopBrowsing()
                multipeerService.stopAdvertising()
            }
            .onAppear {
                // Ensure browsing and advertising are active
                multipeerService.startAdvertising()
                multipeerService.startBrowsing()
            }
            .alert("Connected!", isPresented: $showConnectionSuccess) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("You are now connected with \(connectedPeerName)")
            }
        }
    }

    private func linkUser(peer: MCPeerID) {
        let newUser = LinkedUserModel(
            name: peer.displayName,
            connectionType: .multipeer,
            peerID: peer.displayName
        )
        dataService.addLinkedUser(newUser)
    }
}

struct NearbyUserRow: View {
    let peerName: String
    let isConnected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: isConnected ? "person.fill.checkmark" : "person.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(isConnected ? Theme.Colors.green : Theme.Colors.orange)

                VStack(alignment: .leading, spacing: 4) {
                    Text(peerName)
                        .font(Theme.Fonts.subtitle())
                        .foregroundColor(Theme.Colors.text)

                    Text(isConnected ? "Connected" : "Tap to connect")
                        .font(Theme.Fonts.caption())
                        .foregroundColor(isConnected ? Theme.Colors.green : Theme.Colors.textSecondary)
                }

                Spacer()

                if !isConnected {
                    Image(systemName: "chevron.right")
                        .foregroundColor(Theme.Colors.textSecondary)
                }
            }
            .padding(16)
            .background(isConnected ? Theme.Colors.green.opacity(0.1) : Theme.Colors.cardBackground)
            .cornerRadius(12)
        }
        .disabled(isConnected)
        .accessibilityLabel(isConnected ? "Connected with \(peerName)" : "Connect with \(peerName)")
    }
}

// Import for MCPeerID
import MultipeerConnectivity
