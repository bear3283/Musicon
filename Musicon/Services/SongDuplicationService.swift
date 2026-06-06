//
//  SongDuplicationService.swift
//  Musicon
//
//  곡(Song) 깊은 복제. 콘티 복제(SetlistDetailViewModel.duplicateSetlist)와 동일한 패턴.
//  - sections 는 새 SongSection 인스턴스로 깊은 복사 (cascade 관계라 공유 불가)
//  - 악보 이미지/핀/필기는 옵션으로 포함 여부 선택
//  - 태그·폴더는 참조 관계라 동일 항목을 그대로 연결 (사용자 편의)
//  - setlistItems(콘티 참조)는 복사하지 않음 — 새 곡은 독립 곡
//

import Foundation
import SwiftData

enum SongDuplicationService {

    /// 곡을 복제해 modelContext 에 삽입하고 저장한다.
    /// - Returns: 복제된 곡의 제목 (성공 메시지 표시용). 실패 시 nil.
    @discardableResult
    static func duplicate(
        _ song: Song,
        includePins: Bool,
        includeAnnotations: Bool,
        modelContext: ModelContext
    ) -> String? {
        let newTitle = "\(song.title)\(LocalizedString.songDuplicateSuffix.localized)"

        let newSong = Song(
            title: newTitle,
            tempo: song.tempo,
            key: song.key,
            timeSignature: song.timeSignature,
            youtubeLink: song.youtubeLink,
            sheetMusicImages: song.sheetMusicImages
        )
        newSong.notes = song.notes

        // 섹션 깊은 복사
        var newSections: [SongSection] = []
        for section in (song.sections ?? []).sorted(by: { $0.order < $1.order }) {
            let newSection = SongSection(
                type: section.type ?? .verse,
                order: section.order,
                customLabel: section.customLabel,
                customName: section.customName
            )
            newSection.song = newSong
            newSections.append(newSection)
            modelContext.insert(newSection)
        }
        newSong.sections = newSections

        // 핀 (섹션 핀 + 코드 핀)
        if includePins {
            newSong.sectionPinsJSON = song.sectionPinsJSON
            newSong.chordPinsJSON = song.chordPinsJSON
        }

        // 필기 (PencilKit) — 이미지 인덱스와 1:1 매핑이므로 함께 포함
        if includeAnnotations {
            newSong.annotationDataPerImage = song.annotationDataPerImage
            newSong.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
        }

        // 태그·폴더는 동일 항목 연결 (참조 관계)
        newSong.tags = song.tags
        newSong.folder = song.folder

        modelContext.insert(newSong)

        do {
            try modelContext.save()
            return newTitle
        } catch {
            // 복제 실패 — 조용히 처리
            return nil
        }
    }
}
