//
//  SetlistItemToSongService.swift
//  Musicon
//
//  콘티에서 수정한 곡(SetlistItem)을 개인 라이브러리의 새 곡(Song)으로 값 복사 저장.
//  콘티 곡은 원곡의 복제본이라 콘티에서 구조를 바꿔도 원곡엔 반영되지 않는다. 이 서비스는
//  "콘티에서 다듬은 버전이 마음에 들 때, 그것을 독립된 새 곡으로 승격"하는 역방향 경로.
//
//  ⚠️ originalSong 링크는 연결하지 않는다 — 원곡·콘티와 완전히 독립된 새 곡(콘티 격리 원칙과 일관).
//

import Foundation
import SwiftData

@MainActor
enum SetlistItemToSongService {

    /// SetlistItem → 개인 저장소의 새 Song. 값 복사(구조·핀·필기·악보 포함) 후 insert + save.
    /// - Returns: 저장된 새 Song.
    @discardableResult
    static func saveAsNewSong(_ item: SetlistItem, into context: ModelContext) -> Song {
        // 구조: SetlistItemSection → SongSection (order 정렬 유지)
        let sections = (item.sections ?? [])
            .sorted { $0.order < $1.order }
            .map { s in
                SongSection(
                    type: s.type ?? .verse,
                    order: s.order,
                    customLabel: s.customLabel,
                    customName: s.customName
                )
            }

        // 콘티에서 수정된 버전이므로 원제목 + "수정본"(다국어)로 저장 → 원곡과 구분.
        let newTitle = LocalizedString.setlistSaveAsSongTitleFormat.localized(item.title)

        let song = Song(
            title: newTitle,
            tempo: item.tempo,
            key: item.key,
            timeSignature: item.timeSignature,
            youtubeLink: item.youtubeLink,
            sheetMusicImages: item.sheetMusicImages,
            sections: sections
        )
        // Song.init에 없는 필드는 후설정 — 콘티에서 편집한 메모·핀·필기를 그대로 승계.
        song.notes = item.notes
        song.sectionPinsJSON = item.sectionPinsJSON
        song.chordPinsJSON = item.chordPinsJSON
        song.annotationDataPerImage = item.annotationDataPerImage
        song.annotationCanvasSizesJSON = item.annotationCanvasSizesJSON

        context.insert(song)
        try? context.save()
        return song
    }
}
