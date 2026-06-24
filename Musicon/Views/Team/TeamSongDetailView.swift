//
//  TeamSongDetailView.swift
//  Musicon
//
//  팀 곡 상세 — 기존 SongDetailView를 그대로 재사용해 개인 곡과 100% 동일한 UI로 표시.
//  TeamSong → 임시 Song(격리 in-memory) 변환 후 읽기 전용 모드로 띄움(악보·핀·필기·곡구조 동일).
//  편집은 팀 권한 기반(편집권자: 정보 수정 / 그 외: 수정 요청).
//

import SwiftUI
import SwiftData

struct TeamSongDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let song: TeamSong
    let membership: TeamMembership?

    @State private var showingEdit = false
    @State private var showingRequest = false
    @State private var previewSong: Song?

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    var body: some View {
        Group {
            if let previewSong {
                // 기존 곡 상세 화면을 그대로 재사용(읽기 전용) — 개인 곡과 동일한 UI
                SongDetailView(song: previewSong, isReadOnly: true)
                    .modelContainer(TeamModelAdapter.previewContainer)
            } else {
                Color.brandSurface.ignoresSafeArea()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                trailingToolbarButton
            }
        }
        .sheet(isPresented: $showingEdit, onDismiss: refreshPreview) {
            TeamSongEditView(song: song) { Task { await sync() } }
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: song.teamID, targetType: .song, targetID: song.id, targetTitle: song.title)
        }
        .onAppear(perform: refreshPreview)
    }

    @ViewBuilder
    private var trailingToolbarButton: some View {
        if canEdit {
            Button { showingEdit = true } label: { Image(systemName: "pencil") }
                .accessibilityLabel("곡 수정")
        } else if canRequest {
            Button { showingRequest = true } label: { Image(systemName: "exclamationmark.bubble") }
                .accessibilityLabel("수정 요청")
        }
    }

    private func refreshPreview() {
        previewSong = TeamModelAdapter.previewSong(from: song)
    }

    private func sync() async {
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == song.teamID }) {
            await TeamSyncService.shared.sync(team: team, context: teamContext)
        }
        refreshPreview()
    }
}
