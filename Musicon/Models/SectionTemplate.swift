//
//  SectionTemplate.swift
//  Musicon
//
//  섹션 세트 템플릿 모델
//  여러 섹션을 미리 정의해서 한번에 적용할 수 있는 템플릿
//

import Foundation
import SwiftData

@Model
final class SectionTemplate {
    var id: UUID = UUID()
    var name: String = ""
    var order: Int = 0
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \TemplateSectionItem.template)
    var items: [TemplateSectionItem]?

    init(
        id: UUID = UUID(),
        name: String,
        order: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.order = order
        self.createdAt = createdAt
    }

    /// 섹션 미리보기 문자열 (예: "I - V - C - V - C - O")
    var previewText: String {
        guard let items = items, !items.isEmpty else {
            return LocalizedString.templateEmpty.localized
        }

        let sortedItems = items.sorted { $0.order < $1.order }
        let sectionNames = sortedItems.map { item in
            if item.sectionType == .custom, let customName = item.customSectionName {
                return customName
            }
            return item.sectionType.rawValue
        }

        return sectionNames.joined(separator: " - ")
    }

    /// 섹션 개수
    var itemCount: Int {
        items?.count ?? 0
    }
}
