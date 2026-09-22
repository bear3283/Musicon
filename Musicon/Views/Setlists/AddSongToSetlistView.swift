//
//  AddSongToSetlistView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//

import SwiftUI
import SwiftData

struct AddSongToSetlistView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let setlist: Setlist

    @Query(sort: \Song.createdAt) private var allSongs: [Song]
    @State private var searchText = ""
    @State private var selectedSongs: [Song.ID] = []
    @State private var isAlphabetical: Bool = false

    var filteredSongs: [Song] {
        let existingSongIDs = Set((setlist.items ?? []).compactMap { $0.originalSong?.id })
        var availableSongs = allSongs.filter { !existingSongIDs.contains($0.id) }

        if isAlphabetical {
            availableSongs.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }

        if searchText.isEmpty {
            return availableSongs
        } else {
            return availableSongs.filter { $0.title.localizedStandardContains(searchText) }
        }
    }

    @ViewBuilder
    private var contentView: some View {
        Group {
            if filteredSongs.isEmpty {
                emptyStateView
            } else {
                songListView
            }
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(LocalizedString.addSongNoSongs.localized, systemImage: "music.note")
        } description: {
            if searchText.isEmpty {
                Text(LocalizedString.addSongNoSongsDesc.localized)
            } else {
                Text(LocalizedString.addSongNoResults.localized(searchText))
            }
        }
    }

    private var songListView: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredSongs) { song in
                    songRowContent(for: song)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            toggleSongSelection(song)
                        }
                        .accessibilityLabel(accessibilityLabel(for: song))
                        .accessibilityHint(selectedSongs.contains(song.id) ? LocalizedString.addSongDeselect.localized : LocalizedString.addSongSelect.localized)
                        .accessibilityAddTraits(selectedSongs.contains(song.id) ? [.isSelected] : [])

                    Divider()
                        .padding(.leading, 16)
                }
            }
        }
        .background(Color(.systemBackground))
    }

    private func songRowContent(for song: Song) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(song.title)
                    .font(.titleSmall)

                HStack(spacing: Spacing.sm) {
                    // 유튜브 링크 아이콘 (링크가 있을 때만)
                    if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty,
                       let youtubeURL = URL(string: youtubeLink) {
                        Link(destination: youtubeURL) {
                            Image(systemName: "play.circle.fill")
                                .font(.callout)
                                .foregroundStyle(.red)
                        }
                    }

                    if let key = song.key {
                        Badge(key, style: .code)
                    }

                    if let tempo = song.tempo {
                        Badge("\(tempo) BPM", style: .tempo)
                    }

                    if let timeSignature = song.timeSignature {
                        Badge(timeSignature, style: .signature)
                    }
                }
            }

            Spacer()

            selectionIndicator(for: song)
        }
    }

    @ViewBuilder
    private func selectionIndicator(for song: Song) -> some View {
        if let index = selectedSongs.firstIndex(of: song.id) {
            Text("\(index + 1)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(Color.primaryBlack)
                .frame(width: 24, height: 24)
                .background(Color.accentGold)
                .clipShape(Circle())
        } else {
            Image(systemName: "circle")
                .foregroundStyle(Color.textSecondary)
        }
    }

    private func toggleSongSelection(_ song: Song) {
        if let index = selectedSongs.firstIndex(of: song.id) {
            selectedSongs.remove(at: index)
        } else {
            selectedSongs.append(song.id)
        }
    }

    private func accessibilityLabel(for song: Song) -> String {
        var label = song.title
        if let key = song.key {
            label += ", " + LocalizedString.musicKey.localized + " \(key)"
        }
        if let tempo = song.tempo {
            label += ", " + LocalizedString.musicTempo.localized + " \(tempo) BPM"
        }
        if let timeSignature = song.timeSignature {
            label += ", " + LocalizedString.musicTimeSignature.localized + " \(timeSignature)"
        }
        return label
    }

    var body: some View {
        NavigationStack {
            contentView
            .navigationTitle(LocalizedString.setlistSongsAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isAlphabetical.toggle()
                    } label: {
                        Label(
                            isAlphabetical ? LocalizedString.addSongSortByAdded.localized : LocalizedString.addSongSortByName.localized,
                            systemImage: isAlphabetical ? "clock.arrow.circlepath" : "textformat.abc"
                        )
                        .labelStyle(.titleAndIcon)
                        .font(.footnote)
                    }
                    .foregroundStyle(Color.accentGold)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized + " (\(selectedSongs.count))") {
                        addSongs()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(selectedSongs.isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(selectedSongs.isEmpty)
                    .accessibilityLabel(LocalizedString.setlistSongsAdd.localized)
                    .accessibilityValue((selectedSongs.count == 1 ? LocalizedString.songsCountSingular : LocalizedString.songsCount).localized(selectedSongs.count))
                    .accessibilityHint(selectedSongs.isEmpty ? LocalizedString.addSongHintEmpty.localized : LocalizedString.addSongHintAdd.localized(selectedSongs.count))
                }
            }
            .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
        }
    }

    private func addSongs() {
        // 선택한 순서대로 곡 추가 (원곡 복제)
        // 옵셔널 배열 초기화
        if setlist.items == nil {
            setlist.items = []
        }

        for (index, songID) in selectedSongs.enumerated() {
            if let song = allSongs.first(where: { $0.id == songID }) {
                // Song으로부터 데이터를 복제하여 SetlistItem 생성
                let item = SetlistItem(order: (setlist.items?.count ?? 0) + index, cloneFrom: song)
                item.setlist = setlist

                // 섹션들의 관계 설정
                for section in (item.sections ?? []) {
                    section.setlistItem = item
                    modelContext.insert(section)
                }

                setlist.items?.append(item)
                modelContext.insert(item)
            }
        }

        setlist.updatedAt = Date()
        try? modelContext.save()

        dismiss()
    }
}

#Preview {
    AddSongToSetlistView(setlist: Setlist(title: "Test"))
        .modelContainer(for: [Song.self, Setlist.self], inMemory: true)
}
