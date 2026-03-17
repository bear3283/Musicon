//
//  SetlistItemSheetMusicSection.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Sheet music section for setlist items
//

import SwiftUI
import SwiftData

struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem

    @State private var selectedImageIndex: Int? = nil

    private func calculatedHeight(for availableWidth: CGFloat) -> CGFloat {
        let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg
        let actualImageWidth = availableWidth - (paddingOffset * 2)

        let aspectRatio: CGFloat
        if let firstImageData = item.sheetMusicImages.first,
           let firstImage = UIImage(data: firstImageData) {
            aspectRatio = firstImage.size.height / firstImage.size.width
        } else {
            aspectRatio = 1.5
        }

        let naturalHeight = actualImageWidth * aspectRatio
        return max(min(naturalHeight, 700), 300)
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
                    let height = calculatedHeight(for: geometry.size.width)
                    let imageWidth = geometry.size.width - paddingOffset * 2

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 16) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Button {
                                        selectedImageIndex = index
                                    } label: {
                                        ZStack(alignment: .topLeading) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFit()

                                            // 핀 오버레이
                                            let pins = item.pins(forImageIndex: index)
                                            if !pins.isEmpty {
                                                GeometryReader { imageGeo in
                                                    let imageRect = renderedImageRect(imageSize: uiImage.size, in: imageGeo.size)
                                                    ForEach(pins) { pin in
                                                        let px = imageRect.minX + pin.normalizedX * imageRect.width
                                                        let py = imageRect.minY + pin.normalizedY * imageRect.height
                                                        PinBadgeView(pin: pin, baseScale: 0.75)
                                                            .position(x: px, y: py)
                                                    }
                                                }
                                            }
                                        }
                                        .frame(width: imageWidth)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(LocalizedString.sheetMusicImageA11y.localized(index + 1))
                                    .accessibilityHint(LocalizedString.sheetMusicImageZoomHint.localized)
                                    .scrollTransition { content, phase in
                                        content
                                            .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, paddingOffset)
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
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
    @State private var isEditingPins = false
    @State private var activePinLabel: String = ""
    @State private var activePinColorHex: String = "#808080"
    @State private var editBuffer = PinEditBuffer()  // 편집 세션 동안 핀 누적 (SwiftUI 재렌더링 없음)
    @AppStorage("sectionPinSize") private var pinSize: Double = 1.0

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
                                editBuffer: editBuffer
                            )
                            .tag(index)
                        } else {
                            ZoomableImageView(
                                image: uiImage,
                                pins: item.pins(forImageIndex: index)
                            )
                            .tag(index)
                        }
                    }
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            .navigationTitle(LocalizedString.sheetMusicViewerTitle.localized(currentIndex + 1, images.count))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        if isEditingPins {
                            item.sectionPins = editBuffer.pins
                            try? modelContext.save()
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 12) {
                        // 원곡 핀 가져오기 (원곡에 핀이 있고 현재 아이템에 없을 때)
                        if let original = item.originalSong,
                           !original.sectionPins.isEmpty,
                           item.sectionPins.isEmpty {
                            Button {
                                item.sectionPinsJSON = original.sectionPinsJSON
                                try? modelContext.save()
                            } label: {
                                Image(systemName: "square.and.arrow.down")
                                    .foregroundStyle(Color.accentGold)
                            }
                            .accessibilityLabel(LocalizedString.sheetMusicImportPinA11y.localized)
                        }
                        Button {
                            if !isEditingPins {
                                // 버퍼를 toggle 이전에 로드 → PinEditPageView.init()이 올바른 핀을 읽음
                                editBuffer.pins = item.sectionPins
                            }
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                isEditingPins.toggle()
                            }
                        } label: {
                            Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                                .foregroundStyle(isEditingPins ? Color.accentGold : .secondary)
                        }
                        .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDoneA11y.localized : LocalizedString.sheetMusicPinAddA11y.localized)
                    }
                }
            }
            .onChange(of: isEditingPins) { _, newValue in
                if !newValue {
                    // 편집 모드 종료: 버퍼 → SwiftData 저장 (한 번만)
                    item.sectionPins = editBuffer.pins
                    try? modelContext.save()
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if isEditingPins {
                    PinTypePicker(
                        activePinLabel: $activePinLabel,
                        activePinColorHex: $activePinColorHex,
                        pinSize: $pinSize
                    )
                } else if let sections = item.sections, !sections.isEmpty {
                    SetlistItemSectionStructureHeader(sections: sections)
                }
            }
            .overlay(alignment: .bottom) {
                if showPageIndicator && !isEditingPins && images.count > 1 {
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
            .onChange(of: currentIndex) { _, _ in showIndicatorTemporarily() }
            .onAppear { showIndicatorTemporarily() }
        }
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
