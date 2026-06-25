//
//  TeamContentBrowserView.swift
//  Musicon
//
//  팀 곡·콘티·폴더 통합 브라우저 (P3, R5) — 폴더로 진입하며 곡/콘티를 함께 표시.
//  권한(editContent/manageFolders)에 따라 추가·삭제 노출. 변경 후 CloudKit 동기화.
//

import SwiftUI
import SwiftData

struct TeamContentBrowserView: View {
    @Environment(\.modelContext) private var teamContext   // 저장소 B

    let teamID: UUID
    let membership: TeamMembership?
    /// 현재 폴더(nil = 루트)
    var folder: TeamFolder? = nil

    @State private var folders: [TeamFolder] = []
    @State private var songs: [TeamSong] = []
    @State private var setlists: [TeamSetlist] = []

    @State private var showingAddPicker = false
    @State private var showingCreateFolder = false
    @State private var newFolderName = ""

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canManageFolders: Bool { membership?.can(.manageFolders) ?? false }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            if folders.isEmpty && songs.isEmpty && setlists.isEmpty {
                emptyState
            } else {
                List {
                    if !folders.isEmpty {
                        Section("폴더") {
                            ForEach(folders) { f in
                                NavigationLink {
                                    TeamContentBrowserView(teamID: teamID, membership: membership, folder: f)
                                } label: {
                                    folderRow(f)
                                }
                                .swipeActions {
                                    if canManageFolders {
                                        Button(role: .destructive) { deleteFolder(f) } label: {
                                            Label("삭제", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    if !songs.isEmpty {
                        Section("곡") {
                            ForEach(songs) { s in
                                NavigationLink {
                                    TeamSongDetailView(song: s, membership: membership)
                                } label: {
                                    songRow(s)
                                }
                                .swipeActions {
                                    if membership?.can(.deleteContent) ?? false {
                                        Button(role: .destructive) { deleteSong(s) } label: {
                                            Label("삭제", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    if !setlists.isEmpty {
                        Section("콘티") {
                            ForEach(setlists) { sl in
                                NavigationLink {
                                    TeamSetlistDetailView(setlist: sl, membership: membership)
                                } label: {
                                    setlistRow(sl)
                                }
                                .swipeActions {
                                    if membership?.can(.deleteContent) ?? false {
                                        Button(role: .destructive) { deleteSetlist(sl) } label: {
                                            Label("삭제", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle(folder?.name ?? "팀 자료실")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if canEdit || canManageFolders {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if canEdit {
                            Button { showingAddPicker = true } label: {
                                Label("내 곡/콘티 추가", systemImage: "plus.rectangle.on.folder")
                            }
                        }
                        if canManageFolders {
                            Button { showingCreateFolder = true } label: {
                                Label("폴더 만들기", systemImage: "folder.badge.plus")
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddPicker, onDismiss: reload) {
            AddToTeamPicker(teamID: teamID, folderID: folder?.id) {
                Task { await syncAfterChange() }
            }
        }
        .alert("폴더 만들기", isPresented: $showingCreateFolder) {
            TextField("폴더 이름", text: $newFolderName)
            Button("취소", role: .cancel) { newFolderName = "" }
            Button("만들기") { createFolder() }
        }
        .onAppear(perform: reload)
    }

    // MARK: - Rows

    private func folderRow(_ f: TeamFolder) -> some View {
        Label {
            Text(f.name).foregroundStyle(Color.textPrimary)
        } icon: {
            Image(systemName: f.iconName).foregroundStyle(Color(hex: f.colorHex))
        }
    }

    private func songRow(_ s: TeamSong) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 1) {
                Text(s.title).foregroundStyle(Color.textPrimary)
                if let key = s.key { Text(key).font(.labelMedium).foregroundStyle(Color.textSecondary) }
            }
        } icon: {
            Image(systemName: "music.note").foregroundStyle(Color.brandAccent)
        }
    }

    private func setlistRow(_ sl: TeamSetlist) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 1) {
                Text(sl.title).foregroundStyle(Color.textPrimary)
                Text("\((sl.items ?? []).count)곡").font(.labelMedium).foregroundStyle(Color.textSecondary)
            }
        } icon: {
            Image(systemName: "music.note.list").foregroundStyle(Color.brandAccent)
        }
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.brandAccent)
            Text(canEdit ? "곡이나 콘티를 추가해보세요" : "아직 자료가 없습니다")
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
            if canEdit {
                Button {
                    showingAddPicker = true
                } label: {
                    Label("내 곡/콘티 추가", systemImage: "plus")
                        .font(.cardTitle)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.vertical, Spacing.md)
                        .background(RoundedRectangle(cornerRadius: CornerRadius.medium).fill(Color.brandAccent))
                        .foregroundStyle(.white)
                }
            }
        }
    }

    // MARK: - Data

    private func reload() {
        let service = TeamContentService(context: teamContext)
        folders = service.folders(teamID: teamID, parentID: folder?.id)
        songs = service.songs(teamID: teamID, folderID: folder?.id)
        setlists = service.setlists(teamID: teamID, folderID: folder?.id)
    }

    private func createFolder() {
        guard !newFolderName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let service = TeamContentService(context: teamContext)
        try? service.createFolder(name: newFolderName.trimmingCharacters(in: .whitespaces), teamID: teamID, parentID: folder?.id)
        try? service.save()
        newFolderName = ""
        reload()
        Task { await syncAfterChange() }
    }

    private func deleteFolder(_ f: TeamFolder) {
        let id = f.id  // 삭제 전 id 캡처
        let service = TeamContentService(context: teamContext)
        service.deleteFolder(f)   // 내부 곡/콘티는 루트로 이동(수정 → push 반영)
        try? service.save()
        reload()
        Task { await propagateDelete([id]) }
    }

    private func deleteSong(_ s: TeamSong) {
        let id = s.id
        let service = TeamContentService(context: teamContext)
        service.deleteSong(s)
        try? service.save()
        reload()
        Task { await propagateDelete([id]) }
    }

    private func deleteSetlist(_ sl: TeamSetlist) {
        // 콘티 + 하위 곡(별도 레코드)도 함께 클라우드에서 삭제 — 삭제 전 id 수집
        var ids = [sl.id]
        ids += (sl.items ?? []).map { $0.id }
        let service = TeamContentService(context: teamContext)
        service.deleteSetlist(sl)
        try? service.save()
        reload()
        Task { await propagateDelete(ids) }
    }

    private func currentTeam() -> WorshipTeam? {
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        return all.first { $0.id == teamID }
    }

    /// 삭제를 CloudKit에 전파(C3) 후 동기화.
    private func propagateDelete(_ ids: [UUID]) async {
        guard let team = currentTeam() else { return }
        await TeamSyncService.shared.deleteFromCloud(recordIDs: ids, for: team)
        await TeamSyncService.shared.sync(team: team, context: teamContext)
        reload()
    }

    private func syncAfterChange() async {
        guard let team = currentTeam() else { return }
        await TeamSyncService.shared.sync(team: team, context: teamContext)
        reload()
    }
}
