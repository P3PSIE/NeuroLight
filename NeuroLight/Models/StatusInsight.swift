import Foundation

struct StatusInsight: Identifiable, Codable {
    let id: UUID
    let color: StatusColor
    let emojis: [String]
    let reasons: [String]
    let message: String?
    let timestamp: Date

    init(id: UUID = UUID(), color: StatusColor, emojis: [String], reasons: [String], message: String? = nil, timestamp: Date = Date()) {
        self.id = id
        self.color = color
        self.emojis = emojis
        self.reasons = reasons
        self.message = message
        self.timestamp = timestamp
    }

    var displayText: String {
        var text = "I'm \(color.rawValue)"

        if !emojis.isEmpty {
            text += " \(emojis.joined(separator: " "))"
        }

        if !reasons.isEmpty {
            text += "\n\nBecause:\n" + reasons.map { "• \($0)" }.joined(separator: "\n")
        }

        if let message = message, !message.isEmpty {
            text += "\n\nMessage:\n\(message)"
        }

        return text
    }
}
