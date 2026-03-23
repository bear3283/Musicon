//
//  SongListView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct SongListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var songToDelete: Song?
    @State private var searchText: String = ""

    // 필터 상태
    @State private var selectedKeys: Set<String> = []
    @State private var minTempo: Int?
    @State private var maxTempo: Int?
    @State private var selectedTimeSignatures: Set<String> = []

    // 태그 필터 상태 (Phase 1)
    @State private var selectedTagIds: Set<UUID> = []
    @State private var tagFilterMode: TagFilterMode = .any

    // 정렬 및 즐겨찾기 상태 (Phase 3)
    @State private var sortOption: SongSortOption = .createdAtDesc
    @State private var showFavoritesOnly: Bool = false

    // 다중 선택 모드 (Multi-Select Share)
    @State private var isSelectionMode: Bool = false
    @State private var selectedSongIds: Set<UUID> = []
    @State private var isExportingBundle: Bool = false
    @State private var showingShareActivity: Bool = false
    @State private var bundleShareURL: URL?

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
                if let tempo = song.tempo {
                    return tempo >= minTempo
                }
                return false
            }
        }

        if let maxTempo = maxTempo {
            result = result.filter { song in
                if let tempo = song.tempo {
                    return tempo <= maxTempo
                }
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

        // 태그 필터 (Phase 1)
        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSongs(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        // 즐겨찾기 필터 (Phase 3)
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        // 정렬 적용 (Phase 3)
        result = sortSongs(result)

        return result
    }

    // 정렬 함수 (Phase 3)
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
        NavigationStack {
            Group {
                if filteredSongs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "music.note")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentGold)

                        VStack(spacing: 8) {
                            Text(LocalizedString.songsEmpty.localized)
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.songsEmptyDescription.localized)
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                } else {
                    List(selection: isSelectionMode ? $selectedSongIds : .constant(Set<UUID>())) {
                        ForEach(filteredSongs) { song in
                            if isSelectionMode {
                                // 선택 모드: 체크박스 표시
                                SongRowView(song: song)
                                    .tag(song.id)
                            } else {
                                // 일반 모드: NavigationLink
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
                    }
                    .environment(\.editMode, isSelectionMode ? .constant(.active) : .constant(.inactive))
                    .animation(.easeInOut(duration: 0.3), value: filteredSongs.count)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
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
                        .accessibilityLabel(LocalizedString.a11yFilter.localized)
                        .accessibilityHint(hasActiveFilters ? LocalizedString.a11yFilterActive.localized : LocalizedString.a11yFilterInactive.localized)

                        // 즐겨찾기 필터 토글 (Phase 3)
                        Button {
                            showFavoritesOnly.toggle()
                        } label: {
                            Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                                .foregroundStyle(showFavoritesOnly ? .yellow : Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.favoritesOnly.localized)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: Spacing.sm) {
                        // 선택 모드 토글 버튼
                        Button {
                            withAnimation {
                                isSelectionMode.toggle()
                                if !isSelectionMode {
                                    selectedSongIds.removeAll()
                                }
                            }
                        } label: {
                            Image(systemName: isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(isSelectionMode ? .red : Color.accentGold)
                        }
                        .accessibilityLabel(isSelectionMode ? LocalizedString.songListDeselectMode.localized : LocalizedString.songListSelectMode.localized)

                        if !isSelectionMode {
                            // 정렬 메뉴 (Phase 3)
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
                            .accessibilityLabel(LocalizedString.a11ySongAdd.localized)
                            .accessibilityHint(LocalizedString.a11ySongAddHint.localized)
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
            // 선택 모드 하단 액션 바
            .safeAreaInset(edge: .bottom) {
                if isSelectionMode && !selectedSongIds.isEmpty {
                    selectionActionBar
                }
            }
            .sheet(isPresented: $showingShareActivity) {
                if let shareURL = bundleShareURL {
                    let selectedSongs = songs.filter { selectedSongIds.contains($0.id) }
                    let titles = selectedSongs.map { $0.title }.joined(separator: ", ")
                    ShareActivityView(
                        url: shareURL,
                        title: LocalizedString.songListShareCountTitle.localized(selectedSongs.count),
                        subtitle: titles,
                        onComplete: { completed in
                            showingShareActivity = false
                            bundleShareURL = nil
                            if completed {
                                // 공유 완료 후 선택 모드 종료
                                withAnimation {
                                    isSelectionMode = false
                                    selectedSongIds.removeAll()
                                }
                            }
                        }
                    )
                }
            }
        }
    }

    // MARK: - Selection Action Bar

    private var selectionActionBar: some View {
        HStack(spacing: 20) {
            // 선택 개수
            Text(LocalizedString.songListSelectedCountLabel.localized(selectedSongIds.count))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            // 전체 선택/해제
            Button {
                if selectedSongIds.count == filteredSongs.count {
                    selectedSongIds.removeAll()
                } else {
                    selectedSongIds = Set(filteredSongs.map { $0.id })
                }
            } label: {
                Text(selectedSongIds.count == filteredSongs.count ? LocalizedString.songListDeselectAllLabel.localized : LocalizedString.songListSelectAllLabel.localized)
                    .font(.subheadline)
            }

            // 공유 버튼
            Button {
                Task {
                    await shareSelectedSongs()
                }
            } label: {
                HStack(spacing: 4) {
                    if isExportingBundle {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text(LocalizedString.songListShareLabel.localized)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentGold)
                .clipShape(Capsule())
            }
            .disabled(isExportingBundle || selectedSongIds.isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Share Selected Songs

    @MainActor
    private func shareSelectedSongs() async {
        let selectedSongs = songs.filter { selectedSongIds.contains($0.id) }
        guard !selectedSongs.isEmpty else { return }

        isExportingBundle = true
        defer { isExportingBundle = false }

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSongBundleToPublic(
                songs: selectedSongs,
                modelContext: modelContext
            )
            bundleShareURL = shareURL
            showingShareActivity = true
        } catch {
        }
    }

    // 즐겨찾기 토글 함수 (Phase 3)
    private func toggleFavorite(_ song: Song) {
        song.isFavorite.toggle()
        song.updatedAt = Date()
        try? modelContext.save()
    }
}


#Preview {
    SongListView()
        .modelContainer(for: Song.self, inMemory: true)
}
