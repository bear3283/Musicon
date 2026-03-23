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
    // 크로스 디바이스 필기 위치 재현용 — 각 이미지 인덱스별 캔버스 크기 수집
    @State private var resolvedCanvasSizes: [Int: CGSize] = [:]

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var body: some View {
        NavigationStack {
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
                                editBuffer: pinEditBuffer
                            )
                            .tag(index)
                        } else if isAnnotating {
                            AnnotatableSheetMusicPageView(
                                image: uiImage,
                                imageIndex: index,
                                pins: [],
                                isAnnotating: true,
                                drawing: $currentDrawing,
                                onCanvasSizeResolved: { size in resolvedCanvasSizes[index] = size }
                            )
                            .tag(index)
                        } else {
                            ZoomableImageView(
                                image: uiImage,
                                pins: item.pins(forImageIndex: index),
                                annotationDrawing: item.annotation(forImageIndex: index),
                                storedAnnotationCanvasSize: item.annotationCanvasSize(forImageIndex: index)
                            )
                            .tag(index)
                        }
                    }
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            .scrollDisabled(isAnnotating)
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
                    // 핀 편집 토글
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
                    // 필기 편집 토글
                    Button {
                        if isEditingPins { return }
                        if isAnnotating {
                            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
                        } else {
                            currentDrawing = annotationBuffer.drawing(forImageIndex: currentIndex)
                            if currentDrawing.strokes.isEmpty {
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
            .safeAreaInset(edge: .top, spacing: 0) {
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
// SetlistItemImageViewer 상단에 콘티 곡의 구조(순서)를 FlowLayout으로 줄바꿈해서 표시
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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowLayout(spacing: 6, lineSpacing: 6) {
                ForEach(Array(sortedSections.enumerated()), id: \.element.id) { idx, section in
                    HStack(spacing: 4) {
                        let color = sectionColor(for: section)
                        Text(section.displayLabel)
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundStyle(color)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(color.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 9))

                        if idx < sortedSections.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary.opacity(0.7))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            Divider().opacity(0.3)
        }
        .background(.ultraThinMaterial)
    }
}

// ZoomableImageView는 SheetMusicSection.swift에 정의되어 있음
