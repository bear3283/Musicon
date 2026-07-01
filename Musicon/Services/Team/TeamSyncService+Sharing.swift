//
//  TeamSyncService+Sharing.swift
//  Musicon
//
//  찬양팀 실제 멀티유저 공유 (P2c) — CKShare 존 단위 공유로 다른 사용자 초대/수락.
//  소유자: 팀 존에 CKShare(recordZoneID:) 생성 → 공유 URL로 초대(UICloudSharingController).
//  참가자: 초대 URL 수락 → sharedCloudDatabase에서 팀 존 접근 → 동기화.
//
//  ⚠️ 실제 동작은 CloudKit Production 스키마 배포 + 서로 다른 두 iCloud 계정 필요.
//     런타임 미검증(2계정 테스트 필요). 빌드 검증만 완료.
//  See: claudedocs/WORSHIP_TEAM_CLOUDKIT_SCHEMA.md
//

import Foundation
import CloudKit
import SwiftData

extension TeamSyncService {

    // MARK: - Create / Fetch Share (소유자)

    /// 팀 존에 대한 CKShare를 보장(없으면 생성). 초대 URL을 가진 share 반환.
    /// 내가 소유한 팀에서만 호출(공유받은 팀은 재공유 불가 — P2c 범위).
    func ensureShare(for team: WorshipTeam, context: ModelContext) async throws -> CKShare {
        guard !team.isSharedWithMe else { throw TeamError.notAuthorized }

        let zoneID = Self.zoneID(forTeam: team.id)
        try await ensureZone(zoneID)
        // 변경분이 서버에 있어야 공유가 의미 있으므로 먼저 업로드
        try await push(team: team, context: context)

        // 기존 share 조회
        if let existing = try await fetchShare(zoneID: zoneID) {
            return existing
        }

        // 존 단위 공유 생성(iOS 15+). 팀 정보를 공유 카드에 표시.
        let share = CKShare(recordZoneID: zoneID)
        share[CKShare.SystemFieldKey.title] = team.name as CKRecordValue
        share.publicPermission = .none   // 초대받은 사람만 접근

        _ = try await privateDB.modifyRecords(saving: [share], deleting: [], savePolicy: .changedKeys, atomically: true)
        print("[TeamSync] share created for \(team.name): \(share.url?.absoluteString ?? "no url")")
        return share
    }

    /// 존에 이미 연결된 CKShare 조회(없으면 nil).
    func fetchShare(zoneID: CKRecordZone.ID) async throws -> CKShare? {
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        let results = try await privateDB.records(for: [shareID])
        guard let result = results[shareID] else { return nil }
        switch result {
        case .success(let record):
            return record as? CKShare
        case .failure(let error):
            if let ckError = error as? CKError, ckError.code == .unknownItem {
                return nil   // 아직 공유 없음
            }
            throw error
        }
    }

    // MARK: - Accept Share (참가자)

    /// 초대 URL의 메타데이터를 수락 → sharedDatabase 접근 권한 획득.
    /// 수락 후 pullAllTeams로 공유받은 팀이 로컬에 들어옴.
    func acceptShare(_ metadata: CKShare.Metadata, context: ModelContext) async {
        let teamName = metadata.share[CKShare.SystemFieldKey.title] as? String ?? "찬양팀"
        do {
            _ = try await container.accept([metadata])
            print("[TeamSync] share accepted: \(teamName)")
            // 수락한 공유 존을 메타데이터에서 직접 pull — pullAllTeams가 의존하는
            // sharedDB.allRecordZones()는 수락 직후 서버 전파 지연으로 빈 배열을 반환할 수 있어
            // 새로 합류한 팀이 목록에 안 들어오던 원인(런타임 미검증 경로). 존을 직접 지정해 우회.
            let sharedZoneID = metadata.share.recordID.zoneID
            do {
                try await pull(zoneID: sharedZoneID, database: sharedDB, context: context)
                markSharedOwner(sharedZoneID, context: context)
                try? context.save()
                print("[TeamSync] direct shared pull ok: \(sharedZoneID.zoneName)")
            } catch {
                print("[TeamSync] ❌ direct shared pull failed: \(error.localizedDescription)")
                if !Self.isTransient(error) { lastSyncError = error }
            }
            await pullAllTeams(context: context)
            // C2: 수락한 본인의 멤버십 보장(없으면 팀원으로 생성·업로드) → "권한 없는 유령 상태" 방지
            await ensureMyMembership(for: metadata, context: context)
            // S5: 수락 완료 피드백(팀 이름 포함) — 목록 갱신 + 사용자 알럿
            NotificationCenter.default.post(
                name: .musiconTeamShareAccepted, object: nil, userInfo: ["teamName": teamName])
        } catch {
            print("[TeamSync] ❌ accept failed: \(error.localizedDescription)")
            lastSyncError = error
            NotificationCenter.default.post(
                name: .musiconTeamShareFailed, object: nil, userInfo: ["error": error.localizedDescription])
        }
    }

    /// 공유 수락 시 본인 TeamMembership을 보장. 팀장이 미리 만든 게 있으면 그대로,
    /// 없으면 팀원(.member)으로 생성하고 shared DB에 push(쓰기 권한 있는 경우).
    private func ensureMyMembership(for metadata: CKShare.Metadata, context: ModelContext) async {
        guard let teamID = Self.teamID(fromZoneName: metadata.share.recordID.zoneID.zoneName) else { return }
        // 공유 참가자 본인 ID(권위) → 없으면 현재 사용자 ID 폴백
        let myUserID = metadata.share.currentUserParticipant?.userIdentity.userRecordID?.recordName
            ?? TeamCurrentUser.id

        let members = (try? context.fetch(FetchDescriptor<TeamMembership>())) ?? []
        if members.contains(where: { $0.teamID == teamID && $0.userID == myUserID && $0.status != .removed }) {
            return  // 이미 멤버
        }

        // 표시 이름: 공유 참가자 실제 이름(있으면) → 없으면 로컬 기본값
        let displayName: String = {
            if let comps = metadata.share.currentUserParticipant?.userIdentity.nameComponents {
                let name = PersonNameComponentsFormatter().string(from: comps)
                if !name.isEmpty { return name }
            }
            return TeamCurrentUser.displayName
        }()

        let membership = TeamMembership(
            teamID: teamID,
            userID: myUserID,
            displayName: displayName,
            role: .member,
            status: .active
        )
        context.insert(membership)
        try? context.save()
        print("[TeamSync] created my membership for team \(teamID)")

        // shared DB에 push(쓰기 권한 readWrite 참가자만 성공 — readOnly면 로컬 유지)
        if let team = (try? context.fetch(FetchDescriptor<WorshipTeam>()))?.first(where: { $0.id == teamID }) {
            try? await push(team: team, context: context)
        }
    }

    // MARK: - Leave / Stop Sharing

    /// 참가자가 공유 나가기(로컬 팀 제거 + sharedDB 토큰 정리).
    func leaveSharedTeam(_ team: WorshipTeam, context: ModelContext) async {
        guard team.isSharedWithMe else { return }
        let zoneID = Self.zoneID(for: team)
        TeamSyncTokenStore.clear(for: zoneID)
        // 로컬 제거(팀 스코프 레코드 정리는 TeamService.deleteTeam 권한 가드 우회 — 여기선 로컬만)
        context.delete(team)
        try? context.save()
        print("[TeamSync] left shared team: \(team.name)")
    }
}
