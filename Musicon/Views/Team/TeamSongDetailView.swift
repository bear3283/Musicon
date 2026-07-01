//
//  TeamSongDetailView.swift
//  Musicon
//
//  팀 곡 상세 — 기존 SongDetailView를 그대로 재사용해 개인 곡과 100% 동일한 UI로 표시.
//  TeamSong → 임시 Song(격리 in-memory) 변환 후 읽기 전용으로 띄움(악보·핀·필기·곡구조 동일).
//  우측 상단 … 메뉴(개인 곡과 동일 형태): 편집권자=곡 수정 / 팀원=수정 요청,
//  공통=코드 미리보기·내 곡으로 가져오기(복제).
//

import SwiftUI
import SwiftData
import UIKit

struct TeamSongDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let song: TeamSong
    let membership: TeamMembership?

    @State private var showingRequest = false
    @State private var showChordPreview = false
    @State private var showingImportSuccess = false
    @State private var previewSong: Song?

    // 외부 링크 공유
    @State private var isSharing = false
    @State private var shareURL: URL?
    @State private var shareImage: UIImage?
    @State private var showingShare = false
    @State private var shareError: Error?

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    var body: some View {
        Group {
            if let previewSong {
                // 기존 곡 상세 재사용. 편집권자는 정보(키/템포/박자 등)를 개인 곡과 동일한
                // 인라인 UI(Picker·TapTempo·코드 미리듣기)로 편집 → 콜백에서 TeamSong 반영.
                SongDetailView(
                    song: previewSong,
                    isReadOnly: true,
                    infoEditableInReadOnly: canEdit,
                    onInfoSaved: { reflectInfoToTeamSong() },
                    structureEditableInReadOnly: canEdit
                )
                .modelContainer(TeamModelAdapter.previewContainer)
            } else {
                Color.brandSurface.ignoresSafeArea()
            }
        }
        .overlay(alignment: .center) {
            if showChordPreview {
                FloatingChordPreviewView(isPresented: $showChordPreview, initialRoot: song.key ?? "C")
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    // 편집권자는 곡 정보 행의 연필로 인라인 편집(개인 곡과 동일). 비편집권자는 수정 요청.
                    if !canEdit && canRequest {
                        Button { showingRequest = true } label: {
                            Label("수정 요청", systemImage: "exclamationmark.bubble")
                        }
                    }
                    Button {
                        withAnimation(MusiconMotion.sheet) { showChordPreview.toggle() }
                    } label: {
                        Label(LocalizedString.chordPreviewTitle.localized, systemImage: "pianokeys")
                    }
                    Button {
                        importToMyLibrary()
                    } label: {
                        Label("내 곡으로 가져오기", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        Task { await shareSong() }
                    } label: {
                        Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                    }
                    .disabled(isSharing)
                } label: {
                    if isSharing {
                        ProgressView()
                    } else {
                        Image(systemName: "ellipsis.circle").foregroundStyle(Color.brandAccent)
                    }
                }
            }
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: song.teamID, targetType: .song, targetID: song.id, targetTitle: song.title)
        }
        .alert("내 곡으로 가져왔습니다", isPresented: $showingImportSuccess) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text("'\(song.title)'이(가) 내 곡 목록에 복사되었습니다. 팀 곡과 별개로 자유롭게 수정할 수 있습니다.")
        }
        .sheet(isPresented: $showingShare) {
            if let shareURL {
                ShareActivityView(
                    url: shareURL,
                    title: song.title,
                    subtitle: "Musicon에서 공유됨",
                    previewImage: shareImage,
                    youtubeLinks: (song.youtubeLink.map { [$0] }) ?? [],
                    onComplete: { _ in
                        showingShare = false
                        self.shareURL = nil
                    }
                )
            }
        }
        .alert("공유 오류", isPresented: .constant(shareError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { shareError = nil }
        } message: {
            Text(shareError?.localizedDescription ?? "")
        }
        .onAppear(perform: refreshPreview)
        .onDisappear { reflectStructureToTeamSong() }
    }

    /// 편집한 곡 구조(임시 Song.sections)를 TeamSong.sectionsJSON에 반영 + 변경로그 + 동기화.
    /// 구조 편집은 임시 컨테이너에서 이뤄지므로, 화면을 벗어날 때 최종 상태를 TeamSong에 저장한다.
    private func reflectStructureToTeamSong() {
        guard canEdit, let p = previewSong else { return }
        let newJSON = TeamContentService.sectionsJSON(from: p.sections)
        guard newJSON != song.sectionsJSON else { return }   // 실제 변경 없으면 종료
        song.sectionsJSON = newJSON
        song.lastEditedByUserID = TeamCurrentUser.id
        song.updatedAt = Date()

        let activity = TeamActivityService(context: teamContext)
        activity.log(teamID: song.teamID, targetType: .song, targetID: song.id,
                     changeType: .songStructureEdited,
                     summary: TeamActivityService.songStructureSummary(title: song.title))
        try? teamContext.save()

        Task {
            let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
            if let team = all.first(where: { $0.id == song.teamID }) {
                await TeamSyncService.shared.sync(team: team, context: teamContext)
            }
        }
    }

    /// 팀 곡을 외부 링크로 공유(개인 곡 공유와 동일 — Public DB 업로드 후 공유 시트).
    private func shareSong() async {
        guard let previewSong else { return }
        isSharing = true
        defer { isSharing = false }
        do {
            let url = try await CloudKitSharingService.shared.exportSongToPublic(
                song: previewSong,
                modelContext: TeamModelAdapter.previewContainer.mainContext
            )
            let renderer = ImageRenderer(content: SongShareCardView(song: previewSong))
            renderer.scale = 2.0
            shareImage = renderer.uiImage
            shareURL = url
            showingShare = true
        } catch {
            shareError = error
        }
    }

    // MARK: - Actions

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

    /// 인라인 편집 결과(임시 Song) → TeamSong 역반영 + 변경로그(R10) + 동기화.
    /// TeamSong(옛 값) vs previewSong(편집값) 비교로 "무엇을 어떻게" 추출.
    private func reflectInfoToTeamSong() {
        guard let p = previewSong else { return }

        var changes: [(field: String, old: String, new: String)] = []
        func track(_ field: String, _ old: String?, _ new: String?) {
            let o = old ?? "", n = new ?? ""
            if o != n { changes.append((field, o.isEmpty ? "없음" : o, n.isEmpty ? "없음" : n)) }
        }
        if song.title != p.title { changes.append(("제목", song.title, p.title)) }
        track("키", song.key, p.key)
        if song.tempo != p.tempo {
            changes.append(("템포", song.tempo.map { "\($0)" } ?? "없음", p.tempo.map { "\($0)" } ?? "없음"))
        }
        track("박자", song.timeSignature, p.timeSignature)
        track("유튜브", song.youtubeLink, p.youtubeLink)

        guard !changes.isEmpty else { return }   // 실제 변경 없으면 종료

        // TeamSong에 반영
        song.title = p.title
        song.key = p.key
        song.tempo = p.tempo
        song.timeSignature = p.timeSignature
        song.youtubeLink = p.youtubeLink
        song.lastEditedByUserID = TeamCurrentUser.id
        song.updatedAt = Date()

        // 변경 로그(R9, R10)
        let activity = TeamActivityService(context: teamContext)
        let summary = TeamActivityService.songInfoSummary(title: song.title, changes: changes)
        activity.log(teamID: song.teamID, targetType: .song, targetID: song.id,
                     changeType: .songInfoChanged, summary: summary)

        try? teamContext.save()
        // previewSong과 TeamSong 값이 이미 일치하므로 preview 재생성 없이 동기화만(화면 깜빡임 방지)
        Task {
            let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
            if let team = all.first(where: { $0.id == song.teamID }) {
                await TeamSyncService.shared.sync(team: team, context: teamContext)
            }
        }
    }

    /// 팀 곡을 내 개인 곡 라이브러리(저장소 A)로 복제. 팀 곡과 독립.
    private func importToMyLibrary() {
        let ctx = MusiconApp.sharedModelContainer.mainContext
        let newSong = Song(
            title: song.title,
            tempo: song.tempo,
            key: song.key,
            timeSignature: song.timeSignature,
            youtubeLink: song.youtubeLink,
            sheetMusicImages: song.sheetMusicImages
        )
        newSong.notes = song.notes
        newSong.sectionPinsJSON = song.sectionPinsJSON
        newSong.chordPinsJSON = song.chordPinsJSON
        newSong.annotationDataPerImage = song.annotationDataPerImage
        newSong.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
        newSong.sections = TeamContentService.decodeSections(song.sectionsJSON).map { sv in
            SongSection(
                type: SectionType(rawValue: sv.typeRawValue) ?? .verse,
                order: sv.order,
                customLabel: sv.customLabel,
                customName: sv.customName
            )
        }
        ctx.insert(newSong)
        try? ctx.save()
        showingImportSuccess = true
    }
}
