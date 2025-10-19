//
//  StatusColor.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import Foundation
import SwiftUI

public enum StatusColor: String, CaseIterable, Codable, Hashable {
    case green
    case orange
    case red

    public var displayName: String {
        switch self {
        case .green: return "Stable"
        case .orange: return "Struggling"
        case .red: return "Overwhelmed"
        }
    }

    public var color: Color {
        switch self {
        case .green: return Theme.Colors.green
        case .orange: return Theme.Colors.orange
        case .red: return Theme.Colors.red
        }
    }

    public var themeColor: Color {
        return color
    }

    public var emoji: String {
        switch self {
        case .green: return "🟢"
        case .orange: return "🟠"
        case .red: return "🔴"
        }
    }
}
