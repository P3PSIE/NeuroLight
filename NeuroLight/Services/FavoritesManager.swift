import Foundation
import Combine

class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()

    @Published var favoriteEmojis: Set<String> = []

    private let favoritesKey = "favorite_emojis"

    private init() {
        loadFavorites()
    }

    // MARK: - Load

    private func loadFavorites() {
        if let data = UserDefaults.standard.data(forKey: favoritesKey),
           let favorites = try? JSONDecoder().decode(Set<String>.self, from: data) {
            favoriteEmojis = favorites
        }
    }

    // MARK: - Save

    private func saveFavorites() {
        if let encoded = try? JSONEncoder().encode(favoriteEmojis) {
            UserDefaults.standard.set(encoded, forKey: favoritesKey)
        }
    }

    // MARK: - Actions

    func toggleFavorite(_ emoji: String) {
        if favoriteEmojis.contains(emoji) {
            favoriteEmojis.remove(emoji)
        } else {
            favoriteEmojis.insert(emoji)
        }
        saveFavorites()
    }

    func isFavorite(_ emoji: String) -> Bool {
        favoriteEmojis.contains(emoji)
    }
}
