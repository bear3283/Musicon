//
//  TeamSong.swift
//  Musicon
//
//  찬양팀 곡 (P1) — 개인 Song의 격리된 깊은 복제본.
//  팀 추가 시 개인 데이터에서 값 복사만 수행, 이후 팀 내 수정은 원본에 영향 없음(R4).
//  곡 구조는 sectionsJSON으로 직렬화 저장(개인 Song↔CloudKit 변환 패턴과 일관).
//  P3에서 개인 Song → TeamSong 복제 로직(TeamContentService) 추가 예정.
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.4
//

import Foundation
import SwiftData

@Model
final class TeamSong {
    // CloudKit 호환: 기본값 추가
    var id: UUID = UUID()
    var teamID: UUID = UUID()

    /// 소속 폴더 ID (nil = 폴더 미지정). ID 참조 — 동기화 단순화.
    var folderID: UUID?

    /// 출처 추적용 개인 곡 ID (참조만, 역동기화 없음).
    var originPersonalSongID: UUID?

    // 곡 정보
    var title: String = ""
    var key: String?
    var tempo: Int?
    var timeSignature: String?
    var notes: String?
    var youtubeLink: String?

    // ⚠️ CRITICAL: @Attribute(.externalStorage) 제거 시 데이터 유실 — DATABASE_MIGRATION_GUIDE.md
    @Attribute(.externalStorage)
    var sheetMusicImages: [Data] = []

    /// 곡 구조 직렬화(JSON). 개인 Song의 sections를 [{type, order, customLabel, customName}]로.
    var sectionsJSON: String?

    // 악보 핀/필기 (개인 Song과 동일 직렬화 포맷)
    var sectionPinsJSON: String?
    var chordPinsJSON: String?

    @Attribute(.externalStorage)
    var annotationDataPerImage: [Data] = []
    var annotationCanvasSizesJSON: String?

    /// 마지막 수정자 (변경 알림용). CloudKit 사용자 ID(CKUserRecordID), 폴백 로컬 UUID.
    var lastEditedByUserID: String = ""

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        folderID: UUID? = nil,
        originPersonalSongID: UUID? = nil,
        title: String,
        key: String? = nil,
        tempo: Int? = nil,
        timeSignature: String? = nil,
        notes: String? = nil,
        youtubeLink: String? = nil,
        sheetMusicImages: [Data] = [],
        sectionsJSON: String? = nil,
        lastEditedByUserID: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.folderID = folderID
        self.originPersonalSongID = originPersonalSongID
        self.title = title
        self.key = key
        self.tempo = tempo
        self.timeSignature = timeSignature
        self.notes = notes
        self.youtubeLink = youtubeLink
        self.sheetMusicImages = sheetMusicImages
        self.sectionsJSON = sectionsJSON
        self.lastEditedByUserID = lastEditedByUserID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
