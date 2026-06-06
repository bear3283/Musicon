//
//  IPadSongListView.swift
//  Musicon
//
//  iPad song list content view for NavigationSplitView detail panel
//

import SwiftUI
import SwiftData

struct SongListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @Query(sort: \Tag.name) private var allTags: [Tag]
    @State private var searchText = ""
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var songToDelete: Song?

    // 곡 복제
    @State private var duplicateOptionsTarget: Song?
    @State private var duplicateIncludePins = true
    @State private var duplicateIncludeAnnotations = true
    @State private var duplicatedSongTitle: String?
    @State private var showingDuplicateSuccess = false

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
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            Group {
                if songs.isEmpty {
                    v2EmptyState
                } else {
                    VStack(spacing: 0) {
                        if !allTags.isEmpty {
                            TagFilterChipBar(tags: allTags, selectedTagIds: $selectedTagIds)
                        }

                        if filteredSongs.isEmpty {
                            Spacer(minLength: 0)
                            v2EmptyState
                            Spacer(minLength: 0)
                        } else {
                            songCardList
                        }
                    }
                }
            }

            if !filteredSongs.isEmpty {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingActionButton(icon: "plus") {
                            showingCreateSheet = true
                        }
                        .padding(.trailing, Spacing.lg)
                        .padding(.bottom, Spacing.lg)
                        .sensoryFeedback(MusiconHaptic.impact, trigger: showingCreateSheet)
                    }
                }
            }
        }
        .navigationTitle(LocalizedString.songsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
        .tint(Color.brandAccent)
        .navigationDestination(for: Song.self) { song in
            SongDetailView(song: song)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: Spacing.sm) {
                    Button {
                        showingFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(Color.brandAccent)
                    }
                    .sensoryFeedback(MusiconHaptic.selection, trigger: showingFilterSheet)

                    Button {
                        showFavoritesOnly.toggle()
                    } label: {
                        Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                            .foregroundStyle(showFavoritesOnly ? .yellow : Color.brandAccent)
                    }
                    .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showFavoritesOnly)
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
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
                        .foregroundStyle(Color.brandAccent)
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateSongView()
                .presentationDetents([.large])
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
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $duplicateOptionsTarget) { target in
            DuplicateOptionsSheet(
                includePins: $duplicateIncludePins,
                includeAnnotations: $duplicateIncludeAnnotations,
                navigationTitle: LocalizedString.songDuplicateTitle.localized,
                footerText: LocalizedString.songDuplicateFooter.localized
            ) {
                if let title = SongDuplicationService.duplicate(
                    target,
                    includePins: duplicateIncludePins,
                    includeAnnotations: duplicateIncludeAnnotations,
                    modelContext: modelContext
                ) {
                    duplicatedSongTitle = title
                    showingDuplicateSuccess = true
                }
            }
        }
        .alert(LocalizedString.songDuplicateAlertTitle.localized, isPresented: $showingDuplicateSuccess) {
            Button(LocalizedString.songDuplicateAlertConfirm.localized, role: .cancel) {}
        } message: {
            if let title = duplicatedSongTitle {
                Text(LocalizedString.songDuplicateSuccessMessage.localized(title))
            }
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

    // MARK: - V2 Components

    private var songCardList: some View {
        List {
            ForEach(filteredSongs) { song in
                NavigationLink(value: song) {
                    SongRowView(song: song)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    // role: .destructive 제거 — 확인 알럿 전 행이 미리 접혔다 되돌아오는 혼란 방지
                    Button {
                        songToDelete = song
                    } label: {
                        Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                    }
                    .tint(.red)

                    Button {
                        duplicateOptionsTarget = song
                    } label: {
                        Label(LocalizedString.songDuplicateAction.localized, systemImage: "doc.on.doc")
                    }
                    .tint(.blue)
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
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(MusiconMotion.transition, value: filteredSongs.count)
    }

    private var v2EmptyState: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                StaffLinesPattern(opacity: 0.08)
                    .frame(width: 220)

                Image(systemName: "music.note")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(Color.brandAccent)
            }
            .frame(height: 80)

            VStack(spacing: Spacing.sm) {
                Text(LocalizedString.songsEmpty.localized)
                    .font(.sectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text(LocalizedString.songsEmptyDescription.localized)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showingCreateSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                    Text(LocalizedString.a11ySongAdd.localized)
                        .font(.cardTitle)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
                .background(LinearGradient.accentGlow)
                .clipShape(Capsule())
                .ambientShadow(color: .brandAccent, intensity: 1.2)
            }
            .padding(.top, Spacing.sm)
            .sensoryFeedback(MusiconHaptic.impact, trigger: showingCreateSheet)
        }
        .padding(Spacing.xl)
    }
}
