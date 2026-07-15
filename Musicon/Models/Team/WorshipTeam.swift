//
//  WorshipTeam.swift
//  Musicon
//
//  찬양팀 협업 기능 (P1) — 팀 루트 엔티티.
//  저장소 B(별도 ModelContainer, cloudKitDatabase: .none)에 저장.
//  P2에서 CKShare 비공개 공유 영역으로 CKSyncEngine 동기화 예정.
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md
//

import Foundation
import SwiftData

@Model
final class WorshipTeam {
    // CloudKit 호환: 기본값 추가, .unique 미사용
    var id: UUID = UUID()
    var name: String = ""

    /// 생성자(초기 팀장)의 사용자 ID.
    /// CloudKit 사용자 ID(CKUserRecordID) 기반. 미로그인/오프라인 시 로컬 UUID 폴백(TeamCurrentUser).
    var ownerUserID: String = ""

    var iconName: String = "person.3.fill"
    var colorHex: String = "#D9A521"

    /// 팀 초대 식별자. P1: 로컬 생성 코드. P2: CKShare URL 연동.
    var inviteCode: String = ""

    /// 공유받은 팀이면 소유자의 CloudKit ownerName(존 ID 구성에 필요). nil = 내가 만든 팀(Private DB).
    /// P2c CKShare 공유 라우팅: nil → privateDatabase, 값 있음 → sharedDatabase.
    var sharedZoneOwnerName: String?

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    /// 공유받은 팀 여부(내가 만든 팀이 아님).
    var isSharedWithMe: Bool { sharedZoneOwnerName != nil }

    init(
        id: UUID = UUID(),
        name: String,
        ownerUserID: String,
        iconName: String = "person.3.fill",
        colorHex: String = "#D9A521",
        inviteCode: String = WorshipTeam.generateInviteCode(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.ownerUserID = ownerUserID
        self.iconName = iconName
        self.colorHex = colorHex
        self.inviteCode = inviteCode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // MARK: - Validation

    func validate() throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TeamError.emptyTeamName }
        guard trimmed.count <= 30 else { throw TeamError.teamNameTooLong }
    }

    // MARK: - Invite Code

    /// 사람이 읽기 쉬운 8자리 초대 코드 (혼동 문자 제외).
    static func generateInviteCode() -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<8).map { _ in chars.randomElement()! })
    }

    // MARK: - Predefined

    static let predefinedIcons: [String] = [
        "person.3.fill", "music.mic", "guitars.fill", "pianokeys.inverse",
        "music.note.list", "hands.and.sparkles.fill", "star.fill", "heart.fill"
    ]

    static let predefinedColors: [String] = [
        "#D9A521", "#FF6B6B", "#4ECDC4", "#45B7D1",
        "#96CEB4", "#DDA0DD", "#9B59B6", "#1ABC9C"
    ]
}
