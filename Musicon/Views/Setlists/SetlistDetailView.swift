//
//  SetlistDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//  Updated on 2025-11-01 - Componentized inline views
//

import SwiftUI
import SwiftData
import CloudKit

// Components now imported from Components/Setlists/ and Components/Shared/
// - SetlistSongSimpleCard
// - SetlistSongDetailCard
// - ShareSheet
// - SetlistPDFRenderer

struct SetlistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let setlist: Setlist

    @State private var isEditing = false
    @State private var showingAddSong = false
    @State private var showingSheetMusicView = false
    @State private var showingShareSheet = false
    @State private var showingShareActivity = false
    @State private var pdfURL: URL?
    @State private var showingExportError = false
    @State private var isExportingPDF = false
    @State private var shareURLToPresent: URL?
    @State private var shareCardImage: UIImage?      // LPLinkMetadata 미리보기용 (OG 카드)
    @State private var shareDetailImage: UIImage?    // activityItems 전송용 (상세 카드)
    @State private var isCreatingShare = false
    @State private var sharingError: Error?
    @State private var showingDuplicateSuccess = false
    @State private var duplicatedSetlistTitle: String?
    @AppStorage("aiLabEnabled") private var aiLabEnabled: Bool = false
    @State private var showingAIAnalysis = false
    @State private var setlistAIViewModel = SetlistAIAnalysisViewModel()
    @State private var showAnnotationShareChoice = false  // 필기 포함 여부 선택 다이얼로그

    var sortedItems: [SetlistItem] {
        (setlist.items ?? []).sorted { $0.order < $1.order }
    }

    // 공유 시 표시할 제목: "콘티제목 (날짜)" 형식
    var setlistShareTitle: String {
        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "M/d"
            formatter.locale = Locale(identifier: "ko_KR")
            return "\(setlist.title) (\(formatter.string(from: date)))"
        }
        return setlist.title
    }

    // 악보가 있는지 확인
    var hasSheetMusic: Bool {
        sortedItems.contains { !$0.sheetMusicImages.isEmpty }
    }

    // 필기 데이터가 있는지 확인 (공유 시 포함 여부 선택에 사용)
    var hasAnnotations: Bool {
        sortedItems.contains { item in
            item.annotationDataPerImage.contains { !$0.isEmpty }
        }
    }

    var emptyStateView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "music.note.list")
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Color.accentGold.opacity(0.6))

            Text(LocalizedString.setlistSongsEmpty.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            Text(LocalizedString.setlistSongsEmptyDescription.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    var addSongButton: some View {
        Button {
            showingAddSong = true
        } label: {
            HStack {
                Image(systemName: "plus.circle")
                Text(LocalizedString.setlistSongsAdd.localized)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentGold.opacity(0.1))
            .foregroundStyle(Color.accentGold)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .accessibilityLabel(LocalizedString.setlistSongsAdd.localized)
        .accessibilityHint(LocalizedString.setlistSongsAdd.localized)
    }

    var body: some View {
        Group {
            if isEditing {
                editingListView
            } else if sortedItems.isEmpty {
                emptyContentView
            } else {
                songPagerView
            }
        }
        .navigationTitle(setlist.title)
        .navigationBarTitleDisplayMode(DeviceType.isIPad ? .inline : .large)
        .tint(Color.accentGold)
        .toolbar {
            if isEditing {
                // 편집 모드: 완료 버튼
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isEditing = false
                        }
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                    }
                    .accessibilityLabel(LocalizedString.actionDone.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistEditHintEnabled.localized)
                }
            } else if isCreatingShare || isExportingPDF {
                // 로딩 중: 스피너
                ToolbarItem(placement: .topBarTrailing) {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(Color.accentGold)
                }
            } else if DeviceType.isIPad {
                // iPad: 모든 액션을 개별 버튼으로 표시
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { isEditing = true }
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionEdit.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { duplicateSetlist() } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistDuplicateAction.localized)
                }
                if hasSheetMusic {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showingSheetMusicView = true } label: {
                            Image(systemName: "music.note.list")
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            exportToPDF(layout: .landscape2Column)
                        } label: {
                            Label(PDFLayout.landscape2Column.displayName, systemImage: PDFLayout.landscape2Column.icon)
                        }
                        Button {
                            exportToPDF(layout: .portrait1Column)
                        } label: {
                            Label(PDFLayout.portrait1Column.displayName, systemImage: PDFLayout.portrait1Column.icon)
                        }
                    } label: {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "doc")
                                .font(.body)
                            Text("PDF")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 2)
                                .padding(.vertical, 1)
                                .background(Color.accentGold, in: RoundedRectangle(cornerRadius: 2))
                                .offset(x: 4, y: 3)
                        }
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionExportPDF.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if hasAnnotations {
                            showAnnotationShareChoice = true
                        } else {
                            Task { await createOrPresentShare(includeAnnotations: false) }
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistShareAction.localized)
                }
            } else {
                // iPhone: iPad와 동일하게 개별 버튼으로 나열
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { isEditing = true }
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionEdit.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { duplicateSetlist() } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistDuplicateAction.localized)
                }
                if hasSheetMusic {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showingSheetMusicView = true } label: {
                            Image(systemName: "music.note.list")
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            exportToPDF(layout: .landscape2Column)
                        } label: {
                            Label(PDFLayout.landscape2Column.displayName, systemImage: PDFLayout.landscape2Column.icon)
                        }
                        Button {
                            exportToPDF(layout: .portrait1Column)
                        } label: {
                            Label(PDFLayout.portrait1Column.displayName, systemImage: PDFLayout.portrait1Column.icon)
                        }
                    } label: {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "doc")
                                .font(.body)
                            Text("PDF")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 2)
                                .padding(.vertical, 1)
                                .background(Color.accentGold, in: RoundedRectangle(cornerRadius: 2))
                                .offset(x: 4, y: 3)
                        }
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionExportPDF.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if hasAnnotations {
                            showAnnotationShareChoice = true
                        } else {
                            Task { await createOrPresentShare(includeAnnotations: false) }
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistShareAction.localized)
                }
            }
        }
        .alert(LocalizedString.setlistDuplicateAlertTitle.localized, isPresented: $showingDuplicateSuccess) {
            Button(LocalizedString.setlistDuplicateAlertConfirm.localized, role: .cancel) {}
        } message: {
            if let title = duplicatedSetlistTitle {
                Text(LocalizedString.setlistDuplicateSuccessMessage.localized(title))
            }
        }
        .sheet(isPresented: $showingAddSong) {
            AddSongToSetlistView(setlist: setlist)
        }
        // 악보 보기 모드 — NavigationStack push (실수 dismiss 방지)
        .navigationDestination(isPresented: $showingSheetMusicView) {
            SetlistSheetMusicView(setlist: setlist)
        }
        .sheet(isPresented: $showingShareSheet) {
            if let pdfURL = pdfURL {
                ShareSheet(items: [pdfURL])
            }
        }
        .alert(LocalizedString.alertPDFExportErrorTitle.localized, isPresented: $showingExportError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertPDFExportErrorMessage.localized)
        }
        .sheet(isPresented: $showingShareActivity) {
            if let shareURL = shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: setlistShareTitle,
                    subtitle: LocalizedString.setlistShareFromApp.localized,
                    previewImage: shareCardImage,
                    detailImage: shareDetailImage,
                    onComplete: { _ in
                        showingShareActivity = false
                        shareURLToPresent = nil
                        shareCardImage = nil
                        shareDetailImage = nil
                    }
                )
            }
        }
        .sheet(isPresented: $showingAIAnalysis) {
            SetlistAIAnalysisSheet(setlist: setlist, viewModel: setlistAIViewModel)
        }
        // 필기 포함 여부 선택 (필기 데이터가 있을 때만 표시됨)
        .confirmationDialog("필기를 공유에 포함할까요?", isPresented: $showAnnotationShareChoice, titleVisibility: .visible) {
            Button("필기 포함") {
                Task { await createOrPresentShare(includeAnnotations: true) }
            }
            Button("필기 미포함") {
                Task { await createOrPresentShare(includeAnnotations: false) }
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        } message: {
            Text("필기를 포함하면 받는 사람도 필기 내용을 볼 수 있습니다.")
        }
        .alert(LocalizedString.setlistShareErrorTitle.localized, isPresented: .constant(sharingError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                sharingError = nil
            }
        } message: {
            if let error = sharingError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)

                    if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                        Text(recoverySuggestion)
                            .font(.caption)
                    }
                }
            }
        }
        .overlay {
            if isExportingPDF {
                // 로딩 오버레이
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    VStack(spacing: 16) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(1.5)
                            .tint(.white)

                        Text(LocalizedString.alertPDFExportProgress.localized)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    .padding(32)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                    )
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isExportingPDF)
        .environment(\.editMode, isEditing ? .constant(.active) : .constant(.inactive))
    }

    // MARK: - Sub Views

    private var editingListView: some View {
        List {
            SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                SetlistSongSimpleCard(
                    index: index + 1,
                    item: item,
                    onDelete: { deleteItem(item) }
                )
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .onMove(perform: moveItem)

            addSongButton
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
    }

    private var emptyContentView: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                Divider()
                emptyStateView
                addSongButton
            }
            .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
        }
    }

    private var songPagerView: some View {
        SetlistSongPagerView(
            setlist: setlist,
            sortedItems: sortedItems,
            isEditing: $isEditing,
            onDeleteItem: { deleteItem($0) }
        )
    }

    private func moveItem(from: IndexSet, to: Int) {
        var items = sortedItems
        items.move(fromOffsets: from, toOffset: to)

        // 순서 재정렬
        for (index, item) in items.enumerated() {
            item.order = index
        }

        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    private func deleteItem(_ item: SetlistItem) {
        if let index = setlist.items?.firstIndex(where: { $0.id == item.id }) {
            setlist.items?.remove(at: index)
            modelContext.delete(item)

            // 순서 재정렬
            for (index, item) in sortedItems.enumerated() {
                item.order = index
            }

            setlist.updatedAt = Date()
            try? modelContext.save()
        }
    }

    private func exportToPDF(layout: PDFLayout) {
        isExportingPDF = true

        Task { @MainActor in
            let pdfRenderer = SetlistPDFRenderer(setlist: setlist)
            let url = pdfRenderer.generatePDF(layout: layout)

            isExportingPDF = false

            if let url = url {
                pdfURL = url
                showingShareSheet = true
                AppReviewManager.shared.didExportPDF()
            } else {
                showingExportError = true
            }
        }
    }

    // MARK: - Duplication Methods

    private func duplicateSetlist() {
        // 새 제목 생성 (원본 제목 + " 복사본")
        let newTitle = "\(setlist.title)\(LocalizedString.setlistDuplicateSuffix.localized)"

        // 새 세트리스트 생성
        let newSetlist = Setlist(
            title: newTitle,
            performanceDate: setlist.performanceDate,
            notes: setlist.notes
        )

        // 세트리스트 아이템들 복제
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

            // 섹션들 복제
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
            // 복제 실패 시 조용히 처리 (UI 피드백 없음)
        }
    }

    // MARK: - Sharing Methods

    @MainActor
    private func generateShareImages() -> (preview: UIImage?, detail: UIImage?) {
        let previewRenderer = ImageRenderer(content:
            SetlistShareCardView(setlist: setlist, sortedItems: sortedItems)
        )
        previewRenderer.scale = 2.0

        let detailRenderer = ImageRenderer(content:
            SetlistShareDetailView(setlist: setlist, sortedItems: sortedItems)
        )
        detailRenderer.scale = 2.0

        return (previewRenderer.uiImage, detailRenderer.uiImage)
    }

    @MainActor
    private func createOrPresentShare(includeAnnotations: Bool = false) async {
        isCreatingShare = true
        defer { isCreatingShare = false }

        let images = generateShareImages()

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSetlistToPublic(setlist: setlist, modelContext: modelContext, includeAnnotations: includeAnnotations)
            shareURLToPresent = shareURL
            shareCardImage = images.preview
            shareDetailImage = images.detail
            showingShareActivity = true
        } catch {
            sharingError = error
        }
    }
}

// Components extracted to Components/Setlists/ and Components/Shared/

#Preview {
    NavigationStack {
        SetlistDetailView(setlist: Setlist(
            title: "주일 예배",
            performanceDate: Date(),
            notes: "테스트 메모"
        ))
    }
    .modelContainer(for: Setlist.self, inMemory: true)
}
