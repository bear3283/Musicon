//
//  TemplateSectionItem.swift
//  Musicon
//
//  섹션 템플릿 내의 개별 섹션 항목
//

import Foundation
import SwiftData

@Model
final class TemplateSectionItem {
    var id: UUID = UUID()
    var order: Int = 0
    var sectionType: SectionType = SectionType.verse
    var customSectionName: String? // custom 타입일 경우 섹션 이름

    @Relationship
    var template: SectionTemplate?

    init(
        id: UUID = UUID(),
        order: Int,
        sectionType: SectionType,
        customSectionName: String? = nil
    ) {
        self.id = id
        self.order = order
        self.sectionType = sectionType
        self.customSectionName = customSectionName
    }

    /// 표시할 섹션 이름
    var displayName: String {
        if sectionType == .custom, let customName = customSectionName {
            return customName
        }
        return sectionType.rawValue
    }
}
