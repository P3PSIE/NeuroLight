import Foundation

struct LinkedUserModel: Identifiable, Codable {
    let id: UUID
    let name: String
    let connectionType: ConnectionType
    let linkedDate: Date
    let peerID: String? // For MultipeerConnectivity
    let phoneNumber: String? // For iMessage

    enum ConnectionType: String, Codable {
        case multipeer = "Nearby"
        case qrCode = "QR Code"
        case nfc = "NFC"
        case linkCode = "Link Code"
        case iMessage = "iMessage"
    }

    init(id: UUID = UUID(),
         name: String,
         connectionType: ConnectionType,
         linkedDate: Date = Date(),
         peerID: String? = nil,
         phoneNumber: String? = nil) {
        self.id = id
        self.name = name
        self.connectionType = connectionType
        self.linkedDate = linkedDate
        self.peerID = peerID
        self.phoneNumber = phoneNumber
    }
}
