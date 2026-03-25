//
//  SheetMusicSection.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData
import PhotosUI
import PDFKit
import PencilKit

struct SheetMusicSection: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song
    var availableHeight: CGFloat? = nil

    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImageIndex: Int?
    @State private var deletingImageIndex: Int?
    @State private var notes: String = ""
    @State private var showFileImporter = false
    @FocusState private var isNotesFocused: Bool

    @State private var showingImageLimitError = false
    @State private var isLoadingImages = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.headline)
                .contentShape(Rectangle())
                .onTapGesture {
                    isNotesFocused = false
                }

            if song.sheetMusicImages.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicSectionEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicSectionEmptyHint.localized)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .contentShape(Rectangle())
                .onTapGesture {
                    isNotesFocused = false
                }
            } else {
                // 악보 이미지 ScrollView
                let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg

                // 첫 번째 이미지의 aspect ratio를 기준으로 높이 계산
                let screenWidth = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
                let calculatedHeight: CGFloat = {
                    if let firstImageData = song.sheetMusicImages.first,
                       let firstImage = UIImage(data: firstImageData) {
                        let aspectRatio = firstImage.size.height / firstImage.size.width
                        let estimatedWidth = screenWidth - (paddingOffset * 2) - 32
                        let calculatedImageHeight = estimatedWidth * aspectRatio
                        return min(max(calculatedImageHeight, 300), availableHeight ?? 600)
                    }
                    return availableHeight ?? 600
                }()

                GeometryReader { geometry in
                    let availableWidth = geometry.size.width
                    let imageWidth = availableWidth - (paddingOffset * 2)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 16) {
                            ForEach(Array(song.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Button {
                                        isNotesFocused = false
                                        selectedImageIndex = index
                                    } label: {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: imageWidth)
                                            .overlay {
                                                let imagePins = song.pins(forImageIndex: index)
                                                let annotationDrawing = song.annotation(forImageIndex: index)
                                                if !imagePins.isEmpty || !annotationDrawing.strokes.isEmpty {
                                                    GeometryReader { geo in
                                                        let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                                                        // 필기 오버레이
                                                        // 드로잉은 전체화면 뷰어 좌표계로 저장됨.
                                                        // UIScreen 크기 기반으로 원래 캔버스 크기를 추정한 뒤
                                                        // 썸네일 rect에 맞게 스케일링해 표시한다.
                                                        if !annotationDrawing.strokes.isEmpty {
                                                            let canvasSize = song.annotationCanvasSize(forImageIndex: index)
                                                                ?? annotationCanvasSize()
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
                                                        ForEach(imagePins) { pin in
                                                            PinBadgeView(pin: pin, baseScale: 0.6)
                                                                .position(
                                                                    x: rect.minX + pin.normalizedX * rect.width,
                                                                    y: rect.minY + pin.normalizedY * rect.height
                                                                )
                                                                .allowsHitTesting(false)
                                                        }
                                                    }
                                                }
                                            }
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(alignment: .topTrailing) {
                                            Button {
                                                deletingImageIndex = index
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(.white)
                                                    .background(Circle().fill(.red))
                                            }
                                            .padding(4)
                                            .accessibilityLabel(LocalizedString.sheetMusicDeleteTitle.localized)
                                            .accessibilityHint(LocalizedString.sheetMusicDeleteMessage.localized)
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(String(format: LocalizedString.sheetMusicImageOf.localized, index + 1, song.sheetMusicImages.count))
                                .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)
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
                }
                .frame(height: calculatedHeight)
            }

            // 악보 추가 버튼들
            HStack(spacing: 12) {
                // 사진 라이브러리 버튼
                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: 10,
                    matching: .images
                ) {
                    HStack {
                        if isLoadingImages {
                            ProgressView()
                                .progressViewStyle(.circular)
                            Text(LocalizedString.sheetMusicAddFromSource.localized)
                        } else {
                            Image(systemName: "photo")
                            Text(LocalizedString.sheetMusicPhotoButton.localized)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGold.opacity(0.1))
                    .foregroundStyle(Color.accentGold)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isLoadingImages)
                .buttonStyle(.plain)
                .accessibilityLabel(isLoadingImages ? LocalizedString.sheetMusicAddFromSource.localized : LocalizedString.sheetMusicPhotoButton.localized)
                .accessibilityHint(isLoadingImages ? LocalizedString.sheetMusicAddFromSource.localized : LocalizedString.sheetMusicAddFromSourceHint.localized)

                // 파일 선택 버튼 (이미지 + PDF 지원)
                Button {
                    isNotesFocused = false
                    showFileImporter = true
                } label: {
                    HStack {
                        Image(systemName: "doc")
                        Text(LocalizedString.sheetMusicFileButton.localized)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGold.opacity(0.1))
                    .foregroundStyle(Color.accentGold)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isLoadingImages)
                .accessibilityLabel(LocalizedString.sheetMusicFileButton.localized)
                .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)
            }

            // 메모 섹션
            VStack(alignment: .leading, spacing: 8) {
                Text(LocalizedString.songNotes.localized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isNotesFocused = false
                    }

                TextEditor(text: $notes)
                    .frame(minHeight: 100)
                    .padding(8)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(.systemGray4), lineWidth: 0.5)
                    )
                    .focused($isNotesFocused)
                    .onChange(of: isNotesFocused) { _, isFocused in
                        if !isFocused {
                            saveNotes()
                        }
                    }
                    .accessibilityLabel(LocalizedString.songNotes.localized)
                    .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)
            }
        }
        .onAppear {
            notes = song.notes ?? ""
        }
        .alert(LocalizedString.sheetMusicDeleteTitle.localized, isPresented: Binding(
            get: { deletingImageIndex != nil },
            set: { if !$0 { deletingImageIndex = nil } }
        )) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                deletingImageIndex = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                if let index = deletingImageIndex {
                    deleteImage(at: index)
                    deletingImageIndex = nil
                }
            }
        } message: {
            Text(LocalizedString.sheetMusicDeleteMessage.localized)
        }
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(item: Binding(
                        get: { selectedImageIndex.map { ImageIndex(value: $0) } },
                        set: { selectedImageIndex = $0?.value }
                    )) { imageIndex in
                        ImageViewer(song: song, images: song.sheetMusicImages, currentIndex: imageIndex.value)
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(item: Binding(
                        get: { selectedImageIndex.map { ImageIndex(value: $0) } },
                        set: { selectedImageIndex = $0?.value }
                    )) { imageIndex in
                        ImageViewer(song: song, images: song.sheetMusicImages, currentIndex: imageIndex.value)
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                    }
            }
        }
        .onChange(of: selectedItems) { _, newItems in
            if !newItems.isEmpty {
                Task {
                    await loadImagesFromPhotos(from: newItems)
                }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.image, .pdf],
            allowsMultipleSelection: true
        ) { result in
            Task {
                await loadImagesFromFiles(result: result)
            }
        }
        .alert(LocalizedString.sheetMusicImageLimitTitle.localized, isPresented: $showingImageLimitError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(String(format: LocalizedString.sheetMusicImageLimitMessage.localized, song.sheetMusicImages.count))
        }
    }

    private func deleteImage(at index: Int) {
        song.sheetMusicImages.remove(at: index)
        song.updatedAt = Date()
        try? modelContext.save()
    }

    private func saveNotes() {
        song.notes = notes.isEmpty ? nil : notes
        song.updatedAt = Date()
        try? modelContext.save()
    }

    private func loadImagesFromFiles(result: Result<[URL], Error>) async {
        guard let urls = try? result.get() else { return }

        await MainActor.run {
            isLoadingImages = true
        }

        var addedCount = 0
        var limitExceeded = false

        for url in urls {
            // Check limit before adding
            let currentCount = await MainActor.run {
                return song.sheetMusicImages.count
            }

            if currentCount >= 10 {
                limitExceeded = true
                break
            }

            // startAccessingSecurityScopedResource: returns false when no scope needed — proceed anyway
            let needsScope = url.startAccessingSecurityScopedResource()

            // Check if it's a PDF file
            if url.pathExtension.lowercased() == "pdf" {
                // Convert PDF pages to images
                let pdfImages = convertPDFToImages(url: url)

                for imageData in pdfImages {
                    let count = await MainActor.run {
                        return song.sheetMusicImages.count
                    }

                    if count >= 10 {
                        limitExceeded = true
                        break
                    }

                    await MainActor.run {
                        song.sheetMusicImages.append(imageData)
                        addedCount += 1
                    }
                }
            } else {
                // Load regular image data
                if let data = try? Data(contentsOf: url) {
                    await MainActor.run {
                        song.sheetMusicImages.append(data)
                        addedCount += 1
                    }
                }
            }

            if needsScope {
                url.stopAccessingSecurityScopedResource()
            }
        }

        await MainActor.run {
            if limitExceeded {
                showingImageLimitError = true
            }
            song.updatedAt = Date()
            try? modelContext.save()
            isLoadingImages = false
        }
    }

    /// PDF 파일을 고해상도 이미지로 변환
    private func convertPDFToImages(url: URL) -> [Data] {
        guard let document = PDFDocument(url: url) else { return [] }

        var images: [Data] = []
        let scale: CGFloat = 2.0 // 고해상도를 위한 스케일 (Retina 대응)

        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }

            let pageRect = page.bounds(for: .mediaBox)
            let scaledSize = CGSize(
                width: pageRect.width * scale,
                height: pageRect.height * scale
            )

            let renderer = UIGraphicsImageRenderer(size: scaledSize)

            let image = renderer.image { ctx in
                // 흰색 배경
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: scaledSize))

                // PDF → UIKit 좌표계 변환:
                // PDF는 좌하단 원점(Y↑), UIGraphicsImageRenderer는 좌상단 원점(Y↓)
                // translateBy(0, scaledSize.height) 후 scaleBy(scale, -scale) 로 정확히 매핑
                ctx.cgContext.translateBy(x: 0, y: scaledSize.height)
                ctx.cgContext.scaleBy(x: scale, y: -scale)
                page.draw(with: .mediaBox, to: ctx.cgContext)
            }

            // JPEG로 변환 (용량 최적화)
            if let jpegData = image.jpegData(compressionQuality: 0.85) {
                images.append(jpegData)
            }
        }

        return images
    }

    private func loadImagesFromPhotos(from items: [PhotosPickerItem]) async {
        await MainActor.run {
            isLoadingImages = true
        }

        var limitExceeded = false
        var firstNewImageIndex: Int? = nil  // 첫 이미지 인덱스 추적

        for item in items {
            // Check limit before adding
            let currentCount = await MainActor.run {
                return song.sheetMusicImages.count
            }

            if currentCount >= 10 {
                limitExceeded = true
                break
            }

            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    // 첫 번째 새 이미지의 인덱스 저장
                    if firstNewImageIndex == nil {
                        firstNewImageIndex = song.sheetMusicImages.count
                    }
                    song.sheetMusicImages.append(data)
                }
            }
        }

        await MainActor.run {
            if limitExceeded {
                showingImageLimitError = true
            }
            song.updatedAt = Date()
            try? modelContext.save()
            selectedItems = []
            isLoadingImages = false

            // 첫 번째 새 이미지를 자동으로 전체화면으로 열기
            if let index = firstNewImageIndex {
                selectedImageIndex = index
            }
        }
    }
}

struct ImageIndex: Identifiable {
    // 안정적인 id: UUID() 사용 시 song 변경 → 부모 재렌더링 → 새 UUID → sheet dismiss 버그
    var id: Int { value }
    let value: Int
}

struct ImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let song: Song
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
                                    ?? song.annotationCanvasSize(forImageIndex: index)
                            )
                            .tag(index)
                        } else if isAnnotating {
                            AnnotatableSheetMusicPageView(
                                image: uiImage,
                                imageIndex: index,
                                pins: song.pins(forImageIndex: index),
                                isAnnotating: true,
                                drawing: $currentDrawing,
                                onCanvasSizeResolved: { size in resolvedCanvasSizes[index] = size }
                            )
                            .tag(index)
                        } else {
                            ZoomableImageView(
                                image: uiImage,
                                pins: song.pins(forImageIndex: index),
                                annotationDrawing: annotationBuffer.hasEntry(forImageIndex: index)
                                    ? annotationBuffer.drawing(forImageIndex: index)
                                    : song.annotation(forImageIndex: index),
                                storedAnnotationCanvasSize: resolvedCanvasSizes[index]
                                    ?? song.annotationCanvasSize(forImageIndex: index)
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
                    // 핀 편집 토글
                    Button {
                        if isAnnotating { return }  // 필기 중에는 핀 편집 비활성
                        if !isEditingPins {
                            pinEditBuffer.pins = song.sectionPins
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : (isAnnotating ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDone.localized : LocalizedString.sheetMusicPinAdd.localized)
                }
                ToolbarItem(placement: .topBarLeading) {
                    // 필기 편집 토글
                    Button {
                        if isEditingPins { return }  // 핀 편집 중에는 필기 비활성
                        if isAnnotating {
                            // 필기 모드 종료: 현재 페이지 드로잉을 버퍼에 저장
                            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
                        } else {
                            // 필기 모드 시작: 버퍼 항목 우선, 없으면 모델에서 로드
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
                            .foregroundStyle(isAnnotating ? Color.accentGold : (isEditingPins ? .secondary.opacity(0.4) : .secondary))
                    }
                    .accessibilityLabel(isAnnotating ? "필기 완료" : "필기 추가")
                }
                // 필기 전체 삭제 (필기 모드일 때만 표시)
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
                    song.sectionPins = pinEditBuffer.pins
                    song.updatedAt = Date()
                    try? modelContext.save()
                }
            }
            .onChange(of: currentIndex) { _, newIndex in
                if isAnnotating {
                    // 페이지 이동 시 현재 드로잉 저장 후 새 페이지 드로잉 로드
                    // (isAnnotating 중 scrollDisabled로 페이지 이동 막혀 있으나 안전장치)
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
            .alert("필기 삭제", isPresented: $showClearAnnotationAlert) {
                Button("삭제", role: .destructive) {
                    currentDrawing = PKDrawing()
                    annotationBuffer.setDrawing(PKDrawing(), forImageIndex: currentIndex)
                }
                Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            } message: {
                Text("현재 페이지의 필기를 모두 삭제합니다.")
            }
        }
    }

    private func saveAndDismiss() {
        // 필기 버퍼 저장
        if isAnnotating {
            annotationBuffer.setDrawing(currentDrawing, forImageIndex: currentIndex)
        }
        song.saveAnnotations(from: annotationBuffer)
        // 캔버스 크기 저장 — 크로스 디바이스 필기 위치 재현용
        for (index, size) in resolvedCanvasSizes {
            song.setAnnotationCanvasSize(size, forImageIndex: index)
        }

        // 핀 버퍼 저장
        if isEditingPins {
            song.sectionPins = pinEditBuffer.pins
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

// MARK: - Section Structure Header
// 악보 뷰어 상단에 곡의 구조(순서)를 FlowLayout으로 줄바꿈해서 표시
// isEditingPins가 false일 때 safeAreaInset(top)에 노출됨
struct SectionStructureHeader: View {
    let sections: [SongSection]
    let modelContext: ModelContext

    private var sortedSections: [SongSection] {
        sections.sorted { $0.order < $1.order }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowLayout(spacing: 6, lineSpacing: 6) {
                ForEach(Array(sortedSections.enumerated()), id: \.element.id) { idx, section in
                    HStack(spacing: 4) {
                        let color = section.color(context: modelContext)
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

struct ZoomableImageView: View {
    let image: UIImage
    var pins: [SectionPin] = []
    var annotationDrawing: PKDrawing = PKDrawing()
    /// draw-time 캔버스 크기 — nil이면 현재 viewport 기반 fallback
    var storedAnnotationCanvasSize: CGSize? = nil
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width * max(1, scale),
                           height: geometry.size.height * max(1, scale))
                    .offset(offset)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                let delta = value / lastScale
                                lastScale = value
                                scale = min(max(scale * delta, 1), 4)
                            }
                            .onEnded { _ in
                                lastScale = 1.0
                                if scale < 1 {
                                    withAnimation(.spring()) {
                                        scale = 1
                                        offset = .zero
                                    }
                                }
                            }
                    )
                    .gesture(
                        DragGesture(minimumDistance: scale > 1 ? 0 : 50)
                            .onChanged { value in
                                if scale > 1 {
                                    offset = CGSize(
                                        width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height
                                    )
                                }
                            }
                            .onEnded { _ in
                                if scale > 1 {
                                    lastOffset = offset
                                }
                            }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring()) {
                            if scale > 1.0 {
                                scale = 1.0
                                offset = .zero
                                lastOffset = .zero
                            } else {
                                scale = 2.0
                            }
                        }
                    }
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)

                // 핀 + 필기 오버레이 — scale/offset에 맞춰 이미지와 함께 이동
                let containerSize = CGSize(
                    width: geometry.size.width * max(1, scale),
                    height: geometry.size.height * max(1, scale)
                )
                let imageRect = renderedImageRect(imageSize: image.size, in: containerSize)
                let centerX = geometry.size.width / 2 + offset.width
                let centerY = geometry.size.height / 2 + offset.height
                let frameTLX = centerX - containerSize.width / 2
                let frameTLY = centerY - containerSize.height / 2

                // 필기 오버레이 — draw-time imageRect 기준으로 크롭 후 display imageRect에 표시
                if !annotationDrawing.strokes.isEmpty {
                    let canvasSize = storedAnnotationCanvasSize ?? imageRect.size
                    let drawTimeImageRect = renderedImageRect(imageSize: image.size, in: canvasSize)
                    let annotationImage = annotationDrawing.image(
                        from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                        scale: UIScreen.main.scale
                    )
                    Image(uiImage: annotationImage)
                        .resizable()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: frameTLX + imageRect.midX, y: frameTLY + imageRect.midY)
                        .allowsHitTesting(false)
                }

                // 핀 오버레이
                ForEach(pins) { pin in
                    let pinX = frameTLX + imageRect.minX + pin.normalizedX * imageRect.width
                    let pinY = frameTLY + imageRect.minY + pin.normalizedY * imageRect.height
                    PinBadgeView(pin: pin)
                        .position(x: pinX, y: pinY)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}

#Preview {
    SheetMusicSection(song: Song(title: "Test"))
        .padding()
        .modelContainer(for: Song.self, inMemory: true)
}

