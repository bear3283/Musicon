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

    // MARK: - Import Team → Personal (팀 자료 → 개인 라이브러리 격리 복제)

    /// 팀 곡 → 개인 곡(저장소 A)으로 값 복사 복제. 팀 곡과 독립.
    /// `context.save()`는 호출자 책임(일괄 가져오기 시 마지막에 한 번만 저장하기 위함).
    @discardableResult
    static func importSongToPersonal(_ song: TeamSong, into context: ModelContext) -> Song {
        let newSong = Song(
            title: song.title,
            tempo: song.tempo,
            key: song.key,
            timeSignature: song.timeSignature,
            youtubeLink: song.youtubeLink,
            sheetMusicImages: song.sheetMusicImages
        )
        newSong.notes = song.notes
        newSong.sectionPinsJSON = song.sectionPinsJSON
        newSong.chordPinsJSON = song.chordPinsJSON
        newSong.annotationDataPerImage = song.annotationDataPerImage
        newSong.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
        newSong.sections = decodeSections(song.sectionsJSON).map { sv in
            SongSection(
                type: SectionType(rawValue: sv.typeRawValue) ?? .verse,
                order: sv.order,
                customLabel: sv.customLabel,
                customName: sv.customName
            )
        }
        context.insert(newSong)
        return newSong
    }

    /// 팀 콘티 → 개인 콘티(저장소 A)으로 값 복사 복제(곡 포함). 팀 콘티와 독립.
    /// `context.save()`는 호출자 책임.
    @discardableResult
    static func importSetlistToPersonal(_ setlist: TeamSetlist, into context: ModelContext) -> Setlist {
        let newSetlist = Setlist(
            title: setlist.title,
            performanceDate: setlist.performanceDate,
            notes: setlist.notes
        )
        let items = (setlist.items ?? []).sorted { $0.order < $1.order }.map { ti -> SetlistItem in
            let item = SetlistItem(
                order: ti.order,
                title: ti.title,
                key: ti.key,
                tempo: ti.tempo,
                timeSignature: ti.timeSignature,
                notes: ti.notes,
                youtubeLink: ti.youtubeLink,
                sheetMusicImages: ti.sheetMusicImages,
                sections: decodeSections(ti.sectionsJSON).map { sv in
                    SetlistItemSection(
                        type: SectionType(rawValue: sv.typeRawValue) ?? .verse,
                        order: sv.order,
                        customLabel: sv.customLabel,
                        customName: sv.customName
                    )
                }
            )
            item.sectionPinsJSON = ti.sectionPinsJSON
            item.chordPinsJSON = ti.chordPinsJSON
            item.annotationDataPerImage = ti.annotationDataPerImage
            item.annotationCanvasSizesJSON = ti.annotationCanvasSizesJSON
            return item
        }
        newSetlist.items = items
        context.insert(newSetlist)
        return newSetlist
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

    /// 콘티 안의 곡(SetlistItem)을 팀 자료실로 복제 추가. 값 복사만 수행 → 원본 무영향.
    ///
    /// 콘티 곡은 원곡의 복제본이라 콘티에서 다듬은 버전이 개인 라이브러리에는 없다.
    /// SetlistItemToSongService.saveAsNewSong을 거치면 개인 저장소에 원치 않는 곡이
    /// 생기고 제목에 "수정본" 접미사가 붙으므로, 여기서 TeamSong으로 직접 매핑한다.
    /// 제목은 콘티에서 쓰던 이름 그대로 — 팀원에게는 그 이름이 맞다.
    @discardableResult
    func addSong(fromSetlistItem item: SetlistItem, toTeam teamID: UUID, folderID: UUID? = nil) -> TeamSong {
        let teamSong = TeamSong(
            teamID: teamID,
            folderID: folderID,
            // 콘티 곡이 원곡과 연결돼 있으면 출처를 보존, 아니면 nil
            originPersonalSongID: item.originalSong?.id,
            title: item.title,
            key: item.key,
            tempo: item.tempo,
            timeSignature: item.timeSignature,
            notes: item.notes,
            youtubeLink: item.youtubeLink,
            sheetMusicImages: item.sheetMusicImages,
            sectionsJSON: Self.sectionsJSON(from: item.sections),
            lastEditedByUserID: TeamCurrentUser.id
        )
        teamSong.sectionPinsJSON = item.sectionPinsJSON
        teamSong.chordPinsJSON = item.chordPinsJSON
        teamSong.annotationDataPerImage = item.annotationDataPerImage
        teamSong.annotationCanvasSizesJSON = item.annotationCanvasSizesJSON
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
