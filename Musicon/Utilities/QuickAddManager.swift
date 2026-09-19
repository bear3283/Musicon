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

    /// 빠른 추가 버튼으로 활성화된 섹션 가져오기 (실제 버튼 바에 그려지는 순서대로)
    ///
    /// ⚠️ 순서는 SectionDefault.order가 아니라 **실제 렌더 순서**를 따른다.
    /// 버튼 바(SongStructureSection 등)는 기본 섹션을 SectionType.allCases 순서로 먼저 그리고
    /// 그 뒤에 커스텀 섹션을 order 순으로 붙인다. 저장된 order로 정렬하면 화면과 어긋난다.
    /// quickAddCount와 마찬가지로 SectionDefault 레코드가 없는 기본 타입도 활성으로 본다.
    static func getQuickAddSections(context: ModelContext) -> [(id: String, name: String, color: String, order: Int, isCustom: Bool)] {
        var sections: [(id: String, name: String, color: String, order: Int, isCustom: Bool)] = []

        // 기본 섹션 — allCases 순서, 레코드 없으면 활성
        let defaults = (try? context.fetch(FetchDescriptor<SectionDefault>())) ?? []
        for type in SectionType.allCases where type != .custom {
            let record = defaults.first { $0.sectionTypeRawValue == type.rawValue }
            guard record?.isQuickAdd ?? true else { continue }
            sections.append((
                id: record?.id.uuidString ?? type.rawValue,
                name: record?.buttonText ?? type.rawValue,
                color: record?.colorHex ?? type.color.hexString,
                order: sections.count,
                isCustom: false
            ))
        }

        // 커스텀 섹션 — 기본 섹션 뒤에 order 순으로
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
                    order: sections.count,
                    isCustom: true
                ))
            }
        }

        return sections
    }
}
