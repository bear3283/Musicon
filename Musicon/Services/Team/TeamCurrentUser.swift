//
//  TeamCurrentUser.swift
//  Musicon
//
//  현재 사용자 식별 (C1) — CloudKit 사용자 ID(CKUserRecordID) 우선, 미로그인 시 로컬 UUID 폴백.
//  팀 생성자=팀장 식별, 멤버십 userID, 변경 작성자(lastEditedBy/authorUserID)에 사용.
//
//  멀티유저 협업의 전제: 기기/사용자마다 다른 로컬 UUID로는 권한·멤버십·작성자가 깨지므로
//  CloudKit 계정 기반 ID로 통일. 앱 시작 시 bootstrapCloudID()로 1회 fetch·캐시.
//

import Foundation
import CloudKit
import SwiftData

enum TeamCurrentUser {
    private static let idKey = "team.currentUser.localID"
    private static let cloudIDKey = "team.currentUser.cloudID"
    private static let nameKey = "team.currentUser.displayName"

    private static let containerID = "iCloud.com.bear3745.Musicon.v2"

    /// 현재 사용자 ID. CloudKit 사용자 ID(있으면) 우선, 없으면(오프라인/미로그인) 로컬 UUID 폴백.
    static var id: String {
        if let cloud = UserDefaults.standard.string(forKey: cloudIDKey), !cloud.isEmpty {
            return cloud
        }
        return localID
    }

    /// 기기 로컬 영구 UUID (폴백용). CloudKit 사용 불가 환경에서도 앱이 동작하도록.
    private static var localID: String {
        if let existing = UserDefaults.standard.string(forKey: idKey) { return existing }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: idKey)
        return new
    }

    /// 표시 이름. 미설정 시 기본값.
    static var displayName: String {
        get { UserDefaults.standard.string(forKey: nameKey) ?? LocalizedString.teamMe.localized }
        set { UserDefaults.standard.set(newValue, forKey: nameKey) }
    }

    // MARK: - Bootstrap (C1)

    /// 앱 시작 시 1회 — CloudKit 사용자 ID를 fetch해 캐시. iCloud 미로그인/오프라인 시 폴백 유지.
    /// 이전에 로컬 UUID로 만든 팀 데이터가 있으면 새 CloudKit ID로 마이그레이션(저장소 B).
    @MainActor
    static func bootstrapCloudID() async {
        let container = CKContainer(identifier: containerID)
        do {
            let recordID = try await container.userRecordID()
            let cloudID = recordID.recordName
            let previousID = id   // 현재 사용 중인 ID(로컬 UUID 또는 이전 cloudID)
            UserDefaults.standard.set(cloudID, forKey: cloudIDKey)

            if previousID != cloudID {
                migrateUserID(from: previousID, to: cloudID)
                // 마이그레이션 결과를 CloudKit에 즉시 push → 이후 pull이 옛 ID로 덮어쓰지 못하게
                await pushMigratedTeams()
                print("[TeamUser] migrated user ID \(previousID) → \(cloudID)")
            }
            print("[TeamUser] cloud user ID: \(cloudID)")
        } catch {
            // iCloud 미로그인/오프라인 — 폴백(localID) 유지. 멀티유저는 불가하나 앱은 정상 동작.
            print("[TeamUser] cloud user ID unavailable: \(error.localizedDescription)")
        }
    }

    /// 저장소 B의 사용자 ID 필드를 일괄 치환(로컬 UUID → CloudKit ID). Dev 단계 1회 마이그레이션.
    /// 변경된 멤버십 등은 다음 동기화에서 CloudKit에 push됨.
    @MainActor
    private static func migrateUserID(from old: String, to new: String) {
        let ctx = TeamDataStore.container.mainContext
        let now = Date()
        // updatedAt도 함께 올려, push 실패 시 pull이 옛 ID 서버본으로 되돌리지 못하게(isLocalNewer 가드 통과).

        if let teams = try? ctx.fetch(FetchDescriptor<WorshipTeam>()) {
            for t in teams where t.ownerUserID == old { t.ownerUserID = new; t.updatedAt = now }
        }
        if let members = try? ctx.fetch(FetchDescriptor<TeamMembership>()) {
            for m in members where m.userID == old { m.userID = new; m.updatedAt = now }
        }
        if let songs = try? ctx.fetch(FetchDescriptor<TeamSong>()) {
            for s in songs where s.lastEditedByUserID == old { s.lastEditedByUserID = new; s.updatedAt = now }
        }
        if let setlists = try? ctx.fetch(FetchDescriptor<TeamSetlist>()) {
            for sl in setlists where sl.lastEditedByUserID == old { sl.lastEditedByUserID = new; sl.updatedAt = now }
        }
        if let logs = try? ctx.fetch(FetchDescriptor<TeamChangeLogEntry>()) {
            for l in logs where l.authorUserID == old { l.authorUserID = new }
        }
        if let requests = try? ctx.fetch(FetchDescriptor<TeamEditRequest>()) {
            for r in requests {
                if r.requesterUserID == old { r.requesterUserID = new }
                if r.reviewedByUserID == old { r.reviewedByUserID = new }
            }
        }
        try? ctx.save()
    }

    /// 마이그레이션된 내 팀들을 CloudKit에 push(pull 덮어쓰기 방지).
    @MainActor
    private static func pushMigratedTeams() async {
        let ctx = TeamDataStore.container.mainContext
        let teams = (try? TeamService(context: ctx).fetchMyTeams()) ?? []
        for team in teams {
            try? await TeamSyncService.shared.push(team: team, context: ctx)
        }
    }
}
