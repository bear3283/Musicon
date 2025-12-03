//
//  AnnotatableSheetMusicPageView.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  ⚠️ TEMPORARILY DISABLED - PencilKit features commented out for this release
//  TO ENABLE: Remove the /* */ comment blocks below

/*
import SwiftUI
import SwiftData
import PencilKit

/// 드로잉과 스티커가 가능한 악보 페이지 뷰
struct AnnotatableSheetMusicPageView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var item: SetlistItem

    let songOrder: Int
    let imageIndex: Int
    let totalImagesInSong: Int
    let imageData: Data
    let currentPage: Int
    let totalPages: Int

    // 드로잉 관련 상태
    @State private var canvasView = PKCanvasView()
    @State private var selectedTool = PKInkingTool(.pen, color: .black, width: 3)
    @State private var isErasing = false
    @State private var showingSectionStickers = false
    @State private var sectionStickers: [SectionSticker] = []

    // 확대/축소 - 손가락만
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var imageFrame: CGRect = .zero

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var isIPad: Bool {
        DeviceType.isIPad
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 배경
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // 곡 정보 헤더
                    headerView
                        .padding(.vertical, isIPad ? 16 : 12)
                        .background(.ultraThinMaterial)

                    // 악보 이미지 + 드로잉 레이어
                    if let uiImage = UIImage(data: imageData) {
                        GeometryReader { imageGeometry in
                            ZStack {
                                // 악보 이미지
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFit()
                                    .scaleEffect(scale)
                                    .offset(offset)
                                    .background(
                                        GeometryReader { proxy in
                                            Color.clear.onAppear {
                                                imageFrame = proxy.frame(in: .local)
                                            }
                                        }
                                    )
                                    .gesture(
                                        // 손가락: 확대/축소 (펜슬 방해 안 함)
                                        MagnificationGesture()
                                            .onChanged { value in
                                                scale = lastScale * value
                                            }
                                            .onEnded { _ in
                                                lastScale = scale
                                            }
                                    )
                                    .simultaneousGesture(
                                        // 손가락: 드래그 이동
                                        DragGesture(minimumDistance: 10)
                                            .onChanged { value in
                                                offset = CGSize(
                                                    width: lastOffset.width + value.translation.width,
                                                    height: lastOffset.height + value.translation.height
                                                )
                                            }
                                            .onEnded { _ in
                                                lastOffset = offset
                                            }
                                    )
                                    .onTapGesture(count: 2) {
                                        // 더블탭: 원래 크기로 리셋
                                        withAnimation(.spring(response: 0.3)) {
                                            scale = 1.0
                                            lastScale = 1.0
                                            offset = .zero
                                            lastOffset = .zero
                                        }
                                    }

                                // 드로잉 레이어
                                DrawingCanvasView(
                                    canvasView: $canvasView,
                                    selectedTool: $selectedTool,
                                    isErasing: $isErasing,
                                    onDrawingChanged: {
                                        saveDrawing()
                                    }
                                )
                                .scaleEffect(scale)
                                .offset(offset)
                                .frame(width: imageGeometry.size.width, height: imageGeometry.size.height)
                                .clipped() // 이미지 영역으로 제한

                                // 섹션 스티커들
                                ForEach($sectionStickers) { $sticker in
                                    DraggableSectionSticker(
                                        sticker: $sticker,
                                        geometrySize: imageGeometry.size,
                                        imageBounds: CGRect(
                                            x: 0,
                                            y: 0,
                                            width: imageGeometry.size.width,
                                            height: imageGeometry.size.height
                                        ),
                                        onDelete: {
                                            deleteSticker(sticker)
                                        }
                                    )
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }

                    // 드로잉 툴바
                    DrawingToolbar(
                        selectedTool: $selectedTool,
                        isErasing: $isErasing,
                        onUndo: {
                            canvasView.undoManager?.undo()
                        },
                        onRedo: {
                            canvasView.undoManager?.redo()
                        },
                        onShowSectionStickers: {
                            showingSectionStickers = true
                        },
                        onClear: {
                            canvasView.drawing = PKDrawing()
                            sectionStickers.removeAll()
                            saveDrawing()
                        },
                        canUndo: canvasView.undoManager?.canUndo ?? false,
                        canRedo: canvasView.undoManager?.canRedo ?? false
                    )
                    .padding()
                }
            }
            .toolbar {
                // 완료 버튼
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") {
                        saveDrawing()
                        dismiss()
                    }
                    .foregroundStyle(Color.accentGold)
                }
            }
            .onAppear {
                loadAnnotation()
                setupPencilInteraction()
            }
            .onChange(of: currentPage) {
                saveDrawing()
                loadAnnotation()
            }
            .sheet(isPresented: $showingSectionStickers) {
                SectionStickerPicker(
                    sections: item.sections ?? [],
                    onStickerSelected: { label, colorHex in
                        addSticker(label: label, colorHex: colorHex)
                    }
                )
            }
        }
    }

    private var headerView: some View {
        VStack(spacing: isIPad ? 12 : 8) {
            HStack {
                // songOrder가 0이 아닐 때만 순서 표시
                if songOrder > 0 {
                    Text("\(songOrder).")
                        .font(isIPad ? .largeTitle : .title3)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }

                Text(item.title)
                    .font(isIPad ? .largeTitle : .title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Spacer()

                if totalImagesInSong > 1 {
                    Text("악보 \(imageIndex + 1)/\(totalImagesInSong)")
                        .font(isIPad ? .body : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 12 : 8)
                        .padding(.vertical, isIPad ? 6 : 4)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            // 곡 기본 정보
            HStack(spacing: isIPad ? 16 : 8) {
                if let key = item.key {
                    Text(key)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.blue.opacity(0.4))
                        .clipShape(Capsule())
                }

                if let tempo = item.tempo {
                    Text("\(tempo) BPM")
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.green.opacity(0.4))
                        .clipShape(Capsule())
                }

                if let timeSignature = item.timeSignature {
                    Text(timeSignature)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.orange.opacity(0.4))
                        .clipShape(Capsule())
                }

                Spacer()
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            // 곡 구조
            if !sortedSections.isEmpty {
                structureView
            }
        }
    }

    private var structureView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("구조")
                .font(isIPad ? .headline : .caption)
                .foregroundStyle(.white.opacity(0.8))
                .padding(.horizontal, isIPad ? 32 : 16)

            FlowLayout(spacing: isIPad ? 8 : 6) {
                ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                    sectionBadge(section: section, index: index)
                }
            }
            .padding(.horizontal, isIPad ? 32 : 16)
        }
    }

    private func sectionBadge(section: SetlistItemSection, index: Int) -> some View {
        HStack(spacing: isIPad ? 4 : 3) {
            Text(section.displayLabel)
                .font(isIPad ? .body : .caption)
                .fontWeight(isIPad ? .semibold : .medium)
                .foregroundStyle(.white)
                .padding(.horizontal, isIPad ? 12 : 8)
                .padding(.vertical, isIPad ? 6 : 4)
                .background(.white.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))

            if index < sortedSections.count - 1 {
                Image(systemName: "arrow.right")
                    .font(isIPad ? .callout : .caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    // MARK: - Apple Pencil 더블탭 설정

    private func setupPencilInteraction() {
        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = PencilInteractionCoordinator(
            onDoubleTap: {
                // 펜 ↔ 지우개 전환
                withAnimation(.spring(response: 0.2)) {
                    isErasing.toggle()
                }
            }
        )

        // UIHostingController를 통해 UIView에 접근
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootView = window.rootViewController?.view {
            rootView.addInteraction(pencilInteraction)
        }
    }

    // MARK: - 드로잉 저장/로드

    private func loadAnnotation() {
        if let annotation = item.annotations?.first(where: { $0.pageIndex == imageIndex }) {
            // 드로잉 데이터 로드
            if let drawingData = annotation.drawingData,
               let drawing = try? PKDrawing(data: drawingData) {
                canvasView.drawing = drawing
            } else {
                canvasView.drawing = PKDrawing()
            }

            // 스티커 로드
            sectionStickers = annotation.sectionStickers ?? []
        } else {
            canvasView.drawing = PKDrawing()
            sectionStickers = []
        }
    }

    private func saveDrawing() {
        let drawingData = canvasView.drawing.dataRepresentation()

        if item.annotations == nil {
            item.annotations = []
        }

        if let index = item.annotations?.firstIndex(where: { $0.pageIndex == imageIndex }) {
            item.annotations?[index].drawingData = drawingData
            item.annotations?[index].sectionStickers = sectionStickers
        } else {
            let newAnnotation = SheetMusicAnnotation(
                pageIndex: imageIndex,
                drawingData: drawingData,
                sectionStickers: sectionStickers
            )
            item.annotations?.append(newAnnotation)
        }
    }

    private func addSticker(label: String, colorHex: String) {
        let newSticker = SectionSticker(
            label: label,
            colorHex: colorHex,
            normalizedX: 0.5,
            normalizedY: 0.5,
            width: 60,
            height: 40
        )
        sectionStickers.append(newSticker)
        saveDrawing()
    }

    private func deleteSticker(_ sticker: SectionSticker) {
        sectionStickers.removeAll { $0.id == sticker.id }
        saveDrawing()
    }
}

// Apple Pencil 더블탭 Coordinator
class PencilInteractionCoordinator: NSObject, UIPencilInteractionDelegate {
    let onDoubleTap: () -> Void

    init(onDoubleTap: @escaping () -> Void) {
        self.onDoubleTap = onDoubleTap
    }

    func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
        if UIPencilInteraction.preferredTapAction == .switchEraser {
            onDoubleTap()
        }
    }
}
*/
