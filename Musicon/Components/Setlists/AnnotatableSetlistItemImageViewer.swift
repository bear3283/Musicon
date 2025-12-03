//
//  AnnotatableSetlistItemImageViewer.swift
//  Musicon
//
//  Created by Claude on 11/11/25.
//
//  섹션 스티커 배치 가능한 악보 뷰어

import SwiftUI
import SwiftData

/// 섹션 스티커 배치 가능한 악보 이미지 뷰어
struct AnnotatableSetlistItemImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query private var customSections: [CustomSectionType]

    let item: SetlistItem
    let images: [Data]
    @State var currentIndex: Int

    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?
    @State private var isEditMode = false
    @State private var showStickerPicker = false

    // 변경사항 추적
    @State private var hasUnsavedChanges = false
    @State private var showSaveConfirmation = false
    @State private var pendingDismiss = false
    @State private var selectedStickerID: UUID?
    @State private var showChangeSectionPicker = false
    @State private var changingStickerID: UUID?
    @State private var changingAnnotation: SheetMusicAnnotation?

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    // 현재 페이지의 annotation 가져오기
    var currentAnnotation: SheetMusicAnnotation? {
        item.annotations?.first { $0.pageIndex == currentIndex }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack {
                    // 이미지 뷰어
                    TabView(selection: $currentIndex) {
                        ForEach(Array(images.enumerated()), id: \.offset) { index, imageData in
                            if let uiImage = UIImage(data: imageData) {
                                ZStack {
                                    // 배경 이미지
                                    ZoomableImageView(image: uiImage)
                                        .allowsHitTesting(!isEditMode) // 편집 모드에서는 줌 비활성화

                                    // 스티커 오버레이 (항상 표시, 편집 모드에서만 드래그 가능)
                                    if index == currentIndex {
                                        stickerOverlay(for: index, imageSize: CGSize(width: uiImage.size.width, height: uiImage.size.height), viewSize: geometry.size)
                                    }
                                }
                                .tag(index)
                            }
                        }
                    }
                    .tabViewStyle(.page)
                    .indexViewStyle(.page(backgroundDisplayMode: .never))

                    // 스티커 추가 버튼 (편집 모드일 때)
                    if isEditMode {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Button {
                                    showStickerPicker = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 56))
                                        .foregroundStyle(.white)
                                        .background(
                                            Circle()
                                                .fill(Color.accentGold)
                                                .frame(width: 56, height: 56)
                                        )
                                        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                                }
                                .padding(.trailing, 24)
                                .padding(.bottom, 24)
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditMode ? "태그 추가 \(currentIndex + 1)/\(images.count)" : "악보 \(currentIndex + 1)/\(images.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(isEditMode ? "완료" : "편집") {
                        if isEditMode && hasUnsavedChanges {
                            // 편집 모드 종료 시 변경사항이 있으면 저장 확인
                            showSaveConfirmation = true
                        } else {
                            withAnimation {
                                isEditMode.toggle()
                            }
                        }
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") {
                        if hasUnsavedChanges {
                            // 변경사항이 있으면 저장 확인
                            pendingDismiss = true
                            showSaveConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if !sortedSections.isEmpty && !isEditMode {
                    sectionStructureHeader
                }
            }
            .overlay(alignment: .bottom) {
                if showPageIndicator && !isEditMode {
                    pageIndicator
                }
            }
            .onChange(of: currentIndex) { _, _ in
                showIndicatorTemporarily()
            }
            .onAppear {
                showIndicatorTemporarily()
            }
            .sheet(isPresented: $showStickerPicker) {
                SectionStickerPicker(sections: sortedSections) { label, colorHex in
                    addSticker(label: label, colorHex: colorHex)
                    showStickerPicker = false
                }
            }
            .sheet(isPresented: $showChangeSectionPicker) {
                SectionStickerPicker(sections: sortedSections) { label, colorHex in
                    updateStickerSection(label: label, colorHex: colorHex)
                    showChangeSectionPicker = false
                }
            }
            .alert("변경사항 저장", isPresented: $showSaveConfirmation) {
                Button("저장 안함", role: .destructive) {
                    // 변경사항 버리기
                    modelContext.rollback()
                    hasUnsavedChanges = false

                    if pendingDismiss {
                        dismiss()
                    } else {
                        withAnimation {
                            isEditMode = false
                        }
                    }
                    pendingDismiss = false
                }
                Button("저장") {
                    // 변경사항 저장
                    saveChanges()
                    hasUnsavedChanges = false

                    if pendingDismiss {
                        dismiss()
                    } else {
                        withAnimation {
                            isEditMode = false
                        }
                    }
                    pendingDismiss = false
                }
                Button("취소", role: .cancel) {
                    pendingDismiss = false
                }
            } message: {
                Text("편집한 내용을 저장하시겠습니까?")
            }
        }
    }

    // MARK: - 섹션 구조 헤더

    private var sectionStructureHeader: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("구조")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)

                FlowLayout(spacing: 6) {
                    ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                        HStack(spacing: 3) {
                            Text(section.displayLabel)
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(getSectionColor(for: section))
                                .clipShape(RoundedRectangle(cornerRadius: 6))

                            if index < sortedSections.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .frame(maxHeight: 120)
        .background(Color(.systemBackground).opacity(0.95))
    }

    // MARK: - 페이지 인디케이터

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<images.count, id: \.self) { index in
                Circle()
                    .fill(index == currentIndex ? Color.white : Color.white.opacity(0.5))
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color.black.opacity(0.5))
        .clipShape(Capsule())
        .padding(.bottom, 20)
        .transition(.opacity)
    }

    // MARK: - 스티커 오버레이

    @ViewBuilder
    private func stickerOverlay(for pageIndex: Int, imageSize: CGSize, viewSize: CGSize) -> some View {
        if let annotation = item.annotations?.first(where: { $0.pageIndex == pageIndex }) {
            GeometryReader { geo in
                // 이미지의 실제 표시 영역 계산
                let displaySize = calculateDisplaySize(imageSize: imageSize, viewSize: viewSize)
                let offsetX = (viewSize.width - displaySize.width) / 2
                let offsetY = (viewSize.height - displaySize.height) / 2

                ForEach(annotation.sectionStickers ?? [], id: \.id) { sticker in
                    DraggableSectionSticker(
                        sticker: Binding(
                            get: {
                                annotation.sectionStickers?.first(where: { $0.id == sticker.id }) ?? sticker
                            },
                            set: { newValue in
                                if let index = annotation.sectionStickers?.firstIndex(where: { $0.id == sticker.id }),
                                   var stickers = annotation.sectionStickers,
                                   index < stickers.count {
                                    stickers[index] = newValue
                                    annotation.sectionStickers = stickers
                                }
                            }
                        ),
                        imageSize: displaySize,
                        imageOffset: CGPoint(x: offsetX, y: offsetY),
                        onDelete: {
                            deleteStickerByID(sticker.id, from: annotation)
                        },
                        onChangeSection: {
                            changeStickerSection(sticker.id, from: annotation)
                        },
                        isEditMode: isEditMode,
                        selectedStickerID: $selectedStickerID,
                        onStickerChanged: {
                            hasUnsavedChanges = true
                        }
                    )
                }
            }
        }
    }

    // MARK: - Helper Functions

    private func calculateDisplaySize(imageSize: CGSize, viewSize: CGSize) -> CGSize {
        let aspectRatio = imageSize.width / imageSize.height
        let viewAspectRatio = viewSize.width / viewSize.height

        if aspectRatio > viewAspectRatio {
            // 이미지가 더 넓음 - 너비 기준
            let width = viewSize.width
            let height = width / aspectRatio
            return CGSize(width: width, height: height)
        } else {
            // 이미지가 더 높음 - 높이 기준
            let height = viewSize.height
            let width = height * aspectRatio
            return CGSize(width: width, height: height)
        }
    }

    private func addSticker(label: String, colorHex: String) {
        // 현재 페이지의 annotation 가져오거나 생성
        let annotation: SheetMusicAnnotation
        if let existing = item.annotations?.first(where: { $0.pageIndex == currentIndex }) {
            annotation = existing
        } else {
            // 새로운 annotation 생성
            annotation = SheetMusicAnnotation(pageIndex: currentIndex)
            if item.annotations == nil {
                item.annotations = []
            }
            item.annotations?.append(annotation)
            modelContext.insert(annotation)
        }

        // 새 스티커 생성 (중앙에 배치)
        let newSticker = SectionSticker(
            label: label,
            colorHex: colorHex,
            normalizedX: 0.5,
            normalizedY: 0.5,
            scale: 1.0
        )

        if annotation.sectionStickers == nil {
            annotation.sectionStickers = []
        }
        annotation.sectionStickers?.append(newSticker)
        modelContext.insert(newSticker)

        // 변경사항 표시 (즉시 저장하지 않음)
        hasUnsavedChanges = true
    }

    private func deleteStickerByID(_ stickerID: UUID, from annotation: SheetMusicAnnotation) {
        guard let stickers = annotation.sectionStickers,
              let index = stickers.firstIndex(where: { $0.id == stickerID }),
              index < stickers.count else { return }

        var mutableStickers = stickers
        let sticker = mutableStickers.remove(at: index)
        annotation.sectionStickers = mutableStickers
        modelContext.delete(sticker)

        // 변경사항 표시 (즉시 저장하지 않음)
        hasUnsavedChanges = true

        // 선택 해제
        if selectedStickerID == stickerID {
            selectedStickerID = nil
        }
    }

    private func changeStickerSection(_ stickerID: UUID, from annotation: SheetMusicAnnotation) {
        changingStickerID = stickerID
        changingAnnotation = annotation
        showChangeSectionPicker = true
    }

    private func updateStickerSection(label: String, colorHex: String) {
        guard let stickerID = changingStickerID,
              let annotation = changingAnnotation,
              var stickers = annotation.sectionStickers,
              let index = stickers.firstIndex(where: { $0.id == stickerID }),
              index < stickers.count else { return }

        stickers[index].label = label
        stickers[index].colorHex = colorHex
        annotation.sectionStickers = stickers

        // 변경사항 표시
        hasUnsavedChanges = true

        // 초기화
        changingStickerID = nil
        changingAnnotation = nil
    }

    private func saveChanges() {
        try? modelContext.save()
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation {
            showPageIndicator = true
        }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation {
                    showPageIndicator = false
                }
            }
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex) ?? .accentGold
        }
        return (section.type ?? .verse).color(context: modelContext)
    }
}
