//
//  TeamMembership.swift
//  Musicon
//
//  찬양팀 RBAC 핵심 (P1) — 팀원 + 역할 + 권한.
//  역할: 팀장(leader) / 부팀장(coLeader) / 팀원(member).
//  권한은 OptionSet 비트마스크. 팀원별 permissionOverride로 개별 설정 가능.
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §3.2
//

import Foundation
import SwiftData

// MARK: - Role

enum TeamRole: String, Codable, CaseIterable {
    case leader     // 찬양팀장
    case coLeader   // 찬양부팀장
    case member     // 찬양팀원

    var displayName: String {
        switch self {
        case .leader:   return LocalizedString.teamRoleLeader.localized
        case .coLeader: return LocalizedString.teamRoleCoLeader.localized
        case .member:   return LocalizedString.teamRoleMember.localized
        }
    }

    /// 역할별 기본 권한
    var defaultPermissions: TeamPermission {
        switch self {
        case .leader:
            return .all
        case .coLeader:
            return [.viewContent, .requestEdit, .comment,
                    .editContent, .deleteContent, .manageFolders, .approveRequests]
        case .member:
            return [.viewContent, .requestEdit, .comment]
        }
    }
}

// MARK: - Member Status

enum MemberStatus: String, Codable {
    case invited    // 초대됨 (수락 대기)
    case active     // 활성
    case removed    // 제거됨
}

// MARK: - Permission

struct TeamPermission: OptionSet, Codable {
    let rawValue: Int

    static let viewContent     = TeamPermission(rawValue: 1 << 0) // 콘티 보기
    static let requestEdit     = TeamPermission(rawValue: 1 << 1) // 수정 요청
    static let comment         = TeamPermission(rawValue: 1 << 2) // 코멘트
    static let editContent     = TeamPermission(rawValue: 1 << 3) // 곡/콘티 수정
    static let deleteContent   = TeamPermission(rawValue: 1 << 4) // 곡/콘티 삭제
    static let manageFolders   = TeamPermission(rawValue: 1 << 5) // 폴더 관리
    static let approveRequests = TeamPermission(rawValue: 1 << 6) // 수정요청 승인
    static let manageMembers   = TeamPermission(rawValue: 1 << 7) // 팀원 추가/삭제
    static let manageRoles     = TeamPermission(rawValue: 1 << 8) // 역할/권한 변경

    static let all: TeamPermission = [
        .viewContent, .requestEdit, .comment, .editContent, .deleteContent,
        .manageFolders, .approveRequests, .manageMembers, .manageRoles
    ]
}

// MARK: - Membership Model

@Model
final class TeamMembership {
    // CloudKit 호환: 기본값 추가
    var id: UUID = UUID()
    var teamID: UUID = UUID()

    /// CloudKit 사용자 ID(CKUserRecordID). 미로그인/오프라인 시 로컬 UUID 폴백(TeamCurrentUser).
    var userID: String = ""
    var displayName: String = ""

    /// 역할 — rawValue 저장(CloudKit 마이그레이션 안전), `role`로 노출.
    var roleRawValue: String = TeamRole.member.rawValue

    /// 권한 오버라이드 — nil이면 역할 기본 권한 사용, 값 있으면 개별 설정(비트마스크).
    var permissionOverrideRaw: Int?

    /// 상태 — rawValue 저장, `status`로 노출.
    var statusRawValue: String = MemberStatus.active.rawValue

    var joinedAt: Date = Date()

    /// 마지막 로컬 변경 시각 — pull 충돌 가드(isLocalNewer)로 로컬 미푸시 편집(이름/역할 등) 보호.
    var updatedAt: Date = Date()

    /// 마지막으로 서버와 동기화된 CKRecord systemFields(아카이브) — 낙관적 동시성/3-way 병합용(로컬 전용, push 안 함).
    var ckSystemFields: Data? = nil

    init(
        id: UUID = UUID(),
        teamID: UUID,
        userID: String,
        displayName: String,
        role: TeamRole = .member,
        permissionOverride: TeamPermission? = nil,
        status: MemberStatus = .active,
        joinedAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.userID = userID
        self.displayName = displayName
        self.roleRawValue = role.rawValue
        self.permissionOverrideRaw = permissionOverride?.rawValue
        self.statusRawValue = status.rawValue
        self.joinedAt = joinedAt
    }

    // MARK: - Computed

    var role: TeamRole {
        get { TeamRole(rawValue: roleRawValue) ?? .member }
        set { roleRawValue = newValue.rawValue }
    }

    var status: MemberStatus {
        get { MemberStatus(rawValue: statusRawValue) ?? .active }
        set { statusRawValue = newValue.rawValue }
    }

    /// 오버라이드 우선, 없으면 역할 기본 권한.
    var effectivePermissions: TeamPermission {
        if let raw = permissionOverrideRaw {
            return TeamPermission(rawValue: raw)
        }
        return role.defaultPermissions
    }

    var permissionOverride: TeamPermission? {
        get { permissionOverrideRaw.map { TeamPermission(rawValue: $0) } }
        set { permissionOverrideRaw = newValue?.rawValue }
    }

    func can(_ permission: TeamPermission) -> Bool {
        effectivePermissions.contains(permission)
    }
}
