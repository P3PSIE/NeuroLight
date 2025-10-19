import Foundation
import SwiftUI
import Combine
import MessageUI

class MessageService: NSObject, ObservableObject {
    static let shared = MessageService()

    @Published var canSendText = false

    private override init() {
        super.init()
        checkAvailability()
    }

    func checkAvailability() {
        canSendText = MFMessageComposeViewController.canSendText()
    }

    func sendInsight(_ insight: StatusInsight, to recipients: [String], completion: @escaping (Bool) -> Void) {
        guard canSendText else {
            completion(false)
            return
        }

        // This will be called from a UIViewControllerRepresentable
        // The actual sending happens in the view layer
        completion(true)
    }

    func formatMessage(_ insight: StatusInsight) -> String {
        return insight.displayText + "\n\nSent via NeuroLight"
    }
}

// UIViewControllerRepresentable for MessageUI
struct MessageComposeView: UIViewControllerRepresentable {
    @Environment(\.presentationMode) var presentationMode
    let recipients: [String]
    let messageBody: String
    let completion: (Bool) -> Void

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let vc = MFMessageComposeViewController()
        vc.recipients = recipients
        vc.body = messageBody
        vc.messageComposeDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: MFMessageComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let parent: MessageComposeView

        init(_ parent: MessageComposeView) {
            self.parent = parent
        }

        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            parent.completion(result == .sent)
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
