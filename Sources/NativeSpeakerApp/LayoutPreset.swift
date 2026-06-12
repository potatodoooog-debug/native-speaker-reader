import SwiftUI

enum LayoutPreset: String, CaseIterable, Identifiable {
    case readingFocus
    case balanced
    case reviewMode
    case compact
    case custom

    static let storageKey = "NativeSpeakerReader.layoutPreset"
    static let builtInCases: [LayoutPreset] = [.readingFocus, .balanced, .reviewMode, .compact]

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
            "Split Screen"
        case .custom:
            "Custom"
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
        case .custom:
            "slider.horizontal.3"
        }
    }

    var sidebar: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 145, ideal: 170, max: 200)
        case .balanced:
            LayoutColumnWidth(min: 170, ideal: 210, max: 260)
        case .reviewMode:
            LayoutColumnWidth(min: 200, ideal: 250, max: 320)
        case .compact:
            LayoutColumnWidth(min: 135, ideal: 155, max: 180)
        case .custom:
            LayoutColumnWidth(min: 120, ideal: 180, max: 360)
        }
    }

    var reader: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 760, ideal: 1120, max: 1800)
        case .balanced:
            LayoutColumnWidth(min: 520, ideal: 760, max: 1320)
        case .reviewMode:
            LayoutColumnWidth(min: 420, ideal: 560, max: 900)
        case .compact:
            LayoutColumnWidth(min: 360, ideal: 500, max: 760)
        case .custom:
            LayoutColumnWidth(min: 360, ideal: 760, max: 2_400)
        }
    }

    var inspector: LayoutColumnWidth {
        switch self {
        case .readingFocus:
            LayoutColumnWidth(min: 260, ideal: 310, max: 360)
        case .balanced:
            LayoutColumnWidth(min: 340, ideal: 430, max: 520)
        case .reviewMode:
            LayoutColumnWidth(min: 520, ideal: 640, max: 780)
        case .compact:
            LayoutColumnWidth(min: 260, ideal: 300, max: 340)
        case .custom:
            LayoutColumnWidth(min: 240, ideal: 420, max: 860)
        }
    }

    var proportions: LayoutColumnProportions {
        switch self {
        case .readingFocus:
            LayoutColumnProportions(sidebar: 0.12, reader: 0.68, inspector: 0.20)
        case .balanced:
            LayoutColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)
        case .reviewMode:
            LayoutColumnProportions(sidebar: 0.16, reader: 0.42, inspector: 0.42)
        case .compact:
            LayoutColumnProportions(sidebar: 0.12, reader: 0.58, inspector: 0.30)
        case .custom:
            LayoutColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)
        }
    }

    var helpText: String {
        switch self {
        case .readingFocus:
            "Make the reader the dominant workspace for long-form reading."
        case .balanced:
            "Use the default everyday balance between reading and explaining."
        case .reviewMode:
            "Give the explanation and history panel more room for review."
        case .compact:
            "Keep Library and Explain narrow while Reader keeps the remaining space for split-screen work."
        case .custom:
            "Use the three-column proportions you saved from the current workspace."
        }
    }
}

struct LayoutColumnWidth {
    let min: CGFloat
    let ideal: CGFloat
    let max: CGFloat
}

struct LayoutColumnProportions: Equatable {
    let sidebar: CGFloat
    let reader: CGFloat
    let inspector: CGFloat

    func normalized() -> LayoutColumnProportions {
        let total = sidebar + reader + inspector
        guard total > 0 else {
            return LayoutPreset.balanced.proportions
        }
        return LayoutColumnProportions(
            sidebar: sidebar / total,
            reader: reader / total,
            inspector: inspector / total
        )
    }
}

enum WorkspaceMode: String, CaseIterable, Identifiable {
    case standard
    case readerFocus
    case explainFocus

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .standard:
            "Standard"
        case .readerFocus:
            "Reader Focus"
        case .explainFocus:
            "Explain Focus"
        }
    }

    var systemImage: String {
        switch self {
        case .standard:
            "rectangle.split.3x1"
        case .readerFocus:
            "text.alignleft"
        case .explainFocus:
            "sparkles"
        }
    }

    var helpText: String {
        switch self {
        case .standard:
            "Show the normal Library, Reader, and Explain workspace."
        case .readerFocus:
            "Hide Explain and keep Library plus Reader for focused reading."
        case .explainFocus:
            "Show Explain as the main workspace for review."
        }
    }
}
