//
//  SetlistItemSection.swift
//  Musicon
//
//  Created by bear on 10/15/25.
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class SetlistItemSection {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()
    var type: SectionType? // CloudKit 호환: enum은 옵셔널로
    var order: Int = 0
    var customLabel: String?
    var customName: String?

    // CloudKit 호환: 관계는 옵셔널
    @Relationship(inverse: \SetlistItem.sections)
    var setlistItem: SetlistItem?

    init(
        id: UUID = UUID(),
        type: SectionType,
        order: Int,
        customLabel: String? = nil,
        customName: String? = nil
    ) {
        self.id = id
        self.type = type
        self.order = order
        self.customLabel = customLabel
        self.customName = customName
    }

    var displayLabel: String {
        let actualType = type ?? .verse

        // customName이 있으면 우선적으로 사용 (완전한 커스터마이제이션)
        if let customName = customName, !customName.isEmpty {
            if let customLabel = customLabel, !customLabel.isEmpty {
                return "\(customName)\(customLabel)"
            }
            return customName
        }

        // customName이 없으면 기존 로직 (baseName + customLabel)
        let baseName = actualType.rawValue
        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }

    /// 설정의 커스텀 버튼 텍스트를 반영한 표시 라벨 — SongSection.displayLabel(context:)와 동일한 규칙.
    func displayLabel(context: ModelContext?) -> String {
        if let customName = customName, !customName.isEmpty { return displayLabel }
        guard let context = context else { return displayLabel }
        let baseName = SectionDefaultsManager.getButtonText(for: type ?? .verse, context: context)
        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }

    /// 섹션 색상 반환 (커스텀 섹션의 색상 포함).
    /// SongSection.color(context:)와 동일한 규칙 — 렌더러마다 중복 구현하지 말고 이걸 쓸 것.
    func color(context: ModelContext?) -> Color {
        let actualType = type ?? .verse

        // 커스텀 섹션은 이름으로 CustomSectionType을 찾아 사용자가 지정한 색상 사용
        if actualType == .custom, let customName = customName, let context = context {
            let descriptor = FetchDescriptor<CustomSectionType>(
                predicate: #Predicate<CustomSectionType> { section in
                    section.name == customName
                }
            )
            if let customSection = try? context.fetch(descriptor).first {
                return customSection.color
            }
        }

        // 기본 섹션 색상 (SectionDefault의 커스텀 색상 포함)
        return actualType.color(context: context)
    }

    // SongSection으로부터 복제하는 편의 생성자
    convenience init(from songSection: SongSection) {
        self.init(
            type: songSection.type ?? .verse, // 옵셔널 처리
            order: songSection.order,
            customLabel: songSection.customLabel,
            customName: songSection.customName
        )
    }
}
