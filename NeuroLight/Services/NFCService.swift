import Foundation
import SwiftUI
import Combine
// CoreNFC disabled for free developer account compatibility
// import CoreNFC

class NFCService: NSObject, ObservableObject {
    static let shared = NFCService()

    // NFC disabled for free developer accounts (requires paid Apple Developer Program)
    @Published var isAvailable = false
    @Published var scannedUserID: String?

    // private var session: NFCNDEFReaderSession?

    private override init() {
        super.init()
        checkAvailability()
    }

    func checkAvailability() {
        // NFC is disabled for free developer accounts
        // Uncomment when using paid developer account:
        // isAvailable = NFCNDEFReaderSession.readingAvailable
        isAvailable = false
    }

    func startScanning() {
        // NFC disabled for free developer accounts
        guard isAvailable else { return }

        // Uncomment when using paid developer account:
        /*
        session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        session?.alertMessage = "Hold your iPhone near the other user's device"
        session?.begin()
        */
    }

    func writeUserID(_ userID: String) {
        // NFC disabled for free developer accounts
        guard isAvailable else { return }

        // Uncomment when using paid developer account:
        /*
        session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        session?.alertMessage = "Hold near NFC tag to write"
        session?.begin()
        */
    }
}

// NFC delegate methods disabled for free developer accounts
// Uncomment when using paid developer account:
/*
extension NFCService: NFCNDEFReaderSessionDelegate {
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        for message in messages {
            for record in message.records {
                if let string = String(data: record.payload, encoding: .utf8) {
                    DispatchQueue.main.async {
                        self.scannedUserID = string
                    }
                }
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        // Handle error if needed
        print("NFC Session invalidated: \(error.localizedDescription)")
    }
}
*/
