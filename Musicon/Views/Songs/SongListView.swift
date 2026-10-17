//
//  SongListView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//  Updated on 2026-03-26 - Phase 2: ViewModel 레이어 도입
//

import SwiftUI
import SwiftData

struct SongListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var vm = SongListViewModel()
    /// 목록형/그리드형 — iPhone·iPad 공용 설정
    @AppStorage(SongListLayout.storageKey) private var layoutRaw = SongListLayout.list.rawValue
    private var layout: SongListLayout { SongListLayout(rawValue: layoutRaw) ?? .list }

    var filteredSongs: [Song] {
        vm.filteredSongs(from: songs)
    }

    var availableKeys: [String] {
        Array(Set(songs.compactMap { $0.key })).sorted()
    }

    var availableTimeSignatures: [String] {
        Array(Set(songs.compactMap { $0.timeSignature })).sorted()
    }

    var body: some View {
        @Bindable var vm = vm

        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()

                Group {
                    if songs.isEmpty {
                        emptyStateView
                    } else {
                        VStack(spacing: 0) {
                            if !allTags.isEmpty {
                                TagFilterChipBar(tags: allTags, selectedTagIds: $vm.selectedTagIds)
                            }

                            if filteredSongs.isEmpty {
                                Spacer(minLength: 0)
                                emptyStateView
                                Spacer(minLength: 0)
                            } else {
                                if layout == .grid {
                                    SongGridView(songs: filteredSongs, vm: vm)
                                } else {
                                    songCardList(vm: vm)
                                }
                            }
                        }
                    }
                }

                // FAB — 우하단 플로팅 추가 버튼
                if !vm.isSelectionMode && !filteredSongs.isEmpty {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            FloatingActionButton(icon: "plus") {
                                vm.showingCreateSheet = true
                            }
                            .padding(.trailing, Spacing.lg)
                            .padding(.bottom, Spacing.lg)
                            .accessibilityLabel(LocalizedString.a11ySongAdd.localized)
                            .accessibilityHint(LocalizedString.a11ySongAddHint.localized)
                            .sensoryFeedback(MusiconHaptic.impact, trigger: vm.showingCreateSheet)
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.brandAccent)
            .searchable(text: $vm.searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: LocalizedString.songsSearch.localized)
            .navigationDestination(for: Song.self) { song in
                SongDetailView(song: song)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: Spacing.sm) {
                        Button {
                            vm.showingFilterSheet = true
                        } label: {
                            Image(systemName: vm.hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                                .foregroundStyle(Color.brandAccent)
                        }
                        .accessibilityLabel(LocalizedString.a11yFilter.localized)
                        .accessibilityHint(vm.hasActiveFilters ? LocalizedString.a11yFilterActive.localized : LocalizedString.a11yFilterInactive.localized)
                        .sensoryFeedback(MusiconHaptic.selection, trigger: vm.showingFilterSheet)

                        Button {
                            vm.showFavoritesOnly.toggle()
                        } label: {
                            Image(systemName: vm.showFavoritesOnly ? "star.fill" : "star")
                                .foregroundStyle(vm.showFavoritesOnly ? .yellow : Color.brandAccent)
                        }
                        .accessibilityLabel(LocalizedString.favoritesOnly.localized)
                        .sensoryFeedback(MusiconHaptic.lightImpact, trigger: vm.showFavoritesOnly)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: Spacing.sm) {
                        Button {
                            withAnimation(MusiconMotion.transition) {
                                if vm.isSelectionMode {
                                    vm.exitSelectionMode()
                                } else {
                                    vm.isSelectionMode = true
                                }
                            }
                        } label: {
                            Image(systemName: vm.isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(vm.isSelectionMode ? Color.secondary : Color.brandAccent)
                        }
                        .accessibilityLabel(vm.isSelectionMode ? LocalizedString.songListDeselectMode.localized : LocalizedString.songListSelectMode.localized)
                        .sensoryFeedback(MusiconHaptic.selection, trigger: vm.isSelectionMode)

                        if !vm.isSelectionMode {
                            Button {
                                withAnimation(MusiconMotion.transition) {
                                    layoutRaw = layout.toggled.rawValue
                                }
                            } label: {
                                Image(systemName: layout.toggleIconName)
                                    .foregroundStyle(Color.brandAccent)
                            }
                            .accessibilityLabel(layout.toggleA11yLabel)
                            .sensoryFeedback(MusiconHaptic.selection, trigger: layoutRaw)

                            Menu {
                                ForEach(SongSortOption.allCases) { option in
                                    Button {
                                        vm.sortOption = option
                                    } label: {
                                        Label(option.localizedName, systemImage: vm.sortOption == option ? "checkmark" : option.iconName)
                                    }
                                }
                            } label: {
                                Image(systemName: "arrow.up.arrow.down.circle")
                                    .foregroundStyle(Color.brandAccent)
                            }
                            .accessibilityLabel(LocalizedString.a11ySortMenu.localized)
                        }
                    }
                }
            }
            .sheet(isPresented: $vm.showingCreateSheet) {
                CreateSongView()
            }
            .sheet(isPresented: $vm.showingFilterSheet) {
                SongFilterView(
                    selectedKeys: $vm.selectedKeys,
                    minTempo: $vm.minTempo,
                    maxTempo: $vm.maxTempo,
                    selectedTimeSignatures: $vm.selectedTimeSignatures,
                    selectedTagIds: $vm.selectedTagIds,
                    tagFilterMode: $vm.tagFilterMode,
                    availableKeys: availableKeys,
                    availableTimeSignatures: availableTimeSignatures,
                    onReset: { vm.clearFilters() }
                )
            }
            .sheet(item: $vm.duplicateOptionsTarget) { target in
                DuplicateOptionsSheet(
                    includePins: $vm.duplicateIncludePins,
                    includeAnnotations: $vm.duplicateIncludeAnnotations,
                    navigationTitle: LocalizedString.songDuplicateTitle.localized,
                    footerText: LocalizedString.songDuplicateFooter.localized
                ) {
                    vm.duplicate(target, modelContext: modelContext)
                }
            }
            .alert(LocalizedString.songDuplicateAlertTitle.localized, isPresented: $vm.showingDuplicateSuccess) {
                Button(LocalizedString.songDuplicateAlertConfirm.localized, role: .cancel) {}
            } message: {
                if let title = vm.duplicatedSongTitle {
                    Text(LocalizedString.songDuplicateSuccessMessage.localized(title))
                }
            }
            .alert(LocalizedString.alertDeleteSongTitle.localized, isPresented: Binding(
                get: { vm.songToDelete != nil },
                set: { if !$0 { vm.songToDelete = nil } }
            )) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) {
                    vm.songToDelete = nil
                }
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    if let song = vm.songToDelete {
                        modelContext.delete(song)
                        vm.songToDelete = nil
                    }
                }
            } message: {
                if let song = vm.songToDelete {
                    Text(String(format: LocalizedString.alertDeleteSongMessage.localized, song.title))
                }
            }
            .alert(LocalizedString.songDeleteSelected.localized, isPresented: Binding(
                get: { vm.showingBulkDeleteAlert },
                set: { vm.showingBulkDeleteAlert = $0 }
            )) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) {}
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    let toDelete = songs.filter { vm.selectedSongIds.contains($0.id) }
                    for song in toDelete {
                        modelContext.delete(song)
                    }
                    withAnimation { vm.exitSelectionMode() }
                }
            } message: {
                Text("선택한 \(vm.selectedSongIds.count)곡을 삭제합니다. 이 작업은 되돌릴 수 없습니다.")
            }
            .safeAreaInset(edge: .bottom) {
                if vm.isSelectionMode && !vm.selectedSongIds.isEmpty {
                    selectionActionBar
                }
            }
            .sheet(isPresented: $vm.showingShareActivity) {
                if let shareURL = vm.bundleShareURL {
                    let selectedSongs = songs.filter { vm.selectedSongIds.contains($0.id) }
                    let titles = selectedSongs.map { $0.title }.joined(separator: ", ")
                    ShareActivityView(
                        url: shareURL,
                        title: LocalizedString.songListShareCountTitle.localized(selectedSongs.count),
                        subtitle: titles,
                        previewImage: vm.bundleShareCardImage,
                        detailImage: vm.bundleShareDetailImage,
                        onComplete: { completed in
                            vm.showingShareActivity = false
                            vm.bundleShareURL = nil
                            vm.bundleShareCardImage = nil
                            vm.bundleShareDetailImage = nil
                            if completed {
                                withAnimation { vm.exitSelectionMode() }
                            }
                        }
                    )
                }
            }
        }
    }

    // MARK: - V2 Components

    /// 카드 기반 곡 리스트
    @ViewBuilder
    private func songCardList(vm: SongListViewModel) -> some View {
        @Bindable var vm = vm

        List(selection: vm.isSelectionMode ? $vm.selectedSongIds : .constant(Set<UUID>())) {
            ForEach(filteredSongs) { song in
                Group {
                    if vm.isSelectionMode {
                        SongRowView(song: song)
                            .tag(song.id)
                    } else {
                        NavigationLink(value: song) {
                            SongRowView(song: song)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                vm.songToDelete = song
                            } label: {
                                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                            }
                            .tint(.red)

                            Button {
                                vm.duplicateOptionsTarget = song
                            } label: {
                                Label(LocalizedString.songDuplicateAction.localized, systemImage: "doc.on.doc")
                            }
                            .tint(.blue)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                vm.toggleFavorite(song, modelContext: modelContext)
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
        .environment(\.editMode, vm.isSelectionMode ? .constant(.active) : .constant(.inactive))
        .animation(MusiconMotion.transition, value: filteredSongs.count)
    }

    /// V2 빈 상태 — 5선 보표 ghost + 그래디언트 CTA
    private var emptyStateView: some View {
        @Bindable var vm = vm

        return VStack(spacing: Spacing.lg) {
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
                vm.showingCreateSheet = true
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
            .sensoryFeedback(MusiconHaptic.impact, trigger: vm.showingCreateSheet)
        }
        .padding(Spacing.xl)
    }

    // MARK: - Selection Action Bar

    private var selectionActionBar: some View {
        HStack(spacing: 10) {
            Text(LocalizedString.songListSelectedCountLabel.localized(vm.selectedSongIds.count))
                .font(.cardSubtitle)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 4)

            Button {
                if vm.selectedSongIds.count == filteredSongs.count {
                    vm.selectedSongIds.removeAll()
                } else {
                    vm.selectedSongIds = Set(filteredSongs.map { $0.id })
                }
            } label: {
                Text(vm.selectedSongIds.count == filteredSongs.count ? LocalizedString.songListDeselectAllLabel.localized : LocalizedString.songListSelectAllLabel.localized)
                    .font(.cardSubtitle)
                    .lineLimit(1)
                    .fixedSize()
            }

            // 선택 삭제 (공유 버튼과 동일한 캡슐 형식, 빨강)
            Button {
                vm.showingBulkDeleteAlert = true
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
            .disabled(vm.selectedSongIds.isEmpty)
            .accessibilityLabel(LocalizedString.actionDelete.localized)

            Button {
                Task {
                    await vm.shareSelectedSongs(songs: songs, modelContext: modelContext)
                }
            } label: {
                HStack(spacing: 4) {
                    if vm.isExportingBundle {
                        ProgressView()
                            .scaleEffect(0.8)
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
            .disabled(vm.isExportingBundle || vm.selectedSongIds.isEmpty)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .musicGlass(radius: 0)
    }
}


#Preview {
    SongListView()
        .modelContainer(for: Song.self, inMemory: true)
}
