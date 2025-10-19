import Foundation
import Combine

class AppSettingsManager: ObservableObject {
    static let shared = AppSettingsManager()

    @Published var hideLegend: Bool = false
    @Published var showEmojiLabelsDefault: Bool = true
    @Published var autoAdvanceScreens: Bool = false
    @Published var compactMode: Bool = false

    private let hideLegendKey = "hide_legend"
    private let showEmojiLabelsKey = "show_emoji_labels_default"
    private let autoAdvanceKey = "auto_advance_screens"
    private let compactModeKey = "compact_mode"

    private init() {
        loadSettings()
    }

    // MARK: - Load

    private func loadSettings() {
        hideLegend = UserDefaults.standard.bool(forKey: hideLegendKey)
        showEmojiLabelsDefault = UserDefaults.standard.object(forKey: showEmojiLabelsKey) as? Bool ?? true
        autoAdvanceScreens = UserDefaults.standard.bool(forKey: autoAdvanceKey)
        compactMode = UserDefaults.standard.bool(forKey: compactModeKey)
    }

    // MARK: - Save

    func saveHideLegend(_ value: Bool) {
        hideLegend = value
        UserDefaults.standard.set(value, forKey: hideLegendKey)
    }

    func saveShowEmojiLabels(_ value: Bool) {
        showEmojiLabelsDefault = value
        UserDefaults.standard.set(value, forKey: showEmojiLabelsKey)
    }

    func saveAutoAdvance(_ value: Bool) {
        autoAdvanceScreens = value
        UserDefaults.standard.set(value, forKey: autoAdvanceKey)
    }

    func saveCompactMode(_ value: Bool) {
        compactMode = value
        UserDefaults.standard.set(value, forKey: compactModeKey)
    }
}
