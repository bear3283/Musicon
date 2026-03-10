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
    @State private var isHeaderCollapsed = false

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
                // 편집 모드: 전체 스크롤 가능한 리스트
                List {
                    // 콘티 정보 섹션
                    Section {
                        SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: 0, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 구분선
                    Section {
                        Divider()
                    }
                    .listRowInsets(EdgeInsets(top: Spacing.md, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.md, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 곡 목록 헤더
                    Section {
                        Text(LocalizedString.setlistSongs.localized)
                            .font(.headline)
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: DeviceType.isIPad ? 4 : Spacing.md, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 곡 목록 (드래그 가능)
                    if sortedItems.isEmpty {
                        Section {
                            emptyStateView
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    } else {
                        Section {
                            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                SetlistSongSimpleCard(
                                    index: index + 1,
                                    item: item,
                                    onDelete: {
                                        deleteItem(item)
                                    }
                                )
                                .listRowInsets(EdgeInsets(top: Spacing.xs, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.xs, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                            .onMove { from, to in
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    moveItem(from: from, to: to)
                                }
                            }
                        }
                    }

                    // 곡 추가 버튼
                    Section {
                        addSongButton
                    }
                    .listRowInsets(EdgeInsets(top: Spacing.xs, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.xs, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
            } else {
                // 일반 모드: 전체 페이지 스크롤
                if sortedItems.isEmpty {
                    // 빈 상태
                    VStack {
                        Spacer()

                        VStack(alignment: .leading, spacing: 24) {
                            SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                            Divider()
                            Text(LocalizedString.setlistSongs.localized)
                                .font(.headline)
                        }
                        .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                        emptyStateView

                        addSongButton
                            .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                        Spacer()
                    }
                } else {
                    // 곡이 있는 경우: 접기 가능한 헤더 + TabView
                    VStack(spacing: 0) {
                        // 접기/펼치기 가능한 헤더
                        if !isHeaderCollapsed {
                            VStack(alignment: .leading, spacing: 16) {
                                SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                                Divider()
                                HStack {
                                    Text(LocalizedString.setlistSongs.localized)
                                        .font(.headline)
                                    Spacer()
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            isHeaderCollapsed = true
                                        }
                                    } label: {
                                        Image(systemName: "chevron.up")
                                            .font(.caption)
                                            .foregroundStyle(Color.textSecondary)
                                    }
                                }
                            }
                            .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                            .padding(.top, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                            .padding(.bottom, Spacing.sm)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        } else {
                            // 헤더 접힌 상태: 펼치기 버튼
                            Button {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    isHeaderCollapsed = false
                                }
                            } label: {
                                Image(systemName: "chevron.down")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                            }
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        // TabView가 나머지 공간 채움
                        TabView(selection: $currentSongIndex) {
                            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                SetlistSongDetailCard(
                                    index: index + 1,
                                    item: item,
                                    isEditing: isEditing,
                                    onDelete: {
                                        deleteItem(item)
                                    },
                                    isIPad: DeviceType.isIPad
                                )
                                .frame(maxHeight: .infinity, alignment: .top)
                                .tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .onChange(of: currentSongIndex) { _, _ in
                            showIndicatorTemporarily()
                        }
                        .onAppear {
                            showIndicatorTemporarily()
                        }
                        .overlay(alignment: .bottom) {
                            if showPageIndicator && sortedItems.count > 1 {
                                HStack(spacing: 8) {
                                    ForEach(0..<sortedItems.count, id: \.self) { index in
                                        Circle()
                                            .fill(index == currentSongIndex ? Color.white : Color.white.opacity(0.5))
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
                        }
                    }
                }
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
                                Label("콘티 복제", systemImage: "doc.on.doc")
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
                            Label("더보기", systemImage: "ellipsis.circle")
                                .labelStyle(.iconOnly)
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel("더보기 메뉴")
                        .accessibilityHint("공유, PDF, 악보보기, 복제, 수정 옵션")
                    }
                }
            }
        }
        .alert("콘티 복제 완료", isPresented: $showingDuplicateSuccess) {
            Button("확인", role: .cancel) {}
        } message: {
            if let title = duplicatedSetlistTitle {
                Text("'\(title)' 콘티가 생성되었습니다.\n콘티 목록에서 확인하세요.")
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
                ShareSheet(url: pdfURL, title: setlist.title, subtitle: "Musicon PDF")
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
                    subtitle: "Musicon에서 공유됨",
                    onComplete: { _ in
                        showingShareActivity = false
                        shareURLToPresent = nil
                    }
                )
            }
        }
        .alert("공유 오류", isPresented: .constant(sharingError != nil)) {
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
        let newTitle = "\(setlist.title) 복사본"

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
