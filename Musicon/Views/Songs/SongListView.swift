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

    @State private var vm = SongListViewModel()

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
                    List(selection: vm.isSelectionMode ? $vm.selectedSongIds : .constant(Set<UUID>())) {
                        ForEach(filteredSongs) { song in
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
                    }
                    .environment(\.editMode, vm.isSelectionMode ? .constant(.active) : .constant(.inactive))
                    .animation(.easeInOut(duration: 0.3), value: filteredSongs.count)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .searchable(text: $vm.searchText, prompt: LocalizedString.songsSearch.localized)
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
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.a11yFilter.localized)
                        .accessibilityHint(vm.hasActiveFilters ? LocalizedString.a11yFilterActive.localized : LocalizedString.a11yFilterInactive.localized)

                        Button {
                            vm.showFavoritesOnly.toggle()
                        } label: {
                            Image(systemName: vm.showFavoritesOnly ? "star.fill" : "star")
                                .foregroundStyle(vm.showFavoritesOnly ? .yellow : Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.favoritesOnly.localized)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: Spacing.sm) {
                        Button {
                            withAnimation {
                                if vm.isSelectionMode {
                                    vm.exitSelectionMode()
                                } else {
                                    vm.isSelectionMode = true
                                }
                            }
                        } label: {
                            Image(systemName: vm.isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(vm.isSelectionMode ? .red : Color.accentGold)
                        }
                        .accessibilityLabel(vm.isSelectionMode ? LocalizedString.songListDeselectMode.localized : LocalizedString.songListSelectMode.localized)

                        if !vm.isSelectionMode {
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
                                    .foregroundStyle(Color.accentGold)
                            }
                            .accessibilityLabel(LocalizedString.a11ySortMenu.localized)

                            Button {
                                vm.showingCreateSheet = true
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
                        onComplete: { completed in
                            vm.showingShareActivity = false
                            vm.bundleShareURL = nil
                            if completed {
                                withAnimation { vm.exitSelectionMode() }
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
            Text(LocalizedString.songListSelectedCountLabel.localized(vm.selectedSongIds.count))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                if vm.selectedSongIds.count == filteredSongs.count {
                    vm.selectedSongIds.removeAll()
                } else {
                    vm.selectedSongIds = Set(filteredSongs.map { $0.id })
                }
            } label: {
                Text(vm.selectedSongIds.count == filteredSongs.count ? LocalizedString.songListDeselectAllLabel.localized : LocalizedString.songListSelectAllLabel.localized)
                    .font(.subheadline)
            }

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
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentGold)
                .clipShape(Capsule())
            }
            .disabled(vm.isExportingBundle || vm.selectedSongIds.isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}


#Preview {
    SongListView()
        .modelContainer(for: Song.self, inMemory: true)
}
