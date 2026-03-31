//
//  SetlistListView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//  Updated on 2025-11-01 - Componentized inline views
//

import SwiftUI
import SwiftData

// Components now imported from Components/Setlists/
// - CreateSetlistView
// - SetlistFilterView

struct SetlistListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var setlistToDelete: Setlist?
    @State private var setlistToDuplicate: Setlist?
    @State private var duplicateOptionsTarget: Setlist?
    @State private var duplicateIncludePins = true
    @State private var duplicateIncludeAnnotations = true
    @State private var searchText: String = ""

    // 필터 상태
    @State private var startDate: Date?
    @State private var endDate: Date?
    @State private var minSongCount: Int?
    @State private var maxSongCount: Int?

    // 태그 필터 상태 (Phase 1)
    @State private var selectedTagIds: Set<UUID> = []
    @State private var tagFilterMode: TagFilterMode = .any

    // 정렬 및 즐겨찾기 상태 (Phase 3)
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

        // 태그 필터 (Phase 1)
        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSetlists(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        // 즐겨찾기 필터 (Phase 3)
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        // 정렬 적용 (Phase 3)
        result = sortSetlists(result)

        return result
    }

    // 정렬 함수 (Phase 3)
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
        NavigationStack {
            Group {
                if filteredSetlists.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentGold)

                        VStack(spacing: 8) {
                            Text(LocalizedString.setlistsEmpty.localized)
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.setlistsEmptyDescription.localized)
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                } else {
                    List {
                        ForEach(filteredSetlists) { setlist in
                            NavigationLink(value: setlist) {
                                SetlistRowView(setlist: setlist)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    setlistToDelete = setlist
                                } label: {
                                    Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                }
                                .tint(.red)

                                Button {
                                    duplicateOptionsTarget = setlist
                                } label: {
                                    Label(LocalizedString.setlistDuplicateAction.localized, systemImage: "doc.on.doc")
                                }
                                .tint(.blue)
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
                        }
                    }
                    .animation(.easeInOut(duration: 0.3), value: filteredSetlists.count)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .searchable(text: $searchText, prompt: LocalizedString.setlistsSearch.localized)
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
                        .accessibilityLabel(LocalizedString.a11yFilter.localized)
                        .accessibilityHint(hasActiveFilters ? LocalizedString.a11yFilterSetlistActive.localized : LocalizedString.a11yFilterSetlistInactive.localized)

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
                        // 정렬 메뉴 (Phase 3)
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
                        .accessibilityLabel(LocalizedString.a11ySortMenu.localized)

                        // 추가 버튼
                        Button {
                            showingCreateSheet = true
                        } label: {
                            Image(systemName: "plus.circle")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.a11ySetlistAdd.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistAddHint.localized)
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateSetlistView()
            }
            .sheet(item: $duplicateOptionsTarget) { target in
                DuplicateOptionsSheet(
                    includePins: $duplicateIncludePins,
                    includeAnnotations: $duplicateIncludeAnnotations
                ) {
                    duplicateSetlist(target, includePins: duplicateIncludePins, includeAnnotations: duplicateIncludeAnnotations)
                }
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
    }

    // 즐겨찾기 토글 함수 (Phase 3)
    private func toggleFavorite(_ setlist: Setlist) {
        setlist.isFavorite.toggle()
        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    private func duplicateSetlist(_ setlist: Setlist, includePins: Bool, includeAnnotations: Bool) {
        let sortedItems = (setlist.items ?? []).sorted { $0.order < $1.order }
        let newTitle = "\(setlist.title)\(LocalizedString.setlistDuplicateSuffix.localized)"
        let newSetlist = Setlist(title: newTitle, performanceDate: setlist.performanceDate, notes: setlist.notes)

        var newItems: [SetlistItem] = []
        for item in sortedItems {
            let newItem = SetlistItem(order: item.order, title: item.title, key: item.key, tempo: item.tempo,
                                      timeSignature: item.timeSignature, notes: item.notes,
                                      youtubeLink: item.youtubeLink, sheetMusicImages: item.sheetMusicImages)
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
            for section in (item.sections ?? []).sorted(by: { $0.order < $1.order }) {
                let newSection = SetlistItemSection(type: section.type ?? .verse, order: section.order,
                                                    customLabel: section.customLabel, customName: section.customName)
                newSection.setlistItem = newItem
                modelContext.insert(newSection)
            }
            newItems.append(newItem)
            modelContext.insert(newItem)
        }
        newSetlist.items = newItems
        modelContext.insert(newSetlist)
        try? modelContext.save()
    }
}

// SetlistRowView is kept inline (simple, closely coupled with list)
struct SetlistRowView: View {
    @Environment(\.modelContext) private var modelContext
    let setlist: Setlist

    var accessibilityDescription: String {
        var description = setlist.title
        let count = (setlist.items ?? []).count
        description += ", " + (count == 1 ? LocalizedString.songsCountSingular.localized(count) : LocalizedString.songsCount.localized(count))

        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            description += ", " + LocalizedString.setlistPerformanceDate.localized + " " + formatter.string(from: date)
        }

        return description
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: 8) {
                // 즐겨찾기 아이콘 (Phase 3)
                if setlist.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }

                Text(setlist.title)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textPrimary)

                // Share badge
                if setlist.isShared(in: modelContext) {
                    if let senderName = setlist.shareSender(in: modelContext) {
                        // Received share badge
                        HStack(spacing: 4) {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                                .font(.caption)
                            Text(senderName)
                                .font(.caption2)
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                    } else {
                        // Shared by me badge
                        Image(systemName: "square.and.arrow.up.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }

            HStack(spacing: Spacing.md) {
                HStack(spacing: 4) {
                    Image(systemName: "music.note.list")
                        .font(.labelSmall)
                    let count = (setlist.items ?? []).count
                    Text(count == 1 ? LocalizedString.songsCountSingular.localized(count) : LocalizedString.songsCount.localized(count))
                        .font(.labelMedium)
                }
                .foregroundStyle(Color.accentGold)

                // 태그 표시 (Phase 1)
                if let tags = setlist.tags, !tags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(tags.prefix(2)) { tag in
                            SimpleTagChip(name: tag.name, colorHex: tag.colorHex)
                        }
                        if tags.count > 2 {
                            Text("+\(tags.count - 2)")
                                .font(.caption2)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                }

                Spacer()

                if let date = setlist.performanceDate {
                    Text(date, style: .date)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .padding(.vertical, Spacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySetlistView.localized)
    }
}

// Components extracted to Components/Setlists/
// - CreateSetlistView.swift
// - SetlistFilterView.swift

#Preview {
    SetlistListView()
        .modelContainer(for: Setlist.self, inMemory: true)
}
