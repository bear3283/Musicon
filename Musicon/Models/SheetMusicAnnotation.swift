//
//  SheetMusicAnnotation.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  섹션 스티커 배치 기능 (PencilKit 드로잉 기능은 제거됨)

import SwiftUI
import SwiftData

/// 악보 페이지별 섹션 스티커 배치 정보
@Model
final class SheetMusicAnnotation {
    var pageIndex: Int = 0

    /// 섹션 스티커 배치 정보
    @Relationship(deleteRule: .cascade, inverse: \SectionSticker.annotation)
    var sectionStickers: [SectionSticker]?

    /// 부모 Song (optional - Song 또는 SetlistItem 중 하나)
    var parentSong: Song?

    /// 부모 SetlistItem (optional - Song 또는 SetlistItem 중 하나)
    var parentSetlistItem: SetlistItem?

    init(pageIndex: Int, sectionStickers: [SectionSticker]? = nil) {
        self.pageIndex = pageIndex
        self.sectionStickers = sectionStickers
    }
}

/// 악보에 배치된 섹션 스티커
@Model
final class SectionSticker {
    var id: UUID = UUID()

    /// 스티커 타입 (섹션 라벨)
    var label: String = ""

    /// 스티커 색상 (hex)
    var colorHex: String = "D9A521"

    /// 스티커 위치 (정규화된 좌표 0.0 ~ 1.0)
    var normalizedX: Double = 0.5
    var normalizedY: Double = 0.5

    /// 스티커 크기 (scale factor)
    var scale: Double = 1.0

    /// 역관계: 부모 annotation
    var annotation: SheetMusicAnnotation?

    init(id: UUID = UUID(), label: String, colorHex: String, normalizedX: Double, normalizedY: Double, scale: Double = 1.0) {
        self.id = id
        self.label = label
        self.colorHex = colorHex
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.scale = scale
    }
}
