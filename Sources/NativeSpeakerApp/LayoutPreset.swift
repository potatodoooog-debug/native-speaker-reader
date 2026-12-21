import NativeSpeakerCore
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

    var sidebar: WorkspaceColumnBounds {
        switch self {
        case .readingFocus:
            WorkspaceColumnBounds(min: 145, ideal: 170, max: 200)
        case .balanced:
            WorkspaceColumnBounds(min: 170, ideal: 210, max: 260)
        case .reviewMode:
            WorkspaceColumnBounds(min: 200, ideal: 250, max: 320)
        case .compact:
            WorkspaceColumnBounds(min: 135, ideal: 155, max: 180)
        case .custom:
            WorkspaceColumnBounds(min: 120, ideal: 180, max: 360)
        }
    }

    var reader: WorkspaceColumnBounds {
        switch self {
        case .readingFocus:
            WorkspaceColumnBounds(min: 760, ideal: 1120, max: 1800)
        case .balanced:
            WorkspaceColumnBounds(min: 520, ideal: 760, max: 1320)
        case .reviewMode:
            WorkspaceColumnBounds(min: 420, ideal: 560, max: 900)
        case .compact:
            WorkspaceColumnBounds(min: 360, ideal: 500, max: 760)
        case .custom:
            WorkspaceColumnBounds(min: 360, ideal: 760, max: 2_400)
        }
    }

    var inspector: WorkspaceColumnBounds {
        switch self {
        case .readingFocus:
            WorkspaceColumnBounds(min: 260, ideal: 310, max: 360)
        case .balanced:
            WorkspaceColumnBounds(min: 340, ideal: 430, max: 520)
        case .reviewMode:
            WorkspaceColumnBounds(min: 520, ideal: 640, max: 780)
        case .compact:
            WorkspaceColumnBounds(min: 260, ideal: 300, max: 340)
        case .custom:
            WorkspaceColumnBounds(min: 240, ideal: 420, max: 860)
        }
    }

    var constraints: WorkspaceColumnConstraints {
        WorkspaceColumnConstraints(
            sidebar: sidebar,
            reader: reader,
            inspector: inspector
        )
    }

    var proportions: WorkspaceColumnProportions {
        switch self {
        case .readingFocus:
            WorkspaceColumnProportions(sidebar: 0.12, reader: 0.68, inspector: 0.20)
        case .balanced:
            WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)
        case .reviewMode:
            WorkspaceColumnProportions(sidebar: 0.16, reader: 0.42, inspector: 0.42)
        case .compact:
            WorkspaceColumnProportions(sidebar: 0.12, reader: 0.58, inspector: 0.30)
        case .custom:
            .defaultBalanced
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
