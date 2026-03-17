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
    @State private var currentSongIndex = 0
    @State private var scrollPosition: Int? = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?
    @State private var pdfURL: URL?
    @State private var showingExportError = false
    @State private var isExportingPDF = false
    @State private var shareURLToPresent: URL?
    @State private var isCreatingShare = false
    @State private var sharingError: Error?
    @State private var showingDuplicateSuccess = false
    @State private var duplicatedSetlistTitle: String?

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
            ToolbarItem(placement: .topBarTrailing) {
                Group {
                    if isEditing {
                        // 편집 모드: 완료 버튼 직접 표시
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
                    } else if isCreatingShare || isExportingPDF {
                        // 로딩 중: 스피너 표시
                        ProgressView()
                            .scaleEffect(0.8)
                            .tint(Color.accentGold)
                    } else {
                        // 기본 상태: 모든 액션을 하나의 메뉴로
                        Menu {
                            // 공유
                            Button {
                                Task { await createOrPresentShare() }
                            } label: {
                                Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                            }

                            // PDF 내보내기 (서브메뉴)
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
                                Label(LocalizedString.actionExportPDF.localized, systemImage: "arrow.down.doc")
                            }

                            // 악보 보기 (악보가 있을 때만)
                            if hasSheetMusic {
                                Button {
                                    showingSheetMusicView = true
                                } label: {
                                    Label(LocalizedString.setlistSheetMusicView.localized, systemImage: "music.note.list")
                                }
                            }

                            Divider()

                            // 콘티 복제
                            Button {
                                duplicateSetlist()
                            } label: {
                                Label(LocalizedString.setlistDuplicateAction.localized, systemImage: "doc.on.doc")
                            }

                            // 수정
                            Button {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    isEditing = true
                                }
                            } label: {
                                Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                            }
                        } label: {
                            Label(LocalizedString.setlistMoreMenuLabel.localized, systemImage: "ellipsis.circle")
                                .labelStyle(.iconOnly)
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.setlistMoreMenuLabel.localized)
                        .accessibilityHint(LocalizedString.setlistMoreMenuA11yHint.localized)
                    }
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
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(isPresented: $showingSheetMusicView) {
                        SetlistSheetMusicView(setlist: setlist)
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(isPresented: $showingSheetMusicView) {
                        SetlistSheetMusicView(setlist: setlist)
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                    }
            }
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
                    onComplete: { _ in
                        showingShareActivity = false
                        shareURLToPresent = nil
                    }
                )
            }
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
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 0).id("scrollTop")

                    VStack(spacing: Spacing.lg) {
                        SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                        Divider()
                        Text(LocalizedString.setlistSongListSectionHeader.localized)
                            .font(.titleSmall)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                    .padding(.top, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 0) {
                            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                SetlistSongDetailCard(
                                    index: index + 1,
                                    item: item,
                                    isEditing: isEditing,
                                    onDelete: { deleteItem(item) },
                                    isIPad: DeviceType.isIPad
                                )
                                .frame(width: pageWidth)
                                .id(index)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.paging)
                    .scrollPosition(id: $scrollPosition)
                    .frame(height: estimatedCardHeight(for: sortedItems.indices.contains(currentSongIndex) ? sortedItems[currentSongIndex] : nil))
                    .onAppear { showIndicatorTemporarily() }
                    .onChange(of: scrollPosition) { _, newIndex in
                        if let idx = newIndex {
                            currentSongIndex = idx
                            showIndicatorTemporarily()
                            proxy.scrollTo("scrollTop", anchor: .top)
                        }
                    }
                    .overlay(alignment: .bottom) {
                        if showPageIndicator && sortedItems.count > 1 {
                            HStack(spacing: 6) {
                                ForEach(0..<sortedItems.count, id: \.self) { i in
                                    Circle()
                                        .fill(i == currentSongIndex ? Color.accentGold : Color.accentGold.opacity(0.3))
                                        .frame(
                                            width: i == currentSongIndex ? 8 : 6,
                                            height: i == currentSongIndex ? 8 : 6
                                        )
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(.bottom, 8)
                            .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.3), value: showPageIndicator)
                }
            }
        }
    }

    // MARK: - Layout Helpers

    private var pageWidth: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
    }

    private func estimatedCardHeight(for item: SetlistItem?) -> CGFloat {
        guard let item = item else { return 400 }
        let cardPadding: CGFloat = 32
        let sectionSpacing = Spacing.lg
        var height: CGFloat = cardPadding

        // 제목 행
        height += 50 + sectionSpacing
        // 배지 행
        height += 30 + sectionSpacing

        // 구조
        if !(item.sections ?? []).isEmpty {
            height += 70 + sectionSpacing
        }

        // 악보
        if !item.sheetMusicImages.isEmpty,
           let firstData = item.sheetMusicImages.first,
           let uiImage = UIImage(data: firstData) {
            let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg
            let imageWidth = pageWidth - cardPadding - (paddingOffset * 2)
            let aspectRatio = uiImage.size.width / uiImage.size.height
            height += 28 + Spacing.sm + (imageWidth / aspectRatio) + sectionSpacing

            // 메모 (악보 블록 안)
            if let notes = item.notes, !notes.isEmpty {
                height += 28 + 60 + sectionSpacing
            }
        }

        return height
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

    private func showIndicatorTemporarily() {
        // 기존 타이머 취소
        hideTask?.cancel()

        // 인디케이터 표시
        withAnimation {
            showPageIndicator = true
        }

        // 2초 후 숨기기
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation {
                    showPageIndicator = false
                }
            }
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
    private func createOrPresentShare() async {
        isCreatingShare = true
        defer { isCreatingShare = false }

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSetlistToPublic(setlist: setlist, modelContext: modelContext)
            shareURLToPresent = shareURL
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
