//
//  TeamSyncService.swift
//  Musicon
//
//  찬양팀 CloudKit 동기화 (P2a) — 팀별 커스텀 존 + 업로드(push)/다운로드(pull).
//  명시적 async CloudKit API 사용(CKSyncEngine 아님) — 단계별 Dev 점검·디버깅 용이성 우선.
//  저장 위치: 현재 사용자 Private DB의 "team-<UUID>" 존. P2c에서 CKShare로 공유.
//
//  ⚠️ P2a 범위: 단방향 강제 저장(last-writer-wins, .allKeys) + 증분 다운로드(serverChangeToken).
//  삭제 전파(tombstone)·충돌 정교화는 P2b, CKShare 초대·구독 푸시는 P2c/P2d.
//  See: claudedocs/WORSHIP_TEAM_CLOUDKIT_SCHEMA.md
//

import Foundation
import CloudKit
import SwiftData
import Combine

@MainActor
final class TeamSyncService: ObservableObject {

    static let shared = TeamSyncService()
    private init() {}

    @Published var isSyncing = false
    @Published var lastSyncError: Error?

    // lazy: 앱 시작/StateObject 생성 시점이 아니라 실제 동기화 호출 시에만 CKContainer 생성.
    // (init 부작용 제거 — entitlements 없는 환경에서의 조기 트랩도 회피)
    lazy var container = CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
    var privateDB: CKDatabase { container.privateCloudDatabase }
    var sharedDB: CKDatabase { container.sharedCloudDatabase }

    // MARK: - Zone

    /// 내가 만든 팀의 존 ID(Private DB). ownerName = 현재 사용자.
    static func zoneID(forTeam teamID: UUID) -> CKRecordZone.ID {
        CKRecordZone.ID(zoneName: "team-\(teamID.uuidString)", ownerName: CKCurrentUserDefaultName)
    }

    /// 공유받은 팀이면 소유자 ownerName으로 존 ID 구성(Shared DB), 아니면 내 존(P2c 라우팅).
    static func zoneID(for team: WorshipTeam) -> CKRecordZone.ID {
        let owner = team.sharedZoneOwnerName ?? CKCurrentUserDefaultName
        return CKRecordZone.ID(zoneName: "team-\(team.id.uuidString)", ownerName: owner)
    }

    /// 팀에 맞는 데이터베이스: 공유받은 팀 → sharedDB, 내 팀 → privateDB.
    func database(for team: WorshipTeam) -> CKDatabase {
        team.isSharedWithMe ? sharedDB : privateDB
    }

    func ensureZone(_ zoneID: CKRecordZone.ID) async throws {
        let zone = CKRecordZone(zoneID: zoneID)
        _ = try await privateDB.modifyRecordZones(saving: [zone], deleting: [])
        print("[TeamSync] zone ready: \(zoneID.zoneName)")
    }

    /// 팀 삭제 시 CloudKit 존 전체 삭제(존 안 모든 레코드 일괄 제거). 로컬 삭제 후 호출.
    func deleteZone(forTeam teamID: UUID) async {
        let zoneID = Self.zoneID(forTeam: teamID)
        do {
            _ = try await privateDB.modifyRecordZones(saving: [], deleting: [zoneID])
            TeamSyncTokenStore.clear(for: zoneID)
            print("[TeamSync] zone deleted: \(zoneID.zoneName)")
        } catch {
            print("[TeamSync] ⚠️ zone delete failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Public Sync Entry

    /// 팀 단위 전체 동기화: 존 보장 → 업로드 → 다운로드.
    func sync(team: WorshipTeam, context: ModelContext) async {
        isSyncing = true
        lastSyncError = nil
        defer { isSyncing = false }
        do {
            let zoneID = Self.zoneID(for: team)
            let db = database(for: team)
            // 내가 소유한 팀만 존 생성. 공유받은 팀의 존은 소유자가 관리.
            if !team.isSharedWithMe {
                try await ensureZone(zoneID)
            }
            // pull 먼저: 서버 최신을 받은 뒤 로컬 변경을 올림 → 무분별한 덮어쓰기 방지
            try await pull(zoneID: zoneID, database: db, context: context)
            try await push(team: team, context: context)
            print("[TeamSync] sync complete: \(team.name)\(team.isSharedWithMe ? " [shared]" : "")")
        } catch {
            print("[TeamSync] ❌ sync failed: \(error.localizedDescription)")
            if !Self.isTransient(error) { lastSyncError = error }
        }
    }

    /// 일시적/무해 에러는 '동기화 실패' 배너로 노출하지 않음(재시도로 해결되는 잡음).
    /// operationCancelled: 겹치는 요청/화면 이탈로 진행 중 CloudKit 호출이 취소될 때 흔히 발생.
    static func isTransient(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let ck = error as? CKError, ck.code == .operationCancelled { return true }
        return false
    }

    /// 내 모든 팀 다운로드(앱 진입/새로고침 시).
    /// Private DB(내가 만든 팀) + Shared DB(공유받은 팀)의 team-* 존을 모두 발견·수신(P2b 다기기 + P2c 공유).
    func pullAllTeams(context: ModelContext) async {
        // 중복 동시 실행 방지 — 겹치는 pull이 서로 취소(operationCancelled)되는 것을 예방.
        guard !isSyncing else { return }
        isSyncing = true
        lastSyncError = nil   // 새 시도 시작 시 이전 에러 초기화(성공하면 배너 사라짐)
        defer { isSyncing = false }
        var ownZones = 0, sharedZones = 0

        // 1) 내가 만든 팀(Private DB)
        do {
            let zones = try await privateDB.allRecordZones()
            for zone in zones where zone.zoneID.zoneName.hasPrefix("team-") {
                try await pull(zoneID: zone.zoneID, database: privateDB, context: context)
                ownZones += 1
            }
        } catch {
            print("[TeamSync] ⚠️ private pull failed: \(error.localizedDescription)")
            if !Self.isTransient(error) { lastSyncError = error }
        }

        // 2) 공유받은 팀(Shared DB) — 존의 ownerName이 소유자 것이므로 로컬 팀에 기록.
        do {
            let zones = try await sharedDB.allRecordZones()
            for zone in zones where zone.zoneID.zoneName.hasPrefix("team-") {
                try await pull(zoneID: zone.zoneID, database: sharedDB, context: context)
                markSharedOwner(zone.zoneID, context: context)
                sharedZones += 1
            }
        } catch {
            // shared 분기 실패도 실제 에러를 그대로 노출(진단용). 참가자가 공유 팀을 못 받는
            // 원인을 숨기지 않도록 조건 없이 설정 — 배너에 실제 CKError가 표시됨.
            print("[TeamSync] ⚠️ shared pull failed: \(error.localizedDescription)")
            if !Self.isTransient(error) { lastSyncError = error }
        }

        try? context.save()
        print("[TeamSync] pullAllTeams complete: own=\(ownZones), shared=\(sharedZones)")
    }

    /// 공유 존에서 받은 팀에 소유자 ownerName 기록(이후 동기화가 sharedDB로 라우팅되도록).
    func markSharedOwner(_ zoneID: CKRecordZone.ID, context: ModelContext) {
        guard let teamID = Self.teamID(fromZoneName: zoneID.zoneName) else { return }
        let all = (try? context.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == teamID }), team.sharedZoneOwnerName != zoneID.ownerName {
            team.sharedZoneOwnerName = zoneID.ownerName
        }
    }

    /// "team-<UUID>" 존 이름에서 teamID 파싱.
    static func teamID(fromZoneName name: String) -> UUID? {
        guard name.hasPrefix("team-") else { return nil }
        return UUID(uuidString: String(name.dropFirst(5)))
    }

    // MARK: - Upload (push)

    func push(team: WorshipTeam, context: ModelContext) async throws {
        let zoneID = Self.zoneID(for: team)
        let db = database(for: team)
        let records = recordsForTeam(team, context: context, zoneID: zoneID)
        guard !records.isEmpty else { return }

        // last-writer-wins: 전체 스냅샷 강제 저장(.allKeys), 부분 성공 허용(atomically: false)
        // 공유받은 팀(sharedDB)은 참가자 권한이 readWrite일 때만 저장 성공 — 권한 없으면 부분 실패 허용.
        let result = try await db.modifyRecords(
            saving: records,
            deleting: [],
            savePolicy: .allKeys,
            atomically: false
        )
        let saved = result.saveResults.values.filter { if case .success = $0 { return true } else { return false } }.count
        print("[TeamSync] push: \(saved)/\(records.count) records saved (\(team.name))")
    }

    /// 팀에 속한 모든 로컬 레코드를 CKRecord 배열로 수집.
    private func recordsForTeam(_ team: WorshipTeam, context: ModelContext, zoneID: CKRecordZone.ID) -> [CKRecord] {
        let teamID = team.id
        var records: [CKRecord] = [TeamRecordConverter.record(from: team, in: zoneID)]

        let memberships = (try? context.fetch(FetchDescriptor<TeamMembership>())) ?? []
        records += memberships.filter { $0.teamID == teamID }.map { TeamRecordConverter.record(from: $0, in: zoneID) }

        let folders = (try? context.fetch(FetchDescriptor<TeamFolder>())) ?? []
        records += folders.filter { $0.teamID == teamID }.map { TeamRecordConverter.record(from: $0, in: zoneID) }

        let songs = (try? context.fetch(FetchDescriptor<TeamSong>())) ?? []
        records += songs.filter { $0.teamID == teamID }.map { TeamRecordConverter.record(from: $0, in: zoneID) }

        let setlists = (try? context.fetch(FetchDescriptor<TeamSetlist>())) ?? []
        for sl in setlists where sl.teamID == teamID {
            records.append(TeamRecordConverter.record(from: sl, in: zoneID))
            for item in (sl.items ?? []) {
                records.append(TeamRecordConverter.record(from: item, setlistID: sl.id, in: zoneID))
            }
        }

        let logs = (try? context.fetch(FetchDescriptor<TeamChangeLogEntry>())) ?? []
        records += logs.filter { $0.teamID == teamID }.map { TeamRecordConverter.record(from: $0, in: zoneID) }

        let requests = (try? context.fetch(FetchDescriptor<TeamEditRequest>())) ?? []
        records += requests.filter { $0.teamID == teamID }.map { TeamRecordConverter.record(from: $0, in: zoneID) }

        return records
    }

    // MARK: - Download (pull)

    /// 내 팀(Private DB) 편의 오버로드.
    func pull(teamID: UUID, context: ModelContext) async throws {
        try await pull(zoneID: Self.zoneID(forTeam: teamID), database: privateDB, context: context)
    }

    /// 존 ID + 데이터베이스를 명시해 증분 다운로드(P2c: shared/private 라우팅).
    func pull(zoneID: CKRecordZone.ID, database: CKDatabase, context: ModelContext) async throws {
        var token = TeamSyncTokenStore.token(for: zoneID)
        var totalChanges = 0
        var didResetToken = false

        while true {
            do {
                // 반환은 명명된 튜플: (modificationResultsByID:, deletions:, changeToken:, moreComing:)
                let changes = try await database.recordZoneChanges(inZoneWith: zoneID, since: token)

                for (_, result) in changes.modificationResultsByID {
                    if case .success(let modification) = result {
                        TeamRecordConverter.upsert(from: modification.record, into: context)
                        totalChanges += 1
                    }
                }
                // 삭제 전파(C3): 서버에서 삭제된 레코드를 로컬에서도 제거.
                for deletion in changes.deletions {
                    if deleteLocal(recordName: deletion.recordID.recordName, context: context) {
                        totalChanges += 1
                    }
                }

                token = changes.changeToken
                TeamSyncTokenStore.save(token, for: zoneID)

                if !changes.moreComing { break }
            } catch let error as CKError where error.code == .zoneNotFound {
                // 아직 업로드된 적 없는 존 — 정상(첫 동기화 전)
                print("[TeamSync] pull: zone not found (\(zoneID.zoneName)) — skip")
                return
            } catch let error as CKError where error.code == .changeTokenExpired {
                // "client knowledge differs from server knowledge" — 저장된 서버 변경 토큰이 무효
                // (존 재생성 등으로 발생). 토큰을 폐기하고 since:nil로 처음부터 전체 재수신.
                // 무한 루프 방지를 위해 1회만 재설정.
                guard !didResetToken else { throw error }
                didResetToken = true
                print("[TeamSync] pull: change token expired (\(zoneID.zoneName)) — reset & full refetch")
                TeamSyncTokenStore.clear(for: zoneID)
                token = nil
                continue
            }
        }

        if totalChanges > 0 {
            try context.save()
        }
        print("[TeamSync] pull: \(totalChanges) changes applied (\(zoneID.zoneName))")
    }

    // MARK: - Push Subscriptions (I4 — 실시간 R2)

    /// private/shared DB에 변경 구독 등록 → 다른 기기/팀원의 변경 시 silent push 수신.
    /// 멱등(같은 subscriptionID면 덮어씀). iCloud 미로그인 시 조용히 실패.
    func registerSubscriptions() async {
        await registerSubscription(database: privateDB, id: "team-private-changes")
        await registerSubscription(database: sharedDB, id: "team-shared-changes")
    }

    private func registerSubscription(database: CKDatabase, id: String) async {
        let sub = CKDatabaseSubscription(subscriptionID: id)
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true   // silent push(사용자 대면 알림 아님 → 권한 불필요)
        sub.notificationInfo = info
        do {
            _ = try await database.modifySubscriptions(saving: [sub], deleting: [])
            print("[TeamSync] subscription registered: \(id)")
        } catch {
            print("[TeamSync] subscription failed (\(id)): \(error.localizedDescription)")
        }
    }

    /// 푸시 수신 시 호출 — 구독 알림이면 전체 팀 동기화.
    /// context는 @MainActor 내부에서 획득(AppDelegate의 액터 밖 접근 회피).
    func handleRemoteNotification(subscriptionID: String?) async -> Bool {
        guard let subID = subscriptionID, subID.hasPrefix("team-") else { return false }
        await pullAllTeams(context: TeamDataStore.container.mainContext)
        return true
    }

    // MARK: - Delete Propagation (C3)

    /// 로컬에서 곡/콘티/폴더 등을 삭제할 때 CloudKit 존에서도 제거 → 다른 기기로 삭제 전파.
    func deleteFromCloud(recordIDs: [UUID], for team: WorshipTeam) async {
        guard !recordIDs.isEmpty else { return }
        let zoneID = Self.zoneID(for: team)
        let db = database(for: team)
        let ckIDs = recordIDs.map { CKRecord.ID(recordName: $0.uuidString, zoneID: zoneID) }
        do {
            _ = try await db.modifyRecords(saving: [], deleting: ckIDs, savePolicy: .changedKeys, atomically: false)
            print("[TeamSync] deleted \(ckIDs.count) records from cloud (\(team.name))")
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .unknownItem {
            // 아직 업로드 전이거나 이미 없음 — 무해
            print("[TeamSync] cloud delete skipped: \(error.localizedDescription)")
        } catch {
            print("[TeamSync] ⚠️ cloud delete failed: \(error.localizedDescription)")
        }
    }

    /// recordName(=id)으로 로컬 팀 모델을 찾아 삭제. 삭제했으면 true.
    @discardableResult
    func deleteLocal(recordName: String, context: ModelContext) -> Bool {
        guard let id = UUID(uuidString: recordName) else { return false }
        func del<T: PersistentModel & TeamIdentifiable>(_ type: T.Type) -> Bool {
            guard let all = try? context.fetch(FetchDescriptor<T>()),
                  let obj = all.first(where: { $0.idValue == id }) else { return false }
            context.delete(obj)
            return true
        }
        // 자주 삭제되는 타입부터
        if del(TeamSong.self) { return true }
        if del(TeamSetlist.self) { return true }
        if del(TeamSetlistItem.self) { return true }
        if del(TeamFolder.self) { return true }
        if del(TeamMembership.self) { return true }
        if del(TeamChangeLogEntry.self) { return true }
        if del(TeamEditRequest.self) { return true }
        return false
    }
}

// MARK: - Server Change Token Store

enum TeamSyncTokenStore {
    private static func key(for zoneID: CKRecordZone.ID) -> String {
        "teamSync.token.\(zoneID.zoneName)"
    }

    static func token(for zoneID: CKRecordZone.ID) -> CKServerChangeToken? {
        guard let data = UserDefaults.standard.data(forKey: key(for: zoneID)) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
    }

    static func save(_ token: CKServerChangeToken?, for zoneID: CKRecordZone.ID) {
        guard let token,
              let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) else {
            return
        }
        UserDefaults.standard.set(data, forKey: key(for: zoneID))
    }

    static func clear(for zoneID: CKRecordZone.ID) {
        UserDefaults.standard.removeObject(forKey: key(for: zoneID))
    }
}
