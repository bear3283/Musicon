//
//  TeamRecordConverter.swift
//  Musicon
//
//  찬양팀 모델 ↔ CKRecord 양방향 변환 (P2a).
//  업로드: record(from:in:) — Team* → CKRecord (팀별 커스텀 존에 배치).
//  다운로드: upsert(from:into:) — CKRecord → 로컬 SwiftData(저장소 B) upsert(id 기준).
//  UUID는 String 저장, 이미지/필기는 numbered CKAsset 필드 + count (기존 공유 패턴과 일관).
//  See: claudedocs/WORSHIP_TEAM_CLOUDKIT_SCHEMA.md
//

import Foundation
import CloudKit
import SwiftData

enum TeamRecordType: String {
    case team = "WorshipTeam"
    case membership = "TeamMembership"
    case folder = "TeamFolder"
    case song = "TeamSong"
    case setlist = "TeamSetlist"
    case setlistItem = "TeamSetlistItem"
    case changeLog = "TeamChangeLog"
    case editRequest = "TeamEditRequest"
}

struct TeamRecordConverter {

    // MARK: - Record ID Helper

    static func recordID(_ id: UUID, in zoneID: CKRecordZone.ID) -> CKRecord.ID {
        CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
    }

    /// push용 기반 CKRecord 생성. 저장된 systemFields가 있으면 그걸로 복원해 **변경 태그(recordChangeTag)를
    /// 보존** → `savePolicy: .ifServerRecordUnchanged` 낙관적 동시성 가능(B). 없거나 존이 다르면 새로 생성.
    private static func baseRecord(_ type: TeamRecordType, id: UUID, zoneID: CKRecordZone.ID, systemFields: Data?) -> CKRecord {
        if let data = systemFields,
           let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) {
            unarchiver.requiresSecureCoding = true
            let restored = CKRecord(coder: unarchiver)
            unarchiver.finishDecoding()
            if let r = restored, r.recordID.zoneID == zoneID {
                return r
            }
        }
        return CKRecord(recordType: type.rawValue, recordID: recordID(id, in: zoneID))
    }

    /// CKRecord의 systemFields(변경 태그 등 메타데이터)만 아카이브 → 로컬 저장용 Data.
    static func systemFieldsData(_ record: CKRecord) -> Data {
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: archiver)
        archiver.finishEncoding()
        return archiver.encodedData
    }

    // MARK: - Upload: Model → CKRecord

    static func record(from team: WorshipTeam, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.team, id: team.id, zoneID: zoneID, systemFields: team.ckSystemFields)
        r["id"] = team.id.uuidString as CKRecordValue
        r["name"] = team.name as CKRecordValue
        r["ownerUserID"] = team.ownerUserID as CKRecordValue
        r["iconName"] = team.iconName as CKRecordValue
        r["colorHex"] = team.colorHex as CKRecordValue
        r["inviteCode"] = team.inviteCode as CKRecordValue
        r["createdAt"] = team.createdAt as CKRecordValue
        r["updatedAt"] = team.updatedAt as CKRecordValue
        return r
    }

    static func record(from m: TeamMembership, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.membership, id: m.id, zoneID: zoneID, systemFields: m.ckSystemFields)
        r["id"] = m.id.uuidString as CKRecordValue
        r["teamID"] = m.teamID.uuidString as CKRecordValue
        r["userID"] = m.userID as CKRecordValue
        r["displayName"] = m.displayName as CKRecordValue
        r["roleRawValue"] = m.roleRawValue as CKRecordValue
        r["statusRawValue"] = m.statusRawValue as CKRecordValue
        r["permissionOverrideRaw"] = m.permissionOverrideRaw as? CKRecordValue
        r["joinedAt"] = m.joinedAt as CKRecordValue
        r["updatedAt"] = m.updatedAt as CKRecordValue
        return r
    }

    static func record(from f: TeamFolder, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.folder, id: f.id, zoneID: zoneID, systemFields: f.ckSystemFields)
        r["id"] = f.id.uuidString as CKRecordValue
        r["teamID"] = f.teamID.uuidString as CKRecordValue
        r["name"] = f.name as CKRecordValue
        r["iconName"] = f.iconName as CKRecordValue
        r["colorHex"] = f.colorHex as CKRecordValue
        r["sortOrder"] = f.sortOrder as CKRecordValue
        r["parentID"] = f.parentID?.uuidString as? CKRecordValue
        r["createdAt"] = f.createdAt as CKRecordValue
        r["updatedAt"] = f.updatedAt as CKRecordValue
        return r
    }

    static func record(from s: TeamSong, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.song, id: s.id, zoneID: zoneID, systemFields: s.ckSystemFields)
        r["id"] = s.id.uuidString as CKRecordValue
        r["teamID"] = s.teamID.uuidString as CKRecordValue
        r["title"] = s.title as CKRecordValue
        r["lastEditedByUserID"] = s.lastEditedByUserID as CKRecordValue
        r["folderID"] = s.folderID?.uuidString as? CKRecordValue
        r["originPersonalSongID"] = s.originPersonalSongID?.uuidString as? CKRecordValue
        r["key"] = s.key as? CKRecordValue
        r["tempo"] = s.tempo as? CKRecordValue
        r["timeSignature"] = s.timeSignature as? CKRecordValue
        r["notes"] = s.notes as? CKRecordValue
        r["youtubeLink"] = s.youtubeLink as? CKRecordValue
        r["sectionsJSON"] = s.sectionsJSON as? CKRecordValue
        r["sectionPinsJSON"] = s.sectionPinsJSON as? CKRecordValue
        r["chordPinsJSON"] = s.chordPinsJSON as? CKRecordValue
        r["annotationCanvasSizesJSON"] = s.annotationCanvasSizesJSON as? CKRecordValue
        r["createdAt"] = s.createdAt as CKRecordValue
        r["updatedAt"] = s.updatedAt as CKRecordValue
        attachAssetList(s.sheetMusicImages, field: "sheetMusicAssets", legacyPrefix: "sheetMusicImage", ext: "jpg", to: r)
        attachAssetList(s.annotationDataPerImage, field: "annotationAssets", legacyPrefix: "annotation", ext: "dat", to: r)
        return r
    }

    static func record(from sl: TeamSetlist, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.setlist, id: sl.id, zoneID: zoneID, systemFields: sl.ckSystemFields)
        r["id"] = sl.id.uuidString as CKRecordValue
        r["teamID"] = sl.teamID.uuidString as CKRecordValue
        r["title"] = sl.title as CKRecordValue
        r["lastEditedByUserID"] = sl.lastEditedByUserID as CKRecordValue
        r["folderID"] = sl.folderID?.uuidString as? CKRecordValue
        r["originPersonalSetlistID"] = sl.originPersonalSetlistID?.uuidString as? CKRecordValue
        r["notes"] = sl.notes as? CKRecordValue
        r["performanceDate"] = sl.performanceDate as? CKRecordValue
        r["createdAt"] = sl.createdAt as CKRecordValue
        r["updatedAt"] = sl.updatedAt as CKRecordValue
        return r
    }

    static func record(from it: TeamSetlistItem, setlistID: UUID, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.setlistItem, id: it.id, zoneID: zoneID, systemFields: it.ckSystemFields)
        r["id"] = it.id.uuidString as CKRecordValue
        r["setlistID"] = setlistID.uuidString as CKRecordValue
        r["order"] = it.order as CKRecordValue
        r["title"] = it.title as CKRecordValue
        r["key"] = it.key as? CKRecordValue
        r["tempo"] = it.tempo as? CKRecordValue
        r["timeSignature"] = it.timeSignature as? CKRecordValue
        r["notes"] = it.notes as? CKRecordValue
        r["youtubeLink"] = it.youtubeLink as? CKRecordValue
        r["sectionsJSON"] = it.sectionsJSON as? CKRecordValue
        r["sectionPinsJSON"] = it.sectionPinsJSON as? CKRecordValue
        r["chordPinsJSON"] = it.chordPinsJSON as? CKRecordValue
        r["annotationCanvasSizesJSON"] = it.annotationCanvasSizesJSON as? CKRecordValue
        r["updatedAt"] = it.updatedAt as CKRecordValue
        attachAssetList(it.sheetMusicImages, field: "sheetMusicAssets", legacyPrefix: "sheetMusicImage", ext: "jpg", to: r)
        attachAssetList(it.annotationDataPerImage, field: "annotationAssets", legacyPrefix: "annotation", ext: "dat", to: r)
        return r
    }

    static func record(from c: TeamChangeLogEntry, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.changeLog, id: c.id, zoneID: zoneID, systemFields: c.ckSystemFields)
        r["id"] = c.id.uuidString as CKRecordValue
        r["teamID"] = c.teamID.uuidString as CKRecordValue
        r["targetTypeRawValue"] = c.targetTypeRawValue as CKRecordValue
        r["changeTypeRawValue"] = c.changeTypeRawValue as CKRecordValue
        r["targetID"] = c.targetID.uuidString as CKRecordValue
        r["authorUserID"] = c.authorUserID as CKRecordValue
        r["authorName"] = c.authorName as CKRecordValue
        r["summaryText"] = c.summaryText as CKRecordValue
        r["diffJSON"] = c.diffJSON as? CKRecordValue
        r["createdAt"] = c.createdAt as CKRecordValue
        return r
    }

    static func record(from e: TeamEditRequest, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = baseRecord(.editRequest, id: e.id, zoneID: zoneID, systemFields: e.ckSystemFields)
        r["id"] = e.id.uuidString as CKRecordValue
        r["teamID"] = e.teamID.uuidString as CKRecordValue
        r["targetTypeRawValue"] = e.targetTypeRawValue as CKRecordValue
        r["targetID"] = e.targetID.uuidString as CKRecordValue
        r["requesterUserID"] = e.requesterUserID as CKRecordValue
        r["requesterName"] = e.requesterName as CKRecordValue
        r["message"] = e.message as CKRecordValue
        r["statusRawValue"] = e.statusRawValue as CKRecordValue
        r["proposedDiffJSON"] = e.proposedDiffJSON as? CKRecordValue
        r["reviewedByUserID"] = e.reviewedByUserID as? CKRecordValue
        r["createdAt"] = e.createdAt as CKRecordValue
        r["reviewedAt"] = e.reviewedAt as? CKRecordValue
        return r
    }

    // MARK: - Download: CKRecord → 로컬 upsert

    /// CKRecord를 로컬 저장소 B에 upsert. 호출 측에서 save() 수행.
    @MainActor
    static func upsert(from record: CKRecord, into context: ModelContext) {
        guard let type = TeamRecordType(rawValue: record.recordType) else { return }
        switch type {
        case .team:        upsertTeam(record, context)
        case .membership:  upsertMembership(record, context)
        case .folder:      upsertFolder(record, context)
        case .song:        upsertSong(record, context)
        case .setlist:     upsertSetlist(record, context)
        case .setlistItem: upsertSetlistItem(record, context)
        case .changeLog:   upsertChangeLog(record, context)
        case .editRequest: upsertEditRequest(record, context)
        }
    }

    // MARK: - Upsert Implementations

    @MainActor
    private static func upsertTeam(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id") else { return }
        let existing = fetchByID(WorshipTeam.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 충돌 가드(P2b)
        let t = existing ?? WorshipTeam(name: r["name"] as? String ?? "", ownerUserID: r["ownerUserID"] as? String ?? "")
        t.id = id
        t.name = r["name"] as? String ?? t.name
        // 소유권 이전은 컨트롤 플레인 변경 — 서버 스탬프 작성자가 현재 소유자일 때만 수용(위조 방지).
        // 신규 팀(existing==nil)이나 소유자 미상은 그대로 수용.
        let incomingOwner = r["ownerUserID"] as? String ?? t.ownerUserID
        if let ex = existing, !ex.ownerUserID.isEmpty {
            if isControlChangeTrusted(r, byOwnerID: ex.ownerUserID) {
                t.ownerUserID = incomingOwner
            } else if incomingOwner != ex.ownerUserID {
                print("[TeamSecurity] ⚠️ rejected ownerUserID change from non-owner (team \(id))")
            }
        } else {
            t.ownerUserID = incomingOwner
        }
        t.iconName = r["iconName"] as? String ?? t.iconName
        t.colorHex = r["colorHex"] as? String ?? t.colorHex
        t.inviteCode = r["inviteCode"] as? String ?? t.inviteCode
        t.createdAt = r["createdAt"] as? Date ?? t.createdAt
        t.updatedAt = r["updatedAt"] as? Date ?? t.updatedAt
        t.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(t) }
    }

    @MainActor
    private static func upsertMembership(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID") else { return }
        let existing = fetchByID(TeamMembership.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 로컬 미푸시 편집 보호(pull 클로버 방지)
        let m = existing ?? TeamMembership(teamID: teamID, userID: "", displayName: "")
        m.id = id
        m.teamID = teamID
        m.userID = r["userID"] as? String ?? m.userID
        m.displayName = r["displayName"] as? String ?? m.displayName
        m.statusRawValue = r["statusRawValue"] as? String ?? m.statusRawValue
        m.joinedAt = r["joinedAt"] as? Date ?? m.joinedAt
        m.updatedAt = r["updatedAt"] as? Date ?? m.updatedAt

        // 컨트롤 플레인 provenance 검증(보안 A1): 역할·권한 상향은 팀 소유자가 쓴 레코드만 신뢰.
        // 서버 스탬프 lastModifiedUserRecordID는 위조 불가 → 참가자의 자기 승격을 인제스트에서 차단.
        // 소유자의 다음 전체 push가 위조된 서버 값을 올바른 값으로 자동 치유(현 스냅샷 push 특성).
        let incomingRole = r["roleRawValue"] as? String ?? m.roleRawValue
        let incomingOverride = r["permissionOverrideRaw"] as? Int
        let ownerID = teamOwnerID(teamID, ctx)
        // 신뢰: 존 소유자 미상 | 존 소유자/자기 기기 작성 | 현재 팀장(위임받은 신규 리더 포함) 작성.
        let trusted = ownerID == nil
            || isControlChangeTrusted(r, byOwnerID: ownerID!)
            || isWriterCurrentLeader(r, teamID: teamID, ctx: ctx)
        if trusted {
            m.roleRawValue = incomingRole
            m.permissionOverrideRaw = incomingOverride
        } else {
            if existing == nil {
                // 비신뢰 작성자의 신규 멤버십은 팀원 기본 권한으로만 수용(신규 합류 정상 경로).
                m.roleRawValue = TeamRole.member.rawValue
                m.permissionOverrideRaw = nil
            }
            // 기존 멤버십이면 현재 역할·권한 유지(상향 무시).
            if incomingRole != m.roleRawValue || incomingOverride != m.permissionOverrideRaw {
                print("[TeamSecurity] ⚠️ rejected role/permission change from non-owner (membership \(id), incoming role=\(incomingRole))")
            }
        }
        m.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(m) }
    }

    @MainActor
    private static func upsertFolder(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID") else { return }
        let existing = fetchByID(TeamFolder.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 충돌 가드(P2b)
        let f = existing ?? TeamFolder(teamID: teamID, name: "")
        f.id = id
        f.teamID = teamID
        f.name = r["name"] as? String ?? f.name
        f.iconName = r["iconName"] as? String ?? f.iconName
        f.colorHex = r["colorHex"] as? String ?? f.colorHex
        f.sortOrder = r["sortOrder"] as? Int ?? f.sortOrder
        f.parentID = (r["parentID"] as? String).flatMap(UUID.init)
        f.createdAt = r["createdAt"] as? Date ?? f.createdAt
        f.updatedAt = r["updatedAt"] as? Date ?? f.updatedAt
        f.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(f) }
    }

    @MainActor
    private static func upsertSong(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID") else { return }
        let existing = fetchByID(TeamSong.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 충돌 가드(P2b)
        let s = existing ?? TeamSong(teamID: teamID, title: "")
        s.id = id
        s.teamID = teamID
        s.title = r["title"] as? String ?? s.title
        s.lastEditedByUserID = r["lastEditedByUserID"] as? String ?? s.lastEditedByUserID
        s.folderID = (r["folderID"] as? String).flatMap(UUID.init)
        s.originPersonalSongID = (r["originPersonalSongID"] as? String).flatMap(UUID.init)
        s.key = r["key"] as? String
        s.tempo = r["tempo"] as? Int
        s.timeSignature = r["timeSignature"] as? String
        s.notes = r["notes"] as? String
        s.youtubeLink = r["youtubeLink"] as? String
        s.sectionsJSON = r["sectionsJSON"] as? String
        s.sectionPinsJSON = r["sectionPinsJSON"] as? String
        s.chordPinsJSON = r["chordPinsJSON"] as? String
        s.annotationCanvasSizesJSON = r["annotationCanvasSizesJSON"] as? String
        s.createdAt = r["createdAt"] as? Date ?? s.createdAt
        s.updatedAt = r["updatedAt"] as? Date ?? s.updatedAt
        s.sheetMusicImages = loadAssetList(r, field: "sheetMusicAssets", legacyPrefix: "sheetMusicImage")
        s.annotationDataPerImage = loadAssetList(r, field: "annotationAssets", legacyPrefix: "annotation")
        s.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(s) }
    }

    @MainActor
    private static func upsertSetlist(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID") else { return }
        let existing = fetchByID(TeamSetlist.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 충돌 가드(P2b)
        let sl = existing ?? TeamSetlist(teamID: teamID, title: "")
        sl.id = id
        sl.teamID = teamID
        sl.title = r["title"] as? String ?? sl.title
        sl.lastEditedByUserID = r["lastEditedByUserID"] as? String ?? sl.lastEditedByUserID
        sl.folderID = (r["folderID"] as? String).flatMap(UUID.init)
        sl.originPersonalSetlistID = (r["originPersonalSetlistID"] as? String).flatMap(UUID.init)
        sl.notes = r["notes"] as? String
        sl.performanceDate = r["performanceDate"] as? Date
        sl.createdAt = r["createdAt"] as? Date ?? sl.createdAt
        sl.updatedAt = r["updatedAt"] as? Date ?? sl.updatedAt
        sl.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(sl) }
    }

    @MainActor
    private static func upsertSetlistItem(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let setlistID = uuid(r, "setlistID") else { return }
        let existing = fetchByID(TeamSetlistItem.self, id: id, ctx)
        if isLocalNewer(existing?.updatedAt, than: r) { return }  // 로컬 미푸시 편집 보호(pull 클로버 방지)
        let it = existing ?? TeamSetlistItem(order: r["order"] as? Int ?? 0, title: "")
        it.id = id
        it.order = r["order"] as? Int ?? it.order
        it.title = r["title"] as? String ?? it.title
        it.key = r["key"] as? String
        it.tempo = r["tempo"] as? Int
        it.timeSignature = r["timeSignature"] as? String
        it.notes = r["notes"] as? String
        it.youtubeLink = r["youtubeLink"] as? String
        it.sectionsJSON = r["sectionsJSON"] as? String
        it.sectionPinsJSON = r["sectionPinsJSON"] as? String
        it.chordPinsJSON = r["chordPinsJSON"] as? String
        it.annotationCanvasSizesJSON = r["annotationCanvasSizesJSON"] as? String
        it.sheetMusicImages = loadAssetList(r, field: "sheetMusicAssets", legacyPrefix: "sheetMusicImage")
        it.annotationDataPerImage = loadAssetList(r, field: "annotationAssets", legacyPrefix: "annotation")
        // 부모 콘티 연결 (이미 동기화돼 있으면)
        if it.setlist == nil, let parent = fetchByID(TeamSetlist.self, id: setlistID, ctx) {
            it.setlist = parent
        }
        it.updatedAt = r["updatedAt"] as? Date ?? it.updatedAt
        it.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(it) }
    }

    @MainActor
    private static func upsertChangeLog(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID"), let targetID = uuid(r, "targetID") else { return }
        if fetchByID(TeamChangeLogEntry.self, id: id, ctx) != nil { return } // 로그는 불변
        let c = TeamChangeLogEntry(
            id: id, teamID: teamID,
            targetType: TeamChangeTarget(rawValue: r["targetTypeRawValue"] as? String ?? "") ?? .song,
            targetID: targetID,
            changeType: TeamChangeType(rawValue: r["changeTypeRawValue"] as? String ?? "") ?? .comment,
            authorUserID: r["authorUserID"] as? String ?? "",
            authorName: r["authorName"] as? String ?? "",
            summaryText: r["summaryText"] as? String ?? "",
            diffJSON: r["diffJSON"] as? String,
            createdAt: r["createdAt"] as? Date ?? Date()
        )
        c.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        ctx.insert(c)
    }

    @MainActor
    private static func upsertEditRequest(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID"), let targetID = uuid(r, "targetID") else { return }
        let existing = fetchByID(TeamEditRequest.self, id: id, ctx)
        let e = existing ?? TeamEditRequest(
            teamID: teamID,
            targetType: TeamChangeTarget(rawValue: r["targetTypeRawValue"] as? String ?? "") ?? .song,
            targetID: targetID,
            requesterUserID: r["requesterUserID"] as? String ?? "",
            requesterName: r["requesterName"] as? String ?? "",
            message: r["message"] as? String ?? "",
            createdAt: r["createdAt"] as? Date ?? Date()   // 원본 생성 시각 보존
        )
        e.id = id
        e.statusRawValue = r["statusRawValue"] as? String ?? e.statusRawValue
        e.proposedDiffJSON = r["proposedDiffJSON"] as? String
        e.reviewedByUserID = r["reviewedByUserID"] as? String
        e.reviewedAt = r["reviewedAt"] as? Date
        e.ckSystemFields = systemFieldsData(r)   // 서버 변경 태그 보존(B)
        if existing == nil { ctx.insert(e) }
    }

    // MARK: - Generic Helpers

    @MainActor
    private static func fetchByID<T: PersistentModel & TeamIdentifiable>(_ type: T.Type, id: UUID, _ ctx: ModelContext) -> T? {
        // id로 단건 조회 (프로토콜 키패스는 #Predicate 불가 → 메모리 필터; upsert 빈도 낮음)
        let all = try? ctx.fetch(FetchDescriptor<T>())
        return all?.first { $0.idValue == id }
    }

    private static func uuid(_ r: CKRecord, _ key: String) -> UUID? {
        (r[key] as? String).flatMap(UUID.init)
    }

    /// 충돌 가드(P2b): 로컬 updatedAt이 서버 updatedAt보다 최신이면 서버 변경 무시(true).
    /// 로컬이 없으면 false(서버 변경 수용).
    private static func isLocalNewer(_ localUpdatedAt: Date?, than record: CKRecord) -> Bool {
        guard let local = localUpdatedAt, let server = record["updatedAt"] as? Date else { return false }
        return local > server
    }

    // MARK: - Control-Plane Provenance (보안 A1)

    /// 컨트롤 플레인(역할·소유권) 변경을 신뢰할 수 있는지 판정.
    /// CloudKit이 서버에서 스탬프하는 `lastModifiedUserRecordID`는 위조 불가 → 실제 작성자가
    /// 팀 소유자일 때만 역할/권한 상향을 신뢰. 참가자가 readWrite로 자기 멤버십을 조작해도
    /// 서버는 그를 작성자로 기록하므로 honest 클라이언트가 인제스트에서 거부(자기 승격 차단).
    ///
    /// 신뢰 케이스:
    /// - `nil`: 작성자 정보 없음(오프라인/구버전) → 거짓 강등 방지 위해 수용
    /// - `ownerID`: 소유자 실제 ID(공유 DB에서 소유자 쓰기는 실 ID로 해석됨)
    /// - `CKCurrentUserDefaultName`("__defaultOwner__"): 내 Private DB의 내 쓰기 sentinel.
    ///   (참가자 자기 기기에서 자기 레코드도 sentinel로 보이나, 이는 자기 기기 로컬 뷰일 뿐
    ///    타 honest 기기에서는 실 ID로 거부되므로 보안에 무해)
    private static func isControlChangeTrusted(_ r: CKRecord, byOwnerID ownerID: String) -> Bool {
        guard !ownerID.isEmpty else { return true }
        let writer = r.lastModifiedUserRecordID?.recordName ?? r.creatorUserRecordID?.recordName
        return writer == nil || writer == ownerID || writer == CKCurrentUserDefaultName
    }

    /// teamID로 로컬 팀 소유자 ID 조회(없거나 빈 값이면 nil = 검증 불가).
    @MainActor
    private static func teamOwnerID(_ teamID: UUID, _ ctx: ModelContext) -> String? {
        let teams = (try? ctx.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        let owner = teams.first { $0.id == teamID }?.ownerUserID
        return (owner?.isEmpty == false) ? owner : nil
    }

    /// 작성자가 **수신 기기의 로컬 현재 팀장**인지(팀장 위임 S6 대응).
    /// 존 소유자(ownerUserID)가 다른 팀원을 `.leader`로 위임하면, 그 신규 팀장의 역할 관리는
    /// ownerUserID와 불일치해 거부되던 문제를 해소. 판정은 **로컬(=이미 검증된) 멤버십 상태** 기준이라
    /// 들어온 레코드가 스스로 leader라 주장해도 부트스트랩 불가 → 자기 승격 차단 유지.
    ///
    /// 건전성: 새 `.leader`는 이미 신뢰된 리더/소유자가 만든 레코드로만 생성되므로 신뢰 집합은
    /// 합법 위임으로만 증가(귀납). writer는 서버 스탬프라 위조 불가.
    @MainActor
    private static func isWriterCurrentLeader(_ r: CKRecord, teamID: UUID, ctx: ModelContext) -> Bool {
        let writer = r.lastModifiedUserRecordID?.recordName ?? r.creatorUserRecordID?.recordName
        // nil/sentinel은 isControlChangeTrusted가 이미 처리 → 여기선 실 작성자만 판정.
        guard let writer, writer != CKCurrentUserDefaultName else { return false }
        let members = (try? ctx.fetch(FetchDescriptor<TeamMembership>())) ?? []
        return members.contains {
            $0.teamID == teamID && $0.userID == writer && $0.role == .leader && $0.status != .removed
        }
    }

    // MARK: - Asset Helpers

    // 이미지/필기는 **CKAsset 배열 필드 하나**에 담는다(`sheetMusicAssets`, `annotationAssets`).
    // CKRecord 는 [CKAsset] 을 네이티브로 지원하므로 장수 제한도, 스키마 필드 증식도 없다.
    // 곡 공유 기록(`CloudKitSharingService`)이 원래 쓰던 방식과 같다.
    //
    // 구방식(번호 필드 `sheetMusicImage_0`, `_1`, …)은 장수만큼 스키마 필드가 늘어나서
    // Production 에 미리 파둔 슬롯 수가 곧 상한이 됐고, 초과분은 조용히 저장 실패했다.
    // 여기서 배열 필드로 넘어가되, **이미 출시된 앱(구방식만 읽음)을 위해 번호 필드도 함께 쓴다.**
    // 구버전 팀원은 앞 \(TeamSyncService.deployedImageSlots)장까지 보이고, 신버전은 전부 본다.
    // 구버전 사용률이 충분히 낮아지면 legacy 쓰기만 제거하면 된다.

    /// 빈 항목(필기 없는 페이지) 표식. CKAsset 배열은 항목을 건너뛰면 인덱스가 밀리므로
    /// 자리를 비워둘 수 없다. PKDrawing 데이터가 1바이트일 수는 없으니 안전한 sentinel.
    private static let emptyAssetSentinel = Data([0x00])

    private static func attachAssetList(_ datas: [Data], field: String, legacyPrefix: String, ext: String, to r: CKRecord) {
        let slots = TeamSyncService.deployedImageSlots

        guard !datas.isEmpty else {
            r[field] = nil
            r["\(legacyPrefix)Count"] = 0 as CKRecordValue
            return
        }

        // 구방식(하위 호환): 배포된 슬롯 수까지만. 초과분을 쓰면 Production 에 없는 필드가 되어
        // 레코드 저장 자체가 거부된다 — 신버전 팀원에게도 안 가게 되므로 반드시 잘라야 한다.
        let legacyCount = min(datas.count, slots)
        for i in 0..<legacyCount where !datas[i].isEmpty {
            r["\(legacyPrefix)_\(i)"] = makeAsset(datas[i], ext: ext)
        }
        r["\(legacyPrefix)Count"] = legacyCount as CKRecordValue

        // 신방식은 **번호 슬롯으로 부족할 때만** 쓴다. 슬롯 안에 들어가면 번호 필드가 이미
        // 완전한 목록이라, 배열까지 쓰면 같은 이미지를 두 번 올려 업로드가 2배가 될 뿐 얻는 게 없다.
        // (실사용 악보는 대부분 슬롯 안에 들어간다 → 사실상 전원이 비용만 지불하게 됨)
        guard datas.count > slots else {
            r[field] = nil   // 예전에 초과분이었다가 줄어든 경우 stale 값 제거(베스트 에포트)
            return
        }
        // 빈 항목은 sentinel 로 자리를 지켜 인덱스 정합을 유지(배열은 건너뛰면 밀린다).
        let assets = datas.compactMap { makeAsset($0.isEmpty ? emptyAssetSentinel : $0, ext: ext) }
        r[field] = assets.count == datas.count ? (assets as CKRecordValue) : nil
    }

    private static func loadAssetList(_ r: CKRecord, field: String, legacyPrefix: String) -> [Data] {
        let legacyCount = r["\(legacyPrefix)Count"] as? Int ?? 0

        // 번호 필드가 **포화**(= 배포된 슬롯 수)일 때만 배열 필드가 더 완전할 수 있다.
        // 포화가 아니면 번호 필드가 완전한 목록이므로, 초과분이었다가 줄어든 레코드에 남아 있을
        // stale 배열을 무시한다 — 지우기(nil 대입)가 전파되지 않아도 잘못 읽지 않는다.
        if legacyCount >= TeamSyncService.deployedImageSlots, let assets = r[field] as? [CKAsset] {
            return assets.map { asset in
                guard let url = asset.fileURL, let data = try? Data(contentsOf: url) else { return Data() }
                return data == emptyAssetSentinel ? Data() : data
            }
        }

        guard legacyCount > 0 else { return [] }
        return (0..<legacyCount).map { i in
            guard let asset = r["\(legacyPrefix)_\(i)"] as? CKAsset,
                  let url = asset.fileURL,
                  let data = try? Data(contentsOf: url) else { return Data() }  // 인덱스 정합 유지
            return data
        }
    }

    private static func makeAsset(_ data: Data, ext: String) -> CKAsset? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).\(ext)")
        do {
            try data.write(to: url)
            return CKAsset(fileURL: url)
        } catch {
            return nil
        }
    }

    // MARK: - Conflict Merge & System Fields Write-Back (무손실 B)

    /// push 성공 시 저장된 CKRecord의 최신 변경 태그를 로컬 모델에 반영(다음 push가 최신 태그로 나가도록).
    @MainActor
    static func applySystemFields(from record: CKRecord, into ctx: ModelContext) {
        guard let type = TeamRecordType(rawValue: record.recordType), let id = uuid(record, "id") else { return }
        let data = systemFieldsData(record)
        func set<T: PersistentModel & TeamIdentifiable & TeamSystemFieldsCarrying>(_ t: T.Type) {
            if let all = try? ctx.fetch(FetchDescriptor<T>()), let m = all.first(where: { $0.idValue == id }) {
                m.ckSystemFields = data
            }
        }
        switch type {
        case .team:        set(WorshipTeam.self)
        case .membership:  set(TeamMembership.self)
        case .folder:      set(TeamFolder.self)
        case .song:        set(TeamSong.self)
        case .setlist:     set(TeamSetlist.self)
        case .setlistItem: set(TeamSetlistItem.self)
        case .changeLog:   set(TeamChangeLogEntry.self)
        case .editRequest: set(TeamEditRequest.self)
        }
    }

    /// 3-way 필드 병합(무손실). 서버 레코드(최신 태그)를 기준으로 클라이언트가 실제로 바꾼 필드만 덮어씀:
    /// - client == ancestor: 우리가 안 바꾼 필드 → 서버 값 유지
    /// - server == ancestor: 서버가 안 바꾼 필드 → 클라이언트 값 채택
    /// - 둘 다 변경(진짜 충돌): updatedAt 최신 우선(동률·판정불가는 서버)
    /// ancestor가 없으면(CloudKit 미제공) 레코드 단위 updatedAt 최신 우선으로 폴백.
    /// 반환 레코드는 서버 태그를 보유 → 그대로 재저장(.ifServerRecordUnchanged)에 사용.
    static func mergedRecord(client: CKRecord, server: CKRecord, ancestor: CKRecord?) -> CKRecord {
        let merged = server   // CKRecord는 클래스 — 서버 태그 유지한 채 필드만 수정
        let clientNewer = recordUpdatedAt(client) > recordUpdatedAt(server)
        let keys = Set(client.allKeys()).union(server.allKeys())
        for key in keys where key != "updatedAt" {
            let c = client[key], s = server[key], a = ancestor?[key]
            // 필드 부재는 nil과 동일 취급 — ckEqual(nil,nil)==true 로 3-way가 올바르게 동작.
            if ancestor != nil {
                if ckEqual(c, a) {
                    continue                 // 우리가 안 바꿈 → 서버 값 유지(merged=server)
                } else if ckEqual(s, a) {
                    merged[key] = c          // 서버가 안 바꿈 → 클라이언트 값 채택
                } else if clientNewer {
                    merged[key] = c          // 진짜 충돌 → 최신 우선(아니면 서버 유지)
                }
            } else if clientNewer {
                merged[key] = c              // ancestor 미제공 → 레코드 단위 최신 우선
            }
        }
        merged["updatedAt"] = (clientNewer ? client["updatedAt"] : server["updatedAt"])
        return merged
    }

    private static func recordUpdatedAt(_ r: CKRecord) -> Date {
        (r["updatedAt"] as? Date) ?? r.modificationDate ?? .distantPast
    }

    /// CKRecordValue 동등 비교(String/Int/Date/CKAsset 등 NSObject 기반). 에셋은 인스턴스가 달라
    /// 항상 "변경"으로 간주되어 최신 우선 폴백을 타지만, 에셋은 전체 교체 성격이라 무해.
    private static func ckEqual(_ a: CKRecordValue?, _ b: CKRecordValue?) -> Bool {
        switch (a, b) {
        case (nil, nil): return true
        case (nil, _), (_, nil): return false
        default:
            if let ao = a as? NSObject, let bo = b as? NSObject { return ao.isEqual(bo) }
            return false
        }
    }
}

// MARK: - ID Access (제네릭 upsert 조회용)

protocol TeamIdentifiable { var idValue: UUID { get } }
extension WorshipTeam: TeamIdentifiable { var idValue: UUID { id } }
extension TeamMembership: TeamIdentifiable { var idValue: UUID { id } }
extension TeamFolder: TeamIdentifiable { var idValue: UUID { id } }
extension TeamSong: TeamIdentifiable { var idValue: UUID { id } }
extension TeamSetlist: TeamIdentifiable { var idValue: UUID { id } }
extension TeamSetlistItem: TeamIdentifiable { var idValue: UUID { id } }
extension TeamChangeLogEntry: TeamIdentifiable { var idValue: UUID { id } }
extension TeamEditRequest: TeamIdentifiable { var idValue: UUID { id } }

// MARK: - System Fields 반영용 (무손실 B — push write-back)

protocol TeamSystemFieldsCarrying: AnyObject { var ckSystemFields: Data? { get set } }
extension WorshipTeam: TeamSystemFieldsCarrying {}
extension TeamMembership: TeamSystemFieldsCarrying {}
extension TeamFolder: TeamSystemFieldsCarrying {}
extension TeamSong: TeamSystemFieldsCarrying {}
extension TeamSetlist: TeamSystemFieldsCarrying {}
extension TeamSetlistItem: TeamSystemFieldsCarrying {}
extension TeamChangeLogEntry: TeamSystemFieldsCarrying {}
extension TeamEditRequest: TeamSystemFieldsCarrying {}
