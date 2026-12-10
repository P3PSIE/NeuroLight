//
//  FlareAPIService.swift
//  Flare (Native iOS) — Full Cloud Bridge to flareapp.org Cloudflare Worker
//

import Foundation

enum FlareAPIError: LocalizedError {
    case invalidURL
    case serverError(String)
    case contactLimitReached(String)
    case decodeFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL."
        case .serverError(let msg): return msg
        case .contactLimitReached(let msg): return msg
        case .decodeFailed: return "Could not read server response."
        }
    }
}

final class FlareAPIService {
    static let shared = FlareAPIService()
    private init() {}

    private var baseURL: String {
        let configured = UserDefaults.standard.data(forKey: "flare_ios_settings_v1")
            .flatMap { try? JSONDecoder().decode(FlareAppSettings.self, from: $0) }?.apiBaseURL
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let clean = configured.isEmpty ? "https://flareapp.org" : configured
        return clean.hasSuffix("/") ? String(clean.dropLast()) : clean
    }

    private func requestJSON(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> [String: Any] {
        guard let url = URL(string: "\(baseURL)\(path)") else { throw FlareAPIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 12
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 500
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]

        if status == 402 {
            throw FlareAPIError.contactLimitReached(obj["error"] as? String ?? "Free plan supports up to 3 linked contacts.")
        }
        if status < 200 || status >= 300 {
            throw FlareAPIError.serverError(obj["error"] as? String ?? "HTTP \(status)")
        }
        return obj
    }

    // MARK: - Profile & Pairing
    func syncProfile(_ profile: FlareProfile) async {
        let body: [String: Any] = [
            "userId": profile.userId,
            "name": profile.name,
            "role": profile.defaultMode.rawValue,
            "avatar": ["type": "emoji", "value": profile.avatarEmoji]
        ]
        _ = try? await requestJSON("/api/profile", method: "POST", body: body)
    }

    func createPairCode(profile: FlareProfile) async throws -> String {
        let body: [String: Any] = [
            "userId": profile.userId,
            "userName": profile.name,
            "role": profile.defaultMode.rawValue,
            "avatar": ["type": "emoji", "value": profile.avatarEmoji]
        ]
        let res = try await requestJSON("/api/pair/create", method: "POST", body: body)
        guard let code = res["code"] as? String else { throw FlareAPIError.decodeFailed }
        return code
    }

    struct PairStatusResult {
        var status: String
        var userId: String?
        var userName: String?
        var role: String?
        var avatarEmoji: String
        var targetUserId: String?
        var targetUserName: String?
        var targetRole: String?
        var targetAvatarEmoji: String
    }

    func checkPairStatus(code: String) async throws -> PairStatusResult {
        let clean = code.filter(\.isNumber)
        let res = try await requestJSON("/api/pair/status/\(clean)")
        return PairStatusResult(
            status: res["status"] as? String ?? "pending",
            userId: res["userId"] as? String,
            userName: res["userName"] as? String,
            role: res["role"] as? String,
            avatarEmoji: extractAvatarEmoji(res["avatar"]),
            targetUserId: res["targetUserId"] as? String,
            targetUserName: res["targetUserName"] as? String,
            targetRole: res["targetRole"] as? String,
            targetAvatarEmoji: extractAvatarEmoji(res["targetAvatar"])
        )
    }

    func claimPairCode(_ code: String, profile: FlareProfile) async throws -> FlareContact {
        let clean = code.filter(\.isNumber)
        let body: [String: Any] = [
            "code": clean,
            "userId": profile.userId,
            "userName": profile.name,
            "role": profile.defaultMode.rawValue,
            "avatar": ["type": "emoji", "value": profile.avatarEmoji]
        ]
        let res = try await requestJSON("/api/pair/claim", method: "POST", body: body)
        guard let targetId = res["targetUserId"] as? String else { throw FlareAPIError.decodeFailed }
        return FlareContact(
            id: targetId,
            targetUserId: targetId,
            name: res["targetUserName"] as? String ?? "Contact",
            role: res["targetRole"] as? String ?? "contact",
            avatarEmoji: extractAvatarEmoji(res["targetAvatar"]),
            phone: "",
            via: "Cloud"
        )
    }

    func getLinkedContacts(userId: String) async throws -> [FlareContact] {
        let encoded = userId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? userId
        let res = try await requestJSON("/api/contacts/linked?userId=\(encoded)")
        let rawList = res["contacts"] as? [[String: Any]] ?? []
        return rawList.compactMap { item in
            guard let uid = item["userId"] as? String else { return nil }
            return FlareContact(
                id: uid,
                targetUserId: uid,
                name: item["name"] as? String ?? "Contact",
                role: item["role"] as? String ?? "contact",
                avatarEmoji: extractAvatarEmoji(item["avatar"]),
                phone: "",
                via: "Cloud"
            )
        }
    }

    // MARK: - Flares & Reassurance Loop
    func sendFlare(_ flare: FlareRecord, integrations: [String: String]? = nil) async throws -> String {
        var body: [String: Any] = [
            "id": flare.id,
            "userId": flare.userId,
            "userName": flare.userName,
            "avatar": ["type": "emoji", "value": flare.avatarEmoji ?? "🦊"],
            "color": flare.color.rawValue,
            "emojis": flare.feelings.map { ["emoji": $0.emoji, "label": $0.label] },
            "reasons": flare.factors.map { ["text": $0.text, "category": $0.category.rawValue] },
            "helpSuggestions": flare.helpSuggestions.map { ["icon": $0.icon, "text": $0.text] },
            "message": flare.message ?? "",
            "timestamp": flare.timestamp,
            "recipients": flare.recipients.map { ["id": $0.id, "targetUserId": $0.targetUserId, "name": $0.name] },
            "reassurances": []
        ]
        if let integrations, !integrations.isEmpty {
            body["integrations"] = integrations
        }
        let res = try await requestJSON("/api/flare", method: "POST", body: body)
        return res["shareUrl"] as? String ?? "\(baseURL)/#flare=\(flare.id)"
    }

    func resendFlare(id: String) async throws {
        _ = try await requestJSON("/api/flare/\(id)/resend", method: "POST")
    }

    func resolveFlare(id: String) async {
        _ = try? await requestJSON("/api/flare/\(id)/resolve", method: "POST")
    }

    func getFlare(id: String) async throws -> FlareRecord? {
        let res = try await requestJSON("/api/flare/\(id)")
        return parseFlareRecord(res)
    }

    func getActiveFlares(userId: String) async throws -> (incoming: FlareRecord?, own: FlareRecord?) {
        let encoded = userId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? userId
        let res = try await requestJSON("/api/flares/active?userId=\(encoded)")
        let incoming = (res["flare"] as? [String: Any]).flatMap { parseFlareRecord($0) }
        let own = (res["ownFlare"] as? [String: Any]).flatMap { parseFlareRecord($0) }
        return (incoming, own)
    }

    func sendReassurance(flareId: String, caregiverId: String, caregiverName: String, message: String) async throws -> FlareReassurance {
        let body: [String: Any] = [
            "caregiverId": caregiverId,
            "caregiverName": caregiverName,
            "message": message
        ]
        let res = try await requestJSON("/api/flare/\(flareId)/reassurance", method: "POST", body: body)
        if let r = res["reassurance"] as? [String: Any] {
            return FlareReassurance(
                id: r["id"] as? String ?? UUID().uuidString,
                caregiverId: r["caregiverId"] as? String,
                caregiverName: r["caregiverName"] as? String ?? caregiverName,
                message: r["message"] as? String ?? message,
                timestamp: r["timestamp"] as? String ?? ISO8601DateFormatter().string(from: Date())
            )
        }
        return FlareReassurance(
            id: UUID().uuidString,
            caregiverId: caregiverId,
            caregiverName: caregiverName,
            message: message,
            timestamp: ISO8601DateFormatter().string(from: Date())
        )
    }

    // MARK: - Cloud Sync Backup (Flare Plus)
    func saveCloudBackup(syncKey: String, bundle: FlareStore.BackupBundle) async throws {
        let data = try JSONEncoder().encode(bundle)
        let jsonObj = try JSONSerialization.jsonObject(with: data)
        _ = try await requestJSON("/api/backup/save", method: "POST", body: [
            "syncKey": syncKey,
            "data": jsonObj
        ])
    }

    func loadCloudBackup(syncKey: String) async throws -> FlareStore.BackupBundle {
        let clean = syncKey.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let encoded = clean.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? clean
        let res = try await requestJSON("/api/backup/load/\(encoded)")
        guard let backupObj = res["backup"] else { throw FlareAPIError.decodeFailed }
        let data = try JSONSerialization.data(withJSONObject: backupObj)
        return try JSONDecoder().decode(FlareStore.BackupBundle.self, from: data)
    }

    // MARK: - Parsing Helpers
    private func extractAvatarEmoji(_ raw: Any?) -> String {
        if let dict = raw as? [String: Any], let val = dict["value"] as? String, !val.isEmpty {
            return val
        }
        if let str = raw as? String, !str.isEmpty { return str }
        return "🦊"
    }

    private func parseFlareRecord(_ dict: [String: Any]) -> FlareRecord? {
        guard let id = dict["id"] as? String,
              let colorRaw = dict["color"] as? String,
              let color = FlareColor(rawValue: colorRaw) else { return nil }

        let emojisRaw = dict["emojis"] as? [[String: Any]] ?? []
        let feelings: [FlareFeeling] = emojisRaw.enumerated().map { idx, e in
            FlareFeeling(
                id: "rf_\(idx)",
                emoji: e["emoji"] as? String ?? "✨",
                label: e["label"] as? String ?? "",
                associatedColors: [color]
            )
        }

        let reasonsRaw = dict["reasons"] as? [[String: Any]] ?? []
        let factors: [FlareFactor] = reasonsRaw.enumerated().map { idx, r in
            let catRaw = (r["category"] as? String ?? "sensory").lowercased()
            return FlareFactor(
                id: "rr_\(idx)",
                text: r["text"] as? String ?? "",
                category: FlareFactorCategory(rawValue: catRaw) ?? .sensory,
                associatedColors: [color]
            )
        }

        let helpRaw = dict["helpSuggestions"] as? [[String: Any]] ?? []
        let helpSuggestions: [FlareHelpSuggestion] = helpRaw.enumerated().compactMap { idx, h in
            let txt = (h["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !txt.isEmpty else { return nil }
            return FlareHelpSuggestion(
                id: "rh_\(idx)",
                icon: (h["icon"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "🤝",
                text: txt,
                associatedColors: [color]
            )
        }

        let recsRaw = dict["recipients"] as? [[String: Any]] ?? []
        let recipients: [FlareRecipientRef] = recsRaw.compactMap { rec in
            guard let rid = rec["id"] as? String else { return nil }
            return FlareRecipientRef(
                id: rid,
                targetUserId: rec["targetUserId"] as? String ?? rid,
                name: rec["name"] as? String ?? "Contact"
            )
        }

        let reassRaw = dict["reassurances"] as? [[String: Any]] ?? []
        let reassurances: [FlareReassurance] = reassRaw.map { r in
            FlareReassurance(
                id: r["id"] as? String ?? UUID().uuidString,
                caregiverId: r["caregiverId"] as? String,
                caregiverName: r["caregiverName"] as? String ?? "Carer",
                message: r["message"] as? String ?? "",
                timestamp: r["timestamp"] as? String ?? ""
            )
        }

        let note = (dict["message"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

        return FlareRecord(
            id: id,
            userId: dict["userId"] as? String ?? "",
            userName: dict["userName"] as? String ?? "Contact",
            avatarEmoji: extractAvatarEmoji(dict["avatar"]),
            color: color,
            feelings: feelings,
            factors: factors,
            helpSuggestions: helpSuggestions,
            message: (note?.isEmpty ?? true) ? nil : note,
            timestamp: dict["timestamp"] as? String ?? ISO8601DateFormatter().string(from: Date()),
            recipients: recipients,
            reassurances: reassurances
        )
    }

    func smsBody(for flare: FlareRecord) -> String {
        var lines: [String] = ["\(flare.color.emoji) \(flare.userName): \(flare.color.displayName)"]
        if !flare.feelings.isEmpty {
            lines.append("Feelings: " + flare.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: ", "))
        }
        if !flare.factors.isEmpty {
            lines.append("Factors: " + flare.factors.map(\.text).joined(separator: ", "))
        }
        if !flare.helpSuggestions.isEmpty {
            lines.append("What might help: " + flare.helpSuggestions.map { "\($0.icon) \($0.text)" }.joined(separator: ", "))
        }
        if let msg = flare.message, !msg.isEmpty {
            lines.append("\"\(msg)\"")
        }
        lines.append("Status & Reassurance: \(baseURL)/#flare=\(flare.id)")
        return lines.joined(separator: "\n")
    }
}
