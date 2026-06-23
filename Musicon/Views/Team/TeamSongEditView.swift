//
//  TeamSongEditView.swift
//  Musicon
//
//  팀 곡 정보 편집 (P3b) — 권한 있는 사용자(팀장/부팀장)가 곡 정보 수정.
//  변경 시 무엇이 어떻게 바뀌었는지 자동으로 변경 로그 기록(R9,R10) → 동기화로 팀원 알림.
//  곡 구조 자체 편집은 범위 외(별도 단계). 여기선 정보(키/템포/박자/메모/링크).
//

import SwiftUI
import SwiftData

struct TeamSongEditView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let song: TeamSong
    var onSaved: () -> Void = {}

    @State private var title = ""
    @State private var key = ""
    @State private var tempoText = ""
    @State private var timeSignature = ""
    @State private var notes = ""
    @State private var youtubeLink = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("기본 정보") {
                    TextField("제목", text: $title)
                    TextField("키 (예: G)", text: $key)
                    TextField("템포 (BPM)", text: $tempoText)
                        .keyboardType(.numberPad)
                    TextField("박자 (예: 4/4)", text: $timeSignature)
                }
                Section("메모") {
                    TextField("메모", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section("링크") {
                    TextField("유튜브 링크", text: $youtubeLink)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }
            }
            .navigationTitle("곡 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("저장") { saveChanges() }.fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: populate)
        }
    }

    private func populate() {
        title = song.title
        key = song.key ?? ""
        tempoText = song.tempo.map(String.init) ?? ""
        timeSignature = song.timeSignature ?? ""
        notes = song.notes ?? ""
        youtubeLink = song.youtubeLink ?? ""
    }

    private func saveChanges() {
        // 변경 사항 추적 (무엇을 어떻게 — R10)
        var changes: [(field: String, old: String, new: String)] = []
        func track(_ field: String, _ old: String?, _ new: String) {
            let o = old ?? ""
            if o != new { changes.append((field, o.isEmpty ? "없음" : o, new.isEmpty ? "없음" : new)) }
        }

        let newTitle = title.trimmingCharacters(in: .whitespaces)
        let newTempo = Int(tempoText.trimmingCharacters(in: .whitespaces))

        if song.title != newTitle { changes.append(("제목", song.title, newTitle)) }
        track("키", song.key, key.trimmingCharacters(in: .whitespaces))
        if song.tempo != newTempo {
            changes.append(("템포", song.tempo.map { "\($0)" } ?? "없음", newTempo.map { "\($0)" } ?? "없음"))
        }
        track("박자", song.timeSignature, timeSignature.trimmingCharacters(in: .whitespaces))
        track("메모", song.notes, notes)
        track("유튜브", song.youtubeLink, youtubeLink.trimmingCharacters(in: .whitespaces))

        // 적용
        song.title = newTitle
        song.key = key.trimmingCharacters(in: .whitespaces).nilIfEmpty
        song.tempo = newTempo
        song.timeSignature = timeSignature.trimmingCharacters(in: .whitespaces).nilIfEmpty
        song.notes = notes.nilIfEmpty
        song.youtubeLink = youtubeLink.trimmingCharacters(in: .whitespaces).nilIfEmpty
        song.lastEditedByUserID = TeamCurrentUser.id
        song.updatedAt = Date()

        // 변경 로그 기록 (R9, R10)
        if !changes.isEmpty {
            let activity = TeamActivityService(context: teamContext)
            let summary = TeamActivityService.songInfoSummary(title: newTitle, changes: changes)
            activity.log(teamID: song.teamID, targetType: .song, targetID: song.id,
                         changeType: .songInfoChanged, summary: summary)
        }

        try? teamContext.save()
        onSaved()
        dismiss()
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
