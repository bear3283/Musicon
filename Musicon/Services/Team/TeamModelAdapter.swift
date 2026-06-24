//
//  TeamModelAdapter.swift
//  Musicon
//
//  팀 모델 → 개인 모델(Song/SetlistItem) 변환 어댑터 (P3c).
//  목적: 기존 SongDetailView·SetlistItemDetailView를 그대로 재사용해 팀 곡/콘티를
//  개인 곡/콘티와 100% 동일한 UI(악보·핀·필기·곡구조)로 표시하기 위함.
//
//  변환본은 격리된 in-memory 컨테이너에 보관 → 개인 데이터(저장소 A)·팀 데이터(저장소 B)
//  어느 쪽도 오염시키지 않음. 화면은 읽기 전용으로 띄움(편집은 팀 권한 흐름 별도).
//

import Foundation
import SwiftData

@MainActor
enum TeamModelAdapter {

    /// 변환된 Song/SetlistItem 전용 격리 컨테이너(in-memory). 개인/팀 저장소와 분리.
    static let previewContainer: ModelContainer = {
        let schema = Schema([
            Song.self, SongSection.self,
            Setlist.self, SetlistItem.self, SetlistItemSection.self,
            CustomSectionType.self, SectionDefault.self,
            SectionTemplate.self, TemplateSectionItem.self,
            ShareMetadata.self, Tag.self, Folder.self, SavedChord.self
        ])
        let config = ModelConfiguration("TeamPreview", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        // 실패해도 앱에 영향 없도록 — 실패 시 fatalError 대신 빈 컨테이너 재시도
        return (try? ModelContainer(for: schema, configurations: [config]))
            ?? (try! ModelContainer(for: schema, configurations: [
                ModelConfiguration("TeamPreviewFallback", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            ]))
    }()

    private static var context: ModelContext { previewContainer.mainContext }

    // MARK: - TeamSong → Song

    /// 팀 곡을 표시용 임시 Song으로 변환(같은 id 재사용, 기존 변환본 갱신).
    static func previewSong(from t: TeamSong) -> Song {
        // 기존 변환본 정리(메모리 누적 방지)
        let tid = t.id
        if let existing = try? context.fetch(FetchDescriptor<Song>(predicate: #Predicate { $0.id == tid })) {
            existing.forEach { context.delete($0) }
        }

        let song = Song(
            id: t.id,
            title: t.title,
            createdAt: t.createdAt,
            updatedAt: t.updatedAt,
            tempo: t.tempo,
            key: t.key,
            timeSignature: t.timeSignature,
            youtubeLink: t.youtubeLink,
            sheetMusicImages: t.sheetMusicImages
        )
        song.notes = t.notes
        song.sectionPinsJSON = t.sectionPinsJSON
        song.chordPinsJSON = t.chordPinsJSON
        song.annotationDataPerImage = t.annotationDataPerImage
        song.annotationCanvasSizesJSON = t.annotationCanvasSizesJSON
        song.sections = decodeSongSections(t.sectionsJSON)
        context.insert(song)
        return song
    }

    // MARK: - TeamSetlistItem → Song

    /// 팀 콘티 곡을 표시용 임시 Song으로 변환 → 곡 상세(SongDetailView)로 동일하게 표시.
    /// (콘티 곡도 정보·악보·곡구조 구조가 같아 곡 상세 UI로 통일)
    static func previewSong(fromSetlistItem t: TeamSetlistItem) -> Song {
        let tid = t.id
        if let existing = try? context.fetch(FetchDescriptor<Song>(predicate: #Predicate { $0.id == tid })) {
            existing.forEach { context.delete($0) }
        }

        let song = Song(
            id: t.id,
            title: t.title,
            tempo: t.tempo,
            key: t.key,
            timeSignature: t.timeSignature,
            youtubeLink: t.youtubeLink,
            sheetMusicImages: t.sheetMusicImages
        )
        song.notes = t.notes
        song.sectionPinsJSON = t.sectionPinsJSON
        song.chordPinsJSON = t.chordPinsJSON
        song.annotationDataPerImage = t.annotationDataPerImage
        song.annotationCanvasSizesJSON = t.annotationCanvasSizesJSON
        song.sections = decodeSongSections(t.sectionsJSON)
        context.insert(song)
        return song
    }

    // MARK: - TeamSetlist → Setlist (콘티 전체)

    /// 팀 콘티를 표시용 임시 Setlist로 변환(곡 포함) → 콘티 상세(SetlistDetailView)로 동일 표시.
    static func previewSetlist(from t: TeamSetlist) -> Setlist {
        let tid = t.id
        if let existing = try? context.fetch(FetchDescriptor<Setlist>(predicate: #Predicate { $0.id == tid })) {
            existing.forEach { context.delete($0) }
        }

        let setlist = Setlist(
            id: t.id,
            title: t.title,
            performanceDate: t.performanceDate,
            notes: t.notes
        )
        let items = (t.items ?? []).sorted { $0.order < $1.order }.map { ti -> SetlistItem in
            let item = SetlistItem(
                id: ti.id,
                order: ti.order,
                title: ti.title,
                key: ti.key,
                tempo: ti.tempo,
                timeSignature: ti.timeSignature,
                notes: ti.notes,
                youtubeLink: ti.youtubeLink,
                sheetMusicImages: ti.sheetMusicImages,
                sections: decodeItemSections(ti.sectionsJSON)
            )
            item.sectionPinsJSON = ti.sectionPinsJSON
            item.chordPinsJSON = ti.chordPinsJSON
            item.annotationDataPerImage = ti.annotationDataPerImage
            item.annotationCanvasSizesJSON = ti.annotationCanvasSizesJSON
            return item
        }
        setlist.items = items
        context.insert(setlist)
        return setlist
    }

    // MARK: - Section JSON 역직렬화

    private static func decodeSongSections(_ json: String?) -> [SongSection] {
        TeamContentService.decodeSections(json).map {
            SongSection(
                type: SectionType(rawValue: $0.typeRawValue) ?? .verse,
                order: $0.order,
                customLabel: $0.customLabel,
                customName: $0.customName
            )
        }
    }

    private static func decodeItemSections(_ json: String?) -> [SetlistItemSection] {
        TeamContentService.decodeSections(json).map {
            SetlistItemSection(
                type: SectionType(rawValue: $0.typeRawValue) ?? .verse,
                order: $0.order,
                customLabel: $0.customLabel,
                customName: $0.customName
            )
        }
    }
}
