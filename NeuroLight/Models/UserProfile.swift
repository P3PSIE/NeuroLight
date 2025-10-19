import Foundation
import SwiftUI

struct UserProfile: Codable, Identifiable {
    let id: UUID
    var username: String
    var icon: String // SF Symbol name
    var iconColor: String // Color as string (hex or preset)
    let createdDate: Date

    init(id: UUID = UUID(),
         username: String,
         icon: String = "person.circle.fill",
         iconColor: String = "blue",
         createdDate: Date = Date()) {
        self.id = id
        self.username = username
        self.icon = icon
        self.iconColor = iconColor
        self.createdDate = createdDate
    }

    // Available icon options
    static let availableIcons = [
        "person.circle.fill",
        "star.fill",
        "heart.fill",
        "leaf.fill",
        "cloud.fill",
        "sun.max.fill",
        "moon.fill",
        "sparkles",
        "flame.fill",
        "drop.fill",
        "bolt.fill",
        "snowflake",
        "pawprint.fill",
        "ladybug.fill",
        "tortoise.fill",
        "hare.fill",
        "bird.fill",
        "fish.fill",
        "tree.fill",
        "mountain.2.fill",
        "beach.umbrella.fill",
        "camera.fill",
        "music.note",
        "paintbrush.fill",
        "book.fill",
        "gamecontroller.fill",
        "headphones",
        "globe.americas.fill",
        "airplane"
    ]

    // Available color options
    static let availableColors: [(name: String, color: Color)] = [
        ("blue", .blue),
        ("purple", .purple),
        ("pink", .pink),
        ("red", .red),
        ("orange", .orange),
        ("yellow", .yellow),
        ("green", .green),
        ("teal", .teal),
        ("cyan", .cyan),
        ("indigo", .indigo),
        ("mint", .mint)
    ]

    // Get the SwiftUI Color for the stored color string
    var displayColor: Color {
        UserProfile.availableColors.first { $0.name == iconColor }?.color ?? .blue
    }
}
