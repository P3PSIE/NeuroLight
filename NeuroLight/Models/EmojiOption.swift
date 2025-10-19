import Foundation

struct EmojiOption: Identifiable, Codable {
    let id = UUID()
    let emoji: String
    let label: String // The feeling/emotion associated with the emoji
    let associatedColors: [StatusColor]

    // MARK: - Easy to Add Emoji List
    // To add a new emoji, just add a line below with: emoji, feeling label, and which colors it applies to
    // Colors: .green (Okay), .orange (Struggling), .red (Overwhelmed)

    static let allEmojis: [EmojiOption] = [

        // ============================================
        // RED & ORANGE - Overwhelmed & High Distress
        // ============================================
        EmojiOption(emoji: "😵‍💫", label: "Overwhelmed", associatedColors: [.red, .orange]),
        EmojiOption(emoji: "😖", label: "Distressed", associatedColors: [.red]),
        EmojiOption(emoji: "😣", label: "Struggling", associatedColors: [.red, .orange]),
        EmojiOption(emoji: "🤯", label: "Mind Blown", associatedColors: [.red, .orange]),
        EmojiOption(emoji: "😩", label: "Exhausted", associatedColors: [.red, .orange]),
        EmojiOption(emoji: "😫", label: "Tired", associatedColors: [.red, .orange]),
        EmojiOption(emoji: "🥺", label: "Vulnerable", associatedColors: [.orange, .red]),
        EmojiOption(emoji: "😢", label: "Sad", associatedColors: [.orange, .red]),
        EmojiOption(emoji: "😭", label: "Crying", associatedColors: [.red]),
        EmojiOption(emoji: "😰", label: "Panicked", associatedColors: [.red]),
        EmojiOption(emoji: "😱", label: "Scared", associatedColors: [.red]),

        // ============================================
        // ORANGE - Struggling & Need Support
        // ============================================
        EmojiOption(emoji: "😬", label: "Anxious", associatedColors: [.orange]),
        EmojiOption(emoji: "😟", label: "Worried", associatedColors: [.orange]),
        EmojiOption(emoji: "😕", label: "Confused", associatedColors: [.orange]),
        EmojiOption(emoji: "😓", label: "Stressed", associatedColors: [.orange]),
        EmojiOption(emoji: "🫠", label: "Melting", associatedColors: [.orange, .red]),
        EmojiOption(emoji: "😶", label: "Shutting Down", associatedColors: [.orange, .red]),
        EmojiOption(emoji: "😔", label: "Disappointed", associatedColors: [.orange]),
        EmojiOption(emoji: "😞", label: "Down", associatedColors: [.orange]),
        EmojiOption(emoji: "🙁", label: "Unhappy", associatedColors: [.orange]),
        EmojiOption(emoji: "😮‍💨", label: "Sighing", associatedColors: [.orange]),
        EmojiOption(emoji: "😤", label: "Frustrated", associatedColors: [.orange]),

        // ============================================
        // GREEN/ORANGE - Managing & Neutral
        // ============================================
        EmojiOption(emoji: "🙂", label: "Okay", associatedColors: [.green, .orange]),
        EmojiOption(emoji: "😐", label: "Neutral", associatedColors: [.green, .orange]),
        EmojiOption(emoji: "🤔", label: "Thinking", associatedColors: [.green, .orange]),
        EmojiOption(emoji: "😌", label: "Calm", associatedColors: [.green]),
        EmojiOption(emoji: "😊", label: "Content", associatedColors: [.green]),

        // ============================================
        // GREEN - Good & Positive States
        // ============================================
        EmojiOption(emoji: "😄", label: "Happy", associatedColors: [.green]),
        EmojiOption(emoji: "😁", label: "Cheerful", associatedColors: [.green]),
        EmojiOption(emoji: "☺️", label: "Pleased", associatedColors: [.green]),
        EmojiOption(emoji: "🥰", label: "Loved", associatedColors: [.green]),
        EmojiOption(emoji: "😇", label: "Peaceful", associatedColors: [.green]),
        EmojiOption(emoji: "✨", label: "Energized", associatedColors: [.green]),
        EmojiOption(emoji: "🌟", label: "Focused", associatedColors: [.green]),
        EmojiOption(emoji: "💪", label: "Strong", associatedColors: [.green]),
        EmojiOption(emoji: "🎉", label: "Excited", associatedColors: [.green]),
        EmojiOption(emoji: "😎", label: "Confident", associatedColors: [.green]),

        // ============================================
        // TO ADD MORE EMOJIS:
        // Just copy a line above and change the emoji, feeling label, and colors
        // Example:
        // EmojiOption(emoji: "😊", label: "Your Feeling", associatedColors: [.green]),
        // ============================================
    ]

    static func emojisForColor(_ color: StatusColor) -> [EmojiOption] {
        return allEmojis.filter { $0.associatedColors.contains(color) }
    }

    // Helper to get the feeling label for a specific emoji
    static func feeling(for emoji: String) -> String? {
        return allEmojis.first(where: { $0.emoji == emoji })?.label
    }
}
