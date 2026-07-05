//
//  TeamFolder.swift
//  Musicon
//
//  찬양팀 폴더 (P1) — 팀 안에서 곡·콘티를 함께 관리. 최대 2단계 중첩.
//  개인 Folder 구조를 팀 스코프로 미러링하되, 연결은 ID 참조(parentID/folderID)로
//  단순화하여 P2 CKSyncEngine 수동 동기화에 유리하도록 설계.
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.3
//

import Foundation
import SwiftData

@Model
final class TeamFolder {
    // CloudKit 호환: 기본값 추가
    var id: UUID = UUID()
    var teamID: UUID = UUID()
    var name: String = ""
    var iconName: String = "folder.fill"
    var colorHex: String = "#D9A521"
    var sortOrder: Int = 0

    /// 상위 폴더 ID (nil = 루트). 관계 대신 ID 참조 — 동기화 단순화.
    var parentID: UUID?

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        name: String,
        iconName: String = "folder.fill",
        colorHex: String = "#D9A521",
        sortOrder: Int = 0,
        parentID: UUID? = nil
    ) {
        self.id = id
        self.teamID = teamID
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.parentID = parentID
    }

    // MARK: - Validation

    func validate() throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TeamError.emptyFolderName }
        guard trimmed.count <= 30 else { throw TeamError.folderNameTooLong }
    }
}
