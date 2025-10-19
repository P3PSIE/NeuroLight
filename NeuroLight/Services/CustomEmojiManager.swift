//
//  CustomEmojiManager.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import Foundation
import Combine

class CustomEmojiManager: ObservableObject {
    static let shared = CustomEmojiManager()

    @Published var customEmojis: [EmojiOption] = []

    private let userDefaults = UserDefaults.standard
    private let customEmojisKey = "customEmojis"

    private init() {
        loadCustomEmojis()
    }

    // MARK: - Custom Emoji Management

    func addCustomEmoji(emoji: String, label: String, associatedColors: [StatusColor]) {
        let newEmoji = EmojiOption(emoji: emoji, label: label, associatedColors: associatedColors)
        customEmojis.append(newEmoji)
        saveCustomEmojis()
    }

    func deleteCustomEmoji(at index: Int) {
        guard index < customEmojis.count else { return }
        customEmojis.remove(at: index)
        saveCustomEmojis()
    }

    func updateCustomEmoji(at index: Int, emoji: String, label: String, associatedColors: [StatusColor]) {
        guard index < customEmojis.count else { return }
        customEmojis[index] = EmojiOption(emoji: emoji, label: label, associatedColors: associatedColors)
        saveCustomEmojis()
    }

    // MARK: - Persistence

    private func saveCustomEmojis() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(customEmojis)
            userDefaults.set(data, forKey: customEmojisKey)
        } catch {
            print("Error saving custom emojis: \(error)")
        }
    }

    private func loadCustomEmojis() {
        guard let data = userDefaults.data(forKey: customEmojisKey) else {
            customEmojis = []
            return
        }

        do {
            let decoder = JSONDecoder()
            customEmojis = try decoder.decode([EmojiOption].self, from: data)
        } catch {
            print("Error loading custom emojis: \(error)")
            customEmojis = []
        }
    }

    // MARK: - Helper Methods

    func getAllEmojis(for color: StatusColor? = nil) -> [EmojiOption] {
        let allEmojis = EmojiOption.allEmojis + customEmojis

        if let color = color {
            return allEmojis.filter { $0.associatedColors.contains(color) }
        }

        return allEmojis
    }
}
