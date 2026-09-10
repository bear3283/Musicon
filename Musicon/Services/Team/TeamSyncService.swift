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

    /// C2: 동기화 진행 중 들어온 pullAll 요청을 버리지 않고 1회 합쳐 재실행하기 위한 플래그.
    private var pendingPullAll = false

    /// D1: 동기화 관측 지표(진단 화면 노출). 마지막 실행 결과 + 누적 카운터.
    @Published var stats = TeamSyncStats()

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
        _ = try await withRetry("ensureZone \(zoneID.zoneName)") {
            try await self.privateDB.modifyRecordZones(saving: [zone], deleting: [])
        }
        print("[TeamSync] zone ready: \(zoneID.zoneName)")
    }

    /// Production에 배포된 번호형 에셋 슬롯 수 = 팀 곡/콘티항목 하나가 가질 수 있는 최대 악보 장수.
    ///
    /// 2026-09-03 배포. Production 스키마 필드는 **삭제가 불가능**하므로 이 값은 줄일 수 없고,
    /// 늘리려면 더 큰 값으로 재시딩 후 재배포해야 한다. 이 상한 자체를 없애려면 번호 필드를
    /// 단일 묶음 에셋으로 바꿔야 한다(구조 개선 별건).
    static let deployedImageSlots = 30

    #if DEBUG
    /// 디버그 전용: 팀 레코드 타입 8종의 **모든 필드**를 CloudKit **Development** 스키마에 생성한다.
    ///
    /// ⚠️ 이게 왜 필요한가 — Production 스키마는 잠겨 있어서 **없는 필드로 저장하면 레코드가 거부**된다.
    /// Development는 자동 생성해 주므로, 시딩 당시 nil이었던 옵셔널 필드는 Production에 영영 없는 채로
    /// 남고, 사용자가 그 값을 처음 채우는 순간 push가 실패한다. `atomically: false` + 부분 실패라
    /// **배너도 안 뜨고 조용히 누락**된다. 실제로 2026-09-03 점검에서 이렇게 빠져 있었다:
    ///   · TeamSong.folderID           → 폴더에 넣은 팀 곡이 동기화 안 됨
    ///   · TeamSong.sheetMusicImage_2+ → 악보 3장부터 실패 (Production에 _0, _1 뿐)
    ///   · TeamSong.annotation_1+      → 두 번째 이미지 필기부터 실패
    ///   · TeamSetlistItem.notes / chordPinsJSON / annotationCanvasSizesJSON / annotation_0 → 전부 없음
    ///
    /// 필드 목록을 손으로 나열하지 않고 **실제 컨버터**(`TeamRecordConverter.record(from:)`)에
    /// 통과시킨다 — 손으로 복제하면 컨버터가 바뀔 때 조용히 어긋나서 같은 사고가 반복된다.
    /// 모든 옵셔널을 채운 인스턴스를 만들어 넣으므로, 컨버터가 쓸 수 있는 필드는 전부 생성된다.
    ///
    /// 스키마 필드는 레코드/존을 지워도 유지되므로 저장 직후 임시 존을 정리한다.
    /// 실행 후 대시보드 Development에서 확인 → **Deploy Schema Changes** 로 Production 반영.
    ///
    /// - Parameter imageSlots: 생성할 번호형 에셋 슬롯 수(`sheetMusicImage_0...`, `annotation_0...`).
    ///   곡 하나가 가질 수 있는 최대 악보 장수를 정하는 값이다. 이 한계 자체를 없애려면
    ///   번호 필드를 단일 묶음 에셋으로 바꿔야 한다(구조 개선 별건).
    ///
    ///   ⚠️ 시딩은 **추가만** 한다. 이미 만들어진 슬롯은 이 값을 낮춰도 사라지지 않는다
    ///   (CloudKit에 스키마 필드 삭제 API가 없음 — 대시보드에서 수동 삭제해야 함).
    ///   그래서 기본값은 **Production에 실제 배포된 슬롯 수와 일치시킨다**(2026-09-03 기준 30).
    ///   더 작게 두면 환경 초기화 후 재시딩했을 때 Dev가 Prod보다 좁아져 혼란만 생긴다.
    func seedTeamSchemaFields(imageSlots: Int = TeamSyncService.deployedImageSlots) async throws -> String {
        let zoneID = CKRecordZone.ID(zoneName: "SchemaSeedZone", ownerName: CKCurrentUserDefaultName)
        _ = try await privateDB.modifyRecordZones(saving: [CKRecordZone(zoneID: zoneID)], deleting: [])

        let records = Self.schemaSeedRecords(in: zoneID, imageSlots: imageSlots)

        // .allKeys: 재실행 시 기존 seed 레코드가 남아 있어도 변경 태그 충돌 없이 덮어씀.
        let result = try await privateDB.modifyRecords(
            saving: records, deleting: [], savePolicy: .allKeys)
        for (id, r) in result.saveResults {
            // 하나라도 실패하면 그 타입은 필드가 안 생긴 것 → 조용히 넘기지 않고 던진다.
            if case .failure(let err) = r {
                throw NSError(domain: "TeamSchemaSeed", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "\(id.recordName): \(err.localizedDescription)"
                ])
            }
        }

        // 스키마 필드는 남고 임시 데이터만 정리(실패해도 필드 생성은 유효 → 무시).
        _ = try? await privateDB.modifyRecordZones(saving: [], deleting: [zoneID])

        let summary = records
            .map { "\($0.recordType)(\($0.allKeys().count))" }
            .joined(separator: ", ")
        return "시딩 완료 — \(summary). 에셋 슬롯 \(imageSlots)개. 대시보드 Development에서 확인 후 Deploy Schema Changes 하세요."
    }

    /// 모든 옵셔널 필드가 채워진 시딩용 레코드 8종. 컨버터를 그대로 통과시켜 필드 이름·타입을 보장한다.
    private static func schemaSeedRecords(in zoneID: CKRecordZone.ID, imageSlots: Int) -> [CKRecord] {
        let now = Date()
        let teamID = UUID()
        // 빈 Data는 CKAsset 업로드가 불안정하므로 1바이트를 채운다.
        // **슬롯 수 + 1** 장을 넣는다 — 컨버터는 슬롯을 넘길 때만 배열 필드(sheetMusicAssets 등)를
        // 쓰므로, 딱 슬롯 수만 넣으면 그 필드가 스키마에 안 생긴다. 두 경로를 모두 태워야 한다.
        let blobs = Array(repeating: Data([0x00]), count: max(0, imageSlots) + 1)

        let team = WorshipTeam(name: "SchemaSeed", ownerUserID: "seed", inviteCode: "SEEDSEED")

        let membership = TeamMembership(
            teamID: teamID, userID: "seed", displayName: "SchemaSeed",
            role: .leader,
            permissionOverride: .all,   // 옵셔널 permissionOverrideRaw 채우기
            status: .active)
        membership.updatedAt = now

        let folder = TeamFolder(
            teamID: teamID, name: "SchemaSeed", sortOrder: 0,
            parentID: UUID())           // 옵셔널 parentID 채우기

        let song = TeamSong(
            teamID: teamID,
            folderID: UUID(),           // ← Production에 없던 필드
            originPersonalSongID: UUID(),
            title: "SchemaSeed",
            key: "C", tempo: 120, timeSignature: "4/4",
            notes: "seed", youtubeLink: "seed",
            sheetMusicImages: blobs,
            sectionsJSON: "[]",
            lastEditedByUserID: "seed")
        song.sectionPinsJSON = "[]"
        song.chordPinsJSON = "[]"
        song.annotationDataPerImage = blobs
        song.annotationCanvasSizesJSON = "[]"

        let setlist = TeamSetlist(
            teamID: teamID,
            folderID: UUID(),
            originPersonalSetlistID: UUID(),
            title: "SchemaSeed",
            performanceDate: now,
            notes: "seed",
            lastEditedByUserID: "seed")

        let item = TeamSetlistItem(
            order: 0, title: "SchemaSeed",
            key: "C", tempo: 120, timeSignature: "4/4",
            notes: "seed",              // ← Production에 없던 필드
            youtubeLink: "seed",
            sheetMusicImages: blobs,
            sectionsJSON: "[]")
        item.sectionPinsJSON = "[]"
        item.chordPinsJSON = "[]"       // ← Production에 없던 필드
        item.annotationDataPerImage = blobs
        item.annotationCanvasSizesJSON = "[]"   // ← Production에 없던 필드
        item.updatedAt = now

        let log = TeamChangeLogEntry(
            teamID: teamID, targetType: .song, targetID: UUID(),
            changeType: .comment, authorUserID: "seed", authorName: "SchemaSeed",
            summaryText: "seed",
            diffJSON: "{}")             // 옵셔널 diffJSON 채우기

        let request = TeamEditRequest(
            teamID: teamID, targetType: .song, targetID: UUID(),
            requesterUserID: "seed", requesterName: "SchemaSeed",
            message: "seed",
            proposedDiffJSON: "{}",     // 옵셔널
            status: .approved)
        request.reviewedByUserID = "seed"   // 옵셔널
        request.reviewedAt = now            // 옵셔널

        return [
            TeamRecordConverter.record(from: team, in: zoneID),
            TeamRecordConverter.record(from: membership, in: zoneID),
            TeamRecordConverter.record(from: folder, in: zoneID),
            TeamRecordConverter.record(from: song, in: zoneID),
            TeamRecordConverter.record(from: setlist, in: zoneID),
            TeamRecordConverter.record(from: item, setlistID: setlist.id, in: zoneID),
            TeamRecordConverter.record(from: log, in: zoneID),
            TeamRecordConverter.record(from: request, in: zoneID)
        ]
    }
    #endif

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
        guard await accountReady() else { return }   // C4: 계정 프리플라이트
        isSyncing = true
        lastSyncError = nil
        beginRun()   // D1
        do {
            let zoneID = Self.zoneID(for: team)
            let db = database(for: team)
            // 내가 소유한 팀만 존 생성. 공유받은 팀의 존은 소유자가 관리.
            if !team.isSharedWithMe {
                try await ensureZone(zoneID)
            }
            // pull 먼저: 서버 최신을 받은 뒤 로컬 변경을 올림 → 무분별한 덮어쓰기 방지
            try await pull(zoneID: zoneID, database: db, context: context)
            await pruneChangeLogs(team: team, context: context)
            try await push(team: team, context: context)
            print("[TeamSync] sync complete: \(team.name)\(team.isSharedWithMe ? " [shared]" : "")")
        } catch {
            print("[TeamSync] ❌ sync failed: \(error.localizedDescription)")
            if !Self.isTransient(error) { lastSyncError = error }
        }
        endRun()   // D1
        isSyncing = false
        // C2: 이 동기화 중 들어온 pullAll 요청을 소진(유실 방지).
        if pendingPullAll {
            pendingPullAll = false
            await pullAllTeams(context: context)
        }
    }

    /// 일시적/무해 에러는 '동기화 실패' 배너로 노출하지 않음(재시도/재연결로 해결되는 잡음).
    /// operationCancelled: 겹치는 요청/화면 이탈로 진행 중 CloudKit 호출이 취소될 때 흔히 발생.
    static func isTransient(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let ck = error as? CKError {
            switch ck.code {
            case .operationCancelled, .networkUnavailable, .networkFailure,
                 .serviceUnavailable, .requestRateLimited, .zoneBusy, .serverResponseLost:
                return true
            default:
                return false
            }
        }
        return false
    }

    /// C1: 재시도해볼 가치가 있는 일시적 CloudKit 에러(네트워크/부하/레이트리밋).
    static func isRetryable(_ error: CKError) -> Bool {
        switch error.code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable,
             .requestRateLimited, .zoneBusy, .serverResponseLost:
            return true
        default:
            return false
        }
    }

    /// C1: 일시적 에러에 지수 백오프로 재시도. `retryAfterSeconds`가 있으면 그 값을 우선 준수.
    /// 재시도 불가 에러(zoneNotFound, changeTokenExpired, serverRecordChanged 등)는 즉시 던져 호출부가 처리.
    func withRetry<T>(_ label: String, maxAttempts: Int = 4, _ op: () async throws -> T) async throws -> T {
        var attempt = 0
        while true {
            do {
                return try await op()
            } catch let error as CKError {
                attempt += 1
                guard Self.isRetryable(error), attempt < maxAttempts else { throw error }
                stats.lastRetries += 1
                stats.totalRetries += 1
                let delay = error.retryAfterSeconds ?? min(pow(2.0, Double(attempt)), 8.0)
                print("[TeamSync] ⏳ retry \(label) in \(String(format: "%.1f", delay))s (\(attempt)/\(maxAttempts)) — code \(error.code.rawValue)")
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
        }
    }

    /// C4: iCloud 계정 프리플라이트. 사용 가능일 때만 동기화 진행. 미로그인/제한은 조용히 건너뜀
    /// (전역 CloudKitManager가 사용자 안내를 담당 — 중복 배너 방지). 확인 실패(오프라인 등)는 진행 허용.
    private func accountReady() async -> Bool {
        do {
            let status = try await container.accountStatus()
            // 확정적으로 동기화 불가한 경우만 건너뜀. couldNotDetermine/temporarilyUnavailable은
            // 런치 직후 등 일시적일 수 있어 진행(실제 동작 + 재시도 로직에 맡김).
            if status == .noAccount || status == .restricted {
                print("[TeamSync] account not available: \(status.rawValue) — skip sync")
                return false
            }
            return true
        } catch {
            return true   // 상태 확인 자체 실패 → 네트워크 재시도 로직에 맡기고 진행
        }
    }

    // MARK: - Observability (D1)

    /// 한 번의 동기화 실행 시작 — 마지막 실행 카운터 초기화(누적/날짜는 유지).
    private func beginRun() {
        stats.lastApplied = 0
        stats.lastDeleted = 0
        stats.lastPushed = 0
        stats.lastMerged = 0
        stats.lastPartialFailures = 0
        stats.lastRetries = 0
    }

    /// 동기화 실행 종료 — 마지막 동기화 시각 기록.
    private func endRun() {
        stats.lastSyncDate = Date()
    }

    /// 내 모든 팀 다운로드(앱 진입/새로고침 시).
    /// Private DB(내가 만든 팀) + Shared DB(공유받은 팀)의 team-* 존을 모두 발견·수신(P2b 다기기 + P2c 공유).
    func pullAllTeams(context: ModelContext) async {
        // C2: 진행 중이면 요청을 버리지 않고 pending으로 표시 → 현재 작업 완료 후 1회 합쳐 재실행.
        //     (기존엔 guard로 조용히 드롭 → 푸시 알림 동기화 유실 가능)
        if isSyncing { pendingPullAll = true; return }
        guard await accountReady() else { return }   // C4: 계정 프리플라이트
        isSyncing = true
        defer { isSyncing = false }

        repeat {
            pendingPullAll = false
            lastSyncError = nil   // 새 시도 시작 시 이전 에러 초기화(성공하면 배너 사라짐)
            beginRun()   // D1
            var ownZones = 0, sharedZones = 0

            // 1) 내가 만든 팀(Private DB)
            do {
                let zones = try await withRetry("private zones") { try await self.privateDB.allRecordZones() }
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
                let zones = try await withRetry("shared zones") { try await self.sharedDB.allRecordZones() }
                // 자가 치유: 서버 sharedDB에서 이미 사라진(탈퇴 전파 완료) 톰스톤은 제거 → 이후 재초대 시 정상 수신.
                TeamLeftZoneStore.reconcile(present: Set(zones.map { $0.zoneID.zoneName }))
                for zone in zones where zone.zoneID.zoneName.hasPrefix("team-") {
                    // 나간 공유 존은 서버 탈퇴 전파 지연 동안 재수신 금지 → "나간 팀이 다시 뜨는" 재유입 차단.
                    if TeamLeftZoneStore.contains(zone.zoneID) {
                        print("[TeamSync] skip left shared zone: \(zone.zoneID.zoneName)")
                        continue
                    }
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
            endRun()   // D1
            print("[TeamSync] pullAllTeams complete: own=\(ownZones), shared=\(sharedZones)")
        } while pendingPullAll   // C2: 진행 중 새 요청이 들어왔으면 1회 더 수행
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

    /// CloudKit 단일 `modifyRecords` 요청에 담을 최대 레코드 수.
    /// 서버 한도(약 400개)보다 여유 있게 잡는다 — 초과하면 `limitExceeded` 로 **요청 전체가** 실패한다.
    static let maxRecordsPerRequest = 200

    func push(team: WorshipTeam, context: ModelContext) async throws {
        let zoneID = Self.zoneID(for: team)
        let db = database(for: team)
        let records = recordsForTeam(team, context: context, zoneID: zoneID)
        guard !records.isEmpty else { return }
        // 낙관적 동시성: 각 레코드는 보존된 변경 태그로 push(.ifServerRecordUnchanged).
        // 서버가 그새 바뀌었으면 3-way 병합으로 무손실 재조정(B). 부분 성공 허용(atomically:false).
        //
        // 한 번에 다 보내지 않고 나눠 보낸다. `recordsForTeam` 은 팀의 **모든** 레코드를 모으므로
        // 자료가 쌓이면 요청 한도를 넘고, 그러면 그 팀의 push 가 통째로 실패한다.
        for chunk in records.chunked(into: Self.maxRecordsPerRequest) {
            try await saveWithMerge(chunk, to: db, context: context, teamName: team.name, attempt: 0)
        }
    }

    /// `.ifServerRecordUnchanged` 저장 + `serverRecordChanged` 발생 시 3-way 필드 병합 후 재시도(무손실 B).
    /// 병합 결과는 로컬에 반영하고 서버 태그로 재저장 — 라이브락 방지 위해 최대 2회 재시도.
    private func saveWithMerge(_ records: [CKRecord], to db: CKDatabase, context: ModelContext, teamName: String, attempt: Int) async throws {
        let result: (saveResults: [CKRecord.ID: Result<CKRecord, Error>], deleteResults: [CKRecord.ID: Result<Void, Error>])
        do {
            result = try await withRetry("push (\(records.count) recs)") {
                try await db.modifyRecords(
                    saving: records, deleting: [],
                    savePolicy: .ifServerRecordUnchanged, atomically: false
                )
            }
        } catch let error as CKError where error.code == .limitExceeded && records.count > 1 {
            // 청크가 여전히 크다(레코드 수뿐 아니라 에셋 크기 합계로도 걸린다).
            // 절반으로 쪼개 재시도 — Apple 이 권장하는 처리 방식.
            let mid = records.count / 2
            print("[TeamSync] ⚠️ limitExceeded (\(records.count) recs) — 절반으로 분할 재시도")
            try await saveWithMerge(Array(records[..<mid]), to: db, context: context, teamName: teamName, attempt: attempt)
            try await saveWithMerge(Array(records[mid...]), to: db, context: context, teamName: teamName, attempt: attempt)
            return
        }
        var savedCount = 0
        var merged: [CKRecord] = []
        for (recordID, res) in result.saveResults {
            switch res {
            case .success(let saved):
                savedCount += 1
                TeamRecordConverter.applySystemFields(from: saved, into: context)   // 최신 태그 write-back
            case .failure(let error):
                guard let ck = error as? CKError, ck.code == .serverRecordChanged, let server = ck.serverRecord else {
                    stats.lastPartialFailures += 1   // D1: 충돌 아닌 저장 실패
                    print("[TeamSync] ⚠️ push save failed (\(recordID.recordName)): \(error.localizedDescription)")
                    // 부분 실패를 조용히 삼키지 않는다. Production 스키마에 없는 필드로 저장하면
                    // 이 경로로 영구 실패하는데, 예전엔 로그만 남아 "동기화된 줄 알았는데 팀원에게
                    // 안 간" 상태를 아무도 몰랐다. 일시적 에러(네트워크 등)만 계속 무시한다.
                    if !Self.isTransient(error) { lastSyncError = error }
                    continue
                }
                if let client = ck.clientRecord {
                    let m = TeamRecordConverter.mergedRecord(client: client, server: server, ancestor: ck.ancestorRecord)
                    TeamRecordConverter.upsert(from: m, into: context)   // 병합 결과 로컬 반영
                    merged.append(m)
                    print("[TeamSync] 🔀 conflict merged: \(recordID.recordName)")
                } else {
                    TeamRecordConverter.upsert(from: server, into: context)  // 클라이언트본 없음 → 서버 채택
                    stats.lastMerged += 1; stats.totalMerged += 1   // D1: 서버 채택도 충돌 처리로 집계
                    print("[TeamSync] conflict: server adopted (\(recordID.recordName))")
                }
            }
        }
        try? context.save()
        stats.lastPushed += savedCount                       // D1
        stats.lastMerged += merged.count                     // D1
        stats.totalMerged += merged.count                    // D1
        print("[TeamSync] push: \(savedCount)/\(records.count) saved, \(merged.count) merged (\(teamName), attempt \(attempt))")

        if !merged.isEmpty && attempt < 2 {
            try await saveWithMerge(merged, to: db, context: context, teamName: teamName, attempt: attempt + 1)
        }
    }

    /// 오래된 변경 로그를 잘라내고 CloudKit 에도 전파. pull 직후·push 직전에 돌린다
    /// (pull 로 막 내려받은 것까지 포함해 자르고, 잘라낸 뒤의 목록만 올리도록).
    ///
    /// 삭제를 클라우드에 전파하지 않으면 다음 pull 에서 그대로 다시 내려와 프루닝이 무의미해진다.
    private func pruneChangeLogs(team: WorshipTeam, context: ModelContext) async {
        let removed = TeamActivityService(context: context).pruneChangeLogs(teamID: team.id)
        guard !removed.isEmpty else { return }
        try? context.save()
        await deleteFromCloud(recordIDs: removed, for: team)
        print("[TeamSync] pruned \(removed.count) change logs (\(team.name))")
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
                let currentToken = token
                let changes = try await withRetry("pull \(zoneID.zoneName)") {
                    try await database.recordZoneChanges(inZoneWith: zoneID, since: currentToken)
                }

                // 팀 레코드를 먼저 upsert — 멤버십 provenance 검증(보안 A1)이 팀 소유자
                // (ownerUserID)를 필요로 하므로, 같은 배치에서 멤버십이 팀보다 먼저 처리돼
                // 소유자 미상으로 검증을 건너뛰는 것을 예방.
                let incomingRecords: [CKRecord] = changes.modificationResultsByID.values.compactMap {
                    if case .success(let m) = $0 { return m.record } else { return nil }
                }
                let ordered = incomingRecords.sorted {
                    ($0.recordType == TeamRecordType.team.rawValue ? 0 : 1) <
                    ($1.recordType == TeamRecordType.team.rawValue ? 0 : 1)
                }
                for record in ordered {
                    TeamRecordConverter.upsert(from: record, into: context)
                    totalChanges += 1
                    stats.lastApplied += 1   // D1
                }
                // 삭제 전파(C3): 서버에서 삭제된 레코드를 로컬에서도 제거.
                for deletion in changes.deletions {
                    if deleteLocal(recordName: deletion.recordID.recordName, context: context) {
                        totalChanges += 1
                        stats.lastDeleted += 1   // D1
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
            // 저장과 마찬가지로 나눠 보낸다(로그 프루닝처럼 한 번에 수백 건이 될 수 있다).
            for chunk in ckIDs.chunked(into: Self.maxRecordsPerRequest) {
                _ = try await withRetry("delete (\(chunk.count) recs)") {
                    try await db.modifyRecords(saving: [], deleting: chunk, savePolicy: .changedKeys, atomically: false)
                }
            }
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

// MARK: - Sync Observability (D1)

/// 동기화 관측 지표 — 마지막 실행 결과 + 누적 카운터(진단 화면 노출).
struct TeamSyncStats {
    var lastSyncDate: Date?
    /// 마지막 실행: 서버→로컬 반영 레코드 수
    var lastApplied = 0
    /// 마지막 실행: 서버 삭제 반영 수
    var lastDeleted = 0
    /// 마지막 실행: 로컬→서버 저장 성공 수
    var lastPushed = 0
    /// 마지막 실행: 충돌 병합(무손실) 수
    var lastMerged = 0
    /// 마지막 실행: 충돌 아닌 저장 실패 수
    var lastPartialFailures = 0
    /// 마지막 실행: 재시도 횟수
    var lastRetries = 0
    /// 누적 충돌 병합 수
    var totalMerged = 0
    /// 누적 재시도 수
    var totalRetries = 0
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

// MARK: - Left Shared Zone Tombstones

/// 참가자가 '나간' 공유 존 톰스톤 — 서버 탈퇴가 전파되기 전 pullAllTeams가 그 존을 재수신해
/// 팀을 되살리는 것을 막는다. 서버 sharedDB에서 존이 사라지면 reconcile로 자동 제거되어, 이후 재초대 시 정상 수신.
enum TeamLeftZoneStore {
    private static let key = "teamSync.leftZoneNames"

    static func names() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func contains(_ zoneID: CKRecordZone.ID) -> Bool {
        names().contains(zoneID.zoneName)
    }

    static func add(_ zoneID: CKRecordZone.ID) {
        var s = names()
        s.insert(zoneID.zoneName)
        UserDefaults.standard.set(Array(s), forKey: key)
    }

    static func remove(_ zoneName: String) {
        var s = names()
        guard s.remove(zoneName) != nil else { return }
        UserDefaults.standard.set(Array(s), forKey: key)
    }

    /// 서버 sharedDB에 더는 존재하지 않는(탈퇴 전파 완료) 톰스톤 제거 → 재초대 수락 시 정상 수신 복구.
    static func reconcile(present zoneNames: Set<String>) {
        let current = names()
        let remaining = current.intersection(zoneNames)   // 아직 서버에 남은 존만 톰스톤 유지
        guard remaining != current else { return }
        UserDefaults.standard.set(Array(remaining), forKey: key)
    }
}

// MARK: - Batching

extension Array {
    /// 고정 크기로 나눈다. CloudKit 은 단일 요청에 담을 수 있는 레코드 수·크기에 한도가 있어
    /// 한 번에 다 보내면 `limitExceeded` 로 **요청 전체가** 실패한다.
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0, count > size else { return isEmpty ? [] : [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
