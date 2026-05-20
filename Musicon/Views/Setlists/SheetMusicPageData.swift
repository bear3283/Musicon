//
//  SheetMusicPageData.swift
//  Musicon
//
//  콘티 전체 악보를 곡 순서 → 이미지 순서로 평탄화한 페이지 단위 데이터.
//

import Foundation

struct SheetMusicPageData: Identifiable {
    let id = UUID()
    let item: SetlistItem
    let order: Int           // 곡 표시 순서 (1-based)
    let imageIndex: Int      // 해당 곡 내 이미지 인덱스 (0-based)
    let imageData: Data
}
