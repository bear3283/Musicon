//
//  Setlist.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import Foundation
import SwiftData

@Model
final class Setlist {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()
    var title: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var performanceDate: Date?
    var notes: String?

    // CloudKit 호환: 관계는 옵셔널 배열로
    @Relationship(deleteRule: .cascade)
    var items: [SetlistItem]?

    // MARK: - Tag System (Phase 1)
    // 태그 관계 - CloudKit 호환: deleteRule .nullify로 태그 삭제 시 관계만 해제
    @Relationship(deleteRule: .nullify)
    var tags: [Tag]?

    // MARK: - Folder System (Phase 2)
    // 폴더 관계 - CloudKit 호환: deleteRule .nullify로 폴더 삭제 시 관계만 해제
    @Relationship(deleteRule: .nullify)
    var folder: Folder?

    // MARK: - Favorites System (Phase 3)
    // 즐겨찾기 상태
    var isFavorite: Bool = false

    // MARK: - AI Analysis (Phase 4)
    // AI 분석 결과 캐시 (JSON 직렬화, nil = 미분석)
    var aiAnalysisJSON: String? = nil

    init(
        id: UUID = UUID(),
        title: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        performanceDate: Date? = nil,
        notes: String? = nil,
        items: [SetlistItem]? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.performanceDate = performanceDate
        self.notes = notes
        self.items = items
    }

    // Validation
    func validate() throws {
        guard !title.isEmpty else {
            throw ValidationError.emptyTitle
        }

        // 순서 중복 체크
        let orders = (items ?? []).map { $0.order }
        guard Set(orders).count == orders.count else {
            throw ValidationError.duplicateOrder
        }
    }
}
