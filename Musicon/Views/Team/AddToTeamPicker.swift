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

    // 개인 데이터(저장소 A)에서 직접 로드
    @State private var personalSongs: [Song] = []
    @State private var personalSetlists: [Setlist] = []

    enum PickMode { case song, setlist }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()
                VStack(spacing: 0) {
                    modePicker
                    if mode == .song { songList } else { setlistList }
                }
            }
            .navigationTitle("팀에 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("추가") { addSelected() }
                        .fontWeight(.semibold)
                        .disabled(selectedSongIDs.isEmpty && selectedSetlistIDs.isEmpty)
                }
            }
            .onAppear {
                if !didInitMode { mode = initialMode; didInitMode = true }
                loadPersonalData()
            }
        }
    }

    // MARK: - Mode Picker

    private var modePicker: some View {
        Picker("", selection: $mode) {
            Text("곡").tag(PickMode.song)
            Text("콘티").tag(PickMode.setlist)
        }
        .pickerStyle(.segmented)
        .padding(Spacing.md)
    }

    // MARK: - Song List

    private var songList: some View {
        Group {
            if personalSongs.isEmpty {
                emptyHint("추가할 곡이 없습니다")
            } else {
                List {
                    ForEach(personalSongs) { song in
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
            if personalSetlists.isEmpty {
                emptyHint("추가할 콘티가 없습니다")
            } else {
                List {
                    ForEach(personalSetlists) { setlist in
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
        return parts.isEmpty ? "정보 없음" : parts.joined(separator: " · ")
    }

    /// 콘티에 포함된 곡 이름 목록(순서대로). 빈 콘티는 안내 문구.
    private func setlistSongNames(_ setlist: Setlist) -> String {
        let names = (setlist.items ?? [])
            .sorted { $0.order < $1.order }
            .map { $0.title.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !names.isEmpty else { return "곡 없음" }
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
