//
//  SetlistSheetMusicView.swift
//  Musicon
//
//  Created by bear on 10/15/25.
//

import SwiftUI
import SwiftData
import PencilKit

// 악보 페이지 데이터 구조체
struct SheetMusicPageData: Identifiable {
    let id = UUID()
    let item: SetlistItem
    let order: Int
    let imageIndex: Int
    let imageData: Data
}

struct SetlistSheetMusicView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var setlist: Setlist

    @State private var currentPage = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    // 필기 편집
    @State private var isAnnotating = false
    @State private var currentDrawing: PKDrawing = PKDrawing()
    @State private var showClearAnnotationAlert = false
    // 세션 내 필기 캐시 — @Attribute(.externalStorage) 즉시 반영 문제 우회
    @State private var sessionAnnotations: [Int: PKDrawing] = [:]
    // 세션 내 캔버스 크기 캐시 — PKToolPicker 등장으로 줄어든 실제 draw-time 크기 보존
    @State private var sessionAnnotationCanvasSizes: [Int: CGSize] = [:]

    // 섹션 핀 편집
    @State private var isEditingPins = false
    @State private var activePinLabel: String = ""
    @State private var activePinColorHex: String = "#808080"
    @State private var pinEditBuffer = PinEditBuffer()
    @AppStorage("sectionPinSize") private var pinSize: Double = 1.0

    // 코드 핀 편집
    @State private var isEditingChordPins = false
    @State private var chordPinEditBuffer = ChordPinEditBuffer()
    // 구조 칩 크기 배율 (0.5=최소 ~ 2.0=최대, 기본 1.0)
    @AppStorage("sheetMusicChipScale") private var chipScale: Double = 1.0
    // 칩 크기 슬라이더 팝오버 표시 여부
    @State private var showChipScaleSlider = false

    // 현재 페이지 아이템 (iPhone safeAreaInset용)
    private var currentItem: SetlistItem? {
        guard currentPage < allSheetMusicData.count else { return nil }
        return allSheetMusicData[currentPage].item
    }

    // 현재 페이지의 정렬된 섹션 (iPhone safeAreaInset용)
    private var currentSortedSections: [SetlistItemSection] {
        guard currentPage < allSheetMusicData.count else { return [] }
        return (allSheetMusicData[currentPage].item.sections ?? []).sorted { $0.order < $1.order }
    }

    // 현재 페이지 곡 순서 (iPhone safeAreaInset용)
    private var currentSongOrder: Int {
        guard currentPage < allSheetMusicData.count else { return 0 }
        return allSheetMusicData[currentPage].order
    }

    // 현재 페이지의 핀 편집용 구조 섹션
    private var currentStructureSections: [(label: String, colorHex: String)] {
        currentSortedSections.map { section in
            let color = (section.type ?? .verse).color
            return (label: section.displayLabel, colorHex: color.hexString)
        }
    }

    // iPad 세로 safeAreaInset 헤더에서 사용하는 chip 크기 helpers (SheetMusicPageView와 동일)
    private var chipFont: Font { .system(size: 18 * chipScale) }
    private var chipPadH: CGFloat { 16 * chipScale }
    private var chipPadV: CGFloat { 9 * chipScale }
    private var chipSpacing: CGFloat { 9 * chipScale }
    private var chipLineSpacing: CGFloat { 10 * chipScale }

    // iPad 방향 추적 (iPad 세로 헤더를 SetlistSheetMusicView 레벨 safeAreaInset으로 올리기 위함)
    @State private var isIPadLandscape: Bool = {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return false }
        return scene.interfaceOrientation.isLandscape
    }()

    // 모든 악보 이미지를 순서대로 수집
    var allSheetMusicData: [SheetMusicPageData] {
        let sortedItems = (setlist.items ?? []).sorted { $0.order < $1.order }
        var result: [SheetMusicPageData] = []
        for (songIndex, item) in sortedItems.enumerated() {
            let displayOrder = songIndex + 1
            for (index, imageData) in item.sheetMusicImages.enumerated() {
                result.append(SheetMusicPageData(
                    item: item,
                    order: displayOrder,
                    imageIndex: index,
                    imageData: imageData
                ))
            }
        }
        return result
    }

    var body: some View {
        Group {
            if allSheetMusicData.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.songSheetMusicEmpty.localized, systemImage: "music.note.list")
                } description: {
                    Text(LocalizedString.songSheetMusicEmpty.localized)
                }
            } else {
                TabView(selection: $currentPage) {
                    ForEach(0..<allSheetMusicData.count, id: \.self) { index in
                        let data = allSheetMusicData[index]
                        if isAnnotating && index == currentPage,
                           let uiImage = UIImage(data: data.imageData) {
                            // 필기 편집 모드 — 핀도 참조용으로 표시
                            let capturedItem = data.item
                            let capturedImageIndex = data.imageIndex
                            let capturedPageIndex = index   // 전체 페이지 기준 절대 인덱스 (세션 캐시 키)
                            AnnotatableSheetMusicPageView(
                                image: uiImage,
                                imageIndex: data.imageIndex,
                                pins: data.item.sectionPins.filter { $0.imageIndex == data.imageIndex },
                                isAnnotating: true,
                                drawing: $currentDrawing,
                                onCanvasSizeResolved: { size in
                                    capturedItem.setAnnotationCanvasSize(size, forImageIndex: capturedImageIndex)
                                    sessionAnnotationCanvasSizes[capturedPageIndex] = size
                                }
                            )
                            .tag(index)
                            .ignoresSafeArea()
                        } else if isEditingPins,
                                  let uiImage = UIImage(data: data.imageData) {
                            // 핀 편집 모드
                            PinEditPageView(
                                image: uiImage,
                                imageIndex: data.imageIndex,
                                selectedLabel: activePinLabel,
                                selectedColorHex: activePinColorHex,
                                pinSize: $pinSize,
                                editBuffer: pinEditBuffer,
                                previewDrawing: {
                                    // 세션 캐시는 pageIndex(=index)로 조회 — imageIndex 충돌 방지
                                    if let s = sessionAnnotations[index], !s.strokes.isEmpty {
                                        return s
                                    }
                                    return data.item.annotation(forImageIndex: data.imageIndex)
                                }(),
                                previewCanvasSize: sessionAnnotationCanvasSizes[index]
                                    ?? data.item.annotationCanvasSize(forImageIndex: data.imageIndex)
                            )
                            .tag(index)
                            .ignoresSafeArea()
                        } else if isEditingChordPins,
                                  let uiImage = UIImage(data: data.imageData) {
                            // 코드 핀 편집 모드
                            ChordPinEditPageView(
                                image: uiImage,
                                imageIndex: data.imageIndex,
                                songKey: data.item.key,
                                editBuffer: chordPinEditBuffer,
                                previewDrawing: {
                                    if let s = sessionAnnotations[index], !s.strokes.isEmpty {
                                        return s
                                    }
                                    return data.item.annotation(forImageIndex: data.imageIndex)
                                }(),
                                previewCanvasSize: sessionAnnotationCanvasSizes[index]
                                    ?? data.item.annotationCanvasSize(forImageIndex: data.imageIndex)
                            )
                            .tag(index)
                            .ignoresSafeArea()
                        } else {
                            SheetMusicPageView(
                                item: data.item,
                                songOrder: data.order,
                                imageIndex: data.imageIndex,
                                totalImagesInSong: data.item.sheetMusicImages.count,
                                imageData: data.imageData,
                                currentPage: index + 1,
                                totalPages: allSheetMusicData.count,
                                isDarkMode: false,
                                // 세션 캐시는 pageIndex(=index)로 조회 — imageIndex 충돌 방지
                                sessionAnnotation: sessionAnnotations[index],
                                sessionCanvasSize: sessionAnnotationCanvasSizes[index]
                            )
                            .tag(index)
                        }
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea(edges: .bottom)
                .scrollDisabled(isAnnotating || isEditingPins || isEditingChordPins)
                // 핀 편집 시 PinTypePicker 상단 고정
                // iPad 세로 헤더도 여기서 처리 (TabView(.page) 외부에서 safeArea 기준 배치)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if isEditingPins {
                        PinTypePicker(
                            activePinLabel: $activePinLabel,
                            activePinColorHex: $activePinColorHex,
                            pinSize: $pinSize,
                            structureSections: currentStructureSections
                        )
                    } else if !DeviceType.isIPad, let item = currentItem {
                        // iPhone: 제목 + 조표/BPM + 구조 칩
                        let sections = currentSortedSections
                        let songOrder = currentSongOrder
                        VStack(spacing: 0) {
                            HStack(spacing: 8) {
                                Text("\(songOrder). \(item.title)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                if let key = item.key {
                                    Text(key)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.blue.opacity(0.5))
                                        .clipShape(Capsule())
                                }
                                if let tempo = item.tempo {
                                    Text("\(tempo) BPM")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.green.opacity(0.5))
                                        .clipShape(Capsule())
                                }
                                if let ts = item.timeSignature {
                                    Text(ts)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.orange.opacity(0.5))
                                        .clipShape(Capsule())
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.55))
                            if !sections.isEmpty {
                                FlowLayout(spacing: 6, lineSpacing: 4) {
                                    ForEach(Array(sections.enumerated()), id: \.element.id) { idx, section in
                                        Text(section.displayLabel)
                                            .font(.footnote)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background((section.type ?? .verse).color)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))

                                        if idx < sections.count - 1 {
                                            Image(systemName: "arrow.right")
                                                .font(.caption2)
                                                .foregroundStyle(.white.opacity(0.6))
                                                .padding(.vertical, 5)
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.ultraThinMaterial)
                            }
                        }
                    } else if DeviceType.isIPad && !isIPadLandscape && !isAnnotating && !isEditingPins,
                              let item = currentItem {
                        // iPad 세로: 헤더를 TabView 외부 safeAreaInset에서 처리 (네비게이션 바 아래 정확히 배치)
                        let sections = currentSortedSections
                        let songOrder = currentSongOrder
                        VStack(spacing: 0) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(songOrder). \(item.title)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                let hasInfo = item.key != nil || item.tempo != nil || item.timeSignature != nil
                                if hasInfo {
                                    HStack(spacing: 8) {
                                        if let key = item.key {
                                            Text(key)
                                                .font(.body)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .background(Color.blue.opacity(0.5))
                                                .clipShape(Capsule())
                                        }
                                        if let tempo = item.tempo {
                                            Text("\(tempo) BPM")
                                                .font(.body)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .background(Color.green.opacity(0.5))
                                                .clipShape(Capsule())
                                        }
                                        if let ts = item.timeSignature {
                                            Text(ts)
                                                .font(.body)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .background(Color.orange.opacity(0.5))
                                                .clipShape(Capsule())
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.55))
                            if !sections.isEmpty {
                                FlowLayout(spacing: chipSpacing, lineSpacing: chipLineSpacing) {
                                    ForEach(Array(sections.enumerated()), id: \.element.id) { idx, section in
                                        Text(section.displayLabel)
                                            .font(chipFont)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, chipPadH)
                                            .padding(.vertical, chipPadV)
                                            .background((section.type ?? .verse).color)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))

                                        if idx < sections.count - 1 {
                                            Image(systemName: "arrow.right")
                                                .font(.caption)
                                                .foregroundStyle(.white.opacity(0.6))
                                                .padding(.vertical, chipPadV)
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.ultraThinMaterial)
                            }
                        }
                    }
                }
                .onChange(of: currentPage) { _, _ in
                    showIndicatorTemporarily()
                }
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = true
                    showIndicatorTemporarily()
                }
                .onDisappear {
                    UIApplication.shared.isIdleTimerDisabled = false
                }
                .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                    DispatchQueue.main.async {
                        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
                        isIPadLandscape = scene.interfaceOrientation.isLandscape
                    }
                }
                .overlay(alignment: .bottom) {
                    if showPageIndicator && !isAnnotating && !isEditingPins && !isEditingChordPins {
                        performanceHUD
                    }
                }
            }
        }
        .navigationTitle(LocalizedString.setlistSheetMusicView.localized)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(removing: .sidebarToggle)
        .toolbar {
            // 좌측: 핀 편집 + 필기 편집
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 12) {
                    // 섹션 핀 편집 토글
                    Button {
                        if isAnnotating || isEditingChordPins { return }
                        togglePinEditing()
                    } label: {
                        Image(systemName: isEditingPins ? "pin.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : ((isAnnotating || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDone.localized : LocalizedString.sheetMusicPinAdd.localized)

                    // 코드 핀 편집 토글
                    Button {
                        if isAnnotating || isEditingPins { return }
                        toggleChordPinEditing()
                    } label: {
                        Image(systemName: isEditingChordPins ? "checkmark.circle.fill" : "music.quarternote.3")
                            .foregroundStyle(isEditingChordPins ? Color.accentGold : ((isAnnotating || isEditingPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingChordPins ? "코드 핀 편집 완료" : "코드 핀 추가")

                    // 필기 편집 토글
                    Button {
                        if isEditingPins || isEditingChordPins { return }
                        toggleAnnotating()
                    } label: {
                        Image(systemName: isAnnotating ? "pencil.circle.fill" : "pencil.circle")
                            .foregroundStyle(isAnnotating ? Color.accentGold : ((isEditingPins || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isAnnotating ? "필기 완료" : "필기 추가")

                    // 필기 전체 삭제 (필기 모드일 때만 표시)
                    if isAnnotating {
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

            // 우측: 구조 크기 슬라이더(iPad 전용) + 공연 종료(완료)
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    if DeviceType.isIPad && !isEditingPins && !isAnnotating {
                        Button {
                            showChipScaleSlider.toggle()
                        } label: {
                            Image(systemName: "textformat.size")
                                .foregroundStyle(showChipScaleSlider ? Color.accentGold : .secondary)
                        }
                        .popover(isPresented: $showChipScaleSlider) {
                            HStack(spacing: 10) {
                                Image(systemName: "textformat.size.smaller")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Slider(value: $chipScale, in: 0.5...2.0)
                                    .frame(width: 180)
                                    .tint(Color.accentGold)
                                Image(systemName: "textformat.size.larger")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .presentationCompactAdaptation(.popover)
                        }
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .alert("필기 삭제", isPresented: $showClearAnnotationAlert) {
            Button("삭제", role: .destructive) {
                currentDrawing = PKDrawing()
                // 세션 캐시도 pageIndex 기준으로 삭제
                sessionAnnotations[currentPage] = PKDrawing()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        } message: {
            Text("현재 페이지의 필기를 모두 삭제합니다.")
        }
    }

    // MARK: - Performance HUD

    private var performanceHUD: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation {
                    if currentPage > 0 { currentPage -= 1 }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == 0)
            .opacity(currentPage == 0 ? 0.3 : 1.0)

            Text("\(currentPage + 1) / \(allSheetMusicData.count)")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())

            Button {
                withAnimation {
                    if currentPage < allSheetMusicData.count - 1 { currentPage += 1 }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == allSheetMusicData.count - 1)
            .opacity(currentPage == allSheetMusicData.count - 1 ? 0.3 : 1.0)
        }
        .padding(.bottom, 50)
        .transition(.opacity)
    }

    // MARK: - Annotation Helpers

    private func toggleAnnotating() {
        if isAnnotating {
            // 종료 시: 핀 버튼과 동일한 직접 저장 패턴
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                // full array assignment — subscript 변경은 @externalStorage 변경 감지 누락됨
                var updated = data.item.annotationDataPerImage
                while updated.count <= data.imageIndex {
                    updated.append(Data())
                }
                updated[data.imageIndex] = currentDrawing.strokes.isEmpty
                    ? Data() : currentDrawing.dataRepresentation()
                data.item.annotationDataPerImage = updated
                // 캔버스 크기 저장 — 세션 캐시도 pageIndex 기준
                if let canvasSize = sessionAnnotationCanvasSizes[currentPage] {
                    data.item.setAnnotationCanvasSize(canvasSize, forImageIndex: data.imageIndex)
                }
                try? modelContext.save()
                // 세션 캐시 — pageIndex 기준으로 저장 (imageIndex 충돌 방지)
                sessionAnnotations[currentPage] = currentDrawing
            }
        } else {
            // 진입 시: 세션 캐시(pageIndex) → 모델 순으로 로드
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                let loaded = sessionAnnotations[currentPage]
                    ?? data.item.annotation(forImageIndex: data.imageIndex)
                currentDrawing = loaded
            }
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isAnnotating.toggle()
        }
    }

    // MARK: - Pin Helpers

    private func togglePinEditing() {
        if isEditingPins {
            // 편집 종료: 현재 페이지 아이템에 저장
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                data.item.sectionPins = pinEditBuffer.pins
                try? modelContext.save()
            }
        } else {
            // 편집 시작: 현재 페이지 아이템의 핀 로드
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                pinEditBuffer = PinEditBuffer(pins: data.item.sectionPins)
            }
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isEditingPins.toggle()
        }
    }

    // MARK: - Chord Pin Helpers

    private func toggleChordPinEditing() {
        if isEditingChordPins {
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                data.item.chordPins = chordPinEditBuffer.pins
                try? modelContext.save()
            }
        } else {
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                chordPinEditBuffer = ChordPinEditBuffer(pins: data.item.chordPins)
            }
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isEditingChordPins.toggle()
        }
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        let hideDelay: UInt64 = DeviceType.isIPad ? 3_000_000_000 : 2_000_000_000
        hideTask = Task {
            try? await Task.sleep(nanoseconds: hideDelay)
            if !Task.isCancelled {
                withAnimation { showPageIndicator = false }
            }
        }
    }
}

// MARK: - 개별 악보 페이지 뷰

struct SheetMusicPageView: View {
    let item: SetlistItem
    let songOrder: Int
    let imageIndex: Int
    let totalImagesInSong: Int
    let imageData: Data
    let currentPage: Int
    let totalPages: Int
    let isDarkMode: Bool
    var sessionAnnotation: PKDrawing? = nil
    var sessionCanvasSize: CGSize? = nil

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var showHeader = true
    @State private var hideHeaderTask: Task<Void, Never>?

    @AppStorage("sheetMusicChipScale") private var chipScale: Double = 1.0

    // MARK: - Chip 크기 helpers (iPad 악보보기용, chipScale 연속 배율 적용)
    private var chipFont: Font { .system(size: 18 * chipScale) }
    private var chipPadH: CGFloat { 16 * chipScale }
    private var chipPadV: CGFloat { 9 * chipScale }
    private var chipSpacing: CGFloat { 9 * chipScale }
    private var chipLineSpacing: CGFloat { 10 * chipScale }

    // 제목 폰트 (iPad: callout, iPhone: caption)
    private var titleFont: Font { isIPad ? .callout : .caption }

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var isIPad: Bool { DeviceType.isIPad }

    /// 이미지 방향 판별 (가로 악보: width > height)
    var imageIsLandscape: Bool {
        guard let img = UIImage(data: imageData) else { return false }
        return img.size.width > img.size.height
    }

    var body: some View {
        GeometryReader { geometry in
            let viewIsLandscape = geometry.size.width > geometry.size.height

            ZStack {
                Color.black.ignoresSafeArea()

                if isIPad && viewIsLandscape {
                    if imageIsLandscape {
                        // iPad 가로 + 가로 악보: 구조 칩 상단 바
                        ipadLandscapeImageLayout(geometry: geometry)
                    } else {
                        // iPad 가로 + 세로 악보: 좌측 구조 사이드바 + 우측 이미지
                        ipadPortraitImageLayout(geometry: geometry)
                    }
                } else if !viewIsLandscape {
                    // iPad 세로: 헤더는 SetlistSheetMusicView safeAreaInset에서 처리 (네비게이션 바 아래 정확히 배치)
                    sheetMusicImageView(geometry: geometry)
                } else {
                    // iPhone 가로: 전체 화면 이미지 + 탭으로 헤더 표시
                    sheetMusicImageView(geometry: geometry)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    VStack(spacing: 0) {
                        if showHeader {
                            headerView(geometry: geometry, isLandscape: true)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        Spacer()
                    }
                }
            }
            .onAppear {
                if !isIPad { showHeaderTemporarily() }
            }
            .onTapGesture {
                if !isIPad && viewIsLandscape { showHeaderTemporarily() }
            }
        }
    }

    // MARK: - iPad landscape + 가로 악보 레이아웃

    @ViewBuilder
    private func ipadLandscapeImageLayout(geometry: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            // 곡 제목 + 구조 상단 바 (항상 표시)
            sectionStructureTopBar()
            // 악보 이미지 (나머지 공간)
            sheetMusicImageView(geometry: geometry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - iPad landscape + 세로 악보 레이아웃

    @ViewBuilder
    private func ipadPortraitImageLayout(geometry: GeometryProxy) -> some View {
        HStack(spacing: 0) {
            // 좌측 구조 사이드바
            sectionSidebarPanel()
                .frame(width: 400)

            // 구분선
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1)

            // 우측 악보 이미지
            sheetMusicImageView(geometry: geometry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - 구조 사이드바 (iPad 가로 + 세로 악보용)

    private func sectionSidebarPanel() -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // 곡 제목 (사이드바용 큰 폰트)
                Text("\(songOrder). \(item.title)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                // 조표 / BPM / 박자 정보 (한 줄 HStack)
                let hasMetadata = item.key != nil || item.tempo != nil || item.timeSignature != nil
                if hasMetadata {
                    HStack(spacing: 8) {
                        if let key = item.key { musicInfoChip(text: key, color: .blue, large: true) }
                        if let tempo = item.tempo { musicInfoChip(text: "\(tempo) BPM", color: .green, large: true) }
                        if let ts = item.timeSignature { musicInfoChip(text: ts, color: .orange, large: true) }
                    }
                    Divider().background(Color.white.opacity(0.2))
                }
                // 구조 칩
                if !sortedSections.isEmpty {
                    FlowLayout(spacing: chipSpacing, lineSpacing: chipLineSpacing) {
                        ForEach(Array(sortedSections.enumerated()), id: \.element.id) { idx, section in
                            Text(section.displayLabel)
                                .font(chipFont)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .padding(.horizontal, chipPadH)
                                .padding(.vertical, chipPadV)
                                .background(getSectionColor(for: section))
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            if idx < sortedSections.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white.opacity(0.6))
                                    .padding(.vertical, chipPadV) // 칩 높이에 맞춤
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Color.black.opacity(0.45))
    }

    @ViewBuilder
    private func musicInfoChip(text: String, color: Color, large: Bool = false) -> some View {
        Text(text)
            .font(large ? .body : .subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, large ? 16 : 12)
            .padding(.vertical, large ? 8 : 6)
            .background(color.opacity(0.5))
            .clipShape(Capsule())
    }

    // MARK: - 곡 구조 상단 바 (iPad 가로 + 가로 악보용)

    private func sectionStructureTopBar() -> some View {
        return VStack(spacing: 0) {
            // 곡 제목 + 조표 / BPM / 박자 줄
            HStack(spacing: 10) {
                Text("\(songOrder). \(item.title)")
                    .font(titleFont)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let key = item.key { musicInfoChip(text: key, color: .blue) }
                if let tempo = item.tempo { musicInfoChip(text: "\(tempo) BPM", color: .green) }
                if let ts = item.timeSignature { musicInfoChip(text: ts, color: .orange) }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.55))
            // 구조 칩 줄
            if !sortedSections.isEmpty {
                FlowLayout(spacing: chipSpacing, lineSpacing: chipLineSpacing) {
                    ForEach(Array(sortedSections.enumerated()), id: \.element.id) { idx, section in
                        Text(section.displayLabel)
                            .font(chipFont)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, chipPadH)
                            .padding(.vertical, chipPadV)
                            .background(getSectionColor(for: section))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        if idx < sortedSections.count - 1 {
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.6))
                                .padding(.vertical, chipPadV) // 칩 높이에 맞춤
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ultraThinMaterial)
            }
        }
    }

    // MARK: - 악보 이미지 뷰

    @ViewBuilder
    private func sheetMusicImageView(geometry: GeometryProxy? = nil) -> some View {
        if let uiImage = UIImage(data: imageData) {
            let imagePins = item.pins(forImageIndex: imageIndex)
            let imageChordPins = item.chordPins(forImageIndex: imageIndex)
            let annotationDrawing: PKDrawing = {
                if let s = sessionAnnotation, !s.strokes.isEmpty { return s }
                return item.annotation(forImageIndex: imageIndex)
            }()
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    GeometryReader { geo in
                        let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                        // 필기 오버레이 (크로스 디바이스 정확한 위치)
                        // draw-time 캔버스 내 이미지 rect 기준으로 annotation 크롭 후 display rect에 맞게 표시
                        if !annotationDrawing.strokes.isEmpty {
                            let canvasSize = sessionCanvasSize
                                ?? item.annotationCanvasSize(forImageIndex: imageIndex)
                                ?? geo.size
                            let drawTimeImageRect = renderedImageRect(imageSize: uiImage.size, in: canvasSize)
                            let annotationImage = annotationDrawing.image(
                                from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                                scale: UIScreen.main.scale
                            )
                            Image(uiImage: annotationImage)
                                .resizable()
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                                .allowsHitTesting(false)
                        }

                        // 핀 오버레이
                        // 섹션 핀 오버레이
                        if !imagePins.isEmpty {
                            ForEach(imagePins) { pin in
                                PinBadgeView(pin: pin)
                                    .position(
                                        x: rect.minX + pin.normalizedX * rect.width,
                                        y: rect.minY + pin.normalizedY * rect.height
                                    )
                                    .allowsHitTesting(false)
                            }
                        }

                        // 코드 핀 오버레이
                        ForEach(imageChordPins) { pin in
                            ChordPinBadgeView(pin: pin)
                                .position(
                                    x: rect.minX + pin.normalizedX * rect.width,
                                    y: rect.minY + pin.normalizedY * rect.height
                                )
                                .allowsHitTesting(false)
                        }
                    }
                }
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let delta = value / lastScale
                            lastScale = value
                            scale = min(max(scale * delta, 1.0), 4.0)
                        }
                        .onEnded { _ in
                            lastScale = 1.0
                            if scale < 1.0 {
                                withAnimation(.spring(response: 0.3)) {
                                    scale = 1.0
                                    offset = .zero
                                }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: scale > 1.0 ? 0 : 1000)
                        .onChanged { value in
                            if scale > 1.0 {
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                        }
                        .onEnded { _ in
                            if scale > 1.0 { lastOffset = offset }
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.3)) {
                        if scale > 1.0 {
                            scale = 1.0; offset = .zero; lastOffset = .zero
                        } else {
                            scale = 2.0
                        }
                    }
                }
        }
    }

    // MARK: - 헤더 (세로 모드 / iPhone 가로용)

    @ViewBuilder
    private func headerView(geometry: GeometryProxy, isLandscape: Bool) -> some View {
        VStack(spacing: isIPad ? 12 : 8) {
            HStack {
                Text("\(songOrder).")
                    .font(isIPad ? .largeTitle : .title3)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text(item.title)
                    .font(isIPad ? .largeTitle : .title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Spacer()

                if totalImagesInSong > 1 {
                    Text(String(format: LocalizedString.sheetMusicImageOf.localized, imageIndex + 1, totalImagesInSong))
                        .font(isIPad ? .body : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 12 : 8)
                        .padding(.vertical, isIPad ? 6 : 4)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            HStack(spacing: isIPad ? 16 : 8) {
                if let key = item.key {
                    Text(key)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.blue.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                if let tempo = item.tempo {
                    Text("\(tempo) BPM")
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.green.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                if let timeSignature = item.timeSignature {
                    Text(timeSignature)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.orange.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                Spacer()
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            // 곡 순서 — 2개씩 줄 바꿈 (스크롤 없이 공연 중 한눈에 파악)
            if !sortedSections.isEmpty {
                let sectionRows = stride(from: 0, to: sortedSections.count, by: 2).map { i in
                    Array(sortedSections[i..<min(i + 2, sortedSections.count)])
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(LocalizedString.sheetMusicOrder.localized)
                        .font(isIPad ? .headline : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 32 : 16)

                    VStack(alignment: .leading, spacing: isIPad ? 6 : 4) {
                        ForEach(Array(sectionRows.enumerated()), id: \.offset) { rowIdx, rowSections in
                            HStack(spacing: isIPad ? 8 : 6) {
                                ForEach(Array(rowSections.enumerated()), id: \.element.id) { colIdx, section in
                                    let globalIdx = rowIdx * 2 + colIdx
                                    let isLast = globalIdx == sortedSections.count - 1

                                    Text(section.displayLabel)
                                        .font(isIPad ? .body : .caption)
                                        .fontWeight(isIPad ? .semibold : .medium)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, isIPad ? 12 : 8)
                                        .padding(.vertical, isIPad ? 6 : 4)
                                        .background(getSectionColor(for: section))
                                        .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))

                                    if !isLast {
                                        Image(systemName: "arrow.right")
                                            .font(isIPad ? .callout : .caption2)
                                            .foregroundStyle(.white.opacity(0.6))
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, isIPad ? 32 : 16)
                }
            }
        }
        .padding(.vertical, isIPad ? 16 : 12)
        .background {
            if isDarkMode {
                Color.black.opacity(0.95)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
    }

    private func showHeaderTemporarily() {
        hideHeaderTask?.cancel()
        withAnimation(.easeInOut(duration: 0.3)) { showHeader = true }
        let hideDelay: UInt64 = isIPad ? 3_000_000_000 : 2_000_000_000
        hideHeaderTask = Task {
            try? await Task.sleep(nanoseconds: hideDelay)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.3)) { showHeader = false }
            }
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        (section.type ?? .verse).color
    }
}

#Preview {
    let schema = Schema([
        Song.self, SongSection.self, Setlist.self,
        SetlistItem.self, SetlistItemSection.self
    ])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: schema, configurations: config)

    let setlist = Setlist(title: "주일 예배", performanceDate: Date())
    setlist.items = []
    container.mainContext.insert(setlist)

    return SetlistSheetMusicView(setlist: setlist)
        .modelContainer(container)
}
