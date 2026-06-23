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
    private lazy var container = CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
    private var privateDB: CKDatabase { container.privateCloudDatabase }

    // MARK: - Zone

    static func zoneID(forTeam teamID: UUID) -> CKRecordZone.ID {
        CKRecordZone.ID(zoneName: "team-\(teamID.uuidString)", ownerName: CKCurrentUserDefaultName)
    }

    private func ensureZone(_ zoneID: CKRecordZone.ID) async throws {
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
            let zoneID = Self.zoneID(forTeam: team.id)
            try await ensureZone(zoneID)
            // pull 먼저: 서버 최신을 받은 뒤 로컬 변경을 올림 → 무분별한 덮어쓰기 방지
            try await pull(teamID: team.id, context: context)
            try await push(team: team, context: context)
            print("[TeamSync] sync complete: \(team.name)")
        } catch {
            print("[TeamSync] ❌ sync failed: \(error.localizedDescription)")
            lastSyncError = error
        }
    }

    /// 내 모든 팀 다운로드(앱 진입/새로고침 시).
    /// CloudKit의 team-* 존을 직접 발견 → 새 기기에서도 내 팀을 자동 수신(P2b 다기기 발견).
    func pullAllTeams(context: ModelContext) async {
        isSyncing = true
        defer { isSyncing = false }
        do {
            let zones = try await privateDB.allRecordZones()
            let teamZones = zones.filter { $0.zoneID.zoneName.hasPrefix("team-") }
            for zone in teamZones {
                if let teamID = Self.teamID(fromZoneName: zone.zoneID.zoneName) {
                    try await pull(teamID: teamID, context: context)
                }
            }
            print("[TeamSync] pullAllTeams complete: \(teamZones.count) team zones")
        } catch {
            print("[TeamSync] ❌ pullAllTeams failed: \(error.localizedDescription)")
            lastSyncError = error
        }
    }

    /// "team-<UUID>" 존 이름에서 teamID 파싱.
    static func teamID(fromZoneName name: String) -> UUID? {
        guard name.hasPrefix("team-") else { return nil }
        return UUID(uuidString: String(name.dropFirst(5)))
    }

    // MARK: - Upload (push)

    func push(team: WorshipTeam, context: ModelContext) async throws {
        let zoneID = Self.zoneID(forTeam: team.id)
        let records = recordsForTeam(team, context: context, zoneID: zoneID)
        guard !records.isEmpty else { return }

        // last-writer-wins: 전체 스냅샷 강제 저장(.allKeys), 부분 성공 허용(atomically: false)
        let result = try await privateDB.modifyRecords(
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

    func pull(teamID: UUID, context: ModelContext) async throws {
        let zoneID = Self.zoneID(forTeam: teamID)
        var token = TeamSyncTokenStore.token(for: zoneID)
        var totalChanges = 0

        do {
            while true {
                // 반환은 명명된 튜플: (modificationResultsByID:, deletions:, changeToken:, moreComing:)
                let changes = try await privateDB.recordZoneChanges(inZoneWith: zoneID, since: token)

                for (_, result) in changes.modificationResultsByID {
                    if case .success(let modification) = result {
                        TeamRecordConverter.upsert(from: modification.record, into: context)
                        totalChanges += 1
                    }
                }
                // 삭제 전파는 P2b. P2a는 수신만 로깅.
                if !changes.deletions.isEmpty {
                    print("[TeamSync] pull: \(changes.deletions.count) deletions (P2b에서 처리)")
                }

                token = changes.changeToken
                TeamSyncTokenStore.save(token, for: zoneID)

                if !changes.moreComing { break }
            }
        } catch let error as CKError where error.code == .zoneNotFound {
            // 아직 업로드된 적 없는 존 — 정상(첫 동기화 전)
            print("[TeamSync] pull: zone not found (\(zoneID.zoneName)) — skip")
            return
        }

        if totalChanges > 0 {
            try context.save()
        }
        print("[TeamSync] pull: \(totalChanges) changes applied (\(zoneID.zoneName))")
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
