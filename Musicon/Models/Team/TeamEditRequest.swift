//
//  TeamEditRequest.swift
//  Musicon
//
//  찬양팀 수정 요청 (P1 모델 정의, 워크플로는 P5) — 팀원이 직접 수정 대신 요청 생성.
//  팀장/부팀장 승인 시 실제 변경 + 변경 로그 기록(R7).
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.6
//

import Foundation
import SwiftData

enum TeamRequestStatus: String, Codable {
    case pending
    case approved
    case rejected
}

@Model
final class TeamEditRequest {
    var id: UUID = UUID()
    var teamID: UUID = UUID()

    var targetTypeRawValue: String = TeamChangeTarget.song.rawValue
    var targetID: UUID = UUID()

    var requesterUserID: String = ""
    var requesterName: String = ""

    /// 요청 내용 — "2절 키를 A로 올려주세요".
    var message: String = ""

    /// 구체적 제안(선택, JSON).
    var proposedDiffJSON: String?

    var statusRawValue: String = TeamRequestStatus.pending.rawValue

    var reviewedByUserID: String?
    var createdAt: Date = Date()
    var reviewedAt: Date?

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        targetType: TeamChangeTarget,
        targetID: UUID,
        requesterUserID: String,
        requesterName: String,
        message: String,
        proposedDiffJSON: String? = nil,
        status: TeamRequestStatus = .pending,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.targetTypeRawValue = targetType.rawValue
        self.targetID = targetID
        self.requesterUserID = requesterUserID
        self.requesterName = requesterName
        self.message = message
        self.proposedDiffJSON = proposedDiffJSON
        self.statusRawValue = status.rawValue
        self.createdAt = createdAt
    }

    // MARK: - Computed

    var targetType: TeamChangeTarget {
        TeamChangeTarget(rawValue: targetTypeRawValue) ?? .song
    }

    var status: TeamRequestStatus {
        get { TeamRequestStatus(rawValue: statusRawValue) ?? .pending }
        set { statusRawValue = newValue.rawValue }
    }
}
