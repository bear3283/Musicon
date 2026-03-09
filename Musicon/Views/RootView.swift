//
//  RootView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData
import CloudKit

enum SidebarTab: Hashable {
    case songs
    case setlists
    case settings
}

enum MainTab: Int, CaseIterable {
    case songs = 0
    case setlists = 1
    case settings = 2

    var title: String {
        switch self {
        case .songs: return LocalizedString.tabSongs.localized
        case .setlists: return LocalizedString.tabSetlists.localized
        case .settings: return LocalizedString.tabSettings.localized
        }
    }

    var icon: String {
        switch self {
        case .songs: return "music.note"
        case .setlists: return "music.note.list"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @State private var selectedTab: SidebarTab? = nil
    @State private var navigationPath = NavigationPath()
    @State private var currentTab: MainTab = .songs

    var body: some View {
        if DeviceType.isIPad {
            // iPad: Split View
            iPadLayout()
        } else {
            // iPhone: Custom Tab View with collapsible tab bar
            iPhoneLayout()
        }
    }

    @ViewBuilder
    private func iPhoneLayout() -> some View {
        TabView(selection: $currentTab) {
            SongListView()
                .tag(MainTab.songs)
                .tabItem {
                    Label(MainTab.songs.title, systemImage: MainTab.songs.icon)
                }

            SetlistListView()
                .tag(MainTab.setlists)
                .tabItem {
                    Label(MainTab.setlists.title, systemImage: MainTab.setlists.icon)
                }

            SettingsView()
                .tag(MainTab.settings)
                .tabItem {
                    Label(MainTab.settings.title, systemImage: MainTab.settings.icon)
                }
        }
        .tint(Color.accentGold)
    }

    @ViewBuilder
    private func iPadLayout() -> some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
        } detail: {
            NavigationStack(path: $navigationPath) {
                if let selectedTab = selectedTab {
                    switch selectedTab {
                    case .songs:
                        SongListContentView()
                    case .setlists:
                        SetlistListContentView()
                    case .settings:
                        SettingsContentView()
                    }
                } else {
                    ContentPlaceholderView()
                }
            }
            .onChange(of: selectedTab) { oldValue, newValue in
                // 사이드바 탭 변경 시 네비게이션 스택 초기화
                navigationPath = NavigationPath()
            }
        }
    }
}

// MARK: - iPad Sidebar
struct SidebarView: View {
    @Binding var selectedTab: SidebarTab?

    var body: some View {
        List {
            Section {
                Button {
                    selectedTab = .songs
                } label: {
                    HStack {
                        Label(LocalizedString.tabSongs.localized, systemImage: "music.note")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .songs ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .songs ? Color.accentGold.opacity(0.2) : Color.clear)

                Button {
                    selectedTab = .setlists
                } label: {
                    HStack {
                        Label(LocalizedString.tabSetlists.localized, systemImage: "music.note.list")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .setlists ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .setlists ? Color.accentGold.opacity(0.2) : Color.clear)

                Button {
                    selectedTab = .settings
                } label: {
                    HStack {
                        Label(LocalizedString.tabSettings.localized, systemImage: "gearshape")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .settings ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .settings ? Color.accentGold.opacity(0.2) : Color.clear)
            } header: {
                Text(LocalizedString.navLibrary.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .navigationTitle("Musicon")
        .tint(.accentGold)
    }
}

// MARK: - Content Views
struct SongListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @State private var searchText = ""
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var songToDelete: Song?

    // 필터 상태
    @State private var selectedKeys: Set<String> = []
    @State private var minTempo: Int?
    @State private var maxTempo: Int?
    @State private var selectedTimeSignatures: Set<String> = []

    // 태그 필터 상태
    @State private var selectedTagIds: Set<UUID> = []
    @State private var tagFilterMode: TagFilterMode = .any

    // 정렬 및 즐겨찾기 상태
    @State private var sortOption: SongSortOption = .createdAtDesc
    @State private var showFavoritesOnly: Bool = false

    var filteredSongs: [Song] {
        var result = songs

        // 검색 필터
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.key?.localizedStandardContains(searchText) ?? false) ||
                ($0.tempo != nil && "\($0.tempo!)".contains(searchText)) ||
                ($0.timeSignature?.localizedStandardContains(searchText) ?? false)
            }
        }

        // 코드 필터
        if !selectedKeys.isEmpty {
            result = result.filter { song in
                if let key = song.key {
                    return selectedKeys.contains(key)
                }
                return false
            }
        }

        // 템포 필터
        if let minTempo = minTempo {
            result = result.filter { song in
                if let tempo = song.tempo { return tempo >= minTempo }
                return false
            }
        }
        if let maxTempo = maxTempo {
            result = result.filter { song in
                if let tempo = song.tempo { return tempo <= maxTempo }
                return false
            }
        }

        // 박자 필터
        if !selectedTimeSignatures.isEmpty {
            result = result.filter { song in
                if let timeSignature = song.timeSignature {
                    return selectedTimeSignatures.contains(timeSignature)
                }
                return false
            }
        }

        // 태그 필터
        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSongs(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        // 즐겨찾기 필터
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        // 정렬 적용
        result = sortSongs(result)

        return result
    }

    private func sortSongs(_ songs: [Song]) -> [Song] {
        switch sortOption {
        case .createdAtDesc:
            return songs.sorted { $0.createdAt > $1.createdAt }
        case .createdAtAsc:
            return songs.sorted { $0.createdAt < $1.createdAt }
        case .titleAsc:
            return songs.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .titleDesc:
            return songs.sorted { $0.title.localizedCompare($1.title) == .orderedDescending }
        case .updatedAtDesc:
            return songs.sorted { $0.updatedAt > $1.updatedAt }
        case .tempoAsc:
            return songs.sorted { ($0.tempo ?? 0) < ($1.tempo ?? 0) }
        case .tempoDesc:
            return songs.sorted { ($0.tempo ?? 0) > ($1.tempo ?? 0) }
        }
    }

    var hasActiveFilters: Bool {
        !selectedKeys.isEmpty || minTempo != nil || maxTempo != nil || !selectedTimeSignatures.isEmpty || !selectedTagIds.isEmpty
    }

    var availableKeys: [String] {
        Array(Set(songs.compactMap { $0.key })).sorted()
    }

    var availableTimeSignatures: [String] {
        Array(Set(songs.compactMap { $0.timeSignature })).sorted()
    }

    var body: some View {
        Group {
            if filteredSongs.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.songsEmpty.localized, systemImage: "music.note")
                } description: {
                    Text(LocalizedString.songsEmptyDescription.localized)
                }
            } else {
                List {
                    ForEach(filteredSongs) { song in
                        NavigationLink(value: song) {
                            SongRowView(song: song)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                songToDelete = song
                            } label: {
                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                toggleFavorite(song)
                            } label: {
                                Label(
                                    song.isFavorite ? LocalizedString.favoritesRemove.localized : LocalizedString.favoritesAdd.localized,
                                    systemImage: song.isFavorite ? "star.slash.fill" : "star.fill"
                                )
                            }
                            .tint(song.isFavorite ? .gray : .yellow)
                        }
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: filteredSongs.count)
            }
        }
        .navigationTitle(LocalizedString.songsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
        .tint(Color.accentGold)
        .navigationDestination(for: Song.self) { song in
            SongDetailView(song: song)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: Spacing.sm) {
                    // 필터 버튼
                    Button {
                        showingFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(Color.accentGold)
                    }

                    // 즐겨찾기 필터 토글
                    Button {
                        showFavoritesOnly.toggle()
                    } label: {
                        Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                            .foregroundStyle(showFavoritesOnly ? .yellow : Color.accentGold)
                    }
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: Spacing.sm) {
                    // 정렬 메뉴
                    Menu {
                        ForEach(SongSortOption.allCases) { option in
                            Button {
                                sortOption = option
                            } label: {
                                Label(option.localizedName, systemImage: sortOption == option ? "checkmark" : option.iconName)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                            .foregroundStyle(Color.accentGold)
                    }

                    // 추가 버튼
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateSongView()
        }
        .sheet(isPresented: $showingFilterSheet) {
            SongFilterView(
                selectedKeys: $selectedKeys,
                minTempo: $minTempo,
                maxTempo: $maxTempo,
                selectedTimeSignatures: $selectedTimeSignatures,
                selectedTagIds: $selectedTagIds,
                tagFilterMode: $tagFilterMode,
                availableKeys: availableKeys,
                availableTimeSignatures: availableTimeSignatures,
                onReset: {
                    selectedKeys.removeAll()
                    minTempo = nil
                    maxTempo = nil
                    selectedTimeSignatures.removeAll()
                    selectedTagIds.removeAll()
                    tagFilterMode = .any
                }
            )
        }
        .alert(LocalizedString.alertDeleteSongTitle.localized, isPresented: Binding(
            get: { songToDelete != nil },
            set: { if !$0 { songToDelete = nil } }
        )) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                songToDelete = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                if let song = songToDelete {
                    modelContext.delete(song)
                    songToDelete = nil
                }
            }
        } message: {
            if let song = songToDelete {
                Text(String(format: LocalizedString.alertDeleteSongMessage.localized, song.title))
            }
        }
    }

    private func toggleFavorite(_ song: Song) {
        song.isFavorite.toggle()
        song.updatedAt = Date()
        try? modelContext.save()
    }
}

struct SetlistListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]
    @State private var searchText = ""
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var setlistToDelete: Setlist?

    // 필터 상태
    @State private var startDate: Date?
    @State private var endDate: Date?
    @State private var minSongCount: Int?
    @State private var maxSongCount: Int?

    // 태그 필터 상태
    @State private var selectedTagIds: Set<UUID> = []
    @State private var tagFilterMode: TagFilterMode = .any

    // 정렬 및 즐겨찾기 상태
    @State private var sortOption: SetlistSortOption = .createdAtDesc
    @State private var showFavoritesOnly: Bool = false

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    var filteredSetlists: [Setlist] {
        var result = setlists

        // 검색 필터
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.notes?.localizedStandardContains(searchText) ?? false) ||
                ($0.performanceDate != nil && formatDate($0.performanceDate!).localizedStandardContains(searchText))
            }
        }

        // 날짜 필터
        if let startDate = startDate {
            result = result.filter { setlist in
                guard let performanceDate = setlist.performanceDate else { return false }
                return performanceDate >= startDate
            }
        }
        if let endDate = endDate {
            result = result.filter { setlist in
                guard let performanceDate = setlist.performanceDate else { return false }
                return performanceDate <= endDate
            }
        }

        // 곡 수 필터
        if let minSongCount = minSongCount {
            result = result.filter { ($0.items ?? []).count >= minSongCount }
        }
        if let maxSongCount = maxSongCount {
            result = result.filter { ($0.items ?? []).count <= maxSongCount }
        }

        // 태그 필터
        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSetlists(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        // 즐겨찾기 필터
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        // 정렬 적용
        result = sortSetlists(result)

        return result
    }

    private func sortSetlists(_ setlists: [Setlist]) -> [Setlist] {
        switch sortOption {
        case .createdAtDesc:
            return setlists.sorted { $0.createdAt > $1.createdAt }
        case .createdAtAsc:
            return setlists.sorted { $0.createdAt < $1.createdAt }
        case .titleAsc:
            return setlists.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .titleDesc:
            return setlists.sorted { $0.title.localizedCompare($1.title) == .orderedDescending }
        case .performanceDateDesc:
            return setlists.sorted { ($0.performanceDate ?? .distantPast) > ($1.performanceDate ?? .distantPast) }
        case .performanceDateAsc:
            return setlists.sorted { ($0.performanceDate ?? .distantFuture) < ($1.performanceDate ?? .distantFuture) }
        case .songCountDesc:
            return setlists.sorted { ($0.items ?? []).count > ($1.items ?? []).count }
        case .songCountAsc:
            return setlists.sorted { ($0.items ?? []).count < ($1.items ?? []).count }
        }
    }

    var hasActiveFilters: Bool {
        startDate != nil || endDate != nil || minSongCount != nil || maxSongCount != nil || !selectedTagIds.isEmpty
    }

    var body: some View {
        Group {
            if filteredSetlists.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.setlistsEmpty.localized, systemImage: "music.note.list")
                } description: {
                    Text(LocalizedString.setlistsEmptyDescription.localized)
                }
            } else {
                List {
                    ForEach(filteredSetlists) { setlist in
                        NavigationLink(value: setlist) {
                            SetlistRowView(setlist: setlist)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                setlistToDelete = setlist
                            } label: {
                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                toggleFavorite(setlist)
                            } label: {
                                Label(
                                    setlist.isFavorite ? LocalizedString.favoritesRemove.localized : LocalizedString.favoritesAdd.localized,
                                    systemImage: setlist.isFavorite ? "star.slash.fill" : "star.fill"
                                )
                            }
                            .tint(setlist.isFavorite ? .gray : .yellow)
                        }
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: filteredSetlists.count)
            }
        }
        .navigationTitle(LocalizedString.setlistsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.setlistsSearch.localized)
        .tint(Color.accentGold)
        .navigationDestination(for: Setlist.self) { setlist in
            SetlistDetailView(setlist: setlist)
        }
        .navigationDestination(for: Song.self) { song in
            SongDetailView(song: song)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: Spacing.sm) {
                    // 필터 버튼
                    Button {
                        showingFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(Color.accentGold)
                    }

                    // 즐겨찾기 필터 토글
                    Button {
                        showFavoritesOnly.toggle()
                    } label: {
                        Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                            .foregroundStyle(showFavoritesOnly ? .yellow : Color.accentGold)
                    }
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: Spacing.sm) {
                    // 정렬 메뉴
                    Menu {
                        ForEach(SetlistSortOption.allCases) { option in
                            Button {
                                sortOption = option
                            } label: {
                                Label(option.localizedName, systemImage: sortOption == option ? "checkmark" : option.iconName)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                            .foregroundStyle(Color.accentGold)
                    }

                    // 추가 버튼
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateSetlistView()
        }
        .sheet(isPresented: $showingFilterSheet) {
            SetlistFilterView(
                startDate: $startDate,
                endDate: $endDate,
                minSongCount: $minSongCount,
                maxSongCount: $maxSongCount,
                selectedTagIds: $selectedTagIds,
                tagFilterMode: $tagFilterMode,
                onReset: {
                    startDate = nil
                    endDate = nil
                    minSongCount = nil
                    maxSongCount = nil
                    selectedTagIds = []
                    tagFilterMode = .any
                }
            )
        }
        .alert(LocalizedString.alertDeleteSetlistTitle.localized, isPresented: Binding(
            get: { setlistToDelete != nil },
            set: { if !$0 { setlistToDelete = nil } }
        )) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                setlistToDelete = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                if let setlist = setlistToDelete {
                    modelContext.delete(setlist)
                    setlistToDelete = nil
                }
            }
        } message: {
            if let setlist = setlistToDelete {
                Text(LocalizedString.alertDeleteSetlistMessage.localized(setlist.title, (setlist.items ?? []).count))
            }
        }
    }

    private func toggleFavorite(_ setlist: Setlist) {
        setlist.isFavorite.toggle()
        setlist.updatedAt = Date()
        try? modelContext.save()
    }
}

struct SettingsContentView: View {
    @StateObject private var cloudKitManager = CloudKitManager.shared

    var body: some View {
        List {
            // 라이브러리 관리
            Section {
                NavigationLink {
                    TagManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "tag")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.tagManagement.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.tagManagementDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    FolderManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "folder")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.folderManagement.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.folderManagementDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    StatisticsView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "chart.bar")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.statisticsTitle.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.statisticsDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    UnifiedSectionManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "music.note.list")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("섹션 관리")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text("기본 섹션 및 커스텀 섹션 관리")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    SectionTemplateListView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "square.stack")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("섹션 세트")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text("자주 사용하는 섹션 구조 관리")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    PDFExportSettingsView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "doc.text")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("PDF 내보내기 설정")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text("PDF에 포함할 항목 선택")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }
            }

            // iCloud 동기화 섹션
            Section {
                Button {
                    if cloudKitManager.accountStatus != .available {
                        cloudKitManager.openSettings()
                    } else {
                        Task {
                            await cloudKitManager.checkAccountStatus()
                        }
                    }
                } label: {
                    HStack {
                        Label("iCloud 동기화", systemImage: "icloud")
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        Label(
                            cloudKitManager.statusDescription(cloudKitManager.accountStatus),
                            systemImage: cloudKitManager.statusIcon(cloudKitManager.accountStatus)
                        )
                        .font(.caption)
                        .foregroundStyle(cloudKitManager.statusColor(cloudKitManager.accountStatus))

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } footer: {
                Text(cloudKitManager.userMessage(cloudKitManager.accountStatus))
            }

            // 앱 정보 섹션
            Section {
                HStack {
                    Text("앱 버전")
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .foregroundStyle(Color.textPrimary)
                }
            } header: {
                Text("앱 정보")
            }

            // 문의하기 섹션
            Section {
                // 이메일 문의
                Button {
                    sendEmail()
                } label: {
                    HStack {
                        Label("이메일 문의", systemImage: "envelope")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // 앱 리뷰 작성
                Button {
                    openAppStoreReview()
                } label: {
                    HStack {
                        Label("App Store 리뷰 작성", systemImage: "star")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } header: {
                Text("지원")
            } footer: {
                Text("문의사항이나 개선 제안이 있으시면 언제든지 연락주세요")
            }
        }
        .navigationTitle(LocalizedString.tabSettings.localized)
    }

    // 이메일 문의
    private func sendEmail() {
        let email = "eunkwanbear@gmail.com"
        let subject = "[Musicon] 문의하기"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let body = """


        ---
        앱 버전: \(appVersion)
        디바이스: \(UIDevice.current.model)
        iOS 버전: \(UIDevice.current.systemVersion)
        """

        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        if let url = URL(string: "mailto:\(email)?subject=\(encodedSubject)&body=\(encodedBody)") {
            UIApplication.shared.open(url)
        }
    }

    // App Store 리뷰 요청
    private func openAppStoreReview() {
        AppReviewManager.shared.requestReview()
    }
}

// MARK: - Placeholder Views
struct ContentPlaceholderView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "music.note.list")
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Color.accentGold.opacity(0.6))

            Text(LocalizedString.navStart.localized)
                .font(.titleLarge)
                .foregroundStyle(Color.textPrimary)

            Text(LocalizedString.navStartDescription.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.backgroundSecondary)
    }
}

#Preview {
    RootView()
        .modelContainer(for: [Song.self, Setlist.self], inMemory: true)
}
