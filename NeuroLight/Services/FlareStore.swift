//
//  FlareStore.swift
//  Flare (Native iOS) — Persistent Local State, Backup Bundle & Insights Engine
//

import Foundation
import SwiftUI
import UIKit
import Combine

@MainActor
final class FlareStore: ObservableObject {
    static let shared = FlareStore()

    static let freeContactLimit = 3
    static let freeHistoryLimit = 10

    @Published var profile: FlareProfile
    @Published var settings: FlareAppSettings
    @Published var contacts: [FlareContact]
    @Published var feelings: [FlareFeeling]
    @Published var factors: [FlareFactor]
    @Published var helpSuggestions: [FlareHelpSuggestion]
    @Published var customReassurances: [SavedReassurancePreset]
    @Published var sentHistory: [FlareRecord]
    @Published var receivedHistory: [FlareRecord]
    @Published var activeSentFlare: FlareRecord?
    @Published var activeIncomingFlare: FlareRecord?
    @Published var syncKey: String

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let profile = "flare_ios_profile_v1"
        static let settings = "flare_ios_settings_v1"
        static let contacts = "flare_ios_contacts_v1"
        static let feelings = "flare_ios_feelings_v1"
        static let factors = "flare_ios_factors_v1"
        static let helpSuggestions = "flare_ios_help_suggestions_v1"
        static let customReassurances = "flare_ios_custom_reassurances_v1"
        static let sentHistory = "flare_ios_sent_history_v1"
        static let receivedHistory = "flare_ios_received_history_v1"
        static let activeSent = "flare_ios_active_sent_v1"
        static let syncKey = "flare_ios_sync_key_v1"
    }

    private init() {
        self.profile = Self.load(Keys.profile) ?? FlareProfile(
            userId: UUID().uuidString.lowercased(),
            name: UIDevice.current.name.replacingOccurrences(of: "'s iPhone", with: ""),
            avatarEmoji: "🦊",
            defaultMode: .sender,
            hasChosenMode: false
        )
        self.settings = Self.load(Keys.settings) ?? FlareAppSettings()
        self.contacts = Self.load(Keys.contacts) ?? []
        self.feelings = Self.load(Keys.feelings) ?? FlareFeeling.defaults
        self.factors = Self.load(Keys.factors) ?? FlareFactor.defaults
        self.helpSuggestions = Self.load(Keys.helpSuggestions) ?? FlareHelpSuggestion.defaults
        self.customReassurances = Self.load(Keys.customReassurances) ?? []
        self.sentHistory = Self.load(Keys.sentHistory) ?? []
        self.receivedHistory = Self.load(Keys.receivedHistory) ?? []
        self.activeSentFlare = Self.load(Keys.activeSent)
        self.activeIncomingFlare = nil
        if let existingKey = UserDefaults.standard.string(forKey: Keys.syncKey), !existingKey.isEmpty {
            self.syncKey = existingKey
        } else {
            let generated = Self.generateSyncKey()
            self.syncKey = generated
            UserDefaults.standard.set(generated, forKey: Keys.syncKey)
        }
        persistProfile()
    }

    // MARK: - Persistence Helpers
    private static func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    func persistProfile() { save(profile, forKey: Keys.profile) }
    func persistSettings() { save(settings, forKey: Keys.settings) }
    func persistContacts() { save(contacts, forKey: Keys.contacts) }
    func persistFeelings() { save(feelings, forKey: Keys.feelings) }
    func persistFactors() { save(factors, forKey: Keys.factors) }
    func persistHelpSuggestions() { save(helpSuggestions, forKey: Keys.helpSuggestions) }
    func persistCustomReassurances() { save(customReassurances, forKey: Keys.customReassurances) }
    func persistSentHistory() { save(sentHistory, forKey: Keys.sentHistory) }
    func persistReceivedHistory() { save(receivedHistory, forKey: Keys.receivedHistory) }

    func setActiveSentFlare(_ flare: FlareRecord?) {
        activeSentFlare = flare
        if let flare {
            save(flare, forKey: Keys.activeSent)
        } else {
            defaults.removeObject(forKey: Keys.activeSent)
        }
    }

    func activeTheme(isPlus: Bool) -> FlareSensoryTheme {
        isPlus ? settings.sensoryTheme : .midnight
    }

    func activeChimePack(isPlus: Bool) -> FlareChimePack {
        isPlus ? settings.chimePack : .gentle
    }

    // MARK: - Contacts CRUD
    func upsertContact(_ contact: FlareContact) {
        if let idx = contacts.firstIndex(where: { $0.targetUserId == contact.targetUserId || $0.id == contact.id }) {
            var updated = contact
            if updated.phone.isEmpty { updated.phone = contacts[idx].phone }
            contacts[idx] = updated
        } else {
            contacts.append(contact)
        }
        persistContacts()
    }

    func removeContact(id: String) {
        contacts.removeAll { $0.id == id || $0.targetUserId == id }
        persistContacts()
    }

    // MARK: - History CRUD
    func recordSentFlare(_ flare: FlareRecord) {
        sentHistory.removeAll { $0.id == flare.id }
        sentHistory.insert(flare, at: 0)
        if sentHistory.count > 500 { sentHistory = Array(sentHistory.prefix(500)) }
        persistSentHistory()
        setActiveSentFlare(flare)
    }

    func recordReceivedFlare(_ flare: FlareRecord) {
        receivedHistory.removeAll { $0.id == flare.id }
        receivedHistory.insert(flare, at: 0)
        if receivedHistory.count > 500 { receivedHistory = Array(receivedHistory.prefix(500)) }
        persistReceivedHistory()
    }

    func clearSentHistory() {
        sentHistory = []
        persistSentHistory()
    }

    func clearReceivedHistory() {
        receivedHistory = []
        persistReceivedHistory()
    }

    // MARK: - Custom Feelings, Factors & Reassurances
    func addFeeling(emoji: String, label: String, colors: [FlareColor]) {
        let cleanEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmoji.isEmpty, !cleanLabel.isEmpty else { return }
        let item = FlareFeeling(
            id: "custom_\(UUID().uuidString.prefix(8))",
            emoji: cleanEmoji,
            label: cleanLabel,
            associatedColors: colors.isEmpty ? [.orange] : colors,
            isCustom: true
        )
        feelings.insert(item, at: 0)
        persistFeelings()
    }

    func deleteFeeling(id: String) {
        feelings.removeAll { $0.id == id }
        persistFeelings()
    }

    func updateFeeling(id: String, emoji: String, label: String, colors: [FlareColor]) {
        let cleanEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmoji.isEmpty, !cleanLabel.isEmpty else { return }
        guard let idx = feelings.firstIndex(where: { $0.id == id }) else { return }
        feelings[idx].emoji = cleanEmoji
        feelings[idx].label = cleanLabel
        feelings[idx].associatedColors = colors.isEmpty ? [.orange] : colors
        persistFeelings()
    }

    func resetFeelings() {
        feelings = FlareFeeling.defaults
        persistFeelings()
    }

    func addFactor(text: String, category: FlareFactorCategory, colors: [FlareColor]) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let item = FlareFactor(
            id: "reason_\(UUID().uuidString.prefix(8))",
            text: clean,
            category: category,
            associatedColors: colors.isEmpty ? [.orange, .red] : colors,
            isCustom: true
        )
        factors.append(item)
        persistFactors()
    }

    func deleteFactor(id: String) {
        factors.removeAll { $0.id == id }
        persistFactors()
    }

    func updateFactor(id: String, text: String, category: FlareFactorCategory, colors: [FlareColor]) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        guard let idx = factors.firstIndex(where: { $0.id == id }) else { return }
        factors[idx].text = clean
        factors[idx].category = category
        factors[idx].associatedColors = colors.isEmpty ? [.orange, .red] : colors
        persistFactors()
    }

    func resetFactors() {
        factors = FlareFactor.defaults
        persistFactors()
    }

    func addHelpSuggestion(icon: String, text: String, colors: [FlareColor]) {
        let cleanIcon = icon.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return }
        let item = FlareHelpSuggestion(
            id: "help_\(UUID().uuidString.prefix(8))",
            icon: cleanIcon.isEmpty ? "🤝" : cleanIcon,
            text: cleanText,
            associatedColors: colors.isEmpty ? [.orange, .red] : colors,
            isCustom: true
        )
        helpSuggestions.append(item)
        persistHelpSuggestions()
    }

    func deleteHelpSuggestion(id: String) {
        helpSuggestions.removeAll { $0.id == id }
        persistHelpSuggestions()
    }

    func updateHelpSuggestion(id: String, icon: String, text: String, colors: [FlareColor]) {
        let cleanIcon = icon.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return }
        guard let idx = helpSuggestions.firstIndex(where: { $0.id == id }) else { return }
        helpSuggestions[idx].icon = cleanIcon.isEmpty ? "🤝" : cleanIcon
        helpSuggestions[idx].text = cleanText
        helpSuggestions[idx].associatedColors = colors.isEmpty ? [.orange, .red] : colors
        persistHelpSuggestions()
    }

    func resetHelpSuggestions() {
        helpSuggestions = FlareHelpSuggestion.defaults
        persistHelpSuggestions()
    }

    func addCustomReassurance(_ text: String, icon: String = "💙") {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let item = SavedReassurancePreset(id: "re_\(UUID().uuidString.prefix(8))", icon: icon, text: clean, isCustom: true)
        customReassurances.insert(item, at: 0)
        persistCustomReassurances()
    }

    func deleteCustomReassurance(id: String) {
        customReassurances.removeAll { $0.id == id }
        persistCustomReassurances()
    }

    var allReassurancePresets: [SavedReassurancePreset] {
        customReassurances + SavedReassurancePreset.defaults
    }

    // MARK: - Cloud / File Backup Bundle
    struct BackupBundle: Codable {
        var version: Int = 3
        var app: String = "flare-ios"
        var exportedAt: String
        var profile: FlareProfile
        var settings: FlareAppSettings
        var contacts: [FlareContact]
        var feelings: [FlareFeeling]
        var factors: [FlareFactor]
        var helpSuggestions: [FlareHelpSuggestion]?
        var customReassurances: [SavedReassurancePreset]
        var sentHistory: [FlareRecord]
        var receivedHistory: [FlareRecord]
    }

    func exportBundle() -> BackupBundle {
        BackupBundle(
            exportedAt: ISO8601DateFormatter().string(from: Date()),
            profile: profile,
            settings: settings,
            contacts: contacts,
            feelings: feelings,
            factors: factors,
            helpSuggestions: helpSuggestions,
            customReassurances: customReassurances,
            sentHistory: sentHistory,
            receivedHistory: receivedHistory
        )
    }

    func importBundle(_ b: BackupBundle) {
        profile = b.profile
        settings = b.settings
        contacts = b.contacts
        feelings = b.feelings.isEmpty ? FlareFeeling.defaults : b.feelings
        factors = b.factors.isEmpty ? FlareFactor.defaults : b.factors
        if let importedHelp = b.helpSuggestions, !importedHelp.isEmpty {
            helpSuggestions = importedHelp
        }
        customReassurances = b.customReassurances
        sentHistory = b.sentHistory
        receivedHistory = b.receivedHistory
        persistProfile()
        persistSettings()
        persistContacts()
        persistFeelings()
        persistFactors()
        persistHelpSuggestions()
        persistCustomReassurances()
        persistSentHistory()
        persistReceivedHistory()
    }

    func setSyncKey(_ key: String) {
        let clean = key.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !clean.isEmpty else { return }
        syncKey = clean
        defaults.set(clean, forKey: Keys.syncKey)
    }

    static func generateSyncKey() -> String {
        let chars = Array("23456789ABCDEFGHJKLMNPQRSTUVWXYZ")
        func seg() -> String { String((0..<4).map { _ in chars.randomElement()! }) }
        return "FLARE-\(seg())-\(seg())-\(seg())"
    }

    // MARK: - Pattern Insights & Export Text / CSV
    struct PatternInsights {
        var total: Int
        var redCount: Int
        var orangeCount: Int
        var greenCount: Int
        var topFactors: [(String, Int)]
        var topFeelings: [(String, Int)]
        var topHelpSuggestions: [(String, Int)]
        var peakTime: String
    }

    func computeInsights(for list: [FlareRecord]) -> PatternInsights {
        var r = 0, o = 0, g = 0
        var factorMap: [String: Int] = [:]
        var feelingMap: [String: Int] = [:]
        var helpMap: [String: Int] = [:]
        var buckets = ["Morning": 0, "Afternoon": 0, "Evening": 0, "Night": 0]
        let cal = Calendar.current

        for item in list {
            switch item.color {
            case .red: r += 1
            case .orange: o += 1
            case .green: g += 1
            }
            let hr = cal.component(.hour, from: item.parsedDate)
            if hr >= 6 && hr < 12 { buckets["Morning", default: 0] += 1 }
            else if hr >= 12 && hr < 17 { buckets["Afternoon", default: 0] += 1 }
            else if hr >= 17 && hr < 22 { buckets["Evening", default: 0] += 1 }
            else { buckets["Night", default: 0] += 1 }

            for fac in item.factors { factorMap[fac.text, default: 0] += 1 }
            for fl in item.feelings { feelingMap["\(fl.emoji) \(fl.label)", default: 0] += 1 }
            for hs in item.helpSuggestions { helpMap["\(hs.icon) \(hs.text)", default: 0] += 1 }
        }

        let topF = factorMap.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
        let topE = feelingMap.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
        let topH = helpMap.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
        let peak = buckets.max { $0.value < $1.value }
        let peakStr = (peak?.value ?? 0) > 0 ? (peak?.key ?? "—") : "—"

        return PatternInsights(total: list.count, redCount: r, orangeCount: o, greenCount: g, topFactors: topF, topFeelings: topE, topHelpSuggestions: topH, peakTime: peakStr)
    }

    func buildTherapistSummary(for list: [FlareRecord], direction: String) -> String {
        let ins = computeInsights(for: list)
        var lines: [String] = [
            "FLARE PATTERN & CHECK-IN REPORT",
            "Profile: \(profile.name) · Log: \(direction.uppercased()) · Generated: \(Date().formatted(date: .abbreviated, time: .shortened))",
            "--------------------------------------------------",
            "Total Check-ins: \(ins.total) | Red: \(ins.redCount) | Amber: \(ins.orangeCount) | Green: \(ins.greenCount) | Peak Time: \(ins.peakTime)",
            ""
        ]
        if !ins.topFactors.isEmpty {
            lines.append("Top Contributing Factors:")
            for (k, v) in ins.topFactors { lines.append("  • \(k) (\(v)×)") }
            lines.append("")
        }
        if !ins.topHelpSuggestions.isEmpty {
            lines.append("Most Requested Support:")
            for (k, v) in ins.topHelpSuggestions { lines.append("  • \(k) (\(v)×)") }
            lines.append("")
        }
        if !ins.topFeelings.isEmpty {
            lines.append("Most Frequent Feelings:")
            for (k, v) in ins.topFeelings { lines.append("  • \(k) (\(v)×)") }
            lines.append("")
        }
        lines.append("Recent Check-in Log:")
        for item in list.prefix(50) {
            let feelingsStr = item.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: ", ")
            let factorsStr = item.factors.map { $0.text }.joined(separator: ", ")
            let helpStr = item.helpSuggestions.map { "\($0.icon) \($0.text)" }.joined(separator: ", ")
            let note = (item.message ?? "").isEmpty ? "" : " — \"\(item.message!)\""
            lines.append("[\(item.parsedDate.formatted(date: .abbreviated, time: .shortened))] \(item.color.displayName.uppercased()) | \(feelingsStr)\(factorsStr.isEmpty ? "" : " | Factors: \(factorsStr)")\(helpStr.isEmpty ? "" : " | What Helps: \(helpStr)")\(note)")
        }
        return lines.joined(separator: "\n")
    }

    func buildCSV(for list: [FlareRecord], direction: String) -> String {
        func esc(_ s: String) -> String { "\"\(s.replacingOccurrences(of: "\"", with: "\"\""))\"" }
        var rows = ["Timestamp,Direction,State,Feelings,Contributing Factors,What Helps,Note,Reassurances"]
        for item in list {
            let feelingsStr = item.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "; ")
            let factorsStr = item.factors.map { $0.text }.joined(separator: "; ")
            let helpStr = item.helpSuggestions.map { "\($0.icon) \($0.text)" }.joined(separator: "; ")
            let reassStr = item.reassurances.map { "\($0.caregiverName): \($0.message)" }.joined(separator: " | ")
            rows.append([
                esc(item.timestamp),
                esc(direction),
                esc(item.color.displayName),
                esc(feelingsStr),
                esc(factorsStr),
                esc(helpStr),
                esc(item.message ?? ""),
                esc(reassStr)
            ].joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }
}
