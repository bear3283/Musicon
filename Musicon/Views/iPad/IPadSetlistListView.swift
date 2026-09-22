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

    // 정렬 및 즐겨찾기 상태 — UserDefaults 영속(재시작·업데이트 후 유지, iPhone/iPad 공용 키)
    @AppStorage("setlistListSortOption") private var sortOption: SetlistSortOption = .createdAtDesc
    @AppStorage("setlistListShowFavoritesOnly") private var showFavoritesOnly: Bool = false

    // 다중 선택
    @State private var isSelectionMode = false
    @State private var selectedSetlistIds: Set<UUID> = []
    @State private var isExportingBundle = false
    @State private var bundleShareURL: URL?
    @State private var showingShareActivity = false
    @State private var shareError: Error?
    @State private var showBundleShareSuccess = false
    @State private var showingBulkDeleteAlert = false

    // 폴더 이동
    @State private var setlistToMoveToFolder: Setlist?
    @State private var showingFolderMoveSheet = false
    @State private var moveTargetFolder: Folder?
    @State private var showingBulkFolderMoveSheet = false
    @State private var bulkMoveTargetFolder: Folder?

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    var filteredSetlists: [Setlist] {
        var result = setlists

        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.notes?.localizedStandardContains(searchText) ?? false) ||
                ($0.performanceDate != nil && formatDate($0.performanceDate!).localizedStandardContains(searchText))
            }
        }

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

        if let minSongCount = minSongCount {
            result = result.filter { ($0.items ?? []).count >= minSongCount }
        }
        if let maxSongCount = maxSongCount {
            result = result.filter { ($0.items ?? []).count <= maxSongCount }
        }

        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSetlists(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        if let folder = currentFolder {
            result = result.filter { $0.folder?.id == folder.id }
        }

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
                        if !rootFolders.isEmpty && !isSelectionMode {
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

            if !filteredSetlists.isEmpty && !isSelectionMode {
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
        .searchable(text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: LocalizedString.setlistsSearch.localized)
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
                HStack(spacing: 12) {
                    if !filteredSetlists.isEmpty {
                        Button {
                            withAnimation {
                                if isSelectionMode {
                                    isSelectionMode = false
                                    selectedSetlistIds.removeAll()
                                } else {
                                    isSelectionMode = true
                                }
                            }
                        } label: {
                            Image(systemName: isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(isSelectionMode ? Color.secondary : Color.brandAccent)
                        }
                        .sensoryFeedback(MusiconHaptic.selection, trigger: isSelectionMode)
                    }

                    if !isSelectionMode {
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
        .alert(LocalizedString.setlistDeleteSelected.localized, isPresented: $showingBulkDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                let toDelete = filteredSetlists.filter { selectedSetlistIds.contains($0.id) }
                for setlist in toDelete {
                    modelContext.delete(setlist)
                }
                withAnimation {
                    isSelectionMode = false
                    selectedSetlistIds.removeAll()
                }
            }
        } message: {
            Text("선택한 \(selectedSetlistIds.count)개 콘티를 삭제합니다. 이 작업은 되돌릴 수 없습니다.")
        }
        .safeAreaInset(edge: .bottom) {
            if isSelectionMode && !selectedSetlistIds.isEmpty {
                selectionActionBar
            }
        }
        .sheet(isPresented: $showingShareActivity) {
            if let url = bundleShareURL {
                let selected = filteredSetlists.filter { selectedSetlistIds.contains($0.id) }
                let titles = selected.map { $0.title }.joined(separator: ", ")
                let youtubeLinks = selected
                    .flatMap { $0.items ?? [] }
                    .compactMap { $0.youtubeLink }
                    .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                ShareActivityView(
                    url: url,
                    title: "콘티 \(selected.count)개",
                    subtitle: titles,
                    youtubeLinks: youtubeLinks,
                    onComplete: { completed in
                        showingShareActivity = false
                        bundleShareURL = nil
                        if completed { showBundleShareSuccess = true }
                    }
                )
            }
        }
        .alert(LocalizedString.setlistShareSuccessTitle.localized, isPresented: $showBundleShareSuccess) {
            Button(LocalizedString.actionConfirm.localized) {
                withAnimation {
                    isSelectionMode = false
                    selectedSetlistIds.removeAll()
                }
            }
        } message: {
            Text(LocalizedString.setlistShareCompleteMessage.localized)
        }
        .alert(LocalizedString.setlistShareError.localized, isPresented: Binding(
            get: { shareError != nil },
            set: { if !$0 { shareError = nil } }
        )) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { shareError = nil }
        } message: {
            if let error = shareError {
                Text(error.localizedDescription)
            }
        }
        .sheet(isPresented: $showingFolderMoveSheet, onDismiss: {
            if let setlist = setlistToMoveToFolder,
               moveTargetFolder?.id != setlist.folder?.id {
                setlist.folder = moveTargetFolder
                setlist.updatedAt = Date()
                try? modelContext.save()
            }
            setlistToMoveToFolder = nil
            moveTargetFolder = nil
        }) {
            FolderSelectionSheet(selectedFolder: $moveTargetFolder)
        }
        .sheet(isPresented: $showingBulkFolderMoveSheet, onDismiss: {
            if let folder = bulkMoveTargetFolder {
                let toMove = filteredSetlists.filter { selectedSetlistIds.contains($0.id) }
                for setlist in toMove {
                    setlist.folder = folder
                    setlist.updatedAt = Date()
                }
                try? modelContext.save()
                withAnimation {
                    isSelectionMode = false
                    selectedSetlistIds.removeAll()
                }
            }
            bulkMoveTargetFolder = nil
        }) {
            FolderSelectionSheet(selectedFolder: $bulkMoveTargetFolder)
        }
    }

    private func toggleFavorite(_ setlist: Setlist) {
        setlist.isFavorite.toggle()
        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    @MainActor
    private func shareSelectedSetlists() async {
        let selected = filteredSetlists.filter { selectedSetlistIds.contains($0.id) }
        guard !selected.isEmpty else { return }
        isExportingBundle = true
        defer { isExportingBundle = false }
        do {
            let url = try await CloudKitSharingService.shared.exportSetlistBundleToPublic(setlists: selected, modelContext: modelContext)
            bundleShareURL = url
            showingShareActivity = true
        } catch {
            shareError = error
        }
    }

    // MARK: - V2 Components

    private var setlistCardList: some View {
        List(selection: isSelectionMode ? $selectedSetlistIds : .constant(Set<UUID>())) {
            ForEach(filteredSetlists) { setlist in
                Group {
                    if isSelectionMode {
                        SetlistRowView(setlist: setlist)
                            .tag(setlist.id)
                    } else {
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
                                moveTargetFolder = setlist.folder
                                setlistToMoveToFolder = setlist
                                showingFolderMoveSheet = true
                            } label: {
                                Label(LocalizedString.folderMoveToFolder.localized, systemImage: "folder")
                            }
                            .tint(.orange)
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
                        .contextMenu {
                            Button {
                                moveTargetFolder = setlist.folder
                                setlistToMoveToFolder = setlist
                                showingFolderMoveSheet = true
                            } label: {
                                Label(LocalizedString.folderMoveToFolder.localized, systemImage: "folder")
                            }

                            Button {
                                toggleFavorite(setlist)
                            } label: {
                                Label(
                                    setlist.isFavorite ? LocalizedString.favoritesRemove.localized : LocalizedString.favoritesAdd.localized,
                                    systemImage: setlist.isFavorite ? "star.slash.fill" : "star.fill"
                                )
                            }

                            Divider()

                            Button(role: .destructive) {
                                setlistToDelete = setlist
                            } label: {
                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                            }
                        }
                    }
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
        .environment(\.editMode, isSelectionMode ? .constant(.active) : .constant(.inactive))
        .animation(MusiconMotion.transition, value: filteredSetlists.count)
    }

    // MARK: - Selection Action Bar

    private var selectionActionBar: some View {
        HStack(spacing: 10) {
            Text(LocalizedString.songListSelectedCountLabel.localized(selectedSetlistIds.count))
                .font(.cardSubtitle)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 4)

            Button {
                if selectedSetlistIds.count == filteredSetlists.count {
                    selectedSetlistIds.removeAll()
                } else {
                    selectedSetlistIds = Set(filteredSetlists.map { $0.id })
                }
            } label: {
                Text(selectedSetlistIds.count == filteredSetlists.count ? LocalizedString.songListDeselectAllLabel.localized : LocalizedString.songListSelectAllLabel.localized)
                    .font(.cardSubtitle)
                    .lineLimit(1)
                    .fixedSize()
            }

            Button {
                bulkMoveTargetFolder = nil
                showingBulkFolderMoveSheet = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "folder")
                    Text(LocalizedString.folderMoveToFolder.localized)
                }
                .font(.cardSubtitle.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(Color.orange)
                .clipShape(Capsule())
                .ambientShadow(color: .orange, intensity: 0.6)
                .fixedSize()
            }
            .disabled(selectedSetlistIds.isEmpty)

            Button {
                showingBulkDeleteAlert = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                    Text(LocalizedString.actionDelete.localized)
                }
                .font(.cardSubtitle.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(Color.red)
                .clipShape(Capsule())
                .ambientShadow(color: .red, intensity: 0.6)
                .fixedSize()
            }
            .disabled(selectedSetlistIds.isEmpty)

            Button {
                Task { await shareSelectedSetlists() }
            } label: {
                HStack(spacing: 4) {
                    if isExportingBundle {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text(LocalizedString.songListShareLabel.localized)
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
            .disabled(isExportingBundle || selectedSetlistIds.isEmpty)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .background(.ultraThinMaterial)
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
