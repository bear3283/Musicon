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
    static let maxQuickAddButtons = 10

    /// 현재 활성화된 빠른 추가 버튼 개수 확인
    ///
    /// ⚠️ 기본 섹션은 SectionDefault 레코드가 **없으면 활성(ON)** 으로 센다.
    /// 버튼을 그리는 쪽(SongStructureSection 등)이 레코드가 없을 때 true로 폴백하므로,
    /// 레코드만 세면 화면엔 7개가 보이는데 카운터는 0으로 나오는 불일치가 생긴다.
    static func quickAddCount(context: ModelContext) -> Int {
        // 기본 섹션: 레코드가 없는 타입도 활성으로 간주 (표시 로직과 동일 기준)
        let defaults = (try? context.fetch(FetchDescriptor<SectionDefault>())) ?? []
        let defaultCount = SectionType.allCases
            .filter { $0 != .custom }  // custom은 커스텀 섹션으로 따로 집계
            .filter { type in
                defaults.first { $0.sectionTypeRawValue == type.rawValue }?.isQuickAdd ?? true
            }
            .count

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
