//
//  MultipeerService.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import Foundation
import SwiftUI
import Combine
import MultipeerConnectivity

class MultipeerService: NSObject, ObservableObject {
    static let shared = MultipeerService()

    private let serviceType = "neurolight-p2p"
    private var myPeerId: MCPeerID
    private var session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    @Published var connectedPeers: [MCPeerID] = []
    @Published var availablePeers: [MCPeerID] = []
    @Published var receivedInsights: [StatusInsight] = []
    @Published var isAdvertising = false
    @Published var isBrowsing = false

    private override init() {
        let deviceName = UIDevice.current.name
        self.myPeerId = MCPeerID(displayName: deviceName)
        self.session = MCSession(peer: myPeerId, securityIdentity: nil, encryptionPreference: .required)

        super.init()

        self.session.delegate = self
    }

    // MARK: - Advertising

    func startAdvertising() {
        guard !isAdvertising else { return }

        advertiser = MCNearbyServiceAdvertiser(peer: myPeerId, discoveryInfo: nil, serviceType: serviceType)
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()
        isAdvertising = true
    }

    func stopAdvertising() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        isAdvertising = false
    }

    // MARK: - Browsing

    func startBrowsing() {
        guard !isBrowsing else { return }

        browser = MCNearbyServiceBrowser(peer: myPeerId, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
        isBrowsing = true
    }

    func stopBrowsing() {
        browser?.stopBrowsingForPeers()
        browser = nil
        availablePeers.removeAll()
        isBrowsing = false
    }

    // MARK: - Invitation

    func invitePeer(_ peerID: MCPeerID) {
        browser?.invitePeer(peerID, to: session, withContext: nil, timeout: 30)
    }

    // MARK: - Sending

    func sendInsight(_ insight: StatusInsight, to peers: [MCPeerID]? = nil) {
        let targetPeers = peers ?? connectedPeers
        guard !targetPeers.isEmpty else {
            print("No connected peers to send to")
            return
        }

        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(insight)
            try session.send(data, toPeers: targetPeers, with: .reliable)
            print("Sent insight to \(targetPeers.count) peer(s)")
        } catch {
            print("Error sending insight: \(error)")
        }
    }

    // MARK: - Disconnect

    func disconnect() {
        session.disconnect()
        connectedPeers.removeAll()
        stopAdvertising()
        stopBrowsing()
    }
}

// MARK: - MCSessionDelegate

extension MultipeerService: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .connected:
                if !self.connectedPeers.contains(peerID) {
                    self.connectedPeers.append(peerID)
                }
                print("Connected to: \(peerID.displayName)")

            case .notConnected:
                self.connectedPeers.removeAll { $0 == peerID }
                print("Disconnected from: \(peerID.displayName)")

            case .connecting:
                print("Connecting to: \(peerID.displayName)")

            @unknown default:
                print("Unknown state for peer: \(peerID.displayName)")
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        do {
            let decoder = JSONDecoder()
            let insight = try decoder.decode(StatusInsight.self, from: data)

            DispatchQueue.main.async {
                self.receivedInsights.append(insight)
                NotificationService.shared.sendLocalNotification(insight: insight, fromUser: peerID.displayName)
            }
        } catch {
            print("Error decoding received insight: \(error)")
        }
    }

    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {
        // Not used
    }

    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        // Not used
    }

    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        // Not used
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MultipeerService: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept invitations for simplified UX
        print("Received invitation from: \(peerID.displayName)")
        invitationHandler(true, session)
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("Failed to start advertising: \(error.localizedDescription)")
    }
}

// MARK: - MCNearbyServiceBrowserDelegate

extension MultipeerService: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        print("Found peer: \(peerID.displayName)")
        DispatchQueue.main.async {
            if !self.availablePeers.contains(peerID) && peerID != self.myPeerId {
                self.availablePeers.append(peerID)
            }
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        print("Lost peer: \(peerID.displayName)")
        DispatchQueue.main.async {
            self.availablePeers.removeAll { $0 == peerID }
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("Failed to start browsing: \(error.localizedDescription)")
    }
}
