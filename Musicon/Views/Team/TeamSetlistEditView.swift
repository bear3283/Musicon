//
//  TeamSetlistEditView.swift
//  Musicon
//
//  팀 콘티 편집(editContent 권한자) — 제목·날짜·메모, 곡 추가/삭제/순서 변경.
//  이전엔 만든 뒤 '순서 변경'만 가능했다. 편집은 초안(draft)에서 하고 [완료] 때 한 번에 반영 →
//  [취소]하면 아무것도 바뀌지 않는다. 삭제된 항목은 CloudKit에도 삭제를 전파한 뒤 동기화.
//

import SwiftUI
import SwiftData

struct TeamSetlistEditView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let setlist: TeamSetlist

    /// 초안 항목 — 기존 항목(existing) 또는 새로 추가할 팀 곡(newSong).
    private struct DraftEntry: Identifiable {
        let id = UUID()
        var existing: TeamSetlistItem?
        var newSong: TeamSong?
        var title: String { existing?.title ?? newSong?.title ?? "" }
        var key: String? { existing?.key ?? newSong?.key }
    }

    @State private var title = ""
    @State private var hasDate = false
    @State private var performanceDate = Date()
    @State private var notes = ""
    @State private var entries: [DraftEntry] = []
    @State private var didLoad = false
    /// 초안을 열 때 있던 항목 ID — 사용자가 지운 것만 삭제하기 위한 기준(편집 중 동기화로 들어온 항목은 지우지 않는다)
    @State private var initialItemIDs: Set<UUID> = []
    @State private var showingSongPicker = false

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            List {
                Section(LocalizedString.teamSetlistEditInfo.localized) {
                    TextField(LocalizedString.teamSetlistEditTitle.localized, text: $title)
                    Toggle(LocalizedString.teamSetlistEditDate.localized, isOn: $hasDate.animation())
                    if hasDate {
                        DatePicker("", selection: $performanceDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                    }
                    TextField(LocalizedString.teamSetlistEditNotes.localized, text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }

                Section {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        HStack(spacing: Spacing.md) {
                            Text("\(index + 1)")
                                .font(.labelLarge)
                                .foregroundStyle(Color.textSecondary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(entry.title).foregroundStyle(Color.textPrimary)
                                if let key = entry.key, !key.isEmpty {
                                    Text(key).font(.labelMedium).foregroundStyle(Color.textSecondary)
                                }
                            }
                            Spacer()
                            if entry.newSong != nil {
                                Text(LocalizedString.teamSetlistEditNewBadge.localized)
                                    .font(.labelSmall.weight(.semibold))
                                    .padding(.horizontal, 6).padding(.vertical, 1)
                                    .background(Capsule().fill(Color.brandAccent.opacity(0.15)))
                                    .foregroundStyle(Color.brandAccent)
                            }
                        }
                    }
                    .onMove { entries.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { entries.remove(atOffsets: $0) }

                    Button {
                        showingSongPicker = true
                    } label: {
                        Label(LocalizedString.teamSetlistEditAddSongs.localized, systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text(LocalizedString.teamSetlistEditSongs.localized(entries.count))
                } footer: {
                    Text(LocalizedString.teamSetlistEditSongsFooter.localized)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(LocalizedString.teamSetlistEdit.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) { commit() }
                        .fontWeight(.semibold)
                        .disabled(trimmedTitle.isEmpty)
                }
            }
            .sheet(isPresented: $showingSongPicker) {
                TeamSongMultiPicker(teamID: setlist.teamID) { picked in
                    entries.append(contentsOf: picked.map { DraftEntry(existing: nil, newSong: $0) })
                }
            }
            .onAppear(perform: loadDraft)
        }
    }

    private func loadDraft() {
        guard !didLoad else { return }
        didLoad = true
        title = setlist.title
        notes = setlist.notes ?? ""
        if let date = setlist.performanceDate {
            hasDate = true
            performanceDate = date
        }
        entries = (setlist.items ?? [])
            .sorted { $0.order < $1.order }
            .map { DraftEntry(existing: $0, newSong: nil) }
        initialItemIDs = Set(entries.compactMap { $0.existing?.id })
    }

    private func commit() {
        let now = Date()
        // 데이터 안전: 편집하는 동안 다른 기기 동기화로 항목이 추가·삭제될 수 있다.
        // - 삭제 대상 = 초안을 열 때 있었고 사용자가 목록에서 지운 항목만
        // - 편집 중 새로 들어온 항목은 지우지 않고 뒤에 붙인다
        // - 편집 중 다른 기기에서 이미 지워진 항목은 건너뛴다
        func isAlive(_ item: TeamSetlistItem) -> Bool { !item.isDeleted && item.modelContext != nil }
        let currentItems = (setlist.items ?? []).filter(isAlive)
        let keptIDs = Set(entries.compactMap { $0.existing?.id })
        let removed = currentItems.filter { initialItemIDs.contains($0.id) && !keptIDs.contains($0.id) }
        let removedIDs = removed.map(\.id)
        let arrivedDuringEdit = currentItems
            .filter { !initialItemIDs.contains($0.id) }
            .sorted { $0.order < $1.order }

        var ordered: [(existing: TeamSetlistItem?, newSong: TeamSong?)] = entries.compactMap { entry in
            if let item = entry.existing { return isAlive(item) ? (item, nil) : nil }
            return (nil, entry.newSong)
        }
        ordered += arrivedDuringEdit.map { ($0, nil) }

        var newItems: [TeamSetlistItem] = []
        var addedCount = 0
        for (index, entry) in ordered.enumerated() {
            if let item = entry.existing {
                if item.order != index { item.order = index; item.updatedAt = now }
                newItems.append(item)
            } else if let song = entry.newSong {
                let item = TeamSetlistItem(
                    order: index,
                    title: song.title,
                    key: song.key,
                    tempo: song.tempo,
                    timeSignature: song.timeSignature,
                    notes: song.notes,
                    youtubeLink: song.youtubeLink,
                    sheetMusicImages: song.sheetMusicImages,
                    sectionsJSON: song.sectionsJSON
                )
                item.sectionPinsJSON = song.sectionPinsJSON
                item.chordPinsJSON = song.chordPinsJSON
                item.annotationDataPerImage = song.annotationDataPerImage
                item.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
                item.setlist = setlist
                teamContext.insert(item)
                newItems.append(item)
                addedCount += 1
            }
        }
        for item in removed { teamContext.delete(item) }
        setlist.items = newItems

        setlist.title = trimmedTitle
        setlist.performanceDate = hasDate ? performanceDate : nil
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        setlist.notes = trimmedNotes.isEmpty ? nil : trimmedNotes
        setlist.updatedAt = now
        setlist.lastEditedByUserID = TeamCurrentUser.id

        let activity = TeamActivityService(context: teamContext)
        activity.log(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id,
                     changeType: .setlistEdited,
                     summary: LocalizedString.teamActivitySetlistEdited.localized(TeamCurrentUser.displayName, setlist.title))
        try? teamContext.save()

        let teamID = setlist.teamID
        let ctx = teamContext
        Task {
            let all = (try? ctx.fetch(FetchDescriptor<WorshipTeam>())) ?? []
            guard let team = all.first(where: { $0.id == teamID }) else { return }
            if !removedIDs.isEmpty {
                await TeamSyncService.shared.deleteFromCloud(recordIDs: removedIDs, for: team)
            }
            await TeamSyncService.shared.sync(team: team, context: ctx)
        }
        dismiss()
    }
}

// MARK: - 팀 곡 다중 선택

/// 팀 자료실의 곡(모든 폴더)에서 여러 곡을 골라 콘티에 추가.
struct TeamSongMultiPicker: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let teamID: UUID
    let onPick: ([TeamSong]) -> Void

    @State private var songs: [TeamSong] = []
    @State private var selected: [UUID] = []   // 고른 순서 유지
    @State private var searchText = ""

    private var visible: [TeamSong] {
        guard !searchText.isEmpty else { return songs }
        return songs.filter { $0.title.localizedStandardContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if songs.isEmpty {
                    VStack(spacing: Spacing.md) {
                        Image(systemName: "music.note")
                            .font(.system(size: 44, weight: .light))
                            .foregroundStyle(Color.textSecondary)
                        Text(LocalizedString.teamSetlistEditNoTeamSongs.localized)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(Spacing.lg)
                } else {
                    List(visible) { song in
                        Button {
                            if let i = selected.firstIndex(of: song.id) { selected.remove(at: i) }
                            else { selected.append(song.id) }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(song.title).foregroundStyle(Color.textPrimary)
                                    if let key = song.key, !key.isEmpty {
                                        Text(key).font(.labelMedium).foregroundStyle(Color.textSecondary)
                                    }
                                }
                                Spacer()
                                if let i = selected.firstIndex(of: song.id) {
                                    Text("\(i + 1)")
                                        .font(.labelMedium.weight(.bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.brandAccent))
                                } else {
                                    Image(systemName: "circle").foregroundStyle(Color.textTertiary)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
                }
            }
            .navigationTitle(LocalizedString.teamSetlistEditAddSongs.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        let byID = Dictionary(uniqueKeysWithValues: songs.map { ($0.id, $0) })
                        onPick(selected.compactMap { byID[$0] })
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selected.isEmpty)
                }
            }
            .onAppear {
                let id = teamID
                songs = (try? teamContext.fetch(FetchDescriptor<TeamSong>(
                    predicate: #Predicate { $0.teamID == id },
                    sortBy: [SortDescriptor(\.title)]
                ))) ?? []
            }
        }
    }
}
