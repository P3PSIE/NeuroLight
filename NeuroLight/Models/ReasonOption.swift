import Foundation

struct ReasonOption: Identifiable, Codable {
    let id = UUID()
    let text: String
    let category: ReasonCategory

    enum ReasonCategory: String, Codable, CaseIterable {
        case sensory = "Sensory"
        case emotional = "Emotional"
        case cognitive = "Cognitive"
        case physical = "Physical"
    }

    static let allReasons: [ReasonOption] = [
        // Sensory (7)
        ReasonOption(text: "Too loud", category: .sensory),
        ReasonOption(text: "Too bright", category: .sensory),
        ReasonOption(text: "Too many people", category: .sensory),
        ReasonOption(text: "Uncomfortable textures", category: .sensory),
        ReasonOption(text: "Strong smells", category: .sensory),
        ReasonOption(text: "Overstimulated", category: .sensory),
        ReasonOption(text: "Need quiet", category: .sensory),

        // Emotional (7)
        ReasonOption(text: "Feeling anxious", category: .emotional),
        ReasonOption(text: "Feeling sad", category: .emotional),
        ReasonOption(text: "Feeling frustrated", category: .emotional),
        ReasonOption(text: "Feeling angry", category: .emotional),
        ReasonOption(text: "Feeling lonely", category: .emotional),
        ReasonOption(text: "Emotional overload", category: .emotional),
        ReasonOption(text: "Need support", category: .emotional),

        // Cognitive (7)
        ReasonOption(text: "Brain fog", category: .cognitive),
        ReasonOption(text: "Can't focus", category: .cognitive),
        ReasonOption(text: "Too many decisions", category: .cognitive),
        ReasonOption(text: "Executive dysfunction", category: .cognitive),
        ReasonOption(text: "Information overload", category: .cognitive),
        ReasonOption(text: "Mind racing", category: .cognitive),
        ReasonOption(text: "Need clear instructions", category: .cognitive),

        // Physical (6)
        ReasonOption(text: "Tired/Fatigue", category: .physical),
        ReasonOption(text: "Pain/Discomfort", category: .physical),
        ReasonOption(text: "Hunger/Thirst", category: .physical),
        ReasonOption(text: "Need movement", category: .physical),
        ReasonOption(text: "Need rest", category: .physical),
        ReasonOption(text: "Sensory seeking", category: .physical)
    ]
}
