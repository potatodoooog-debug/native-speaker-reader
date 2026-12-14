import NativeSpeakerCore
import SwiftUI
#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

#if os(macOS)
@MainActor
func overlayRectInTopLeftCoordinates(from rectInView: NSRect, in view: NSView) -> CGRect? {
    guard !rectInView.isNull, !rectInView.isEmpty, rectInView.intersects(view.bounds) else {
        return nil
    }
    let clipped = rectInView.intersection(view.bounds)
    let topY = view.isFlipped ? clipped.minY : (view.bounds.height - clipped.maxY)
    return CGRect(x: clipped.minX, y: topY, width: clipped.width, height: clipped.height)
}
#endif

enum AppClipboard {
    static func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #elseif os(iOS)
        UIPasteboard.general.string = text
        #endif
    }
}

struct ReaderPane: View {
    @ObservedObject var viewModel: ReaderViewModel
    var onPasteText: () -> Void = {}
    var onImportFile: () -> Void = {}
    var onOpenSettings: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectionOverlayRect: CGRect?
    @State private var measuredPillSize = CGSize(width: 224, height: 38)
    @State private var pdfOutlineEntries: [PDFOutlineEntry] = []
    @State private var pdfZoomScale: CGFloat = 1.0
    @State private var pdfIsAutoScaling = true
    @State private var pdfViewportCommand: PDFViewportCommand?
    @State private var copiedSelectionFeedback = false
    @State private var copiedSelectionToken = UUID()

    var body: some View {
        Group {
            if let document = viewModel.selectedDocument {
                VStack(alignment: .leading, spacing: 0) {
                    ReaderHeader(
                        document: document,
                        viewModel: viewModel,
                        pdfOutlineEntries: pdfOutlineEntries,
                        pdfZoomScale: pdfZoomScale,
                        pdfIsAutoScaling: pdfIsAutoScaling,
                        onPDFViewportCommand: { kind in
                            pdfViewportCommand = PDFViewportCommand(kind: kind)
                        }
                    )
                    Divider()
                    documentBody(document)
                }
                .onChange(of: viewModel.selectedDocument?.id) { _, _ in
                    selectionOverlayRect = nil
                    pdfOutlineEntries = []
                    pdfViewportCommand = nil
                    pdfIsAutoScaling = true
                    pdfZoomScale = 1.0
                    copiedSelectionFeedback = false
                }
                .onChange(of: viewModel.selectedText) { _, newValue in
                    if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        selectionOverlayRect = nil
                    }
                    copiedSelectionFeedback = false
                }
                .onChange(of: viewModel.isExplaining) { _, isExplaining in
                    if isExplaining {
                        selectionOverlayRect = nil
                    }
                }
            } else {
                EmptyReaderView(
                    onLoadDemo: {
                        viewModel.loadDemoArticle()
                    },
                    onPasteText: onPasteText,
                    onImportFile: onImportFile
                )
            }
        }
    }

    @ViewBuilder
    private func documentBody(_ document: ReadingDocument) -> some View {
        let trimmedSelection = viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let showPill = !trimmedSelection.isEmpty && selectionOverlayRect != nil && !viewModel.isExplaining

        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if document.kind == .pdf, let url = viewModel.fileURL(for: document) {
                    PDFKitReadingView(
                        url: url,
                        initialPageIndex: viewModel.pdfPageIndex(for: document),
                        revealRequest: viewModel.pendingPDFPageReveal?.documentID == document.id ? viewModel.pendingPDFPageReveal : nil,
                        viewportCommand: pdfViewportCommand,
                        onPageChange: { pageIndex in
                            viewModel.updatePDFPageIndex(pageIndex, for: document)
                        },
                        onSelectionChange: { snapshot in
                            let selectionGuard = SelectionSizeGuard()
                            let guardResult = selectionGuard.result(for: snapshot.rawSelection)
                            guard !guardResult.isTooLarge else {
                                viewModel.rejectOversizedSelection(guardResult)
                                return
                            }
                            let payload = PDFSelectionPayloadBuilder().payload(
                                rawSelection: snapshot.rawSelection,
                                localContextText: snapshot.pageContextWindow,
                                documentText: document.textContent
                            )
                            let pageIndex = snapshot.pageIndex ?? viewModel.pdfPageIndex(for: document)
                            viewModel.updateSelection(
                                text: payload.selectedText,
                                context: payload.surroundingContext,
                                sourceAnchor: SourceAnchor.pdfPage(pageIndex, selectedText: payload.selectedText)
                            )
                        },
                        onOversizedSelection: { guardResult in
                            viewModel.rejectOversizedSelection(guardResult)
                        },
                        onPageCountResolved: { pageCount in
                            viewModel.updatePDFPageCount(pageCount, for: document.id)
                        },
                        onOutlineResolved: { entries in
                            pdfOutlineEntries = entries
                        },
                        onZoomStateChange: { scale, autoScales in
                            pdfZoomScale = scale
                            pdfIsAutoScaling = autoScales
                        },
                        onSelectionOverlayRectChange: { rect in
                            selectionOverlayRect = rect
                        }
                    )
                } else {
                    SelectableReadingTextView(
                        documentID: document.id,
                        text: document.textContent,
                        revealRequest: viewModel.pendingTextReveal,
                        initialScrollFraction: viewModel.textScrollFraction(for: document),
                        preferences: viewModel.readerPreferences,
                        isSelectionOverlayVisible: selectionOverlayRect != nil,
                        onSelectionChange: { selectedText, context, range in
                            viewModel.updateSelection(
                                text: selectedText,
                                context: context,
                                sourceAnchor: SourceAnchor.textRange(range, selectedText: selectedText)
                            )
                        },
                        onOversizedSelection: { guardResult in
                            viewModel.rejectOversizedSelection(guardResult)
                        },
                        onScrollChange: { fraction in
                            viewModel.updateTextScrollFraction(fraction, for: document)
                        },
                        onSelectionOverlayRectChange: { rect in
                            selectionOverlayRect = rect
                        }
                    )
                }

                if showPill, let rect = selectionOverlayRect {
                    let placement = FloatingSelectionPlacement.calculate(
                        selectionRect: rect == .null ? nil : rect,
                        containerSize: geo.size,
                        pillSize: measuredPillSize
                    )
                    FloatingSelectionPill(
                        speechService: viewModel.speechService,
                        needsSetup: viewModel.aiServiceStatus.mode == .missingKey,
                        copied: copiedSelectionFeedback,
                        onExplain: {
                            selectionOverlayRect = nil
                            if viewModel.aiServiceStatus.mode == .missingKey {
                                onOpenSettings()
                            } else {
                                viewModel.explainSelection()
                            }
                        },
                        onListen: {
                            viewModel.toggleSpeak(text: viewModel.selectedText, id: "selection")
                        },
                        onCopy: {
                            AppClipboard.copy(viewModel.selectedText)
                            let token = UUID()
                            copiedSelectionToken = token
                            copiedSelectionFeedback = true
                            Task { @MainActor in
                                try? await Task.sleep(for: .seconds(1.2))
                                if copiedSelectionToken == token {
                                    copiedSelectionFeedback = false
                                }
                            }
                        }
                    )
                    .fixedSize()
                    .background(
                        GeometryReader { pillGeo in
                            Color.clear
                                .onAppear {
                                    measuredPillSize = pillGeo.size
                                }
                                .onChange(of: pillGeo.size) { _, newSize in
                                    measuredPillSize = newSize
                                }
                        }
                    )
                    .position(placement.center)
                    .transition(pillTransition(placedAbove: placement.placedAboveSelection))
                }
            }
            .animation(
                reduceMotion ? .easeOut(duration: 0.12) : .easeOut(duration: showPill ? 0.16 : 0.11),
                value: showPill
            )
        }
    }

    private func pillTransition(placedAbove: Bool) -> AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .opacity
            .combined(with: .scale(scale: 0.95))
            .combined(with: .offset(y: placedAbove ? 4 : -4))
    }
}

private struct FloatingSelectionPill: View {
    @ObservedObject var speechService: SpeechService
    let needsSetup: Bool
    let copied: Bool
    let onExplain: () -> Void
    let onListen: () -> Void
    let onCopy: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    private var isLoadingSelection: Bool {
        speechService.loadingSpeechID == "selection"
    }

    private var isSpeakingSelection: Bool {
        speechService.isSpeaking && speechService.activeSpeechID == "selection"
    }

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onExplain) {
                HStack(spacing: 5) {
                    Image(systemName: needsSetup ? "gearshape" : "sparkles")
                        .font(.caption.weight(.semibold))
                    Text(needsSetup ? "Setup AI" : "Explain")
                        .font(.callout.weight(.semibold))
                    if !needsSetup {
                        Text("⌘↩")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.white.opacity(0.18), in: Capsule())
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Color.teal, in: Capsule())
            }
            .buttonStyle(TactileCapsuleButtonStyle())
            .help(needsSetup ? "Open Settings to configure an AI provider" : "Explain selected text (⌘↩)")

            Rectangle()
                .fill(Color.primary.opacity(0.12))
                .frame(width: 1, height: 16)
                .padding(.horizontal, 2)

            Button(action: onListen) {
                Group {
                    if isLoadingSelection {
                        ProgressView()
                            .controlSize(.mini)
                    } else {
                        Image(systemName: isSpeakingSelection ? "stop.fill" : "speaker.wave.2")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isSpeakingSelection ? Color.white : Color.primary)
                    }
                }
                .frame(width: 28, height: 28)
                .background(
                    isSpeakingSelection
                        ? AnyShapeStyle(Color.teal)
                        : AnyShapeStyle(isLoadingSelection ? Color.teal.opacity(0.14) : Color.primary.opacity(0.06)),
                    in: Circle()
                )
            }
            .buttonStyle(TactileCapsuleButtonStyle())
            .help(isLoadingSelection ? "Generating speech… (click to cancel)" : (isSpeakingSelection ? "Stop speaking" : "Listen to selection"))
            .accessibilityLabel(isLoadingSelection ? "Generating speech" : (isSpeakingSelection ? "Stop speaking" : "Listen"))

            Button(action: onCopy) {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(copied ? Color.green : Color.primary)
                    .frame(width: 28, height: 28)
                    .background(
                        copied ? Color.green.opacity(0.14) : Color.primary.opacity(0.06),
                        in: Circle()
                    )
            }
            .buttonStyle(TactileCapsuleButtonStyle())
            .help("Copy selected text")
            .accessibilityLabel(copied ? "Copied" : "Copy")
        }
        .padding(4)
        .background(pillBackground, in: Capsule())
        .overlay {
            Capsule()
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.10),
                    lineWidth: 0.5
                )
        }
        .shadow(color: Color.black.opacity(0.14), radius: 12, x: 0, y: 4)
    }

    private var pillBackground: AnyShapeStyle {
        if reduceTransparency {
            #if os(macOS)
            return AnyShapeStyle(Color(nsColor: .controlBackgroundColor))
            #else
            return AnyShapeStyle(Color(.secondarySystemBackground))
            #endif
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }
}

private struct TactileCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}

private struct EmptyReaderView: View {
    let onLoadDemo: () -> Void
    let onPasteText: () -> Void
    let onImportFile: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            ContentUnavailableView(
                "Import English Content",
                systemImage: "text.book.closed",
                description: Text("Load the sample article, paste text, or import a screenshot/PDF to start reading.")
            )

            HStack(spacing: 10) {
                Button(action: onLoadDemo) {
                    Label("Load Demo Article", systemImage: "play.circle")
                }
                .buttonStyle(.borderedProminent)

                Button(action: onPasteText) {
                    Label("Paste Text", systemImage: "doc.text")
                }
                .buttonStyle(.bordered)

                Button(action: onImportFile) {
                    Label("Import File", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

private struct ReaderHeader: View {
    let document: ReadingDocument
    @ObservedObject var viewModel: ReaderViewModel
    let pdfOutlineEntries: [PDFOutlineEntry]
    let pdfZoomScale: CGFloat
    let pdfIsAutoScaling: Bool
    let onPDFViewportCommand: (PDFViewportCommand.Kind) -> Void

    @State private var showingTypographyPopover = false
    @State private var showingPageJumpPopover = false
    @State private var showingOutlinePopover = false
    @State private var pendingDocumentRename: ReadingDocument?
    @State private var pendingDocumentDeletion: ReadingDocument?

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(document.title)
                    .font(.headline)
                    .lineLimit(1)

                Text(headerSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Spacer(minLength: 10)

            HStack(spacing: 8) {
                if viewModel.explanationFailure?.kind == .selectionTooLarge {
                    Label("Selection too large", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.12), in: Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                        .help("Select a shorter paragraph or a few sentences.")
                }

                if viewModel.isImporting {
                    ProgressView()
                        .controlSize(.small)
                }

                if document.kind == .pdf {
                    pdfHeaderControls
                } else {
                    Button {
                        showingTypographyPopover.toggle()
                    } label: {
                        Label("Typography", systemImage: "textformat.size")
                            .labelStyle(.iconOnly)
                            .font(.body)
                            .foregroundStyle(showingTypographyPopover ? Color.teal : Color.primary)
                            .frame(width: 28, height: 26)
                            .background(
                                showingTypographyPopover ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Reading typography & paper tone")
                    .accessibilityLabel("Typography settings")
                    .popover(isPresented: $showingTypographyPopover, arrowEdge: .bottom) {
                        ReaderTypographyPopover(preferences: $viewModel.readerPreferences)
                    }
                }

                Menu {
                    Button {
                        pendingDocumentRename = document
                    } label: {
                        Label("Rename...", systemImage: "pencil")
                    }

                    Divider()

                    Button(role: .destructive) {
                        pendingDocumentDeletion = document
                    } label: {
                        Label("Delete Document", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 26)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Document actions")
                .accessibilityLabel("Document actions")
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 54)
        .onChange(of: document.id) { _, _ in
            showingTypographyPopover = false
            showingPageJumpPopover = false
            showingOutlinePopover = false
        }
        .sheet(item: $pendingDocumentRename) { doc in
            RenameDocumentSheet(document: doc) { newTitle in
                viewModel.renameDocument(doc, title: newTitle)
            }
        }
        .confirmationDialog(
            "Delete this document?",
            isPresented: Binding(
                get: { pendingDocumentDeletion != nil },
                set: { if !$0 { pendingDocumentDeletion = nil } }
            ),
            presenting: pendingDocumentDeletion
        ) { doc in
            Button("Delete Document", role: .destructive) {
                viewModel.deleteDocument(doc)
            }
            Button("Cancel", role: .cancel) {}
        } message: { doc in
            Text("This removes \"\(doc.title)\" from your Library. Saved History and Favorites will remain.")
        }
    }

    private var headerSubtitle: String {
        if document.kind == .pdf {
            if let pageCount = viewModel.pdfPageCount(for: document.id), pageCount > 0 {
                return "PDF · \(pageCount) \(pageCount == 1 ? "page" : "pages")"
            }
            return "PDF · \(document.textMetrics.formattedSummary)"
        }
        return "\(document.kind.displayName) · \(document.textMetrics.formattedSummary)"
    }

    @ViewBuilder
    private var pdfHeaderControls: some View {
        let totalPages = viewModel.pdfPageCount(for: document.id)
        let currentPageNumber = viewModel.currentPDFPageIndex + 1

        Button {
            showingPageJumpPopover.toggle()
        } label: {
            Text(totalPages.map { "Page \(currentPageNumber) / \($0)" } ?? "Page \(currentPageNumber)")
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(showingPageJumpPopover ? Color.teal : Color.primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    showingPageJumpPopover ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .help("Jump to a PDF page")
        .popover(isPresented: $showingPageJumpPopover, arrowEdge: .bottom) {
            PDFPageJumpPopover(
                currentPageIndex: viewModel.currentPDFPageIndex,
                pageCount: totalPages,
                onJump: { pageIndex in
                    viewModel.jumpToPDFPage(pageIndex)
                },
                onDismiss: {
                    showingPageJumpPopover = false
                }
            )
        }

        HStack(spacing: 2) {
            Button {
                onPDFViewportCommand(.zoomOut)
            } label: {
                Image(systemName: "minus.magnifyingglass")
                    .font(.caption)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help("Zoom out")
            .accessibilityLabel("Zoom out")

            Button {
                onPDFViewportCommand(.fitWidth)
            } label: {
                Text(pdfIsAutoScaling ? "Fit" : "\(Int((pdfZoomScale * 100).rounded()))%")
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .frame(minWidth: 38, minHeight: 24)
            }
            .buttonStyle(.plain)
            .help("Fit PDF to width")

            Button {
                onPDFViewportCommand(.zoomIn)
            } label: {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help("Zoom in")
            .accessibilityLabel("Zoom in")
        }
        .padding(.horizontal, 4)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .fixedSize(horizontal: true, vertical: false)

        if !pdfOutlineEntries.isEmpty {
            Button {
                showingOutlinePopover.toggle()
            } label: {
                Image(systemName: "list.bullet.indent")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(showingOutlinePopover ? Color.teal : Color.primary)
                    .frame(width: 26, height: 24)
                    .background(
                        showingOutlinePopover ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: true, vertical: false)
            .help("Table of contents")
            .accessibilityLabel("Table of contents")
            .popover(isPresented: $showingOutlinePopover, arrowEdge: .bottom) {
                PDFOutlinePopover(
                    entries: pdfOutlineEntries,
                    currentPageIndex: viewModel.currentPDFPageIndex,
                    onSelectEntry: { entry in
                        viewModel.jumpToPDFPage(entry.pageIndex)
                        showingOutlinePopover = false
                    }
                )
            }
        }
    }
}

private struct ReaderTypographyPopover: View {
    @Binding var preferences: ReaderPreferences

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Font")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Picker("Font", selection: $preferences.fontFamily) {
                    ForEach(ReaderFontFamily.allCases) { family in
                        Text(family.title).tag(family)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Size")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    Button {
                        preferences.fontSize = ReaderPreferences.clampFontSize(preferences.fontSize - 1)
                    } label: {
                        Text("A−")
                            .font(.callout.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                    .disabled(preferences.clampedFontSize <= ReaderPreferences.minFontSize)

                    Text("\(Int(preferences.clampedFontSize)) pt")
                        .font(.callout.weight(.medium))
                        .monospacedDigit()
                        .frame(minWidth: 52)

                    Button {
                        preferences.fontSize = ReaderPreferences.clampFontSize(preferences.fontSize + 1)
                    } label: {
                        Text("A+")
                            .font(.callout.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                    .disabled(preferences.clampedFontSize >= ReaderPreferences.maxFontSize)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Spacing")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Picker("Spacing", selection: $preferences.lineSpacing) {
                    ForEach(ReaderLineSpacing.allCases) { spacing in
                        Text(spacing.title).tag(spacing)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Width")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Picker("Width", selection: $preferences.contentWidth) {
                    ForEach(ReaderContentWidth.allCases) { width in
                        Text(width.title).tag(width)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Paper")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    ForEach(ReaderPaperTone.allCases) { tone in
                        PaperToneSwatchButton(
                            tone: tone,
                            isSelected: preferences.paperTone == tone
                        ) {
                            preferences.paperTone = tone
                        }
                    }
                }
            }

            if preferences.hasCustomTypography {
                Divider()
                Button("Reset Defaults") {
                    preferences.resetTypographyDefaults()
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
        .padding(14)
        .frame(width: 268)
    }
}

private struct PaperToneSwatchButton: View {
    let tone: ReaderPaperTone
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(swatchColor)
                        .frame(height: 30)
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(
                                    isSelected ? Color.teal : Color.primary.opacity(0.15),
                                    lineWidth: isSelected ? 2 : 0.75
                                )
                        }

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.teal)
                    }
                }

                Text(tone.title)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var swatchColor: Color {
        switch tone {
        case .system:
            #if os(macOS)
            return Color(nsColor: .textBackgroundColor)
            #else
            return Color(.systemBackground)
            #endif
        case .warmPaper:
            return colorScheme == .dark
                ? Color(red: 0.137, green: 0.125, blue: 0.110)
                : Color(red: 0.980, green: 0.965, blue: 0.933)
        case .crisp:
            return colorScheme == .dark
                ? Color(red: 0.094, green: 0.094, blue: 0.102)
                : .white
        }
    }
}

private struct PDFPageJumpPopover: View {
    let currentPageIndex: Int
    let pageCount: Int?
    let onJump: (Int) -> Void
    let onDismiss: () -> Void

    @FocusState private var isFieldFocused: Bool
    @State private var pageInput: String

    init(currentPageIndex: Int, pageCount: Int?, onJump: @escaping (Int) -> Void, onDismiss: @escaping () -> Void) {
        self.currentPageIndex = currentPageIndex
        self.pageCount = pageCount
        self.onJump = onJump
        self.onDismiss = onDismiss
        _pageInput = State(initialValue: "\(currentPageIndex + 1)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Go to Page")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if let pageCount {
                    Text("of \(pageCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            HStack(spacing: 8) {
                TextField("Page", text: $pageInput)
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
                    .focused($isFieldFocused)
                    .onSubmit {
                        submitPageInput()
                    }

                Button("Go") {
                    submitPageInput()
                }
                .buttonStyle(.borderedProminent)
                .disabled(parsedPageNumber == nil)
            }

            HStack(spacing: 6) {
                Button("First") {
                    onJump(0)
                    onDismiss()
                }
                .disabled(currentPageIndex <= 0)

                Button("Prev") {
                    onJump(max(0, currentPageIndex - 1))
                }
                .disabled(currentPageIndex <= 0)

                Button("Next") {
                    onJump(currentPageIndex + 1)
                }
                .disabled(pageCount.map { currentPageIndex >= $0 - 1 } ?? false)

                if let pageCount, pageCount > 0 {
                    Button("Last") {
                        onJump(pageCount - 1)
                        onDismiss()
                    }
                    .disabled(currentPageIndex >= pageCount - 1)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(14)
        .frame(width: 240)
        .onAppear {
            isFieldFocused = true
        }
        .onChange(of: currentPageIndex) { _, newValue in
            pageInput = "\(newValue + 1)"
        }
    }

    private var parsedPageNumber: Int? {
        let trimmed = pageInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = Int(trimmed), parsed >= 1 else {
            return nil
        }
        return parsed
    }

    private func submitPageInput() {
        guard let parsed = parsedPageNumber else {
            return
        }
        let targetIndex: Int
        if let pageCount, pageCount > 0 {
            targetIndex = min(parsed - 1, pageCount - 1)
        } else {
            targetIndex = parsed - 1
        }
        onJump(targetIndex)
        onDismiss()
    }
}

private struct PDFOutlinePopover: View {
    let entries: [PDFOutlineEntry]
    let currentPageIndex: Int
    let onSelectEntry: (PDFOutlineEntry) -> Void

    private var activeEntryID: String? {
        entries.last(where: { $0.pageIndex <= currentPageIndex })?.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Contents")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(entries.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(entries) { entry in
                            let isActiveSection = entry.id == activeEntryID
                            Button {
                                onSelectEntry(entry)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(entry.title)
                                        .font(entry.depth == 0 ? .callout.weight(.medium) : .callout)
                                        .foregroundStyle(isActiveSection ? .teal : .primary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 8)

                                    Text("p. \(entry.pageIndex + 1)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                .padding(.leading, CGFloat(entry.depth * 14))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    isActiveSection ? Color.teal.opacity(0.08) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(entry.id)
                        }
                    }
                    .padding(8)
                }
                .onAppear {
                    if let activeEntryID {
                        proxy.scrollTo(activeEntryID, anchor: .center)
                    }
                }
            }
        }
        .frame(width: 320, height: 380)
    }
}
