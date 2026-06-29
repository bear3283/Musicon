//
//  TeamContentService.swift
//  Musicon
//
//  찬양팀 콘텐츠 관리 (P3) — 개인 곡/콘티를 팀으로 격리 복제 추가(R3,R4) + 팀 폴더(R5) +
//  팀 곡/콘티/폴더 CRUD. 복제는 값 복사만 수행하므로 이후 팀 내 수정은 원본에 무영향(R4).
//  곡 구조는 sectionsJSON(type/order/customLabel/customName)으로 직렬화 — 기존 공유 패턴과 일관.
//
//  ⚠️ 저장소 B(TeamDataStore) 컨텍스트에서 동작. 개인 데이터는 읽기만, 절대 수정하지 않음.
//

import Foundation
import SwiftData

@MainActor
struct TeamContentService {
    let context: ModelContext   // 저장소 B 컨텍스트

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Section JSON (격리 복제 핵심)

    /// 개인 Song.sections → JSON 문자열.
    static func sectionsJSON(from sections: [SongSection]?) -> String? {
        guard let sections, !sections.isEmpty else { return nil }
        let arr = sections.sorted { $0.order < $1.order }.map { s -> [String: Any] in
            [
                "type": s.type?.rawValue ?? "verse",
                "order": s.order,
                "customLabel": s.customLabel as Any,
                "customName": s.customName as Any
            ]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: arr),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return json
    }

    /// 개인 SetlistItem.sections → JSON 문자열.
    static func sectionsJSON(from sections: [SetlistItemSection]?) -> String? {
        guard let sections, !sections.isEmpty else { return nil }
        let arr = sections.sorted { $0.order < $1.order }.map { s -> [String: Any] in
            [
                "type": s.type?.rawValue ?? "verse",
                "order": s.order,
                "customLabel": s.customLabel as Any,
                "customName": s.customName as Any
            ]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: arr),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return json
    }

    /// sectionsJSON → 표시용 구조 배열 [(displayLabel, typeRawValue)]. UI 렌더링용.
    static func decodeSections(_ json: String?) -> [TeamSectionView] {
        guard let json, let data = json.data(using: .utf8),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map { dict in
            let type = dict["type"] as? String ?? "verse"
            let order = dict["order"] as? Int ?? 0
            let customLabel = dict["customLabel"] as? String
            let customName = dict["customName"] as? String
            return TeamSectionView(typeRawValue: type, order: order, customLabel: customLabel, customName: customName)
        }.sorted { $0.order < $1.order }
    }

    // MARK: - Add Personal → Team (R3, R4 격리 복제)

    /// 개인 곡을 팀으로 복제 추가. 값 복사만 수행 → 원본 무영향.
    @discardableResult
    func addSong(_ song: Song, toTeam teamID: UUID, folderID: UUID? = nil) -> TeamSong {
        let teamSong = TeamSong(
            teamID: teamID,
            folderID: folderID,
            originPersonalSongID: song.id,
            title: song.title,
            key: song.key,
            tempo: song.tempo,
            timeSignature: song.timeSignature,
            notes: song.notes,
            youtubeLink: song.youtubeLink,
            sheetMusicImages: song.sheetMusicImages,
            sectionsJSON: Self.sectionsJSON(from: song.sections),
            lastEditedByUserID: TeamCurrentUser.id
        )
        teamSong.sectionPinsJSON = song.sectionPinsJSON
        teamSong.chordPinsJSON = song.chordPinsJSON
        teamSong.annotationDataPerImage = song.annotationDataPerImage
        teamSong.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
        context.insert(teamSong)
        return teamSong
    }

    /// 개인 콘티를 팀으로 복제 추가(항목 포함). 값 복사만 수행 → 원본 무영향.
    @discardableResult
    func addSetlist(_ setlist: Setlist, toTeam teamID: UUID, folderID: UUID? = nil) -> TeamSetlist {
        let teamSetlist = TeamSetlist(
            teamID: teamID,
            folderID: folderID,
            originPersonalSetlistID: setlist.id,
            title: setlist.title,
            performanceDate: setlist.performanceDate,
            notes: setlist.notes,
            lastEditedByUserID: TeamCurrentUser.id
        )
        let items = (setlist.items ?? []).sorted { $0.order < $1.order }
        var teamItems: [TeamSetlistItem] = []
        for item in items {
            let ti = TeamSetlistItem(
                order: item.order,
                title: item.title,
                key: item.key,
                tempo: item.tempo,
                timeSignature: item.timeSignature,
                notes: item.notes,
                youtubeLink: item.youtubeLink,
                sheetMusicImages: item.sheetMusicImages,
                sectionsJSON: Self.sectionsJSON(from: item.sections)
            )
            ti.sectionPinsJSON = item.sectionPinsJSON
            ti.chordPinsJSON = item.chordPinsJSON
            ti.annotationDataPerImage = item.annotationDataPerImage
            ti.annotationCanvasSizesJSON = item.annotationCanvasSizesJSON
            ti.setlist = teamSetlist
            teamItems.append(ti)
        }
        teamSetlist.items = teamItems
        context.insert(teamSetlist)
        return teamSetlist
    }

    // MARK: - Team Folder (R5)

    @discardableResult
    func createFolder(name: String, teamID: UUID, iconName: String = "folder.fill", colorHex: String = "#D9A521", parentID: UUID? = nil) throws -> TeamFolder {
        let folder = TeamFolder(teamID: teamID, name: name, iconName: iconName, colorHex: colorHex, parentID: parentID)
        try folder.validate()
        context.insert(folder)
        return folder
    }

    func folders(teamID: UUID, parentID: UUID?) -> [TeamFolder] {
        let all = (try? context.fetch(FetchDescriptor<TeamFolder>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]))) ?? []
        return all.filter { $0.teamID == teamID && $0.parentID == parentID }
    }

    func songs(teamID: UUID, folderID: UUID?) -> [TeamSong] {
        let all = (try? context.fetch(FetchDescriptor<TeamSong>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))) ?? []
        return all.filter { $0.teamID == teamID && $0.folderID == folderID }
    }

    func setlists(teamID: UUID, folderID: UUID?) -> [TeamSetlist] {
        let all = (try? context.fetch(FetchDescriptor<TeamSetlist>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))) ?? []
        return all.filter { $0.teamID == teamID && $0.folderID == folderID }
    }

    // MARK: - Delete

    func deleteSong(_ song: TeamSong) {
        context.delete(song)
    }

    func deleteSetlist(_ setlist: TeamSetlist) {
        context.delete(setlist)  // items는 cascade
    }

    func deleteFolder(_ folder: TeamFolder) {
        // 폴더 내 곡/콘티는 루트로 이동(삭제하지 않음)
        let teamID = folder.teamID
        for s in songs(teamID: teamID, folderID: folder.id) { s.folderID = nil }
        for sl in setlists(teamID: teamID, folderID: folder.id) { sl.folderID = nil }
        for child in folders(teamID: teamID, parentID: folder.id) { child.parentID = nil }
        context.delete(folder)
    }

    func save() throws {
        try context.save()
    }
}

// MARK: - Section View Model (UI 표시용)

struct TeamSectionView: Identifiable {
    let id = UUID()
    let typeRawValue: String
    let order: Int
    let customLabel: String?
    let customName: String?

    /// 표시 라벨 — SongSection.displayLabel 로직 미러.
    var displayLabel: String {
        if let customName, !customName.isEmpty {
            if let customLabel, !customLabel.isEmpty { return "\(customName)\(customLabel)" }
            return customName
        }
        if let customLabel, !customLabel.isEmpty { return "\(typeRawValue)\(customLabel)" }
        return typeRawValue
    }
}
