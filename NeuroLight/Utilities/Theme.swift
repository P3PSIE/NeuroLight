//
//  Theme.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import SwiftUI

struct Theme {
    // MARK: - Colors
    struct Colors {
        static let background = Color(hex: "#1A1A1A")
        static let text = Color(hex: "#E0E0E0")
        static let textSecondary = Color(hex: "#A0A0A0")
        static let red = Color(hex: "#E74C3C")
        static let orange = Color(hex: "#F39C12")
        static let green = Color(hex: "#2ECC71")
        static let cardBackground = Color(hex: "#2A2A2A")
        static let divider = Color(hex: "#3A3A3A")
    }

    // MARK: - Fonts
    struct Fonts {
        static func title() -> Font {
            .system(size: 28, weight: .bold, design: .rounded)
        }

        static func headline() -> Font {
            .system(size: 20, weight: .semibold, design: .rounded)
        }

        static func subtitle() -> Font {
            .system(size: 18, weight: .medium, design: .rounded)
        }

        static func body() -> Font {
            .system(size: 17, weight: .regular, design: .rounded)
        }

        static func caption() -> Font {
            .system(size: 14, weight: .regular, design: .rounded)
        }

        static func button() -> Font {
            .system(size: 18, weight: .semibold, design: .rounded)
        }
    }

    // MARK: - Spacing
    struct Spacing {
        static let tiny: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let xlarge: CGFloat = 32
    }

    // MARK: - Corner Radius
    struct CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let circle: CGFloat = 1000
    }

    // MARK: - Touch Target
    struct TouchTarget {
        static let minimum: CGFloat = 44
        static let large: CGFloat = 60
        static let xlarge: CGFloat = 80
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
