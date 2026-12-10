//
//  TeamContentBrowserView.swift
//  Musicon
//
//  팀 곡·콘티·폴더 통합 브라우저 (P3, R5) — 폴더로 진입하며 곡/콘티를 함께 표시.
//  권한(editContent/manageFolders)에 따라 추가·삭제 노출. 변경 후 CloudKit 동기화.
//  다중선택 모드로 곡/콘티를 내 개인 라이브러리(저장소 A)로 일괄 가져오기 지원.
//

import SwiftUI
import SwiftData

struct TeamContentBrowserView: View {
    @Environment(\.modelContext) private var teamContext   // 저장소 B

    let teamID: UUID
    /// 진입 시 받은 멤버십(초기값). 실제 권한은 liveMembership으로 화면에 머무는 동안 다시 해석한다.
    let membership: TeamMembership?
    /// 현재 폴더(nil = 루트)
    var folder: TeamFolder? = nil
    /// 진입 시 표시할 탭(하위 폴더가 상위와 같은 탭을 유지하도록)
    var initialTab: TeamContentTab = .songs

    @State private var folders: [TeamFolder] = []
    @State private var songs: [TeamSong] = []
    @State private var setlists: [TeamSetlist] = []

    @State private var contentTab: TeamContentTab = .songs
    @State private var didInitTab = false

    @State private var showingAddPicker = false
    @State private var showingCreateFolder = false
    @State private var newFolderName = ""

    // 다중선택(가져오기) — 곡/콘티는 별개 Set으로 추적해 탭을 넘나들며 선택 가능.
    @State private var isSelecting = false
    @State private var selectedSongIDs: Set<UUID> = []
    @State private var selectedSetlistIDs: Set<UUID> = []
    @State private var showingImportSuccess = false
    @State private var importedSongCount = 0
    @State private var importedSetlistCount = 0

    @State private var searchText = ""

    /// 화면 진입·동기화 후 다시 해석한 내 멤버십. 부모가 넘긴 값이 동기화 전(nil)이었어도 회복된다.
    @State private var liveMembership: TeamMembership?
    @ObservedObject private var sync = TeamSyncService.shared
    private var currentMembership: TeamMembership? { liveMembership ?? membership }

    // 정렬은 '팀에 추가' 피커와 키를 공유 → 고른 순서 그대로 양쪽에 보인다
    @AppStorage(TeamLibraryPrefKey.songSort) private var songSort: SongSortOption = .titleAsc
    @AppStorage(TeamLibraryPrefKey.setlistSort) private var setlistSort: SetlistSortOption = .createdAtDesc

    private var canEdit: Bool { currentMembership?.can(.editContent) ?? false }
    private var canManageFolders: Bool { currentMembership?.can(.manageFolders) ?? false }

    // MARK: - 검색 + 정렬 적용

    private var visibleSongs: [TeamSong] {
        var result = songs
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.key?.localizedStandardContains(searchText) ?? false) ||
                ($0.notes?.localizedStandardContains(searchText) ?? false)
            }
        }
        return result.sorted(using: songSort)
    }

    private var visibleSetlists: [TeamSetlist] {
        var result = setlists
        if !searchText.isEmpty {
            result = result.filter { setlist in
                setlist.title.localizedStandardContains(searchText) ||
                (setlist.items ?? []).contains { $0.title.localizedStandardContains(searchText) }
            }
        }
        return result.sorted(using: setlistSort)
    }

    /// 검색 중에는 폴더를 숨긴다 — 검색은 현재 폴더의 항목을 좁히는 용도
    private var visibleFolders: [TeamFolder] {
        searchText.isEmpty ? folders : []
    }

    /// 선택 가능한 항목(곡·콘티 중 하나라도) 존재 여부 — 선택 버튼 노출 조건.
    private var hasSelectableItems: Bool { !songs.isEmpty || !setlists.isEmpty }
    private var selectedCount: Int { selectedSongIDs.count + selectedSetlistIDs.count }

    /// 현재 탭에 표시할 항목이 없는지. 선택 모드에서는 폴더를 숨기므로 항목만 판단.
    private var isCurrentTabEmpty: Bool {
        let itemsEmpty = contentTab == .songs ? visibleSongs.isEmpty : visibleSetlists.isEmpty
        if isSelecting { return itemsEmpty }
        return visibleFolders.isEmpty && itemsEmpty
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            VStack(spacing: 0) {
                // 곡 / 콘티 탭 (메인 앱과 동일하게 분리해 관리)
                Picker("", selection: $contentTab) {
                    Text(LocalizedString.teamTabSongs.localized).tag(TeamContentTab.songs)
                    Text(LocalizedString.teamTabSetlists.localized).tag(TeamContentTab.setlists)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.sm)
                .padding(.bottom, Spacing.xs)

                // 툴바 '+'는 iPad(검색창이 툴바로 올라가는 레이아웃)에서 가려질 수 있어
                // 본문에도 항상 보이는 추가 버튼/권한 안내를 둔다.
                if !isSelecting && searchText.isEmpty {
                    libraryActionBar
                }

                if isCurrentTabEmpty {
                    emptyState
                } else {
                    contentList
                }
            }
        }
        .navigationTitle(folder?.name ?? LocalizedString.teamMenuLibrary.localized)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: contentTab == .songs
                        ? LocalizedString.songsSearch.localized
                        : LocalizedString.setlistsSearch.localized)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: Spacing.sm) {
                    if !isSelecting && hasSelectableItems {
                        sortMenu
                    }

                    if hasSelectableItems {
                        Button {
                            withAnimation(MusiconMotion.transition) {
                                if isSelecting { exitSelection() } else { isSelecting = true }
                            }
                        } label: {
                            Image(systemName: isSelecting ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(isSelecting ? Color.secondary : Color.brandAccent)
                        }
                        .accessibilityLabel((isSelecting ? LocalizedString.teamSelectionCancel : LocalizedString.teamSelectionStart).localized)
                        .sensoryFeedback(MusiconHaptic.selection, trigger: isSelecting)
                    }

                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if isSelecting && selectedCount > 0 {
                selectionActionBar
            }
        }
        .sheet(isPresented: $showingAddPicker, onDismiss: reload) {
            AddToTeamPicker(
                teamID: teamID,
                folderID: folder?.id,
                initialMode: contentTab == .songs ? .song : .setlist
            ) {
                Task { await syncAfterChange() }
            }
        }
        .alert(LocalizedString.teamFolderCreate.localized, isPresented: $showingCreateFolder) {
            TextField(LocalizedString.teamFolderName.localized, text: $newFolderName)
            Button(LocalizedString.actionCancel.localized, role: .cancel) { newFolderName = "" }
            Button(LocalizedString.teamCreateAction.localized) { createFolder() }
        }
        .alert(LocalizedString.teamImportSuccessTitle.localized, isPresented: $showingImportSuccess) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(importSuccessMessage)
        }
        .onAppear {
            if !didInitTab { contentTab = initialTab; didInitTab = true }
            reload()
        }
        .onChange(of: sync.isSyncing) { _, syncing in
            if !syncing { reload() }
        }
    }

    /// 곡/콘티 목록과 동일한 정렬 메뉴 패턴. 현재 탭에 맞는 옵션만 노출.
    @ViewBuilder
    private var sortMenu: some View {
        Menu {
            if contentTab == .songs {
                ForEach(SongSortOption.allCases) { option in
                    Button {
                        songSort = option
                    } label: {
                        Label(option.localizedName,
                              systemImage: songSort == option ? "checkmark" : option.iconName)
                    }
                }
            } else {
                ForEach(SetlistSortOption.allCases) { option in
                    Button {
                        setlistSort = option
                    } label: {
                        Label(option.localizedName,
                              systemImage: setlistSort == option ? "checkmark" : option.iconName)
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down.circle")
                .foregroundStyle(Color.brandAccent)
        }
    }

    // MARK: - Content List

    /// 폴더(공통) + 현재 탭(곡/콘티) 항목. 개인 목록과 동일한 카드 스타일.
    /// 선택 모드에서는 폴더를 숨기고, 곡/콘티 행을 탭으로 선택 가능하게 전환.
    private var contentList: some View {
        List(selection: isSelecting
             ? (contentTab == .songs ? $selectedSongIDs : $selectedSetlistIDs)
             : .constant(Set<UUID>())) {
            if !isSelecting && !visibleFolders.isEmpty {
                Section(LocalizedString.teamSectionFolders.localized) {
                    ForEach(visibleFolders) { f in
                        NavigationLink {
                            TeamContentBrowserView(teamID: teamID, membership: currentMembership, folder: f, initialTab: contentTab).teamStore()
                        } label: {
                            folderRow(f)
                        }
                        .swipeActions {
                            if canManageFolders {
                                Button(role: .destructive) { deleteFolder(f) } label: {
                                    Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                }
                            }
                        }
                        .modifier(TeamContentRowStyle())
                    }
                }
            }

            if contentTab == .songs {
                if !visibleSongs.isEmpty {
                    Section(LocalizedString.teamTabSongs.localized) {
                        ForEach(visibleSongs) { s in
                            Group {
                                if isSelecting {
                                    TeamSongRowView(song: s).tag(s.id)
                                } else {
                                    NavigationLink {
                                        TeamSongDetailView(song: s, membership: currentMembership).teamStore()
                                    } label: {
                                        TeamSongRowView(song: s)
                                    }
                                    .swipeActions {
                                        if currentMembership?.can(.deleteContent) ?? false {
                                            Button(role: .destructive) { deleteSong(s) } label: {
                                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                            }
                                        }
                                    }
                                }
                            }
                            .modifier(TeamContentRowStyle())
                        }
                    }
                }
            } else {
                if !visibleSetlists.isEmpty {
                    Section(LocalizedString.teamTabSetlists.localized) {
                        ForEach(visibleSetlists) { sl in
                            Group {
                                if isSelecting {
                                    TeamSetlistRowView(setlist: sl).tag(sl.id)
                                } else {
                                    NavigationLink {
                                        TeamSetlistDetailView(setlist: sl, membership: currentMembership).teamStore()
                                    } label: {
                                        TeamSetlistRowView(setlist: sl)
                                    }
                                    .swipeActions {
                                        if currentMembership?.can(.deleteContent) ?? false {
                                            Button(role: .destructive) { deleteSetlist(sl) } label: {
                                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                            }
                                        }
                                    }
                                }
                            }
                            .modifier(TeamContentRowStyle())
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, isSelecting ? .constant(.active) : .constant(.inactive))
    }

    // MARK: - Selection Action Bar (가져오기)

    /// 개인 목록(SongListView)의 선택 액션 바와 동일한 형태 — 선택 개수 + 현재 탭 전체선택 + 가져오기.
    private var selectionActionBar: some View {
        HStack(spacing: 10) {
            Text(LocalizedString.teamSelectionCount.localized(selectedCount))
                .font(.cardSubtitle)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 4)

            Button {
                toggleSelectAllCurrentTab()
            } label: {
                Text((isCurrentTabAllSelected ? LocalizedString.teamSelectionDeselectTab : LocalizedString.teamSelectionSelectTab).localized)
                    .font(.cardSubtitle)
                    .lineLimit(1)
                    .fixedSize()
            }
            .disabled(currentTabIDs.isEmpty)

            Button {
                importSelected()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.down")
                    Text(LocalizedString.teamImportAction.localized(selectedCount))
                }
                .font(.cardSubtitle.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(LinearGradient.accentGlow)
                .clipShape(Capsule())
                .ambientShadow(color: .brandAccent, intensity: 0.8)
                .fixedSize()
            }
            .disabled(selectedCount == 0)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .musicGlass(radius: 0)
    }

    // MARK: - Rows

    private func folderRow(_ f: TeamFolder) -> some View {
        Label {
            Text(f.name).foregroundStyle(Color.textPrimary)
        } icon: {
            Image(systemName: f.iconName).foregroundStyle(Color(hex: f.colorHex))
        }
    }

    /// 추가 권한이 있으면 "내 곡/콘티 추가"·"폴더 만들기" 버튼, 없으면 이유 안내.
    @ViewBuilder
    private var libraryActionBar: some View {
        if canEdit || canManageFolders {
            HStack(spacing: Spacing.sm) {
                if canEdit {
                    Button { showingAddPicker = true } label: {
                        Label(contentTab == .songs
                              ? LocalizedString.teamLibraryAddMySongs.localized
                              : LocalizedString.teamLibraryAddMySetlists.localized,
                              systemImage: "plus.circle.fill")
                            .font(.labelMedium.weight(.semibold))
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Capsule().fill(Color.brandAccent))
                            .foregroundStyle(.white)
                    }
                }
                if canManageFolders {
                    Button { showingCreateFolder = true } label: {
                        Label(LocalizedString.teamFolderCreate.localized, systemImage: "folder.badge.plus")
                            .font(.labelMedium.weight(.semibold))
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Capsule().fill(Color.brandAccent.opacity(0.12)))
                            .foregroundStyle(Color.brandAccent)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
        } else {
            HStack(alignment: .top, spacing: Spacing.sm) {
                Image(systemName: currentMembership == nil ? "person.crop.circle.badge.questionmark" : "lock")
                    .foregroundStyle(Color.textSecondary)
                Text(currentMembership == nil
                     ? LocalizedString.teamPermUnknown.localized
                     : LocalizedString.teamLibraryNoAddPermission.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
        }
    }

    private var emptyState: some View {
        // 검색 중이면 "없다"가 아니라 "검색 결과가 없다" — 추가 버튼도 숨긴다
        let isSearching = !searchText.isEmpty
        // 탭·권한별로 완성된 문장을 고른다. "\(종류)을(를) 추가"처럼 조각을 잇지 않는 이유는
        // 조사가 한국어에만 있고, 어순이 다른 언어에서 자연스러운 문장이 안 나오기 때문.
        let emptyMessage: String = {
            if isSearching { return LocalizedString.teamSearchNoResult.localized }
            switch (contentTab, canEdit) {
            case (.songs, true):     return LocalizedString.teamLibraryEmptySongsCanEdit.localized
            case (.songs, false):    return LocalizedString.teamLibraryEmptySongs.localized
            case (.setlists, true):  return LocalizedString.teamLibraryEmptySetlistsCanEdit.localized
            case (.setlists, false): return LocalizedString.teamLibraryEmptySetlists.localized
            }
        }()
        return VStack(spacing: Spacing.md) {
            Spacer()
            Image(systemName: isSearching
                  ? "magnifyingglass"
                  : (contentTab == .songs ? "music.note" : "music.note.list"))
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.brandAccent)
            Text(emptyMessage)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Selection Helpers

    /// 현재 탭에 표시 중인 항목 ID 목록(전체선택 대상).
    private var currentTabIDs: [UUID] {
        contentTab == .songs ? songs.map(\.id) : setlists.map(\.id)
    }

    /// 현재 탭 항목이 모두 선택됐는지.
    private var isCurrentTabAllSelected: Bool {
        let ids = Set(currentTabIDs)
        guard !ids.isEmpty else { return false }
        let selected = contentTab == .songs ? selectedSongIDs : selectedSetlistIDs
        return ids.isSubset(of: selected)
    }

    private func toggleSelectAllCurrentTab() {
        let ids = Set(currentTabIDs)
        if contentTab == .songs {
            if ids.isSubset(of: selectedSongIDs) { selectedSongIDs.subtract(ids) }
            else { selectedSongIDs.formUnion(ids) }
        } else {
            if ids.isSubset(of: selectedSetlistIDs) { selectedSetlistIDs.subtract(ids) }
            else { selectedSetlistIDs.formUnion(ids) }
        }
    }

    private func exitSelection() {
        isSelecting = false
        selectedSongIDs.removeAll()
        selectedSetlistIDs.removeAll()
    }

    private var importSuccessMessage: String {
        var parts: [String] = []
        if importedSongCount > 0 {
            parts.append(LocalizedString.teamImportCountSongs.localized(importedSongCount))
        }
        if importedSetlistCount > 0 {
            parts.append(LocalizedString.teamImportCountSetlists.localized(importedSetlistCount))
        }
        let what = parts.joined(separator: ", ")
        return LocalizedString.teamImportSuccessMessage.localized(what)
    }

    /// 선택한 팀 곡/콘티를 내 개인 라이브러리(저장소 A)로 일괄 복제. 저장은 마지막에 한 번만.
    private func importSelected() {
        let ctx = MusiconApp.sharedModelContainer.mainContext
        let songsToImport = songs.filter { selectedSongIDs.contains($0.id) }
        let setlistsToImport = setlists.filter { selectedSetlistIDs.contains($0.id) }
        for s in songsToImport { TeamContentService.importSongToPersonal(s, into: ctx) }
        for sl in setlistsToImport { TeamContentService.importSetlistToPersonal(sl, into: ctx) }
        try? ctx.save()

        importedSongCount = songsToImport.count
        importedSetlistCount = setlistsToImport.count
        withAnimation(MusiconMotion.transition) { exitSelection() }
        showingImportSuccess = true
    }

    // MARK: - Data

    private func reload() {
        liveMembership = TeamService(context: teamContext).resolveMyMembership(teamID: teamID)
        let service = TeamContentService(context: teamContext)
        folders = service.folders(teamID: teamID, parentID: folder?.id)
        songs = service.songs(teamID: teamID, folderID: folder?.id)
        setlists = service.setlists(teamID: teamID, folderID: folder?.id)
    }

    private func createFolder() {
        guard !newFolderName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let service = TeamContentService(context: teamContext)
        try? service.createFolder(name: newFolderName.trimmingCharacters(in: .whitespaces), teamID: teamID, parentID: folder?.id)
        try? service.save()
        newFolderName = ""
        reload()
        Task { await syncAfterChange() }
    }

    private func deleteFolder(_ f: TeamFolder) {
        let id = f.id  // 삭제 전 id 캡처
        let service = TeamContentService(context: teamContext)
        service.deleteFolder(f)   // 내부 곡/콘티는 루트로 이동(수정 → push 반영)
        try? service.save()
        reload()
        Task { await propagateDelete([id]) }
    }

    private func deleteSong(_ s: TeamSong) {
        let id = s.id
        let service = TeamContentService(context: teamContext)
        service.deleteSong(s)
        try? service.save()
        reload()
        Task { await propagateDelete([id]) }
    }

    private func deleteSetlist(_ sl: TeamSetlist) {
        // 콘티 + 하위 곡(별도 레코드)도 함께 클라우드에서 삭제 — 삭제 전 id 수집
        var ids = [sl.id]
        ids += (sl.items ?? []).map { $0.id }
        let service = TeamContentService(context: teamContext)
        service.deleteSetlist(sl)
        try? service.save()
        reload()
        Task { await propagateDelete(ids) }
    }

    private func currentTeam() -> WorshipTeam? {
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        return all.first { $0.id == teamID }
    }

    /// 삭제를 CloudKit에 전파(C3) 후 동기화.
    private func propagateDelete(_ ids: [UUID]) async {
        guard let team = currentTeam() else { return }
        await TeamSyncService.shared.deleteFromCloud(recordIDs: ids, for: team)
        await TeamSyncService.shared.sync(team: team, context: teamContext)
        reload()
    }

    private func syncAfterChange() async {
        guard let team = currentTeam() else { return }
        await TeamSyncService.shared.sync(team: team, context: teamContext)
        reload()
    }
}

// MARK: - 자료실 탭 (곡 / 콘티)

enum TeamContentTab {
    case songs
    case setlists
}

// MARK: - 행 카드 스타일 (개인 곡/콘티 목록과 동일)

/// 개인 곡 목록(songCardList)과 같은 카드 행 스타일 — surfaceCard 배경 + ambient shadow + 구분선 숨김.
struct TeamContentRowStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listRowBackground(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(Color.surfaceCard)
                    .ambientShadow(intensity: 0.6)
                    .padding(.vertical, 1)
            )
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 0, leading: Spacing.md, bottom: 0, trailing: Spacing.md))
    }
}
