//
//  SetlistItemSheetMusicSection.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Sheet music section for setlist items
//

import SwiftUI
import SwiftData
import PencilKit

struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem

    @State private var selectedImageIndex: Int? = nil

    private func calculatedHeight(for availableWidth: CGFloat) -> CGFloat {
        let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg
        let count = item.sheetMusicImages.count
        let interSpacing: CGFloat = 12
        let totalSpacing = interSpacing * CGFloat(max(0, count - 1))
        let perImageWidth = count > 1
            ? max((availableWidth - paddingOffset * 2 - totalSpacing) / CGFloat(count), 150)
            : (availableWidth - paddingOffset * 2)

        let aspectRatio: CGFloat
        if let firstImageData = item.sheetMusicImages.first,
           let firstImage = UIImage(data: firstImageData) {
            aspectRatio = firstImage.size.height / firstImage.size.width
        } else {
            aspectRatio = 1.5
        }

        let naturalHeight = perImageWidth * aspectRatio
        return max(min(naturalHeight, 700), 200)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.headline)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

            if item.sheetMusicImages.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicEmptyFromOriginal.localized)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            } else {
                // 악보 이미지 ScrollView
                let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg

                GeometryReader { geometry in
                    let count = item.sheetMusicImages.count
                    let interSpacing: CGFloat = 12
                    let totalSpacing = interSpacing * CGFloat(max(0, count - 1))
                    let perImageWidth: CGFloat = count > 1
                        ? max((geometry.size.width - paddingOffset * 2 - totalSpacing) / CGFloat(count), 150)
                        : (geometry.size.width - paddingOffset * 2)
                    let height = calculatedHeight(for: geometry.size.width)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: interSpacing) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Button {
                                        selectedImageIndex = index
                                    } label: {
                                        // .center 정렬: scaledToFit 이미지가 중앙 배치 → renderedImageRect 좌표와 일치
                                        ZStack(alignment: .center) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFit()

                                            let containerSize = CGSize(width: perImageWidth, height: height)
                                            let imageRect = renderedImageRect(imageSize: uiImage.size, in: containerSize)

                                            // 필기 오버레이
                                            let annotationDrawing = item.annotation(forImageIndex: index)
                                            if !annotationDrawing.strokes.isEmpty {
                                                // 크로스 디바이스 정확한 위치
                                                let canvasSize = item.annotationCanvasSize(forImageIndex: index)
                                                    ?? annotationCanvasSize()
                                                let drawTimeImageRect = renderedImageRect(imageSize: uiImage.size, in: canvasSize)
                                                let annotationImage = annotationDrawing.image(
                                                    from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                                                    scale: UIScreen.main.scale
                                                )
                                                Image(uiImage: annotationImage)
                                                    .resizable()
                                                    .frame(width: imageRect.width, height: imageRect.height)
                                                    .position(x: imageRect.midX, y: imageRect.midY)
                                                    .allowsHitTesting(false)
                                            }

                                            // 핀 오버레이
                                            let pins = item.pins(forImageIndex: index)
                                            ForEach(pins) { pin in
                                                PinBadgeView(pin: pin, baseScale: 0.75)
                                                    .position(
                                                        x: imageRect.minX + pin.normalizedX * imageRect.width,
                                                        y: imageRect.minY + pin.normalizedY * imageRect.height
                                                    )
                                            }
                                        }
                                        .frame(width: perImageWidth, height: height)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(LocalizedString.sheetMusicImageA11y.localized(index + 1))
                                    .accessibilityHint(LocalizedString.sheetMusicImageZoomHint.localized)
                                }
                            }
                        }
                        .padding(.horizontal, paddingOffset)
                    }
                    .frame(height: height)
                }
                .frame(height: calculatedHeight(for: (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390))
            }
        }
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                        }
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                        }
                    }
            }
        }
    }
}

// Helper struct for sheet presentation
struct SheetMusicEditIndex: Identifiable {
    // 안정적인 id: UUID() 사용 시 item 변경 → 부모 재렌더링 → 새 UUID → sheet dismiss 버그
    var id: Int { index }
    let index: Int
}

// SetlistItem용 이미지 뷰어
struct SetlistItemImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let item: SetlistItem
    let images: [Data]
    @State var currentIndex: Int
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    // 핀 편집
    @State private var isEditingPins = false
    @State private var activePinLabel: String = ""
    @State private var activePinColorHex: String = "#808080"
    @State private var pinEditBuffer = PinEditBuffer()
    @AppStorage("sectionPinSize") private var pinSize: Double = 1.0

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

    var body: some View {
        NavigationStack {
            Group {
                if DeviceType.isIPad && isLandscape {
                    // iPad 가로: 좌(구조) + 우(악보) 2열 레이아웃
                    iPadLandscapeLayout
                } else if DeviceType.isIPad {
                    // iPad 세로: safeAreaInset 헤더
                    tabPageView
                        .safeAreaInset(edge: .top, spacing: 0) { topHeaderView }
                } else {
                    // iPhone: 악보 전체 화면, 핀 편집 시에만 상단 피커 오버레이
                    tabPageView
                        .safeAreaInset(edge: .top, spacing: 0) {
                            if isEditingPins {
                                PinTypePicker(
                                    activePinLabel: $activePinLabel,
                                    activePinColorHex: $activePinColorHex,
                                    pinSize: $pinSize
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
                // 원곡 핀 가져오기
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
                        if isAnnotating { return }
                        if !isEditingPins {
                            pinEditBuffer.pins = item.sectionPins
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : (isAnnotating ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDoneA11y.localized : LocalizedString.sheetMusicPinAddA11y.localized)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if isEditingPins { return }
                        if isAnnotating {
                            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
                        } else {
                            // 버퍼 항목 우선, 없으면 모델에서 로드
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
                            .foregroundStyle(isAnnotating ? Color.accentGold : (isEditingPins ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isAnnotating ? "필기 완료" : "필기 추가")
                }
                if isAnnotating {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showClearAnnotationAlert = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                        .accessibilityLabel("필기 삭제")
                    }
                }
            }
            .onChange(of: isEditingPins) { _, newValue in
                if !newValue {
                    item.sectionPins = pinEditBuffer.pins
                    try? modelContext.save()
                }
            }
            .onChange(of: currentIndex) { _, newIndex in
                if isAnnotating {
                    annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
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
            .alert("필기 삭제", isPresented: $showClearAnnotationAlert) {
                Button("삭제", role: .destructive) {
                    currentDrawing = PKDrawing()
                    annotationBuffer.setDrawing(PKDrawing(), forImageIndex: currentIndex)
                }
                Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            } message: {
                Text("현재 페이지의 필기를 모두 삭제합니다.")
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                DispatchQueue.main.async {
                    guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
                    isLandscape = scene.interfaceOrientation.isLandscape
                }
            }
        }
    }

    // MARK: - iPad 가로 레이아웃 (상단 헤더 + 전체 너비 악보)

    @ViewBuilder
    private var iPadLandscapeLayout: some View {
        VStack(spacing: 0) {
            // 상단: 구조 헤더 (또는 핀 편집기)
            if isEditingPins {
                PinTypePicker(
                    activePinLabel: $activePinLabel,
                    activePinColorHex: $activePinColorHex,
                    pinSize: $pinSize
                )
            } else if !isAnnotating, let sections = item.sections, !sections.isEmpty {
                SetlistItemSectionStructureHeader(sections: sections)
            }
            // 악보 (전체 너비)
            tabPageView
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSectionTypes.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex) ?? .accentGold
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
                                ?? item.annotationCanvasSize(forImageIndex: index)
                        )
                        .tag(index)
                    } else if isAnnotating {
                        AnnotatableSheetMusicPageView(
                            image: uiImage,
                            imageIndex: index,
                            pins: item.pins(forImageIndex: index),
                            isAnnotating: true,
                            drawing: $currentDrawing,
                            onCanvasSizeResolved: { size in resolvedCanvasSizes[index] = size }
                        )
                        .tag(index)
                    } else {
                        ZoomableImageView(
                            image: uiImage,
                            pins: item.pins(forImageIndex: index),
                            annotationDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                ? annotationBuffer.drawing(forImageIndex: index)
                                : item.annotation(forImageIndex: index),
                            storedAnnotationCanvasSize: resolvedCanvasSizes[index]
                                ?? item.annotationCanvasSize(forImageIndex: index)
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

    // iPad 전용 헤더 (iPad 세로에서 safeAreaInset으로 사용)
    @ViewBuilder
    private var topHeaderView: some View {
        if isEditingPins {
            PinTypePicker(
                activePinLabel: $activePinLabel,
                activePinColorHex: $activePinColorHex,
                pinSize: $pinSize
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
        // 캔버스 크기 저장 — 크로스 디바이스 필기 위치 재현용
        for (index, size) in resolvedCanvasSizes {
            item.setAnnotationCanvasSize(size, forImageIndex: index)
        }
        if isEditingPins {
            item.sectionPins = pinEditBuffer.pins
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

// MARK: - SetlistItem Section Structure Header
// SetlistItemImageViewer 상단에 콘티 곡의 구조(순서)를 표시
// - iPhone: 평탄한 FlowLayout (연속 흐름, 줄넘김)
// - iPad 가로: 두 개씩 묶어서 표시 (긴 칩은 단독 처리)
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
            return Color(hex: custom.colorHex) ?? .accentGold
        }
        return (section.type ?? .verse).color(context: modelContext)
    }

    // FlowLayout 독립 항목 배열
    private enum FlatItem: Identifiable {
        case chip(SetlistItemSection)
        case arrow(Int)
        var id: String {
            switch self {
            case .chip(let s): return "chip-\(s.id)"
            case .arrow(let i): return "arrow-\(i)"
            }
        }
    }

    private var flatItems: [FlatItem] {
        let sorted = sortedSections
        return sorted.enumerated().flatMap { idx, section -> [FlatItem] in
            idx < sorted.count - 1
                ? [.chip(section), .arrow(idx)]
                : [.chip(section)]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // iPhone / iPad 모두 FlowLayout 자동 줄넘김
            sectionFlowLayout
            Divider().opacity(0.3)
        }
        .background(.ultraThinMaterial)
    }

    // MARK: - FlowLayout 자동 줄넘김 (iPhone / iPad 공통)

    @ViewBuilder
    private var sectionFlowLayout: some View {
        let chipFont: Font = DeviceType.isIPad ? .subheadline : .footnote
        let chipPadH: CGFloat = DeviceType.isIPad ? 14 : 11
        let chipPadV: CGFloat = DeviceType.isIPad ? 7 : 6
        let arrowSize: CGFloat = DeviceType.isIPad ? 11 : 10

        FlowLayout(spacing: DeviceType.isIPad ? 6 : 4, lineSpacing: DeviceType.isIPad ? 8 : 6) {
            ForEach(flatItems) { item in
                switch item {
                case .chip(let section):
                    let color = sectionColor(for: section)
                    Text(section.displayLabel)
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
                        .padding(.vertical, chipPadV) // 칩과 높이 맞춤 → FlowLayout 수직 중앙 정렬 보정
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, DeviceType.isIPad ? 12 : 10)
    }
}

// ZoomableImageView는 Components/Shared/ZoomableImageView.swift에 정의되어 있음
