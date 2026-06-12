import SwiftUI

enum LayoutPreset: String, CaseIterable, Identifiable {
    case readingFocus
    case balanced
    case reviewMode
    case compact

    static let storageKey = "NativeSpeakerReader.layoutPreset"

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .readingFocus:
            "Reading Focus"
        case .balanced:
            "Balanced"
        case .reviewMode:
            "Review Mode"
        case .compact:
            "Compact"
        }
    }

    var systemImage: String {
        switch self {
        case .readingFocus:
            "text.alignleft"
        case .balanced:
            "rectangle.split.3x1"
        case .reviewMode:
            "sidebar.right"
        case .compact:
            "rectangle.compress.vertical"
        }
    }

    var sidebar: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 160, ideal: 190, max: 230)
        case .balanced:
            LayoutColumnWidth(min: 170, ideal: 210, max: 260)
        case .reviewMode:
            LayoutColumnWidth(min: 180, ideal: 230, max: 290)
        case .compact:
            LayoutColumnWidth(min: 150, ideal: 175, max: 220)
        }
    }

    var reader: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 620, ideal: 900, max: 1500)
        case .balanced:
            LayoutColumnWidth(min: 520, ideal: 760, max: 1320)
        case .reviewMode:
            LayoutColumnWidth(min: 460, ideal: 640, max: 1120)
        case .compact:
            LayoutColumnWidth(min: 420, ideal: 590, max: 980)
        }
    }

    var inspector: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 300, ideal: 360, max: 440)
        case .balanced:
            LayoutColumnWidth(min: 340, ideal: 430, max: 520)
        case .reviewMode:
            LayoutColumnWidth(min: 420, ideal: 500, max: 620)
        case .compact:
            LayoutColumnWidth(min: 300, ideal: 340, max: 400)
        }
    }
}

struct LayoutColumnWidth {
    let min: CGFloat
    let ideal: CGFloat
    let max: CGFloat
}
