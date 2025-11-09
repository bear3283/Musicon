//
//  QuickAddManager.swift
//  Musicon
//
//  빠른 추가 버튼 관리 유틸리티
//

import Foundation
import SwiftData

struct QuickAddManager {
    /// 빠른 추가 버튼 최대 개수
    static let maxQuickAddButtons = 7

    /// 현재 활성화된 빠른 추가 버튼 개수 확인
    static func quickAddCount(context: ModelContext) -> Int {
        // 기본 섹션
        let defaultFetchDescriptor = FetchDescriptor<SectionDefault>(
            predicate: #Predicate { $0.isQuickAdd == true }
        )
        let defaultCount = (try? context.fetchCount(defaultFetchDescriptor)) ?? 0

        // 커스텀 섹션
        let customFetchDescriptor = FetchDescriptor<CustomSectionType>(
            predicate: #Predicate { $0.isQuickAdd == true }
        )
        let customCount = (try? context.fetchCount(customFetchDescriptor)) ?? 0

        return defaultCount + customCount
    }

    /// 빠른 추가 버튼을 더 추가할 수 있는지 확인
    static func canAddMoreQuickButtons(context: ModelContext) -> Bool {
        return quickAddCount(context: context) < maxQuickAddButtons
    }

    /// 빠른 추가 버튼으로 활성화된 섹션 가져오기 (정렬됨)
    static func getQuickAddSections(context: ModelContext) -> [(id: String, name: String, color: String, order: Int, isCustom: Bool)] {
        var sections: [(id: String, name: String, color: String, order: Int, isCustom: Bool)] = []

        // 기본 섹션
        let defaultFetchDescriptor = FetchDescriptor<SectionDefault>(
            predicate: #Predicate { $0.isQuickAdd == true },
            sortBy: [SortDescriptor(\.order)]
        )
        if let defaults = try? context.fetch(defaultFetchDescriptor) {
            for sectionDefault in defaults {
                sections.append((
                    id: sectionDefault.id.uuidString,
                    name: sectionDefault.buttonText ?? sectionDefault.sectionTypeRawValue,
                    color: sectionDefault.colorHex ?? "#808080",
                    order: sectionDefault.order,
                    isCustom: false
                ))
            }
        }

        // 커스텀 섹션
        let customFetchDescriptor = FetchDescriptor<CustomSectionType>(
            predicate: #Predicate { $0.isQuickAdd == true },
            sortBy: [SortDescriptor(\.order)]
        )
        if let customs = try? context.fetch(customFetchDescriptor) {
            for custom in customs {
                sections.append((
                    id: custom.id.uuidString,
                    name: custom.name,
                    color: custom.colorHex,
                    order: custom.order,
                    isCustom: true
                ))
            }
        }

        return sections.sorted { $0.order < $1.order }
    }
}
