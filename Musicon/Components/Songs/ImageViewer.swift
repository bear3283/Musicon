//
//  ImageViewer.swift
//  Musicon
//
//  곡 악보 전체화면 뷰어. 핀 편집 · 필기 편집 · 뷰어 모드 전환.
//  SheetMusicSection에서 sheet/fullScreenCover로 표시.
//

import SwiftUI
import SwiftData
import PencilKit

// MARK: - ImageIndex

/// sheet/fullScreenCover item으로 사용하기 위한 Identifiable 래퍼.
/// UUID() 사용 시 song 변경 → 부모 재렌더링 → 새 UUID → sheet dismiss 버그 방지
struct ImageIndex: Identifiable {
    var id: Int { value }
    let value: Int
}

// MARK: - ImageViewer

struct ImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let song: Song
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

    private var structureSections: [(label: String, colorHex: String)] {
        guard let sections = song.sections, !sections.isEmpty else { return [] }
        return sections
            .sorted { $0.order < $1.order }
            .map { section in
                let color = section.color(context: modelContext)
                return (label: section.displayLabel(context: modelContext), colorHex: color.hexString)
            }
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
                                editBuffer: pinEditBuffer,
                                previewDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                    ? annotationBuffer.drawing(forImageIndex: index)
                                    : song.annotation(forImageIndex: index),
                                previewCanvasSize: resolvedCanvasSizes[index]
                                    ?? song.annotationCanvasSize(forImageIndex: index),
                                previewChordPins: song.chordPins(forImageIndex: index)
                            )
                            .tag(index)
                        } else if isEditingChordPins {
                            ChordPinEditPageView(
                                image: uiImage,
                                imageIndex: index,
                                songKey: song.key,
                                editBuffer: chordPinEditBuffer,
                                previewDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                    ? annotationBuffer.drawing(forImageIndex: index)
                                    : song.annotation(forImageIndex: index),
                                previewCanvasSize: resolvedCanvasSizes[index]
                                    ?? song.annotationCanvasSize(forImageIndex: index),
                                previewSectionPins: song.pins(forImageIndex: index),
                                pageIndex: index,
                                autoOpenPickerForPage: $autoOpenChordPickerPage
                            )
                            .tag(index)
                        } else if isAnnotating {
                            AnnotatableSheetMusicPageView(
                                image: uiImage,
                                imageIndex: index,
                                pins: song.pins(forImageIndex: index),
                                isAnnotating: true,
                                drawing: $currentDrawing,
                                chordPins: song.chordPins(forImageIndex: index),
                                onCanvasSizeResolved: { size in resolvedCanvasSizes[index] = size }
                            )
                            .tag(index)
                        } else {
                            ZoomableImageView(
                                image: uiImage,
                                pins: song.pins(forImageIndex: index),
                                chordPins: song.chordPins(forImageIndex: index),
                                annotationDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                    ? annotationBuffer.drawing(forImageIndex: index)
                                    : song.annotation(forImageIndex: index),
                                storedAnnotationCanvasSize: resolvedCanvasSizes[index]
                                    ?? song.annotationCanvasSize(forImageIndex: index),
                                onChordPinTap: { pin in tappedChordPin = pin }
                            )
                            .tag(index)
                        }
                    }
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            // 필기 편집 중 TabView 페이지 스와이프 비활성 (PencilKit 제스처 충돌 방지)
            .scrollDisabled(isAnnotating)
            .navigationTitle(String(format: LocalizedString.sheetMusicImageOf.localized, currentIndex + 1, images.count))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        saveAndDismiss()
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    // 섹션 핀 편집 토글
                    Button {
                        if isAnnotating || isEditingChordPins { return }
                        if !isEditingPins {
                            pinEditBuffer.pins = song.sectionPins
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : ((isAnnotating || isEditingChordPins) ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDone.localized : LocalizedString.sheetMusicPinAdd.localized)
                }
                ToolbarItem(placement: .topBarLeading) {
                    // 코드 핀 편집 토글
                    Button {
                        if isAnnotating || isEditingPins { return }
                        if !isEditingChordPins {
                            chordPinEditBuffer.pins = song.chordPins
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
                    // 필기 편집 토글
                    Button {
                        if isEditingPins || isEditingChordPins { return }
                        if isAnnotating {
                            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
                        } else {
                            if annotationBuffer.hasEntry(forImageIndex: currentIndex) {
                                currentDrawing = annotationBuffer.drawing(forImageIndex: currentIndex)
                            } else {
                                currentDrawing = song.annotation(forImageIndex: currentIndex)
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
                    song.sectionPins = pinEditBuffer.pins
                    song.updatedAt = Date()
                    try? modelContext.save()
                }
            }
            .onChange(of: isEditingChordPins) { _, newValue in
                if !newValue {
                    song.chordPins = chordPinEditBuffer.pins
                    song.updatedAt = Date()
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
            .safeAreaInset(edge: .top, spacing: 0) {
                if isEditingPins {
                    PinTypePicker(
                        activePinLabel: $activePinLabel,
                        activePinColorHex: $activePinColorHex,
                        pinSize: $pinSize,
                        structureSections: structureSections
                    )
                } else if !isAnnotating, let sections = song.sections, !sections.isEmpty {
                    SectionStructureHeader(sections: sections, modelContext: modelContext)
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
            .onAppear {
                showIndicatorTemporarily()
            }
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
        }
    }

    private func saveAndDismiss() {
        if isAnnotating {
            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
        }
        song.saveAnnotations(from: annotationBuffer)
        for (index, size) in resolvedCanvasSizes {
            song.setAnnotationCanvasSize(size, forImageIndex: index)
        }
        if isEditingPins {
            song.sectionPins = pinEditBuffer.pins
        }
        if isEditingChordPins {
            song.chordPins = chordPinEditBuffer.pins
        }
        song.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation { showPageIndicator = false }
            }
        }
    }
}
