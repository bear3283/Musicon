//
//  CreateSetlistView.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Form view for creating new setlists
//

import SwiftUI
import SwiftData

struct CreateSetlistView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var performanceDate = Date()
    @State private var notes = ""
    @State private var selectedSongs: [Song.ID] = []
    @State private var showingAddSongSheet = false

    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""

    @Query(sort: \Song.title) private var allSongs: [Song]

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.musicBasicInfo.localized) {
                    TextField(LocalizedString.setlistTitlePlaceholder.localized, text: $title)
                        .accessibilityLabel(LocalizedString.a11ySetlistTitle.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistTitleHint.localized)

                    DatePicker(
                        LocalizedString.setlistPerformanceDate.localized,
                        selection: $performanceDate,
                        displayedComponents: [.date]
                    )
                    .accessibilityLabel(LocalizedString.a11ySetlistPerformanceDate.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistPerformanceDateHint.localized)
                }

                Section {
                    Button {
                        showingAddSongSheet = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(Color.accentGold)
                            Text(LocalizedString.setlistSongsAdd.localized)
                                .foregroundStyle(.primary)
                            Spacer()
                            if !selectedSongs.isEmpty {
                                Text("\(selectedSongs.count)곡")
                                    .foregroundStyle(.secondary)
                                    .font(.callout)
                            }
                        }
                    }
                    .disabled(allSongs.isEmpty)

                    // 선택된 곡 목록 표시
                    if !selectedSongs.isEmpty {
                        ForEach(Array(selectedSongs.enumerated()), id: \.element) { index, songID in
                            if let song = allSongs.first(where: { $0.id == songID }) {
                                HStack {
                                    Text("\(index + 1)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundStyle(Color.accentGold)
                                        .frame(width: 24)

                                    Text(song.title)
                                        .font(.body)

                                    Spacer()
                                }
                            }
                        }
                        .onDelete { indexSet in
                            selectedSongs.remove(atOffsets: indexSet)
                        }
                        .onMove { source, destination in
                            selectedSongs.move(fromOffsets: source, toOffset: destination)
                        }
                    }
                } header: {
                    Text(LocalizedString.selectSongsSongsHeader.localized)
                }

                Section(LocalizedString.songNotes.localized) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                        .accessibilityLabel(LocalizedString.a11ySetlistNotes.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistNotesHint.localized)
                }
            }
            .navigationTitle(LocalizedString.setlistsAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSetlist()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityHint(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? LocalizedString.a11ySetlistItemAddDisabled.localized : LocalizedString.a11ySetlistItemAddEnabled.localized)
                }
            }
            .alert(LocalizedString.alertValidationTitle.localized, isPresented: $showingValidationError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
            } message: {
                Text(validationErrorMessage)
            }
            .sheet(isPresented: $showingAddSongSheet) {
                SelectSongsForNewSetlistView(selectedSongs: $selectedSongs, allSongs: allSongs)
            }
        }
    }

    // MARK: - Actions

    private func addSetlist() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            validationErrorMessage = LocalizedString.alertValidationEmptyTitle.localized
            showingValidationError = true
            return
        }

        let setlist = Setlist(
            title: trimmedTitle,
            performanceDate: performanceDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
        )

        // 옵셔널 배열 초기화
        if setlist.items == nil {
            setlist.items = []
        }

        // 선택한 곡들을 순서대로 추가
        for (index, songID) in selectedSongs.enumerated() {
            if let song = allSongs.first(where: { $0.id == songID }) {
                // Song으로부터 데이터를 복제하여 SetlistItem 생성
                let item = SetlistItem(order: index, cloneFrom: song)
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

        modelContext.insert(setlist)

        // 앱 평가 요청 트리거
        AppReviewManager.shared.didCreateSetlist()

        dismiss()
    }
}

// MARK: - SelectSongsForNewSetlistView

struct SelectSongsForNewSetlistView: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedSongs: [Song.ID]
    let allSongs: [Song]

    @State private var searchText = ""

    var filteredSongs: [Song] {
        if searchText.isEmpty {
            return allSongs
        } else {
            return allSongs.filter { $0.title.localizedStandardContains(searchText) }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredSongs.isEmpty {
                    emptyStateView
                } else {
                    songListView
                }
            }
            .navigationTitle(LocalizedString.setlistSongSelectTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .searchable(text: $searchText, prompt: LocalizedString.selectSongsSearch.localized)
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(LocalizedString.selectSongsEmpty.localized, systemImage: "music.note")
        } description: {
            if searchText.isEmpty {
                Text(LocalizedString.selectSongsEmptyHint.localized)
            } else {
                Text(LocalizedString.selectSongsNoResults.localized(searchText))
            }
        }
    }

    private var songListView: some View {
        List {
            ForEach(filteredSongs) { song in
                songRowButton(for: song)
            }
        }
    }

    private func songRowButton(for song: Song) -> some View {
        Button {
            toggleSongSelection(song)
        } label: {
            songRowContent(for: song)
        }
        .buttonStyle(.plain)
    }

    private func songRowContent(for song: Song) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(song.title)
                    .font(.titleSmall)

                HStack(spacing: Spacing.sm) {
                    // 유튜브 링크 아이콘 (링크가 있을 때만)
                    if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                        Link(destination: URL(string: youtubeLink) ?? URL(string: "https://youtube.com")!) {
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
}
