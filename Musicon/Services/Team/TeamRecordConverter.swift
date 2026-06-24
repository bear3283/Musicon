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

    // MARK: - Upload: Model → CKRecord

    static func record(from team: WorshipTeam, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = CKRecord(recordType: TeamRecordType.team.rawValue, recordID: recordID(team.id, in: zoneID))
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
        let r = CKRecord(recordType: TeamRecordType.membership.rawValue, recordID: recordID(m.id, in: zoneID))
        r["id"] = m.id.uuidString as CKRecordValue
        r["teamID"] = m.teamID.uuidString as CKRecordValue
        r["userID"] = m.userID as CKRecordValue
        r["displayName"] = m.displayName as CKRecordValue
        r["roleRawValue"] = m.roleRawValue as CKRecordValue
        r["statusRawValue"] = m.statusRawValue as CKRecordValue
        r["permissionOverrideRaw"] = m.permissionOverrideRaw as? CKRecordValue
        r["joinedAt"] = m.joinedAt as CKRecordValue
        return r
    }

    static func record(from f: TeamFolder, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = CKRecord(recordType: TeamRecordType.folder.rawValue, recordID: recordID(f.id, in: zoneID))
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
        let r = CKRecord(recordType: TeamRecordType.song.rawValue, recordID: recordID(s.id, in: zoneID))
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
        attachAssets(s.sheetMusicImages, prefix: "sheetMusicImage", ext: "jpg", to: r)
        attachAssets(s.annotationDataPerImage, prefix: "annotation", ext: "dat", to: r, skipEmpty: true)
        return r
    }

    static func record(from sl: TeamSetlist, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = CKRecord(recordType: TeamRecordType.setlist.rawValue, recordID: recordID(sl.id, in: zoneID))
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
        let r = CKRecord(recordType: TeamRecordType.setlistItem.rawValue, recordID: recordID(it.id, in: zoneID))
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
        attachAssets(it.sheetMusicImages, prefix: "sheetMusicImage", ext: "jpg", to: r)
        attachAssets(it.annotationDataPerImage, prefix: "annotation", ext: "dat", to: r, skipEmpty: true)
        return r
    }

    static func record(from c: TeamChangeLogEntry, in zoneID: CKRecordZone.ID) -> CKRecord {
        let r = CKRecord(recordType: TeamRecordType.changeLog.rawValue, recordID: recordID(c.id, in: zoneID))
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
        let r = CKRecord(recordType: TeamRecordType.editRequest.rawValue, recordID: recordID(e.id, in: zoneID))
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
        t.ownerUserID = r["ownerUserID"] as? String ?? t.ownerUserID
        t.iconName = r["iconName"] as? String ?? t.iconName
        t.colorHex = r["colorHex"] as? String ?? t.colorHex
        t.inviteCode = r["inviteCode"] as? String ?? t.inviteCode
        t.createdAt = r["createdAt"] as? Date ?? t.createdAt
        t.updatedAt = r["updatedAt"] as? Date ?? t.updatedAt
        if existing == nil { ctx.insert(t) }
    }

    @MainActor
    private static func upsertMembership(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let teamID = uuid(r, "teamID") else { return }
        let existing = fetchByID(TeamMembership.self, id: id, ctx)
        let m = existing ?? TeamMembership(teamID: teamID, userID: "", displayName: "")
        m.id = id
        m.teamID = teamID
        m.userID = r["userID"] as? String ?? m.userID
        m.displayName = r["displayName"] as? String ?? m.displayName
        m.roleRawValue = r["roleRawValue"] as? String ?? m.roleRawValue
        m.statusRawValue = r["statusRawValue"] as? String ?? m.statusRawValue
        m.permissionOverrideRaw = r["permissionOverrideRaw"] as? Int
        m.joinedAt = r["joinedAt"] as? Date ?? m.joinedAt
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
        s.sheetMusicImages = loadAssets(r, prefix: "sheetMusicImage")
        s.annotationDataPerImage = loadAssets(r, prefix: "annotation")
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
        if existing == nil { ctx.insert(sl) }
    }

    @MainActor
    private static func upsertSetlistItem(_ r: CKRecord, _ ctx: ModelContext) {
        guard let id = uuid(r, "id"), let setlistID = uuid(r, "setlistID") else { return }
        let existing = fetchByID(TeamSetlistItem.self, id: id, ctx)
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
        it.sheetMusicImages = loadAssets(r, prefix: "sheetMusicImage")
        it.annotationDataPerImage = loadAssets(r, prefix: "annotation")
        // 부모 콘티 연결 (이미 동기화돼 있으면)
        if it.setlist == nil, let parent = fetchByID(TeamSetlist.self, id: setlistID, ctx) {
            it.setlist = parent
        }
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

    // MARK: - Asset Helpers

    private static func attachAssets(_ datas: [Data], prefix: String, ext: String, to r: CKRecord, skipEmpty: Bool = false) {
        var count = 0
        for (i, data) in datas.enumerated() {
            if skipEmpty && data.isEmpty { continue }
            guard let asset = makeAsset(data, ext: ext) else { continue }
            r["\(prefix)_\(i)"] = asset
            count = i + 1
        }
        r["\(prefix)Count"] = count as CKRecordValue
    }

    private static func loadAssets(_ r: CKRecord, prefix: String) -> [Data] {
        let count = r["\(prefix)Count"] as? Int ?? 0
        guard count > 0 else { return [] }
        var result: [Data] = []
        for i in 0..<count {
            if let asset = r["\(prefix)_\(i)"] as? CKAsset,
               let url = asset.fileURL,
               let data = try? Data(contentsOf: url) {
                result.append(data)
            } else {
                result.append(Data())  // 인덱스 정합 유지
            }
        }
        return result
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
