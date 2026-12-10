//
//  TeamService.swift
//  Musicon
//
//  찬양팀 로컬 CRUD (P1) — 팀 생성/조회/삭제 + 생성자 자동 팀장 등록.
//  P1은 동기화 없이 로컬 SwiftData(저장소 B)만 다룸. CloudKit 동기화는 P2(TeamSyncService).
//  멤버십·초대 수락 등 RBAC 워크플로는 P4에서 확장.
//

import Foundation
import SwiftData

@MainActor
struct TeamService {
    let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Create

    /// 새 찬양팀 생성. 생성자를 팀장(leader)으로 자동 등록.
    @discardableResult
    func createTeam(
        name: String,
        iconName: String = "person.3.fill",
        colorHex: String = "#D9A521"
    ) throws -> WorshipTeam {
        let team = WorshipTeam(
            name: name,
            ownerUserID: TeamCurrentUser.id,
            iconName: iconName,
            colorHex: colorHex
        )
        try team.validate()
        context.insert(team)

        // 생성자 → 팀장 멤버십
        let leader = TeamMembership(
            teamID: team.id,
            userID: TeamCurrentUser.id,
            displayName: TeamCurrentUser.displayName,
            role: .leader,
            status: .active
        )
        context.insert(leader)

        try context.save()
        return team
    }

    // MARK: - Read

    /// 현재 사용자가 활성 멤버인 팀 목록 (최신순).
    func fetchMyTeams() throws -> [WorshipTeam] {
        let myUserID = TeamCurrentUser.id

        // 내 활성 멤버십의 teamID 수집
        let activeRaw = MemberStatus.active.rawValue
        let membershipDescriptor = FetchDescriptor<TeamMembership>(
            predicate: #Predicate { $0.userID == myUserID && $0.statusRawValue == activeRaw }
        )
        let memberships = try context.fetch(membershipDescriptor)
        let myTeamIDs = Set(memberships.map { $0.teamID })

        guard !myTeamIDs.isEmpty else { return [] }

        let teamDescriptor = FetchDescriptor<WorshipTeam>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let allTeams = try context.fetch(teamDescriptor)
        return allTeams.filter { myTeamIDs.contains($0.id) }
    }

    /// 특정 팀의 멤버 목록.
    func fetchMembers(of team: WorshipTeam) throws -> [TeamMembership] {
        let teamID = team.id
        let removedRaw = MemberStatus.removed.rawValue
        let descriptor = FetchDescriptor<TeamMembership>(
            predicate: #Predicate { $0.teamID == teamID && $0.statusRawValue != removedRaw },
            sortBy: [SortDescriptor(\.joinedAt, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    /// 화면 공용 — 멤버 목록에서 "내 멤버십"을 찾는다. 팀 상세·자료실·팀원 화면이 같은 규칙을 쓰도록 한 곳에 둔다.
    /// (이전엔 화면마다 규칙이 달라, 한 화면에선 팀장인데 다른 화면에선 권한 없음으로 보이는 문제가 있었음)
    ///
    /// 1) userID 정확히 일치
    /// 2) 내가 소유한(공유받지 않은) 팀이면 팀장 멤버십으로 폴백 — iCloud 재로그인·기기 간 신원 드리프트로
    ///    userID가 어긋나도 자기 팀에서 락아웃되지 않게. 공유받은 팀은 폴백 금지(참가자의 팀장 승격 방지).
    static func resolveMyMembership(in team: WorshipTeam, members: [TeamMembership]) -> TeamMembership? {
        let active = members.filter { $0.status != .removed }
        if let direct = active.first(where: { $0.userID == TeamCurrentUser.id }) {
            return direct
        }
        if !team.isSharedWithMe {
            return active.first { $0.role == .leader }
        }
        return nil
    }

    /// teamID만 아는 화면(자료실 등)용 — 팀과 멤버를 조회해 내 멤버십을 해석.
    func resolveMyMembership(teamID: UUID) -> TeamMembership? {
        let all = (try? context.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        guard let team = all.first(where: { $0.id == teamID }),
              let members = try? fetchMembers(of: team) else { return nil }
        return Self.resolveMyMembership(in: team, members: members)
    }

    /// 특정 팀에서 현재 사용자의 멤버십(권한 확인용).
    /// 화면 표시와 서비스 권한 검사가 같은 규칙(resolveMyMembership)을 쓰도록 통일.
    func myMembership(in team: WorshipTeam) throws -> TeamMembership? {
        Self.resolveMyMembership(in: team, members: try fetchMembers(of: team))
    }

    // MARK: - Membership Management (P4, R6-R8)

    /// 팀원 추가(초대) — 권한 manageMembers 필요. P4 단일 사용자 단계에선 수동 등록.
    @discardableResult
    func addMember(to team: WorshipTeam, userID: String, displayName: String, role: TeamRole = .member) throws -> TeamMembership {
        try requirePermission(.manageMembers, in: team)
        let member = TeamMembership(teamID: team.id, userID: userID, displayName: displayName, role: role, status: .active)
        context.insert(member)
        try context.save()
        return member
    }

    /// 팀원 제거 — manageMembers 필요. 팀장은 제거 불가.
    func removeMember(_ member: TeamMembership, from team: WorshipTeam) throws {
        try requirePermission(.manageMembers, in: team)
        guard member.role != .leader else { throw TeamError.cannotRemoveLeader }
        member.status = .removed
        member.updatedAt = Date()
        try context.save()
    }

    /// 역할 변경(부팀장 임명 등) — manageRoles 필요(팀장 전용).
    func changeRole(_ member: TeamMembership, to role: TeamRole, in team: WorshipTeam) throws {
        try requirePermission(.manageRoles, in: team)
        member.role = role
        // 역할 변경 시 개별 권한 오버라이드는 초기화(역할 기본값 사용)
        member.permissionOverride = nil
        member.updatedAt = Date()
        try context.save()
    }

    /// 팀원 개별 권한 설정 — manageRoles 필요(팀장 전용).
    func setPermissionOverride(_ member: TeamMembership, permissions: TeamPermission?, in team: WorshipTeam) throws {
        try requirePermission(.manageRoles, in: team)
        member.permissionOverride = permissions
        member.updatedAt = Date()
        try context.save()
    }

    /// 현재 사용자가 팀에서 특정 권한을 가졌는지 확인, 없으면 throw.
    private func requirePermission(_ permission: TeamPermission, in team: WorshipTeam) throws {
        guard let me = try myMembership(in: team), me.can(permission) else {
            throw TeamError.notAuthorized
        }
    }

    // MARK: - Delete

    /// 팀 삭제 — 팀장만 가능. 관련 멤버십/폴더/곡/콘티/로그/요청을 함께 정리.
    func deleteTeam(_ team: WorshipTeam) throws {
        guard let membership = try myMembership(in: team),
              membership.role == .leader else {
            throw TeamError.notAuthorized
        }

        let teamID = team.id

        // ID 참조 기반 관련 레코드 일괄 삭제 (cascade 관계가 아니므로 수동 정리)
        try delete(TeamMembership.self, teamID: teamID)
        try delete(TeamFolder.self, teamID: teamID)
        try delete(TeamSong.self, teamID: teamID)
        try delete(TeamSetlist.self, teamID: teamID)   // items는 cascade로 함께 삭제
        try delete(TeamChangeLogEntry.self, teamID: teamID)
        try delete(TeamEditRequest.self, teamID: teamID)

        context.delete(team)
        try context.save()
    }

    /// teamID로 특정 모델의 레코드를 모두 삭제하는 제네릭 헬퍼.
    /// 프로토콜 멤버(teamID)는 #Predicate 매크로에서 직접 못 쓰므로 fetch 후 메모리 필터.
    /// (팀 삭제는 빈도가 낮아 성능 영향 미미.)
    private func delete<T>(_ type: T.Type, teamID: UUID) throws
    where T: PersistentModel & TeamScoped {
        let all = try context.fetch(FetchDescriptor<T>())
        for object in all where object.teamID == teamID {
            context.delete(object)
        }
    }
}

// MARK: - Team Scoping

/// teamID를 가진 팀 스코프 모델 공통 프로토콜 (일괄 삭제 등 제네릭 처리용).
protocol TeamScoped {
    var teamID: UUID { get }
}

extension TeamMembership: TeamScoped {}
extension TeamFolder: TeamScoped {}
extension TeamSong: TeamScoped {}
extension TeamSetlist: TeamScoped {}
extension TeamChangeLogEntry: TeamScoped {}
extension TeamEditRequest: TeamScoped {}
