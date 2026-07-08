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
    /// 가로 채움 모드(콘티 가로처럼): 추가/메모를 숨기고 악보를 카드 높이에 맞게 크게 표시
    var landscapeFill: Bool = false
    /// 읽기 전용(팀 곡 표시 등) — 사진 추가/삭제·메모 편집 숨김, 악보·핀·필기 표시는 유지. 기본 false.
    var isReadOnly: Bool = false

    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImageIndex: Int?
    @State private var deletingImageIndex: Int?
    @State private var notes: String = ""
    @State private var showFileImporter = false
    @FocusState private var isNotesFocused: Bool

    @State private var showingImageLimitError = false
    @State private var isLoadingImages = false
    @State private var isLoadingFiles = false
    /// 세로 악보 컨테이너의 실제 렌더 폭(카드 내부) — 높이 계산에 사용해 아래 빈 공간 방지
    @State private var portraitContentWidth: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
                // 카드(v2Card)가 이미 내부 패딩을 주므로 여기선 추가 인셋 0 — 악보가 카드 폭을 꽉 채우도록(최대폭)
                let paddingOffset: CGFloat = 0

                // 첫 번째 이미지의 aspect ratio를 기준으로 높이 계산 — 실제 측정 폭(portraitContentWidth) 사용해 아래 빈 공간 방지.
                // 측정 전 첫 프레임은 화면 폭으로 근사(fallback).
                let screenWidth = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
                let calculatedHeight: CGFloat = {
                    // 가로 채움: 헤더 공간만 빼고 악보가 카드 높이를 채우도록 크게
                    if landscapeFill { return max((availableHeight ?? 600) - 44, 200) }
                    if let firstImageData = song.sheetMusicImages.first,
                       let firstImage = UIImage(data: firstImageData) {
                        let aspectRatio = firstImage.size.height / firstImage.size.width
                        // 측정된 실제 폭이 있으면 그대로, 없으면 화면 폭 근사
                        let baseWidth = portraitContentWidth > 0
                            ? portraitContentWidth - (paddingOffset * 2)
                            : screenWidth - (paddingOffset * 2) - 32
                        let calculatedImageHeight = baseWidth * aspectRatio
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
                                    // 가로채움: 실제 카드 박스(너비×높이) 안에 전체가 보이도록 맞춤(콘티와 동일). 그 외엔 너비 채움.
                                    let fit: CGSize = landscapeFill
                                        ? aspectFit(uiImage.size, in: CGSize(width: imageWidth, height: geometry.size.height))
                                        : CGSize(width: imageWidth, height: imageWidth * (uiImage.size.height / max(uiImage.size.width, 1)))
                                    Button {
                                        isNotesFocused = false
                                        selectedImageIndex = index
                                    } label: {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: fit.width, height: fit.height)
                                            .overlay {
                                                let imagePins = song.pins(forImageIndex: index)
                                                let imageChordPins = song.chordPins(forImageIndex: index)
                                                let annotationDrawing = song.annotation(forImageIndex: index)
                                                if !imagePins.isEmpty || !imageChordPins.isEmpty || !annotationDrawing.strokes.isEmpty {
                                                    GeometryReader { geo in
                                                        let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                                                        // 필기 오버레이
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

                                                        // 섹션 핀 오버레이
                                                        ForEach(imagePins) { pin in
                                                            PinBadgeView(pin: pin, baseScale: 0.6)
                                                                .position(
                                                                    x: rect.minX + pin.normalizedX * rect.width,
                                                                    y: rect.minY + pin.normalizedY * rect.height
                                                                )
                                                                .allowsHitTesting(false)
                                                        }

                                                        // 코드 핀 오버레이
                                                        ForEach(imageChordPins) { pin in
                                                            ChordPinBadgeView(pin: pin, baseScale: 0.6)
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
                                            if !isReadOnly {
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
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(String(format: LocalizedString.sheetMusicImageOf.localized, index + 1, song.sheetMusicImages.count))
                                .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)
                                .scrollTransition { content, phase in
                                    content
                                        .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                }
                                // 가로채움: 아이템을 박스 폭에 맞춰 중앙 정렬(세로형 악보가 높이에 맞춰지면 좌우 여백을 균등 분배)
                                .frame(width: landscapeFill ? imageWidth : nil, alignment: .center)
                            }
                        }
                    }
                    .padding(.horizontal, paddingOffset)
                    .scrollTargetLayout()
                    .onChange(of: geometry.size.width, initial: true) { _, newWidth in
                        // 세로: 실제 폭을 반영해 컨테이너 높이를 정확히 맞춤(아래 빈 공간 제거)
                        if !landscapeFill { portraitContentWidth = newWidth }
                    }
                }
                .scrollTargetBehavior(.viewAligned)
                }
                // 가로채움: 카드 높이를 꽉 채움(그 안에서 악보 aspect-fit). 그 외: 계산된 높이.
                .frame(height: landscapeFill ? nil : calculatedHeight)
                .frame(maxHeight: landscapeFill ? .infinity : nil)
            }

            // 가로 채움 모드·읽기 전용에선 추가/메모 숨김 (악보·핀·필기 표시는 유지)
            // 단, 가로여도 악보가 없으면 추가 버튼을 노출 — 가로에서도 악보를 추가할 수 있게(세로 회전 불필요)
            if (!landscapeFill || song.sheetMusicImages.isEmpty) && !isReadOnly {
            // 악보 추가 버튼들
            HStack(spacing: 12) {
                // 사진 라이브러리 버튼
                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: 10,
                    matching: .images
                ) {
                    HStack(spacing: 6) {
                        if isLoadingImages {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .controlSize(.small)
                            Text(LocalizedString.sheetMusicAddFromSource.localized)
                        } else {
                            Image(systemName: "photo")
                                .font(.system(size: 13, weight: .semibold))
                            Text(LocalizedString.sheetMusicPhotoButton.localized)
                        }
                    }
                    .font(.cardSubtitle.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.brandAccent.opacity(0.12))
                    .foregroundStyle(Color.brandAccent)
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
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
                    HStack(spacing: 6) {
                        if isLoadingFiles {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .controlSize(.small)
                            Text(LocalizedString.sheetMusicAddFromSource.localized)
                        } else {
                            Image(systemName: "doc")
                                .font(.system(size: 13, weight: .semibold))
                            Text(LocalizedString.sheetMusicFileButton.localized)
                        }
                    }
                    .font(.cardSubtitle.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.brandAccent.opacity(0.12))
                    .foregroundStyle(Color.brandAccent)
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .disabled(isLoadingFiles)
                .accessibilityLabel(isLoadingFiles ? LocalizedString.sheetMusicAddFromSource.localized : LocalizedString.sheetMusicFileButton.localized)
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
            }  // if !landscapeFill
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

    /// 이미지를 box 안에 가로·세로 모두 들어오게 맞춘 크기(aspect 유지) — 콘티 상세와 동일.
    private func aspectFit(_ imageSize: CGSize, in box: CGSize) -> CGSize {
        guard imageSize.width > 0, imageSize.height > 0,
              box.width > 0, box.height > 0 else { return box }
        let scale = min(box.width / imageSize.width, box.height / imageSize.height)
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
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
            isLoadingFiles = true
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
            isLoadingFiles = false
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

#Preview {
    SheetMusicSection(song: Song(title: "Test"))
        .padding()
        .modelContainer(for: Song.self, inMemory: true)
}
