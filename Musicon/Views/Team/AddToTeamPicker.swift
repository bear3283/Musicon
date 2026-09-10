//
//  AddToTeamPicker.swift
//  Musicon
//
//  내 곡/콘티를 팀에 추가하는 다중 선택 피커 (P3, R3).
//  개인 데이터(저장소 A)는 MusiconApp.sharedModelContainer에서 직접 fetch,
//  선택 항목을 팀(저장소 B)으로 격리 복제(TeamContentService.addSong/addSetlist).
//

import SwiftUI
import SwiftData

struct AddToTeamPicker: View {
    @Environment(\.modelContext) private var teamContext   // 저장소 B
    @Environment(\.dismiss) private var dismiss

    let teamID: UUID
    let folderID: UUID?
    /// 시트가 처음 열릴 때 보여줄 모드(자료실 현재 탭과 맞춤)
    var initialMode: PickMode = .song
    var onAdded: () -> Void = {}

    @State private var mode: PickMode = .song
    @State private var didInitMode = false
    @State private var selectedSongIDs: Set<UUID> = []
    @State private var selectedSetlistIDs: Set<UUID> = []
    @State private var searchText = ""

    // 정렬은 팀 자료실과 키를 공유 → 여기서 고른 순서 그대로 자료실에 보인다
    @AppStorage(TeamLibraryPrefKey.songSort) private var songSort: SongSortOption = .titleAsc
    @AppStorage(TeamLibraryPrefKey.setlistSort) private var setlistSort: SetlistSortOption = .createdAtDesc

    // 개인 데이터(저장소 A)에서 직접 로드
    @State private var personalSongs: [Song] = []
    @State private var personalSetlists: [Setlist] = []

    enum PickMode { case song, setlist }

    // MARK: - 검색 + 정렬 적용

    private var visibleSongs: [Song] {
        var result = personalSongs
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.key?.localizedStandardContains(searchText) ?? false)
            }
        }
        return result.sorted(using: songSort)
    }

    private var visibleSetlists: [Setlist] {
        var result = personalSetlists
        if !searchText.isEmpty {
            result = result.filter { setlist in
                setlist.title.localizedStandardContains(searchText) ||
                (setlist.items ?? []).contains { $0.title.localizedStandardContains(searchText) }
            }
        }
        return result.sorted(using: setlistSort)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()
                VStack(spacing: 0) {
                    modePicker
                    if mode == .song { songList } else { setlistList }
                }
            }
            .navigationTitle(LocalizedString.teamAddToTeamTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: mode == .song
                            ? LocalizedString.songsSearch.localized
                            : LocalizedString.setlistsSearch.localized)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        sortMenu
                        Button(LocalizedString.actionAdd.localized) { addSelected() }
                            .fontWeight(.semibold)
                            .disabled(selectedSongIDs.isEmpty && selectedSetlistIDs.isEmpty)
                    }
                }
            }
            .onAppear {
                if !didInitMode { mode = initialMode; didInitMode = true }
                loadPersonalData()
            }
        }
    }

    // MARK: - Mode Picker

    /// 곡/콘티 목록과 동일한 정렬 메뉴 패턴
    @ViewBuilder
    private var sortMenu: some View {
        Menu {
            if mode == .song {
                ForEach(SongSortOption.allCases) { option in
                    Button {
                        songSort = option
                    } label: {
                        Label(option.localizedName,
                              systemImage: songSort == option ? "checkmark" : option.iconName)
                    }
                }
            } else {
                ForEach(SetlistSortOption.allCases) { option in
                    Button {
                        setlistSort = option
                    } label: {
                        Label(option.localizedName,
                              systemImage: setlistSort == option ? "checkmark" : option.iconName)
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down.circle")
        }
    }

    private var modePicker: some View {
        Picker("", selection: $mode) {
            Text(LocalizedString.teamTabSongs.localized).tag(PickMode.song)
            Text(LocalizedString.teamTabSetlists.localized).tag(PickMode.setlist)
        }
        .pickerStyle(.segmented)
        .padding(Spacing.md)
    }

    // MARK: - Song List

    private var songList: some View {
        Group {
            if visibleSongs.isEmpty {
                emptyHint((personalSongs.isEmpty ? LocalizedString.teamPickerNoSongs : LocalizedString.teamSearchNoResult).localized)
            } else {
                List {
                    ForEach(visibleSongs) { song in
                        selectableRow(
                            title: song.title,
                            subtitle: songSubtitle(song),
                            isSelected: selectedSongIDs.contains(song.id)
                        ) {
                            toggle(&selectedSongIDs, song.id)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }

    private var setlistList: some View {
        Group {
            if visibleSetlists.isEmpty {
                emptyHint((personalSetlists.isEmpty ? LocalizedString.teamPickerNoSetlists : LocalizedString.teamSearchNoResult).localized)
            } else {
                List {
                    ForEach(visibleSetlists) { setlist in
                        selectableRow(
                            title: setlist.title,
                            subtitle: setlistSongNames(setlist),
                            isSelected: selectedSetlistIDs.contains(setlist.id)
                        ) {
                            toggle(&selectedSetlistIDs, setlist.id)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }

    // MARK: - Row

    private func selectableRow(title: String, subtitle: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? Color.brandAccent : Color.textSecondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.cardTitle).foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    Text(subtitle).font(.labelMedium).foregroundStyle(Color.textSecondary)
                        .lineLimit(2)   // 콘티 곡 이름이 길면 2줄까지, 넘으면 말줄임
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
    }

    private func emptyHint(_ text: String) -> some View {
        VStack {
            Spacer()
            Text(text).font(.bodyMedium).foregroundStyle(Color.textSecondary)
            Spacer()
        }
    }

    private func songSubtitle(_ song: Song) -> String {
        var parts: [String] = []
        if let key = song.key { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        return parts.isEmpty ? LocalizedString.teamInfoNone.localized : parts.joined(separator: " · ")
    }

    /// 콘티에 포함된 곡 이름 목록(순서대로). 빈 콘티는 안내 문구.
    private func setlistSongNames(_ setlist: Setlist) -> String {
        let names = (setlist.items ?? [])
            .sorted { $0.order < $1.order }
            .map { $0.title.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !names.isEmpty else { return LocalizedString.teamSongsNone.localized }
        return names.joined(separator: ", ")
    }

    // MARK: - Logic

    private func toggle(_ set: inout Set<UUID>, _ id: UUID) {
        if set.contains(id) { set.remove(id) } else { set.insert(id) }
    }

    private func loadPersonalData() {
        let ctx = MusiconApp.sharedModelContainer.mainContext
        personalSongs = (try? ctx.fetch(FetchDescriptor<Song>(sortBy: [SortDescriptor(\.title)]))) ?? []
        personalSetlists = (try? ctx.fetch(FetchDescriptor<Setlist>(sortBy: [SortDescriptor(\.title)]))) ?? []
    }

    private func addSelected() {
        let service = TeamContentService(context: teamContext)
        for song in personalSongs where selectedSongIDs.contains(song.id) {
            service.addSong(song, toTeam: teamID, folderID: folderID)
        }
        for setlist in personalSetlists where selectedSetlistIDs.contains(setlist.id) {
            service.addSetlist(setlist, toTeam: teamID, folderID: folderID)
        }
        try? service.save()
        onAdded()
        dismiss()
    }
}
