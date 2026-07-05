//
//  TeamSetlist.swift
//  Musicon
//
//  찬양팀 콘티 (P1) — 개인 Setlist의 격리된 깊은 복제본 + 콘티 항목.
//  콘티↔항목은 강한 소유 관계라 @Relationship(cascade)로 함께 관리(편집 UI 편의).
//  팀↔콘티, 폴더↔콘티는 ID 참조(teamID/folderID).
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.4
//

import Foundation
import SwiftData

@Model
final class TeamSetlist {
    // CloudKit 호환: 기본값 추가
    var id: UUID = UUID()
    var teamID: UUID = UUID()
    var folderID: UUID?
    var originPersonalSetlistID: UUID?

    var title: String = ""
    var performanceDate: Date?
    var notes: String?

    /// 콘티 항목 — 소유 관계(cascade). CloudKit 호환: 옵셔널 배열.
    @Relationship(deleteRule: .cascade, inverse: \TeamSetlistItem.setlist)
    var items: [TeamSetlistItem]?

    var lastEditedByUserID: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        folderID: UUID? = nil,
        originPersonalSetlistID: UUID? = nil,
        title: String,
        performanceDate: Date? = nil,
        notes: String? = nil,
        items: [TeamSetlistItem]? = nil,
        lastEditedByUserID: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.folderID = folderID
        self.originPersonalSetlistID = originPersonalSetlistID
        self.title = title
        self.performanceDate = performanceDate
        self.notes = notes
        self.items = items
        self.lastEditedByUserID = lastEditedByUserID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// MARK: - Setlist Item

@Model
final class TeamSetlistItem {
    var id: UUID = UUID()
    var order: Int = 0

    @Relationship var setlist: TeamSetlist?

    // 복제된 곡 데이터 (콘티별 독립 수정)
    var title: String = ""
    var key: String?
    var tempo: Int?
    var timeSignature: String?
    var notes: String?
    var youtubeLink: String?

    // ⚠️ CRITICAL: @Attribute(.externalStorage) 제거 시 데이터 유실
    @Attribute(.externalStorage)
    var sheetMusicImages: [Data] = []

    /// 곡 구조 직렬화(JSON).
    var sectionsJSON: String?
    var sectionPinsJSON: String?
    var chordPinsJSON: String?

    @Attribute(.externalStorage)
    var annotationDataPerImage: [Data] = []
    var annotationCanvasSizesJSON: String?

    /// 마지막 로컬 변경 시각 — pull 충돌 가드(isLocalNewer)로 로컬 미푸시 편집(재정렬 등) 보호.
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        order: Int,
        title: String,
        key: String? = nil,
        tempo: Int? = nil,
        timeSignature: String? = nil,
        notes: String? = nil,
        youtubeLink: String? = nil,
        sheetMusicImages: [Data] = [],
        sectionsJSON: String? = nil
    ) {
        self.id = id
        self.order = order
        self.title = title
        self.key = key
        self.tempo = tempo
        self.timeSignature = timeSignature
        self.notes = notes
        self.youtubeLink = youtubeLink
        self.sheetMusicImages = sheetMusicImages
        self.sectionsJSON = sectionsJSON
    }
}
