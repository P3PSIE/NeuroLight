//
//  FlareModels.swift
//  Flare (Native iOS)
//

import Foundation
import SwiftUI

enum FlareColor: String, CaseIterable, Codable, Identifiable, Hashable {
    case red
    case orange
    case green

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .red: return "Overwhelmed"
        case .orange: return "Struggling"
        case .green: return "Stable"
        }
    }

    var subtext: String {
        switch self {
        case .red: return "Distress / Need help"
        case .orange: return "Need support"
        case .green: return "Okay / Managing"
        }
    }

    var emoji: String {
        switch self {
        case .red: return "🔴"
        case .orange: return "🟠"
        case .green: return "🟢"
        }
    }

    var tint: Color {
        switch self {
        case .red: return Color(hex: "#EF4444")
        case .orange: return Color(hex: "#F97316")
        case .green: return Color(hex: "#22C55E")
        }
    }
}

enum FlareMode: String, Codable, CaseIterable {
    case sender
    case caregiver

    var title: String {
        switch self {
        case .sender: return "Express Myself"
        case .caregiver: return "Carer & Supporter"
        }
    }
}

enum FlareSensoryTheme: String, Codable, CaseIterable, Identifiable {
    case midnight
    case softLight
    case warmDusk
    case highContrast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .midnight: return "Midnight"
        case .softLight: return "Soft Light"
        case .warmDusk: return "Warm Dusk"
        case .highContrast: return "High Contrast"
        }
    }

    var isFree: Bool { self == .midnight }

    var colorScheme: ColorScheme {
        self == .softLight ? .light : .dark
    }

    var background: Color {
        switch self {
        case .midnight: return Color(hex: "#090A0F")
        case .softLight: return Color(hex: "#F4F6F9")
        case .warmDusk: return Color(hex: "#16110D")
        case .highContrast: return Color(hex: "#000000")
        }
    }

    var card: Color {
        switch self {
        case .midnight: return Color(hex: "#121520")
        case .softLight: return Color(hex: "#FFFFFF")
        case .warmDusk: return Color(hex: "#211A14")
        case .highContrast: return Color(hex: "#0D0D0D")
        }
    }

    var border: Color {
        switch self {
        case .midnight: return Color(hex: "#1F2637")
        case .softLight: return Color(hex: "#D8E0EB")
        case .warmDusk: return Color(hex: "#3A2E23")
        case .highContrast: return Color(hex: "#FFFFFF")
        }
    }

    var textPrimary: Color {
        switch self {
        case .softLight: return Color(hex: "#0F172A")
        case .warmDusk: return Color(hex: "#FAF3EA")
        default: return Color(hex: "#F8FAFC")
        }
    }

    var textSecondary: Color {
        switch self {
        case .softLight: return Color(hex: "#475569")
        case .warmDusk: return Color(hex: "#C9B7A2")
        case .highContrast: return Color(hex: "#E5E7EB")
        case .midnight: return Color(hex: "#94A3B8")
        }
    }

    var accent: Color {
        switch self {
        case .warmDusk: return Color(hex: "#F59E0B")
        case .highContrast: return Color(hex: "#FACC15")
        default: return Color(hex: "#3B82F6")
        }
    }

    var swatch: Color { background }
}

enum FlareChimePack: String, Codable, CaseIterable, Identifiable {
    case gentle
    case warmBell
    case softPulse

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gentle: return "Gentle Sine"
        case .warmBell: return "Warm Bell"
        case .softPulse: return "Soft Pulse"
        }
    }

    var isFree: Bool { self == .gentle }
}

struct FlareProfile: Codable, Equatable {
    var userId: String
    var name: String
    var avatarEmoji: String
    var defaultMode: FlareMode
    var hasChosenMode: Bool

    static let presetAvatars = [
        "🦊", "🐻", "🐱", "🐶", "🦋", "🌿", "🌙", "⭐",
        "🐢", "🦉", "🐝", "🐬", "🧸", "🌻", "☁️", "✨"
    ]
}

struct FlareContact: Identifiable, Codable, Equatable {
    var id: String
    var targetUserId: String
    var name: String
    var role: String // "sender" | "caregiver" | "contact"
    var avatarEmoji: String
    var phone: String
    var via: String // "Cloud" | "Nearby" | "QR" | "SMS"
}

struct FlareFeeling: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var emoji: String
    var label: String
    var associatedColors: [FlareColor]
    var isCustom: Bool = false

    static let defaults: [FlareFeeling] = [
        // Red & Orange
        FlareFeeling(id: "f1", emoji: "😵‍💫", label: "Overwhelmed", associatedColors: [.red, .orange]),
        FlareFeeling(id: "f2", emoji: "😖", label: "Distressed", associatedColors: [.red]),
        FlareFeeling(id: "f3", emoji: "😣", label: "Struggling", associatedColors: [.red, .orange]),
        FlareFeeling(id: "f4", emoji: "🤯", label: "Overloaded", associatedColors: [.red, .orange]),
        FlareFeeling(id: "f5", emoji: "😩", label: "Exhausted", associatedColors: [.red, .orange]),
        FlareFeeling(id: "f6", emoji: "😫", label: "Tired", associatedColors: [.red, .orange]),
        FlareFeeling(id: "f7", emoji: "🥺", label: "Vulnerable", associatedColors: [.orange, .red]),
        FlareFeeling(id: "f8", emoji: "😢", label: "Sad", associatedColors: [.orange, .red]),
        FlareFeeling(id: "f9", emoji: "😭", label: "Crying", associatedColors: [.red]),
        FlareFeeling(id: "f10", emoji: "😰", label: "Panicked", associatedColors: [.red]),
        FlareFeeling(id: "f11", emoji: "😱", label: "Scared", associatedColors: [.red]),
        FlareFeeling(id: "f12", emoji: "🫠", label: "Melting", associatedColors: [.orange, .red]),
        FlareFeeling(id: "f13", emoji: "😶", label: "Shutting Down", associatedColors: [.orange, .red]),
        // Orange
        FlareFeeling(id: "f14", emoji: "😬", label: "Anxious", associatedColors: [.orange]),
        FlareFeeling(id: "f15", emoji: "😟", label: "Worried", associatedColors: [.orange]),
        FlareFeeling(id: "f16", emoji: "😕", label: "Confused", associatedColors: [.orange]),
        FlareFeeling(id: "f17", emoji: "😓", label: "Stressed", associatedColors: [.orange]),
        FlareFeeling(id: "f18", emoji: "😔", label: "Disappointed", associatedColors: [.orange]),
        FlareFeeling(id: "f19", emoji: "😞", label: "Down", associatedColors: [.orange]),
        FlareFeeling(id: "f20", emoji: "😮‍💨", label: "Drained", associatedColors: [.orange]),
        FlareFeeling(id: "f21", emoji: "😤", label: "Frustrated", associatedColors: [.orange]),
        // Green / Neutral
        FlareFeeling(id: "f22", emoji: "🙂", label: "Okay", associatedColors: [.green, .orange]),
        FlareFeeling(id: "f23", emoji: "😐", label: "Neutral", associatedColors: [.green, .orange]),
        FlareFeeling(id: "f24", emoji: "🤔", label: "Thinking", associatedColors: [.green, .orange]),
        FlareFeeling(id: "f25", emoji: "😌", label: "Calm", associatedColors: [.green]),
        FlareFeeling(id: "f26", emoji: "😊", label: "Content", associatedColors: [.green]),
        FlareFeeling(id: "f27", emoji: "😄", label: "Happy", associatedColors: [.green]),
        FlareFeeling(id: "f28", emoji: "🥰", label: "Supported", associatedColors: [.green]),
        FlareFeeling(id: "f29", emoji: "😇", label: "Peaceful", associatedColors: [.green]),
        FlareFeeling(id: "f30", emoji: "✨", label: "Energised", associatedColors: [.green]),
        FlareFeeling(id: "f31", emoji: "🌟", label: "Focused", associatedColors: [.green]),
        FlareFeeling(id: "f32", emoji: "💪", label: "Strong", associatedColors: [.green]),
        FlareFeeling(id: "f33", emoji: "😎", label: "Confident", associatedColors: [.green])
    ]
}

enum FlareFactorCategory: String, Codable, CaseIterable, Identifiable {
    case sensory
    case emotional
    case cognitive
    case physical

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sensory: return "Sensory"
        case .emotional: return "Emotional"
        case .cognitive: return "Cognitive"
        case .physical: return "Physical"
        }
    }

    var icon: String {
        switch self {
        case .sensory: return "🎧"
        case .emotional: return "💭"
        case .cognitive: return "🧠"
        case .physical: return "⚡"
        }
    }
}

struct FlareFactor: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var text: String
    var category: FlareFactorCategory
    var associatedColors: [FlareColor]
    var isCustom: Bool = false

    static let defaults: [FlareFactor] = [
        // Sensory distress
        FlareFactor(id: "r1", text: "Too loud", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r2", text: "Too bright", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r3", text: "Too many people", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r4", text: "Uncomfortable textures", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r5", text: "Strong smells", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r6", text: "Overstimulated", category: .sensory, associatedColors: [.orange, .red]),
        FlareFactor(id: "r7", text: "Need quiet", category: .sensory, associatedColors: [.orange, .red]),
        // Emotional distress
        FlareFactor(id: "r8", text: "Anxious", category: .emotional, associatedColors: [.orange, .red]),
        FlareFactor(id: "r9", text: "Sad", category: .emotional, associatedColors: [.orange, .red]),
        FlareFactor(id: "r10", text: "Frustrated", category: .emotional, associatedColors: [.orange, .red]),
        FlareFactor(id: "r11", text: "Lonely", category: .emotional, associatedColors: [.orange, .red]),
        FlareFactor(id: "r12", text: "Emotional overload", category: .emotional, associatedColors: [.orange, .red]),
        FlareFactor(id: "r13", text: "Need support", category: .emotional, associatedColors: [.orange, .red]),
        // Cognitive distress
        FlareFactor(id: "r14", text: "Brain fog", category: .cognitive, associatedColors: [.orange, .red]),
        FlareFactor(id: "r15", text: "Can't focus", category: .cognitive, associatedColors: [.orange, .red]),
        FlareFactor(id: "r16", text: "Too many decisions", category: .cognitive, associatedColors: [.orange, .red]),
        FlareFactor(id: "r17", text: "Executive dysfunction", category: .cognitive, associatedColors: [.orange, .red]),
        FlareFactor(id: "r18", text: "Information overload", category: .cognitive, associatedColors: [.orange, .red]),
        FlareFactor(id: "r19", text: "Mind racing", category: .cognitive, associatedColors: [.orange, .red]),
        // Physical distress
        FlareFactor(id: "r20", text: "Tired / Fatigue", category: .physical, associatedColors: [.orange, .red]),
        FlareFactor(id: "r21", text: "Pain / Discomfort", category: .physical, associatedColors: [.orange, .red]),
        FlareFactor(id: "r22", text: "Hunger / Thirst", category: .physical, associatedColors: [.orange, .red]),
        FlareFactor(id: "r23", text: "Need rest", category: .physical, associatedColors: [.orange, .red]),
        FlareFactor(id: "r24", text: "Need movement", category: .physical, associatedColors: [.orange, .red]),
        // Positive Green factors
        FlareFactor(id: "g1", text: "Quiet & peaceful space", category: .sensory, associatedColors: [.green]),
        FlareFactor(id: "g2", text: "Comfortable lighting", category: .sensory, associatedColors: [.green]),
        FlareFactor(id: "g3", text: "Feeling heard & safe", category: .emotional, associatedColors: [.green]),
        FlareFactor(id: "g4", text: "Good company", category: .emotional, associatedColors: [.green]),
        FlareFactor(id: "g5", text: "Clear mind & focus", category: .cognitive, associatedColors: [.green]),
        FlareFactor(id: "g6", text: "Well rested", category: .physical, associatedColors: [.green]),
        FlareFactor(id: "g7", text: "Hydrated & fed", category: .physical, associatedColors: [.green])
    ]
}

struct FlareHelpSuggestion: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var icon: String
    var text: String
    var associatedColors: [FlareColor]
    var isCustom: Bool = false

    static let defaults: [FlareHelpSuggestion] = [
        FlareHelpSuggestion(id: "h1", icon: "🚪", text: "I need to leave now", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h2", icon: "🫧", text: "I need space", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h3", icon: "🤫", text: "Quiet company (no talking)", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h4", icon: "❓", text: "Please don't ask questions right now", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h5", icon: "🫂", text: "A hug / physical comfort", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h6", icon: "💬", text: "Reassurance / tell me it's okay", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h7", icon: "🎧", text: "Help reducing noise / lights", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h8", icon: "💧", text: "Bring water / snack", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h9", icon: "🚗", text: "Come find me / pick me up", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h10", icon: "📱", text: "Text me instead of talking", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h11", icon: "⏸️", text: "Just give me a few minutes", associatedColors: [.orange, .red]),
        FlareHelpSuggestion(id: "h12", icon: "🧭", text: "Help me make a decision", associatedColors: [.orange, .red])
    ]
}

struct FlareReassurance: Identifiable, Codable, Equatable {
    var id: String
    var caregiverId: String?
    var caregiverName: String
    var message: String
    var timestamp: String
}

struct FlareRecipientRef: Codable, Equatable {
    var id: String
    var targetUserId: String
    var name: String
}

struct FlareRecord: Identifiable, Codable, Equatable {
    var id: String
    var userId: String
    var userName: String
    var avatarEmoji: String?
    var color: FlareColor
    var feelings: [FlareFeeling]
    var factors: [FlareFactor]
    var helpSuggestions: [FlareHelpSuggestion] = []
    var message: String?
    var timestamp: String
    var recipients: [FlareRecipientRef]
    var reassurances: [FlareReassurance]

    enum CodingKeys: String, CodingKey {
        case id, userId, userName, avatarEmoji, color, feelings, factors, helpSuggestions, message, timestamp, recipients, reassurances
    }

    init(
        id: String,
        userId: String,
        userName: String,
        avatarEmoji: String?,
        color: FlareColor,
        feelings: [FlareFeeling],
        factors: [FlareFactor],
        helpSuggestions: [FlareHelpSuggestion] = [],
        message: String?,
        timestamp: String,
        recipients: [FlareRecipientRef],
        reassurances: [FlareReassurance]
    ) {
        self.id = id
        self.userId = userId
        self.userName = userName
        self.avatarEmoji = avatarEmoji
        self.color = color
        self.feelings = feelings
        self.factors = factors
        self.helpSuggestions = helpSuggestions
        self.message = message
        self.timestamp = timestamp
        self.recipients = recipients
        self.reassurances = reassurances
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        userId = try c.decode(String.self, forKey: .userId)
        userName = try c.decode(String.self, forKey: .userName)
        avatarEmoji = try c.decodeIfPresent(String.self, forKey: .avatarEmoji)
        color = try c.decode(FlareColor.self, forKey: .color)
        feelings = try c.decodeIfPresent([FlareFeeling].self, forKey: .feelings) ?? []
        factors = try c.decodeIfPresent([FlareFactor].self, forKey: .factors) ?? []
        helpSuggestions = try c.decodeIfPresent([FlareHelpSuggestion].self, forKey: .helpSuggestions) ?? []
        message = try c.decodeIfPresent(String.self, forKey: .message)
        timestamp = try c.decode(String.self, forKey: .timestamp)
        recipients = try c.decodeIfPresent([FlareRecipientRef].self, forKey: .recipients) ?? []
        reassurances = try c.decodeIfPresent([FlareReassurance].self, forKey: .reassurances) ?? []
    }

    var parsedDate: Date {
        ISO8601DateFormatter().date(from: timestamp) ?? Date()
    }
}

struct SavedReassurancePreset: Identifiable, Codable, Equatable {
    var id: String
    var icon: String
    var text: String
    var isCustom: Bool = false

    static let defaults: [SavedReassurancePreset] = [
        SavedReassurancePreset(id: "p1", icon: "❤️", text: "I hear you. Take your time ❤️"),
        SavedReassurancePreset(id: "p2", icon: "🚗", text: "I'm on my way to you right now 🚗"),
        SavedReassurancePreset(id: "p3", icon: "🌿", text: "You are safe. Take slow deep breaths 🌿"),
        SavedReassurancePreset(id: "p4", icon: "📞", text: "Call or text me when you feel ready 📞"),
        SavedReassurancePreset(id: "p5", icon: "✨", text: "Sending you love and quiet space ✨")
    ]
}

struct FlareAppSettings: Codable, Equatable {
    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var sensoryTheme: FlareSensoryTheme = .midnight
    var chimePack: FlareChimePack = .gentle
    var apiBaseURL: String = "https://flareapp.org"
    var webhookURL: String = ""
    var telegramBotToken: String = ""
    var telegramChatId: String = ""
}
