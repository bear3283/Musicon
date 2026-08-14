//
//  SetlistDetailViewModel.swift
//  Musicon
//
//  SetlistDetailView의 UI 상태와 비즈니스 로직을 분리한 ViewModel.
//
//  데이터 안전성 설계 원칙:
//  - @MainActor: 모든 SwiftData 작업을 메인 스레드에서 수행
//  - SwiftData 모델(Setlist, SetlistItem)은 직접 저장하지 않고 메서드 파라미터로 전달
//  - ModelContext는 저장하지 않고 메서드 파라미터로 전달 → 스레딩 이슈 방지
//  - 모델 프로퍼티를 복사하지 않음 → SwiftData의 자동 변경 감지 유지
//

import SwiftUI
import SwiftData

@Observable
@MainActor
final class SetlistDetailViewModel {

    // MARK: - UI State

    var isEditing = false
    var showingAddSong = false
    var showingSheetMusicView = false
    var showingShareSheet = false
    var showingShareActivity = false
    var pdfURL: URL?
    var showingExportError = false
    var isExportingPDF = false
    var shareURLToPresent: URL?
    var shareCardImage: UIImage?
    var shareDetailImage: UIImage?
    var isCreatingShare = false
    var sharingError: Error?
    var showingDuplicateSuccess = false
    var duplicatedSetlistTitle: String?
    var showDuplicateOptionsSheet = false
    var duplicateIncludePins = true
    var duplicateIncludeAnnotations = true

    // MARK: - Item Management

    /// 곡 순서 재정렬
    /// - Note: setlist.items가 참조 타입이므로 순서 변경이 SwiftData에 자동 반영됨
    func moveItem(from: IndexSet, to: Int, sortedItems: [SetlistItem], setlist: Setlist, modelContext: ModelContext) {
        var items = sortedItems
        items.move(fromOffsets: from, toOffset: to)

        for (index, item) in items.enumerated() {
            item.order = index
        }

        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    /// 곡 삭제
    func deleteItem(_ item: SetlistItem, sortedItems: [SetlistItem], setlist: Setlist, modelContext: ModelContext) {
        guard let index = setlist.items?.firstIndex(where: { $0.id == item.id }) else { return }
        setlist.items?.remove(at: index)
        modelContext.delete(item)

        for (idx, remaining) in sortedItems.filter({ $0.id != item.id }).enumerated() {
            remaining.order = idx
        }

        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    // MARK: - PDF Export

    /// PDF 내보내기
    func exportToPDF(setlist: Setlist, layout: PDFLayout, modelContext: ModelContext) {
        isExportingPDF = true

        Task { @MainActor in
            let pdfRenderer = SetlistPDFRenderer(setlist: setlist, modelContext: modelContext)
            let url = pdfRenderer.generatePDF(layout: layout)

            isExportingPDF = false

            if let url {
                pdfURL = url
                showingShareSheet = true
                AppReviewManager.shared.didExportPDF()
            } else {
                showingExportError = true
            }
        }
    }

    // MARK: - Duplication

    /// 콘티 복제 (핀/필기 선택 포함)
    func duplicateSetlist(
        _ setlist: Setlist,
        sortedItems: [SetlistItem],
        includePins: Bool,
        includeAnnotations: Bool,
        modelContext: ModelContext
    ) {
        let newTitle = "\(setlist.title)\(LocalizedString.setlistDuplicateSuffix.localized)"

        let newSetlist = Setlist(
            title: newTitle,
            performanceDate: setlist.performanceDate,
            notes: setlist.notes
        )

        var newItems: [SetlistItem] = []
        for item in sortedItems {
            let newItem = SetlistItem(
                order: item.order,
                title: item.title,
                key: item.key,
                tempo: item.tempo,
                timeSignature: item.timeSignature,
                notes: item.notes,
                youtubeLink: item.youtubeLink,
                sheetMusicImages: item.sheetMusicImages
            )
            newItem.originalSong = item.originalSong
            newItem.setlist = newSetlist

            if includePins {
                newItem.sectionPinsJSON = item.sectionPinsJSON
                newItem.chordPinsJSON = item.chordPinsJSON
            }
            if includeAnnotations {
                newItem.annotationDataPerImage = item.annotationDataPerImage
                newItem.annotationCanvasSizesJSON = item.annotationCanvasSizesJSON
            }

            var newSections: [SetlistItemSection] = []
            for section in (item.sections ?? []).sorted(by: { $0.order < $1.order }) {
                let newSection = SetlistItemSection(
                    type: section.type ?? .verse,
                    order: section.order,
                    customLabel: section.customLabel,
                    customName: section.customName
                )
                newSection.setlistItem = newItem
                newSections.append(newSection)
                modelContext.insert(newSection)
            }
            newItem.sections = newSections

            newItems.append(newItem)
            modelContext.insert(newItem)
        }

        newSetlist.items = newItems
        modelContext.insert(newSetlist)

        do {
            try modelContext.save()
            duplicatedSetlistTitle = newTitle
            showingDuplicateSuccess = true
        } catch {
            // 복제 실패 — 조용히 처리
        }
    }

    // MARK: - Sharing

    /// 공유 카드 이미지 생성 (미리보기 + 상세)
    func generateShareImages(
        setlist: Setlist,
        sortedItems: [SetlistItem],
        modelContext: ModelContext
    ) -> (preview: UIImage?, detail: UIImage?) {
        let previewRenderer = ImageRenderer(content:
            SetlistShareCardView(setlist: setlist, sortedItems: sortedItems)
        )
        previewRenderer.scale = 2.0

        return (previewRenderer.uiImage, renderDetail(setlist: setlist, sortedItems: sortedItems, modelContext: modelContext))
    }

    /// 상세 카드 렌더링.
    /// 곡·악보가 많으면 2배 스케일 캔버스가 CGContext 높이 한계(약 32,767px)를 넘어
    /// uiImage가 nil이 될 수 있으므로, 실패하면 1배로 한 번 더 시도한다.
    /// (그냥 nil을 넘기면 조용히 이미지 없이 공유된다)
    private func renderDetail(
        setlist: Setlist,
        sortedItems: [SetlistItem],
        modelContext: ModelContext
    ) -> UIImage? {
        for scale in [2.0, 1.0] as [CGFloat] {
            // ImageRenderer는 환경을 상속하지 않으므로 커스텀 섹션 색상 조회용 context를 직접 전달
            let renderer = ImageRenderer(content:
                SetlistShareDetailView(setlist: setlist, sortedItems: sortedItems, modelContext: modelContext)
            )
            renderer.scale = scale
            if let image = renderer.uiImage {
                return image
            }
        }
        return nil
    }

    /// CloudKit Public DB에 콘티 내보내기 후 공유 시트 표시
    func createOrPresentShare(
        setlist: Setlist,
        sortedItems: [SetlistItem],
        includeAnnotations: Bool,
        includePins: Bool,
        modelContext: ModelContext
    ) async {
        isCreatingShare = true
        defer { isCreatingShare = false }

        let images = generateShareImages(setlist: setlist, sortedItems: sortedItems, modelContext: modelContext)

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSetlistToPublic(
                setlist: setlist,
                modelContext: modelContext,
                includeAnnotations: includeAnnotations,
                includePins: includePins
            )
            shareURLToPresent = shareURL
            shareCardImage = images.preview
            shareDetailImage = images.detail
            showingShareActivity = true
        } catch {
            sharingError = error
        }
    }
}
