//
//  SetlistItem.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import Foundation
import SwiftData

@Model
final class SetlistItem: Identifiable {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()
    var order: Int = 0

    // CloudKit 호환: 관계는 옵셔널
    @Relationship(inverse: \Setlist.items)
    var setlist: Setlist?

    // 원곡 참조 (옵셔널 - 원곡이 삭제되어도 콘티 아이템은 유지)
    @Relationship(inverse: \Song.setlistItems)
    var originalSong: Song?

    // 복제된 곡 데이터 (콘티별로 독립적으로 수정 가능)
    // CloudKit 호환: 기본값 추가
    var title: String = ""
    var key: String?
    var tempo: Int?
    var timeSignature: String?
    var notes: String?
    var youtubeLink: String?

    // ⚠️ CRITICAL WARNING: DO NOT REMOVE @Attribute(.externalStorage) ⚠️
    // 복제된 악보 이미지 - CloudKit 호환: 빈 배열 기본값
    // Removing @Attribute(.externalStorage) will cause COMPLETE DATA LOSS for ALL users!
    // It changes storage location (external → inline), breaking SwiftData migration.
    // This caused v1.4 data wipe incident. See: claudedocs/DATABASE_MIGRATION_GUIDE.md
    @Attribute(.externalStorage)
    var sheetMusicImages: [Data] = []

    // 복제된 곡 구조 - CloudKit 호환: 관계는 옵셔널 배열로
    @Relationship(deleteRule: .cascade)
    var sections: [SetlistItemSection]?

    // 악보 이미지 위 섹션 핀 위치 (JSON 직렬화)
    var sectionPinsJSON: String? = nil

    // MARK: - Chord Pins (Phase 6)
    // 악보 이미지 위 코드 진행 핀 (JSON 직렬화)
    var chordPinsJSON: String? = nil

    // MARK: - Sheet Music Annotations (Phase 5 - PencilKit)
    // ⚠️ CRITICAL WARNING: DO NOT REMOVE @Attribute(.externalStorage) ⚠️
    // 악보 필기 데이터 — PKDrawing.dataRepresentation() 이진 데이터
    // sheetMusicImages 배열과 1:1 인덱스 매핑 (index N = imageIndex N의 필기)
    // Removing @Attribute(.externalStorage) will cause COMPLETE DATA LOSS for ALL users!
    @Attribute(.externalStorage)
    var annotationDataPerImage: [Data] = []

    // 필기 그릴 때 사용한 캔버스 크기 (imageIndex → "w,h" 형식 JSON)
    // 크로스 디바이스 표시 시 이 크기로 렌더링 → 비례 스케일링으로 정확한 위치 재현
    var annotationCanvasSizesJSON: String? = nil

    init(
        id: UUID = UUID(),
        order: Int,
        originalSong: Song? = nil,
        title: String,
        key: String? = nil,
        tempo: Int? = nil,
        timeSignature: String? = nil,
        notes: String? = nil,
        youtubeLink: String? = nil,
        sheetMusicImages: [Data] = [],
        sections: [SetlistItemSection]? = nil
    ) {
        self.id = id
        self.order = order
        self.originalSong = originalSong
        self.title = title
        self.key = key
        self.tempo = tempo
        self.timeSignature = timeSignature
        self.notes = notes
        self.youtubeLink = youtubeLink
        self.sheetMusicImages = sheetMusicImages
        self.sections = sections
    }

    // Song으로부터 복제하는 편의 생성자
    convenience init(order: Int, cloneFrom song: Song) {
        // 섹션 복제
        let clonedSections = (song.sections ?? []).map { SetlistItemSection(from: $0) }

        self.init(
            order: order,
            originalSong: song,
            title: song.title,
            key: song.key,
            tempo: song.tempo,
            timeSignature: song.timeSignature,
            notes: song.notes, // 곡 원본 메모 복제
            youtubeLink: song.youtubeLink, // 유튜브 링크 복제
            sheetMusicImages: song.sheetMusicImages,
            sections: clonedSections
        )
        self.sectionPinsJSON = song.sectionPinsJSON
        self.chordPinsJSON = song.chordPinsJSON
        self.annotationDataPerImage = song.annotationDataPerImage
        self.annotationCanvasSizesJSON = song.annotationCanvasSizesJSON
    }
}
