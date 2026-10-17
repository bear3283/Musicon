//
//  SetlistSheetMusicView.swift
//  Musicon
//
//  Created by bear on 10/15/25.
//

import SwiftUI
import SwiftData
import PencilKit

struct SetlistSheetMusicView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var setlist: Setlist

    @State private var currentPage = 0

    /// 악보 이미지 디코드 캐시. 뷰어가 소유해 화면을 닫으면 함께 해제된다.
    /// 현재 페이지 ±1만 메모리에 두고, 이웃은 백그라운드에서 미리 디코드해 전환을 매끄럽게 한다.
    @StateObject private var imageCache = SheetMusicImageCache(window: 1)
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    // 필기 편집
    @State private var isAnnotating = false
    @State private var currentDrawing: PKDrawing = PKDrawing()
    @State private var showClearAnnotationAlert = false
    // 공연 모드 종료 확인 (오탭 방지)
    @State private var showExitConfirmation = false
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
    /// 코드 핀 편집 진입 시, 이 페이지의 ChordPinEditPageView가 피커를 바로 띄우도록 요청 (소비 후 nil)
    @State private var autoOpenChordPickerPage: Int? = nil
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
            let color = section.color(context: modelContext)
            return (label: section.displayLabel(context: modelContext), colorHex: color.hexString)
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
                                    ?? data.item.annotationCanvasSize(forImageIndex: data.imageIndex),
                                pageIndex: index,
                                autoOpenPickerForPage: $autoOpenChordPickerPage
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
                                sessionCanvasSize: sessionAnnotationCanvasSizes[index],
                                pageIndex: index,
                                imageCache: imageCache
                            )
                            .tag(index)
                        }
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea(edges: .bottom)
                // 페이지가 바뀌면 캐시 창을 옮긴다 — 이웃 미리 디코드 + 멀어진 페이지 해제.
                .onChange(of: currentPage, initial: true) { _, page in
                    imageCache.focus(on: page) { neighbor in
                        guard allSheetMusicData.indices.contains(neighbor) else { return nil }
                        return allSheetMusicData[neighbor].imageData
                    }
                }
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
                        SheetMusicTopHeader(
                            item: item,
                            sections: currentSortedSections,
                            songOrder: currentSongOrder,
                            layout: .iPhone
                        )
                    } else if DeviceType.isIPad && !isIPadLandscape && !isAnnotating && !isEditingPins,
                              let item = currentItem {
                        SheetMusicTopHeader(
                            item: item,
                            sections: currentSortedSections,
                            songOrder: currentSongOrder,
                            layout: .iPadPortrait(
                                chipFont: chipFont,
                                chipPadH: chipPadH,
                                chipPadV: chipPadV,
                                chipSpacing: chipSpacing,
                                chipLineSpacing: chipLineSpacing
                            )
                        )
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
                        PerformanceHUD(
                            currentPage: $currentPage,
                            totalPages: allSheetMusicData.count
                        )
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
                    .accessibilityLabel(isEditingChordPins ? LocalizedString.sheetMusicChordPinDone.localized : LocalizedString.sheetMusicChordPinAdd.localized)

                    // 필기 편집 토글
                    Button {
                        if isEditingPins || isEditingChordPins { return }
                        toggleAnnotating()
                    } label: {
                        Image(systemName: isAnnotating ? "pencil.circle.fill" : "pencil.circle")
                            .foregroundStyle(isAnnotating ? Color.accentGold : ((isEditingPins || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isAnnotating ? LocalizedString.sheetMusicAnnotateDone.localized : LocalizedString.sheetMusicAnnotateAdd.localized)

                    // 필기 전체 삭제 (필기 모드일 때만 표시)
                    if isAnnotating {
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
                        // 편집 모드 중에는 편집을 먼저 끝내야 하므로 알럿 미적용 (실제로는 편집 토글 버튼이 별도)
                        // 공연 모드(편집 아님)에서만 확인 알럿
                        if isAnnotating || isEditingPins || isEditingChordPins {
                            dismiss()
                        } else {
                            showExitConfirmation = true
                        }
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .alert(LocalizedString.sheetMusicAnnotateClearTitle.localized, isPresented: $showClearAnnotationAlert) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                currentDrawing = PKDrawing()
                // 세션 캐시도 pageIndex 기준으로 삭제
                sessionAnnotations[currentPage] = PKDrawing()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        } message: {
            Text(LocalizedString.sheetMusicAnnotateClearMessage.localized)
        }
        // Phase 2: 공연 모드 종료 확인 알럿 (오탭 방지)
        .alert(
            LocalizedString.sheetMusicPerformanceExitTitle.localized,
            isPresented: $showExitConfirmation
        ) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.sheetMusicPerformanceExitConfirm.localized, role: .destructive) {
                dismiss()
            }
        } message: {
            Text(LocalizedString.sheetMusicPerformanceExitMessage.localized)
        }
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
            // 진입 시 현재 페이지에서 코드 피커를 바로 띄우도록 요청
            autoOpenChordPickerPage = currentPage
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
