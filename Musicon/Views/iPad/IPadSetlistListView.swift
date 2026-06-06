//
//  IPadSetlistListView.swift
//  Musicon
//
//  iPad setlist content view for NavigationSplitView detail panel
//

import SwiftUI
import SwiftData

struct SetlistListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]
    @Query(sort: \Folder.sortOrder) private var allFolders: [Folder]
    // 폴더 브라우저 상태
    @State private var currentFolder: Folder?
    @AppStorage("setlistFolderLayout") private var folderLayout: String = "grid"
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

        // 폴더 필터 (폴더 진입 시 해당 폴더의 콘티만, 루트면 전체)
        if let folder = currentFolder {
            result = result.filter { $0.folder?.id == folder.id }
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

    private var rootFolders: [Folder] {
        allFolders.filter { $0.parent == nil }
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            Group {
                if setlists.isEmpty {
                    v2EmptyState
                } else {
                    VStack(spacing: 0) {
                        if !rootFolders.isEmpty {
                            SetlistFolderBrowser(
                                rootFolders: rootFolders,
                                currentFolder: $currentFolder,
                                layout: $folderLayout
                            )
                        }

                        if filteredSetlists.isEmpty {
                            Spacer(minLength: 0)
                            v2EmptyState
                            Spacer(minLength: 0)
                        } else {
                            setlistCardList
                        }
                    }
                }
            }

            if !filteredSetlists.isEmpty {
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
        .navigationTitle(LocalizedString.setlistsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.setlistsSearch.localized)
        .tint(Color.brandAccent)
        .navigationDestination(for: Setlist.self) { setlist in
            SetlistDetailView(setlist: setlist)
        }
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
                    ForEach(SetlistSortOption.allCases) { option in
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
            CreateSetlistView()
                .presentationDetents([.large])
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
            .presentationDetents([.medium, .large])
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

    // MARK: - V2 Components

    private var setlistCardList: some View {
        List {
            ForEach(filteredSetlists) { setlist in
                NavigationLink(value: setlist) {
                    SetlistRowView(setlist: setlist)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    // role: .destructive 제거 — 확인 알럿 전 행이 미리 접혔다 되돌아오는 혼란 방지
                    Button {
                        setlistToDelete = setlist
                    } label: {
                        Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                    }
                    .tint(.red)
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
        .animation(MusiconMotion.transition, value: filteredSetlists.count)
    }

    private var v2EmptyState: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                StaffLinesPattern(opacity: 0.08)
                    .frame(width: 220)

                Image(systemName: "music.note.list")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(Color.brandAccent)
            }
            .frame(height: 80)

            VStack(spacing: Spacing.sm) {
                Text(LocalizedString.setlistsEmpty.localized)
                    .font(.sectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text(LocalizedString.setlistsEmptyDescription.localized)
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
                    Text(LocalizedString.a11ySetlistAdd.localized)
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
