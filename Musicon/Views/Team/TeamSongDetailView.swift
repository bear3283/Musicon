//
//  TeamSongDetailView.swift
//  Musicon
//
//  팀 곡 상세 (P3 조회 + P3b 편집 골격) — 권한 기반: 편집권 있으면 정보 수정,
//  없으면 보기 전용 + 수정요청 버튼(R7). 곡 구조는 sectionsJSON 디코드 표시.
//

import SwiftUI
import SwiftData

struct TeamSongDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let song: TeamSong
    let membership: TeamMembership?

    @State private var showingEdit = false
    @State private var showingRequest = false

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    private var sections: [TeamSectionView] {
        TeamContentService.decodeSections(song.sectionsJSON)
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    infoCard
                    if !sections.isEmpty { structureCard }
                    if let notes = song.notes, !notes.isEmpty { notesCard(notes) }
                    sheetMusicCard
                }
                .padding(Spacing.lg)
            }
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                trailingToolbarButton
            }
        }
        .sheet(isPresented: $showingEdit) {
            TeamSongEditView(song: song) { Task { await sync() } }
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: song.teamID, targetType: .song, targetID: song.id, targetTitle: song.title)
        }
    }

    @ViewBuilder
    private var trailingToolbarButton: some View {
        if canEdit {
            Button { showingEdit = true } label: { Image(systemName: "pencil") }
        } else if canRequest {
            Button { showingRequest = true } label: { Image(systemName: "exclamationmark.bubble") }
                .accessibilityLabel("수정 요청")
        }
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            infoRow("키", song.key ?? "—")
            infoRow("템포", song.tempo.map { "\($0) BPM" } ?? "—")
            infoRow("박자", song.timeSignature ?? "—")
            if let yt = song.youtubeLink, !yt.isEmpty { infoRow("유튜브", yt) }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private var sheetMusicCard: some View {
        TeamSheetMusicViewer(images: song.sheetMusicImages, availableHeight: DeviceType.isIPad ? 1000 : 700)
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private var structureCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("곡 구조").font(.cardTitle).foregroundStyle(Color.textPrimary)
            FlowLayout(spacing: Spacing.sm) {
                ForEach(sections) { sec in
                    Text(sec.displayLabel)
                        .font(.labelMedium)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.brandAccent.opacity(0.15)))
                        .foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private func notesCard(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("메모").font(.cardTitle).foregroundStyle(Color.textPrimary)
            Text(notes).font(.bodyMedium).foregroundStyle(Color.textSecondary)
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.labelLarge).foregroundStyle(Color.textSecondary).frame(width: 60, alignment: .leading)
            Text(value).font(.cardSubtitle).foregroundStyle(Color.textPrimary)
            Spacer()
        }
    }

    private func sync() async {
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == song.teamID }) {
            await TeamSyncService.shared.sync(team: team, context: teamContext)
        }
    }
}
