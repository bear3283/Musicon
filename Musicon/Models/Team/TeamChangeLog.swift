//
//  TeamChangeLog.swift
//  Musicon
//
//  찬양팀 변경 알림/코멘트 (P1 모델 정의, 생성 로직은 P5) — "누가/무엇을/어떻게".
//  곡 구조 수정·콘티 순서 수정·곡 삭제·곡 정보 변경 등을 기록(R9, R10).
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.5
//

import Foundation
import SwiftData

// MARK: - Target Type

enum TeamChangeTarget: String, Codable {
    case song
    case setlist
    case folder
    case member
}

// MARK: - Change Type

enum TeamChangeType: String, Codable {
    case songStructureEdited  // 곡 구조 수정 (R10)
    case setlistReordered     // 콘티 순서 수정 (R10)
    case songRemoved          // 곡 삭제 (R10)
    case songInfoChanged      // 곡 정보 변경: key/tempo/notes 등 (R10)
    case songAdded            // 곡 추가
    case setlistEdited        // 콘티 일반 수정
    case folderChanged        // 폴더 이동/생성
    case memberJoined         // 멤버 합류
    case memberRemoved        // 멤버 제거
    case roleChanged          // 역할/권한 변경
    case comment              // 자유 코멘트

    var iconName: String {
        switch self {
        case .songStructureEdited: return "music.note.list"
        case .setlistReordered:    return "arrow.up.arrow.down"
        case .songRemoved:         return "trash"
        case .songInfoChanged:     return "pencil"
        case .songAdded:           return "plus.circle"
        case .setlistEdited:       return "square.and.pencil"
        case .folderChanged:       return "folder"
        case .memberJoined:        return "person.badge.plus"
        case .memberRemoved:       return "person.badge.minus"
        case .roleChanged:         return "key"
        case .comment:             return "text.bubble"
        }
    }
}

// MARK: - Change Log Entry

@Model
final class TeamChangeLogEntry {
    var id: UUID = UUID()
    var teamID: UUID = UUID()

    var targetTypeRawValue: String = TeamChangeTarget.song.rawValue
    var targetID: UUID = UUID()

    var changeTypeRawValue: String = TeamChangeType.comment.rawValue

    var authorUserID: String = ""
    var authorName: String = ""

    /// 사람이 읽는 요약 — "BPM 72 → 76", "Verse 2를 Chorus 뒤로 이동".
    var summaryText: String = ""

    /// before/after 상세 (선택, JSON).
    var diffJSON: String?

    var createdAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        targetType: TeamChangeTarget,
        targetID: UUID,
        changeType: TeamChangeType,
        authorUserID: String,
        authorName: String,
        summaryText: String,
        diffJSON: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.targetTypeRawValue = targetType.rawValue
        self.targetID = targetID
        self.changeTypeRawValue = changeType.rawValue
        self.authorUserID = authorUserID
        self.authorName = authorName
        self.summaryText = summaryText
        self.diffJSON = diffJSON
        self.createdAt = createdAt
    }

    // MARK: - Computed

    var targetType: TeamChangeTarget {
        TeamChangeTarget(rawValue: targetTypeRawValue) ?? .song
    }

    var changeType: TeamChangeType {
        TeamChangeType(rawValue: changeTypeRawValue) ?? .comment
    }
}
