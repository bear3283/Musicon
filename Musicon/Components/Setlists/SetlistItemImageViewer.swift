//
//  SetlistItemImageViewer.swift
//  Musicon
//
//  Extracted from SetlistItemSheetMusicSection.swift on 2026-03-26
//  SetlistItem용 전체화면 악보 뷰어 (핀 편집 + 필기 지원)
//

import SwiftUI
import SwiftData
import PencilKit

// MARK: - SetlistItemImageViewer

struct SetlistItemImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let item: SetlistItem
    let images: [Data]
    @State var currentIndex: Int
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    // 섹션 핀 편집
    @State private var isEditingPins = false
    @State private var activePinLabel: String = ""
    @State private var activePinColorHex: String = "#808080"
    @State private var pinEditBuffer = PinEditBuffer()
    @AppStorage("sectionPinSize") private var pinSize: Double = 1.0

    // 코드 핀 편집
    @State private var isEditingChordPins = false
    @State private var chordPinEditBuffer = ChordPinEditBuffer()
    @State private var tappedChordPin: ChordPin? = nil
    /// 코드 핀 편집 진입 시 해당 페이지에서 피커를 바로 띄우도록 요청 (소비 후 nil)
    @State private var autoOpenChordPickerPage: Int? = nil

    // 필기 편집
    @State private var isAnnotating = false
    @State private var annotationBuffer = AnnotationEditBuffer()
    @State private var currentDrawing: PKDrawing = PKDrawing()
    @State private var resolvedCanvasSizes: [Int: CGSize] = [:]
    @State private var showClearAnnotationAlert = false

    // iPad 가로 전용
    @State private var isLandscape: Bool = {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return false }
        return scene.interfaceOrientation.isLandscape
    }()
    @Query(sort: \CustomSectionType.order) private var customSectionTypes: [CustomSectionType]

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    private var structureSections: [(label: String, colorHex: String)] {
        let sections = sortedSections
        guard !sections.isEmpty else { return [] }
        return sections.map { section in
            let color = getSectionColor(for: section)
            return (label: section.displayLabel(context: modelContext), colorHex: color.hexString)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if DeviceType.isIPad && isLandscape {
                    iPadLandscapeLayout
                } else if DeviceType.isIPad {
                    tabPageView
                        .safeAreaInset(edge: .top, spacing: 0) { topHeaderView }
                } else {
                    tabPageView
                        .safeAreaInset(edge: .top, spacing: 0) {
                            if isEditingPins {
                                PinTypePicker(
                                    activePinLabel: $activePinLabel,
                                    activePinColorHex: $activePinColorHex,
                                    pinSize: $pinSize,
                                    structureSections: structureSections
                                )
                            }
                        }
                }
            }
            .navigationTitle(LocalizedString.sheetMusicViewerTitle.localized(currentIndex + 1, images.count))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        saveAndDismiss()
                    }
                }
                if let original = item.originalSong,
                   !original.sectionPins.isEmpty,
                   item.sectionPins.isEmpty,
                   !isEditingPins, !isAnnotating {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            item.sectionPinsJSON = original.sectionPinsJSON
                            try? modelContext.save()
                        } label: {
                            Image(systemName: "square.and.arrow.down")
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.sheetMusicImportPinA11y.localized)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if isAnnotating || isEditingChordPins { return }
                        if !isEditingPins {
                            pinEditBuffer.pins = item.sectionPins
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : ((isAnnotating || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDoneA11y.localized : LocalizedString.sheetMusicPinAddA11y.localized)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if isAnnotating || isEditingPins { return }
                        if !isEditingChordPins {
                            chordPinEditBuffer.pins = item.chordPins
                            // 진입 시 현재 페이지에서 코드 피커를 바로 띄움
                            autoOpenChordPickerPage = currentIndex
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingChordPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingChordPins ? "checkmark.circle.fill" : "music.quarternote.3")
                            .foregroundStyle(isEditingChordPins ? Color.accentGold : ((isAnnotating || isEditingPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingChordPins ? LocalizedString.sheetMusicChordPinDone.localized : LocalizedString.sheetMusicChordPinAdd.localized)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if isEditingPins || isEditingChordPins { return }
                        if isAnnotating {
                            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
                        } else {
                            if annotationBuffer.hasEntry(forImageIndex: currentIndex) {
                                currentDrawing = annotationBuffer.drawing(forImageIndex: currentIndex)
                            } else {
                                currentDrawing = item.annotation(forImageIndex: currentIndex)
                            }
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isAnnotating.toggle()
                        }
                    } label: {
                        Image(systemName: isAnnotating ? "pencil.circle.fill" : "pencil.circle")
                            .foregroundStyle(isAnnotating ? Color.accentGold : ((isEditingPins || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isAnnotating ? LocalizedString.sheetMusicAnnotateDone.localized : LocalizedString.sheetMusicAnnotateAdd.localized)
                }
                if isAnnotating {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showClearAnnotationAlert = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                        .accessibilityLabel(LocalizedString.sheetMusicAnnotateClearTitle.localized)
                    }
                }
            }
            .onChange(of: isEditingPins) { _, newValue in
                if !newValue {
                    item.sectionPins = pinEditBuffer.pins
                    try? modelContext.save()
                }
            }
            .onChange(of: isEditingChordPins) { _, newValue in
                if !newValue {
                    item.chordPins = chordPinEditBuffer.pins
                    try? modelContext.save()
                }
            }
            .onChange(of: currentIndex) { oldIndex, newIndex in
                if isAnnotating {
                    // 이전 페이지 인덱스에 저장 (onChange 실행 시점에 currentIndex 는 이미 newIndex 라 사용 금지)
                    annotationBuffer.setDrawing(currentDrawing, forImageIndex: oldIndex)
                    currentDrawing = annotationBuffer.drawing(forImageIndex: newIndex)
                }
                showIndicatorTemporarily()
            }
            .overlay(alignment: .bottom) {
                if showPageIndicator && !isEditingPins && !isAnnotating && images.count > 1 {
                    HStack(spacing: 8) {
                        ForEach(0..<images.count, id: \.self) { index in
                            Circle()
                                .fill(index == currentIndex ? Color.white : Color.white.opacity(0.5))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Capsule())
                    .padding(.bottom, 16)
                    .transition(.opacity)
                }
            }
            .onAppear { showIndicatorTemporarily() }
            .alert(LocalizedString.sheetMusicAnnotateClearTitle.localized, isPresented: $showClearAnnotationAlert) {
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    currentDrawing = PKDrawing()
                    annotationBuffer.setDrawing(PKDrawing(), forImageIndex: currentIndex)
                }
                Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            } message: {
                Text(LocalizedString.sheetMusicAnnotateClearMessage.localized)
            }
            .sheet(item: $tappedChordPin) { pin in
                ChordPinDiagramSheet(pin: pin)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                DispatchQueue.main.async {
                    guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
                    isLandscape = scene.interfaceOrientation.isLandscape
                }
            }
        }
    }

    // MARK: - iPad 가로 레이아웃

    @ViewBuilder
    private var iPadLandscapeLayout: some View {
        VStack(spacing: 0) {
            if isEditingPins {
                PinTypePicker(
                    activePinLabel: $activePinLabel,
                    activePinColorHex: $activePinColorHex,
                    pinSize: $pinSize,
                    structureSections: structureSections
                )
            } else if !isAnnotating, let sections = item.sections, !sections.isEmpty {
                SetlistItemSectionStructureHeader(sections: sections)
            }
            tabPageView
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSectionTypes.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex)
        }
        return (section.type ?? .verse).color(context: modelContext)
    }

    // MARK: - Layout Subviews

    @ViewBuilder
    private var tabPageView: some View {
        TabView(selection: $currentIndex) {
            ForEach(Array(images.enumerated()), id: \.offset) { index, imageData in
                if let uiImage = UIImage(data: imageData) {
                    if isEditingPins {
                        PinEditPageView(
                            image: uiImage,
                            imageIndex: index,
                            selectedLabel: activePinLabel,
                            selectedColorHex: activePinColorHex,
                            pinSize: $pinSize,
                            editBuffer: pinEditBuffer,
                            previewDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                ? annotationBuffer.drawing(forImageIndex: index)
                                : item.annotation(forImageIndex: index),
                            previewCanvasSize: resolvedCanvasSizes[index]
                                ?? item.annotationCanvasSize(forImageIndex: index),
                            previewChordPins: item.chordPins(forImageIndex: index)
                        )
                        .tag(index)
                    } else if isEditingChordPins {
                        ChordPinEditPageView(
                            image: uiImage,
                            imageIndex: index,
                            songKey: item.key,
                            editBuffer: chordPinEditBuffer,
                            previewDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                ? annotationBuffer.drawing(forImageIndex: index)
                                : item.annotation(forImageIndex: index),
                            previewCanvasSize: resolvedCanvasSizes[index]
                                ?? item.annotationCanvasSize(forImageIndex: index),
                            previewSectionPins: item.pins(forImageIndex: index),
                            pageIndex: index,
                            autoOpenPickerForPage: $autoOpenChordPickerPage
                        )
                        .tag(index)
                    } else if isAnnotating {
                        AnnotatableSheetMusicPageView(
                            image: uiImage,
                            imageIndex: index,
                            pins: item.pins(forImageIndex: index),
                            isAnnotating: true,
                            drawing: $currentDrawing,
                            chordPins: item.chordPins(forImageIndex: index),
                            onCanvasSizeResolved: { size in resolvedCanvasSizes[index] = size }
                        )
                        .tag(index)
                    } else {
                        ZoomableImageView(
                            image: uiImage,
                            pins: item.pins(forImageIndex: index),
                            chordPins: item.chordPins(forImageIndex: index),
                            annotationDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                ? annotationBuffer.drawing(forImageIndex: index)
                                : item.annotation(forImageIndex: index),
                            storedAnnotationCanvasSize: resolvedCanvasSizes[index]
                                ?? item.annotationCanvasSize(forImageIndex: index),
                            onChordPinTap: { pin in tappedChordPin = pin }
                        )
                        .tag(index)
                    }
                }
            }
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .never))
        .scrollDisabled(isAnnotating)
    }

    @ViewBuilder
    private var topHeaderView: some View {
        if isEditingPins {
            PinTypePicker(
                activePinLabel: $activePinLabel,
                activePinColorHex: $activePinColorHex,
                pinSize: $pinSize,
                structureSections: structureSections
            )
        } else if !isAnnotating, let sections = item.sections, !sections.isEmpty {
            SetlistItemSectionStructureHeader(sections: sections)
        }
    }

    private func saveAndDismiss() {
        if isAnnotating {
            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
        }
        item.saveAnnotations(from: annotationBuffer)
        for (index, size) in resolvedCanvasSizes {
            item.setAnnotationCanvasSize(size, forImageIndex: index)
        }
        if isEditingPins {
            item.sectionPins = pinEditBuffer.pins
        }
        if isEditingChordPins {
            item.chordPins = chordPinEditBuffer.pins
        }
        try? modelContext.save()
        dismiss()
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled { withAnimation { showPageIndicator = false } }
        }
    }
}

// MARK: - SetlistItemSectionStructureHeader

struct SetlistItemSectionStructureHeader: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomSectionType.order) private var customSectionTypes: [CustomSectionType]

    let sections: [SetlistItemSection]

    private var sortedSections: [SetlistItemSection] {
        sections.sorted { $0.order < $1.order }
    }

    private func sectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let name = section.customName,
           let custom = customSectionTypes.first(where: { $0.name == name }) {
            return Color(hex: custom.colorHex)
        }
        return (section.type ?? .verse).color(context: modelContext)
    }

    private enum FlatItem: Identifiable {
        case chip(SetlistItemSection, count: Int)
        case arrow(Int)
        var id: String {
            switch self {
            case .chip(let s, _): return "chip-\(s.id)"
            case .arrow(let i):   return "arrow-\(i)"
            }
        }
    }

    private var flatItems: [FlatItem] {
        let runs = sortedSections.groupedConsecutive(
            by: { $0.displayLabel },
            id: { $0.id }
        )
        return runs.enumerated().flatMap { idx, run -> [FlatItem] in
            idx < runs.count - 1
                ? [.chip(run.representative, count: run.count), .arrow(idx)]
                : [.chip(run.representative, count: run.count)]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionFlowLayout
            Divider().opacity(0.3)
        }
        .background(.ultraThinMaterial)
    }

    @ViewBuilder
    private var sectionFlowLayout: some View {
        let chipFont: Font = DeviceType.isIPad ? .subheadline : .footnote
        let chipPadH: CGFloat = DeviceType.isIPad ? 14 : 11
        let chipPadV: CGFloat = DeviceType.isIPad ? 7 : 6
        let arrowSize: CGFloat = DeviceType.isIPad ? 11 : 10

        FlowLayout(spacing: DeviceType.isIPad ? 6 : 4, lineSpacing: DeviceType.isIPad ? 8 : 6) {
            ForEach(flatItems) { item in
                switch item {
                case .chip(let section, let count):
                    let color = sectionColor(for: section)
                    Text(count > 1 ? "\(section.displayLabel) ×\(count)" : section.displayLabel)
                        .font(chipFont)
                        .fontWeight(.bold)
                        .foregroundStyle(color)
                        .padding(.horizontal, chipPadH)
                        .padding(.vertical, chipPadV)
                        .background(color.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                case .arrow:
                    Image(systemName: "chevron.right")
                        .font(.system(size: arrowSize, weight: .semibold))
                        .foregroundStyle(.secondary.opacity(0.7))
                        .padding(.vertical, chipPadV)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, DeviceType.isIPad ? 12 : 10)
    }
}
