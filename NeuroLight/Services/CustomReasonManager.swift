//
//  CustomReasonManager.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import Foundation
import Combine

class CustomReasonManager: ObservableObject {
    static let shared = CustomReasonManager()

    @Published var customReasons: [ReasonOption] = []

    private let userDefaults = UserDefaults.standard
    private let customReasonsKey = "customReasons"

    private init() {
        loadCustomReasons()
    }

    // MARK: - Custom Reason Management

    func addCustomReason(text: String, category: ReasonOption.ReasonCategory) {
        let newReason = ReasonOption(text: text, category: category)
        customReasons.append(newReason)
        saveCustomReasons()
    }

    func deleteCustomReason(at index: Int) {
        guard index < customReasons.count else { return }
        customReasons.remove(at: index)
        saveCustomReasons()
    }

    func updateCustomReason(at index: Int, text: String, category: ReasonOption.ReasonCategory) {
        guard index < customReasons.count else { return }
        customReasons[index] = ReasonOption(text: text, category: category)
        saveCustomReasons()
    }

    // MARK: - Persistence

    private func saveCustomReasons() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(customReasons)
            userDefaults.set(data, forKey: customReasonsKey)
        } catch {
            print("Error saving custom reasons: \(error)")
        }
    }

    private func loadCustomReasons() {
        guard let data = userDefaults.data(forKey: customReasonsKey) else {
            customReasons = []
            return
        }

        do {
            let decoder = JSONDecoder()
            customReasons = try decoder.decode([ReasonOption].self, from: data)
        } catch {
            print("Error loading custom reasons: \(error)")
            customReasons = []
        }
    }

    // MARK: - Helper Methods

    func getAllReasons(for category: ReasonOption.ReasonCategory? = nil) -> [ReasonOption] {
        let allReasons = ReasonOption.allReasons + customReasons

        if let category = category {
            return allReasons.filter { $0.category == category }
        }

        return allReasons
    }
}
