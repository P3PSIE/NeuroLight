//
//  FlareNearbyService.swift
//  Flare (Native iOS) — Bring Two iPhones Near Each Other to Pair Instantly!
//  Works 100% on a FREE Apple ID via MultipeerConnectivity (Bluetooth + Peer-to-Peer Wi-Fi),
//  and automatically links both users in the Flare Cloud so alerts work over 4G/5G miles apart!
//

import Foundation
import MultipeerConnectivity
import UIKit
import Combine

struct NearbyFlarePeer: Identifiable, Equatable {
    let id: String // MCPeerID displayName + uid
    let peerID: MCPeerID
    let userId: String
    let name: String
    let avatarEmoji: String
    let role: String
}

private struct NearbyPairHandshake: Codable {
    let userId: String
    let name: String
    let avatarEmoji: String
    let role: String
    let cloudPairCode: String?
}

@MainActor
final class FlareNearbyService: NSObject, ObservableObject {
    static let shared = FlareNearbyService()

    private let serviceType = "flare-pair"
    private var myPeerID: MCPeerID
    nonisolated(unsafe) private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    @Published var isScanning = false
    @Published var nearbyPeers: [NearbyFlarePeer] = []
    @Published var statusMessage: String?
    @Published var pairedContact: FlareContact?

    private var currentProfile: FlareProfile?
    private var pendingOutgoingCode: String?

    private override init() {
        let cleanName = String((UIDevice.current.name).prefix(30))
        self.myPeerID = MCPeerID(displayName: cleanName.isEmpty ? "Flare-iPhone" : cleanName)
        super.init()
    }

    func startNearbyDiscovery(profile: FlareProfile) {
        stopNearbyDiscovery()
        currentProfile = profile
        statusMessage = "Hold two iPhones near each other with Flare open..."
        nearbyPeers = []

        let newSession = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        self.session = newSession

        let info: [String: String] = [
            "uid": profile.userId,
            "name": String(profile.name.prefix(24)),
            "av": profile.avatarEmoji,
            "role": profile.defaultMode.rawValue
        ]

        let adv = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: info, serviceType: serviceType)
        adv.delegate = self
        adv.startAdvertisingPeer()
        self.advertiser = adv

        let br = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        br.delegate = self
        br.startBrowsingForPeers()
        self.browser = br

        isScanning = true
    }

    func stopNearbyDiscovery() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        browser?.stopBrowsingForPeers()
        browser = nil
        session?.disconnect()
        session = nil
        isScanning = false
        nearbyPeers = []
    }

    func tapToPair(with peer: NearbyFlarePeer, profile: FlareProfile) {
        guard let browser, let session else { return }
        statusMessage = "Pairing with \(peer.name)..."
        HapticManager.shared.medium()

        Task {
            // Create a cloud pair code so both devices stay linked over 4G/5G after walking away!
            let cloudCode = try? await FlareAPIService.shared.createPairCode(profile: profile)
            pendingOutgoingCode = cloudCode
            let payload = NearbyPairHandshake(
                userId: profile.userId,
                name: profile.name,
                avatarEmoji: profile.avatarEmoji,
                role: profile.defaultMode.rawValue,
                cloudPairCode: cloudCode
            )
            let ctx = try? JSONEncoder().encode(payload)
            browser.invitePeer(peer.peerID, to: session, withContext: ctx, timeout: 15)
        }
    }

    private func handleHandshake(_ handshake: NearbyPairHandshake) {
        guard let myProfile = currentProfile else { return }
        let newContact = FlareContact(
            id: handshake.userId,
            targetUserId: handshake.userId,
            name: handshake.name,
            role: handshake.role,
            avatarEmoji: handshake.avatarEmoji,
            phone: "",
            via: "Nearby"
        )
        FlareStore.shared.upsertContact(newContact)
        pairedContact = newContact
        statusMessage = "🎉 Paired with \(handshake.name)!"
        FlareAudioService.shared.playReassurance(
            soundEnabled: FlareStore.shared.settings.soundEnabled,
            hapticsEnabled: FlareStore.shared.settings.hapticsEnabled,
            pack: FlareStore.shared.settings.chimePack
        )

        // Automatically claim cloud code so reciprocal 4G/5G alerts work everywhere
        if let code = handshake.cloudPairCode, !code.isEmpty {
            Task {
                _ = try? await FlareAPIService.shared.claimPairCode(code, profile: myProfile)
            }
        }
    }
}

extension FlareNearbyService: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        invitationHandler(true, self.session)
        if let context {
            Task { @MainActor in
                if let handshake = try? JSONDecoder().decode(NearbyPairHandshake.self, from: context) {
                    self.handleHandshake(handshake)
                }
            }
        }
    }
}

extension FlareNearbyService: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        Task { @MainActor in
            let uid = info?["uid"] ?? peerID.displayName
            if uid == self.currentProfile?.userId { return }
            let peer = NearbyFlarePeer(
                id: uid,
                peerID: peerID,
                userId: uid,
                name: info?["name"] ?? peerID.displayName,
                avatarEmoji: info?["av"] ?? "🦊",
                role: info?["role"] ?? "contact"
            )
            if !self.nearbyPeers.contains(where: { $0.id == peer.id }) {
                self.nearbyPeers.append(peer)
                HapticManager.shared.light()
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.nearbyPeers.removeAll { $0.peerID == peerID }
        }
    }
}

extension FlareNearbyService: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        if state == .connected {
            Task { @MainActor in
                guard let myProfile = self.currentProfile else { return }
                let reply = NearbyPairHandshake(
                    userId: myProfile.userId,
                    name: myProfile.name,
                    avatarEmoji: myProfile.avatarEmoji,
                    role: myProfile.defaultMode.rawValue,
                    cloudPairCode: self.pendingOutgoingCode
                )
                if let data = try? JSONEncoder().encode(reply) {
                    try? session.send(data, toPeers: [peerID], with: .reliable)
                }
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            if let handshake = try? JSONDecoder().decode(NearbyPairHandshake.self, from: data) {
                self.handleHandshake(handshake)
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}
