import CoreGraphics
import Foundation

public struct WorkspaceColumnBounds: Equatable, Sendable {
    public let min: CGFloat
    public let ideal: CGFloat
    public let max: CGFloat

    public init(min: CGFloat, ideal: CGFloat, max: CGFloat) {
        self.min = min
        self.ideal = ideal
        self.max = max
    }
}

public struct WorkspaceColumnConstraints: Equatable, Sendable {
    public let sidebar: WorkspaceColumnBounds
    public let reader: WorkspaceColumnBounds
    public let inspector: WorkspaceColumnBounds

    public init(
        sidebar: WorkspaceColumnBounds,
        reader: WorkspaceColumnBounds,
        inspector: WorkspaceColumnBounds
    ) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }
}

public struct WorkspaceColumnProportions: Equatable, Sendable {
    public let sidebar: CGFloat
    public let reader: CGFloat
    public let inspector: CGFloat

    public static let defaultBalanced = WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)

    public init(sidebar: CGFloat, reader: CGFloat, inspector: CGFloat) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }

    public init?(rawValue: String) {
        let values = rawValue
            .split(separator: ",")
            .compactMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .map { CGFloat($0) }
        guard values.count == 3, values.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            return nil
        }
        let sum = values[0] + values[1] + values[2]
        guard sum > 0 else { return nil }
        self.init(sidebar: values[0], reader: values[1], inspector: values[2])
    }

    public var rawValue: String {
        let normalized = normalized()
        return [normalized.sidebar, normalized.reader, normalized.inspector]
            .map { String(format: "%.4f", Double($0)) }
            .joined(separator: ",")
    }

    public func normalized() -> WorkspaceColumnProportions {
        let safeSidebar = max(0, sidebar)
        let safeReader = max(0, reader)
        let safeInspector = max(0, inspector)
        let total = safeSidebar + safeReader + safeInspector
        guard total > 0 else { return .defaultBalanced }
        return WorkspaceColumnProportions(
            sidebar: safeSidebar / total,
            reader: safeReader / total,
            inspector: safeInspector / total
        )
    }
}

public struct WorkspacePanelVisibility: Equatable, Sendable {
    public var isLibraryVisible: Bool
    public var isExplainVisible: Bool

    public init(isLibraryVisible: Bool = true, isExplainVisible: Bool = true) {
        self.isLibraryVisible = isLibraryVisible
        self.isExplainVisible = isExplainVisible
    }

    public var isPureReader: Bool {
        !isLibraryVisible && !isExplainVisible
    }

    public var isAllPanelsVisible: Bool {
        isLibraryVisible && isExplainVisible
    }

    public var activeDividerCount: Int {
        (isLibraryVisible ? 1 : 0) + (isExplainVisible ? 1 : 0)
    }
}

public struct WorkspaceColumnWidths: Equatable, Sendable {
    public let sidebar: CGFloat
    public let reader: CGFloat
    public let inspector: CGFloat

    public init(sidebar: CGFloat, reader: CGFloat, inspector: CGFloat) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }
}

public enum WorkspaceLayoutCalculator {
    public static let dividerWidth: CGFloat = 5
    public static let hardFloorSidebar: CGFloat = 120
    public static let hardFloorReader: CGFloat = 260
    public static let hardFloorInspector: CGFloat = 220

    public static func widths(
        totalWidth: CGFloat,
        proportions: WorkspaceColumnProportions,
        constraints: WorkspaceColumnConstraints,
        visibility: WorkspacePanelVisibility
    ) -> WorkspaceColumnWidths {
        let clampedTotal = max(0, totalWidth.rounded(.down))
        let dividerSpace = CGFloat(visibility.activeDividerCount) * dividerWidth
        let available = max(0, clampedTotal - dividerSpace)
        let norm = proportions.normalized()

        switch (visibility.isLibraryVisible, visibility.isExplainVisible) {
        case (false, false):
            return WorkspaceColumnWidths(sidebar: 0, reader: available, inspector: 0)

        case (false, true):
            let rawInspector = available * norm.inspector
            let inspector: CGFloat
            if available >= constraints.reader.min + constraints.inspector.min {
                var nextInspector = clamp(rawInspector, to: constraints.inspector.min...constraints.inspector.max).rounded()
                if available - nextInspector < constraints.reader.min {
                    nextInspector = max(constraints.inspector.min, available - constraints.reader.min).rounded(.down)
                }
                inspector = min(available, max(0, nextInspector))
            } else {
                let floorInspector = min(constraints.inspector.min, max(hardFloorInspector, (available * 0.36).rounded()))
                let floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorInspector))
                if floorInspector + floorReader <= available {
                    let maxInspector = min(constraints.inspector.max, available - floorReader)
                    inspector = clamp(rawInspector, to: floorInspector...max(floorInspector, maxInspector)).rounded()
                } else {
                    inspector = (available * 0.42).rounded()
                }
            }
            let safeInspector = min(available, max(0, inspector))
            return WorkspaceColumnWidths(sidebar: 0, reader: available - safeInspector, inspector: safeInspector)

        case (true, false):
            let rawSidebar = available * norm.sidebar
            let sidebar: CGFloat
            if available >= constraints.sidebar.min + constraints.reader.min {
                var nextSidebar = clamp(rawSidebar, to: constraints.sidebar.min...constraints.sidebar.max).rounded()
                if available - nextSidebar < constraints.reader.min {
                    nextSidebar = max(constraints.sidebar.min, available - constraints.reader.min).rounded(.down)
                }
                sidebar = min(available, max(0, nextSidebar))
            } else {
                let floorSidebar = min(constraints.sidebar.min, max(hardFloorSidebar, (available * 0.24).rounded()))
                let floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorSidebar))
                if floorSidebar + floorReader <= available {
                    let maxSidebar = min(constraints.sidebar.max, available - floorReader)
                    sidebar = clamp(rawSidebar, to: floorSidebar...max(floorSidebar, maxSidebar)).rounded()
                } else {
                    sidebar = (available * 0.25).rounded()
                }
            }
            let safeSidebar = min(available, max(0, sidebar))
            return WorkspaceColumnWidths(sidebar: safeSidebar, reader: available - safeSidebar, inspector: 0)

        case (true, true):
            if available >= constraints.sidebar.min + constraints.reader.min + constraints.inspector.min {
                var sidebar = clamp(available * norm.sidebar, to: constraints.sidebar.min...constraints.sidebar.max)
                var inspector = clamp(available * norm.inspector, to: constraints.inspector.min...constraints.inspector.max)
                var reader = available - sidebar - inspector
                if reader < constraints.reader.min {
                    let shortage = constraints.reader.min - reader
                    let inspectorReduction = min(shortage, max(0, inspector - constraints.inspector.min))
                    inspector -= inspectorReduction
                    let remainingShortage = shortage - inspectorReduction
                    let sidebarReduction = min(remainingShortage, max(0, sidebar - constraints.sidebar.min))
                    sidebar -= sidebarReduction
                }
                sidebar = sidebar.rounded()
                inspector = inspector.rounded()
                if sidebar + inspector > available {
                    inspector = max(0, available - sidebar)
                }
                reader = available - sidebar - inspector
                return WorkspaceColumnWidths(sidebar: sidebar, reader: reader, inspector: inspector)
            } else {
                let minS = min(constraints.sidebar.min, hardFloorSidebar)
                let minI = min(constraints.inspector.min, hardFloorInspector)
                let minR = min(constraints.reader.min, hardFloorReader)
                if available >= minS + minR + minI {
                    let extra = available - (minS + minR + minI)
                    var sidebar = min(constraints.sidebar.max, (minS + extra * norm.sidebar).rounded())
                    var inspector = min(constraints.inspector.max, (minI + extra * norm.inspector).rounded())
                    if sidebar + inspector > available {
                        let overflow = sidebar + inspector - available
                        let inspectorReduction = min(overflow, max(0, inspector - minI))
                        inspector -= inspectorReduction
                        sidebar = max(0, sidebar - (overflow - inspectorReduction))
                    }
                    let reader = available - sidebar - inspector
                    return WorkspaceColumnWidths(sidebar: sidebar, reader: reader, inspector: inspector)
                } else {
                    let sidebar = (available * norm.sidebar).rounded()
                    var inspector = (available * norm.inspector).rounded()
                    if sidebar + inspector > available {
                        inspector = max(0, available - sidebar)
                    }
                    let reader = max(0, available - sidebar - inspector)
                    return WorkspaceColumnWidths(sidebar: sidebar, reader: reader, inspector: inspector)
                }
            }
        }
    }

    public static func adjustedProportions(
        startWidths: WorkspaceColumnWidths,
        baseProportions: WorkspaceColumnProportions,
        sidebarDelta: CGFloat,
        inspectorDelta: CGFloat,
        totalWidth: CGFloat,
        constraints: WorkspaceColumnConstraints,
        visibility: WorkspacePanelVisibility
    ) -> WorkspaceColumnProportions {
        let clampedTotal = max(0, totalWidth.rounded(.down))
        let dividerSpace = CGFloat(visibility.activeDividerCount) * dividerWidth
        let available = max(0, clampedTotal - dividerSpace)
        let norm = baseProportions.normalized()

        guard available > 0 else {
            return norm
        }

        switch (visibility.isLibraryVisible, visibility.isExplainVisible) {
        case (false, false):
            return norm

        case (false, true):
            let bounds = effectiveInspectorBounds(available: available, constraints: constraints)
            let clampedInspector = clamp(startWidths.inspector + inspectorDelta, to: bounds).rounded()
            let hiddenSidebar = clamp(norm.sidebar, to: 0.08...0.30)
            let maxInspectorRatio = max(0.12, 1 - hiddenSidebar - 0.15)
            let inspectorRatio = clamp(clampedInspector / available, to: 0.12...maxInspectorRatio)
            let readerRatio = max(0.10, 1 - hiddenSidebar - inspectorRatio)
            return WorkspaceColumnProportions(
                sidebar: hiddenSidebar,
                reader: readerRatio,
                inspector: inspectorRatio
            ).normalized()

        case (true, false):
            let bounds = effectiveSidebarBounds(available: available, constraints: constraints)
            let clampedSidebar = clamp(startWidths.sidebar + sidebarDelta, to: bounds).rounded()
            let hiddenInspector = clamp(norm.inspector, to: 0.15...0.45)
            let maxSidebarRatio = max(0.08, 1 - hiddenInspector - 0.15)
            let sidebarRatio = clamp(clampedSidebar / available, to: 0.08...maxSidebarRatio)
            let readerRatio = max(0.10, 1 - hiddenInspector - sidebarRatio)
            return WorkspaceColumnProportions(
                sidebar: sidebarRatio,
                reader: readerRatio,
                inspector: hiddenInspector
            ).normalized()

        case (true, true):
            let minS: CGFloat
            let minR: CGFloat
            let minI: CGFloat
            if available >= constraints.sidebar.min + constraints.reader.min + constraints.inspector.min {
                minS = constraints.sidebar.min
                minR = constraints.reader.min
                minI = constraints.inspector.min
            } else {
                minS = min(constraints.sidebar.min, hardFloorSidebar)
                minR = min(constraints.reader.min, hardFloorReader)
                minI = min(constraints.inspector.min, hardFloorInspector)
            }

            guard available >= minS + minR + minI else {
                return norm
            }

            var nextSidebar = clamp(startWidths.sidebar + sidebarDelta, to: minS...constraints.sidebar.max)
            var nextInspector = clamp(startWidths.inspector + inspectorDelta, to: minI...constraints.inspector.max)
            var nextReader = available - nextSidebar - nextInspector

            if nextReader < minR {
                let shortage = minR - nextReader
                if inspectorDelta != 0 && sidebarDelta == 0 {
                    let inspectorReduction = min(shortage, max(0, nextInspector - minI))
                    nextInspector -= inspectorReduction
                    let remainingShortage = shortage - inspectorReduction
                    let sidebarReduction = min(remainingShortage, max(0, nextSidebar - minS))
                    nextSidebar -= sidebarReduction
                } else {
                    let sidebarReduction = min(shortage, max(0, nextSidebar - minS))
                    nextSidebar -= sidebarReduction
                    let remainingShortage = shortage - sidebarReduction
                    let inspectorReduction = min(remainingShortage, max(0, nextInspector - minI))
                    nextInspector -= inspectorReduction
                }
                nextReader = available - nextSidebar - nextInspector
            }

            return WorkspaceColumnProportions(
                sidebar: nextSidebar / available,
                reader: max(0, nextReader) / available,
                inspector: nextInspector / available
            ).normalized()
        }
    }

    private static func effectiveInspectorBounds(
        available: CGFloat,
        constraints: WorkspaceColumnConstraints
    ) -> ClosedRange<CGFloat> {
        if available >= constraints.reader.min + constraints.inspector.min {
            let upper = max(constraints.inspector.min, min(constraints.inspector.max, available - constraints.reader.min))
            return constraints.inspector.min...upper
        }
        let floorInspector = min(constraints.inspector.min, max(hardFloorInspector, (available * 0.36).rounded()))
        let floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorInspector))
        if floorInspector + floorReader <= available {
            let maxInspector = min(constraints.inspector.max, available - floorReader)
            return floorInspector...max(floorInspector, maxInspector)
        }
        let fallback = (available * 0.42).rounded()
        return fallback...fallback
    }

    private static func effectiveSidebarBounds(
        available: CGFloat,
        constraints: WorkspaceColumnConstraints
    ) -> ClosedRange<CGFloat> {
        if available >= constraints.sidebar.min + constraints.reader.min {
            let upper = max(constraints.sidebar.min, min(constraints.sidebar.max, available - constraints.reader.min))
            return constraints.sidebar.min...upper
        }
        let floorSidebar = min(constraints.sidebar.min, max(hardFloorSidebar, (available * 0.24).rounded()))
        let floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorSidebar))
        if floorSidebar + floorReader <= available {
            let maxSidebar = min(constraints.sidebar.max, available - floorReader)
            return floorSidebar...max(floorSidebar, maxSidebar)
        }
        let fallback = (available * 0.25).rounded()
        return fallback...fallback
    }

    private static func clamp(_ value: CGFloat, to range: ClosedRange<CGFloat>) -> CGFloat {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
