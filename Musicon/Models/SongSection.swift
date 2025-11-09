//
//  SongSection.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class SongSection {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()
    var type: SectionType? // CloudKit 호환: enum은 옵셔널로
    var order: Int = 0
    var customLabel: String?
    var customName: String?

    // CloudKit 호환: 관계는 옵셔널
    @Relationship(inverse: \Song.sections)
    var song: Song?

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
        let actualType = type ?? .verse // 옵셔널 처리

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

    // Context를 받아서 설정의 커스텀 기본값을 사용하는 버전
    func displayLabel(context: ModelContext?) -> String {
        let actualType = type ?? .verse

        // customName이 있으면 우선적으로 사용 (완전한 커스터마이제이션)
        if let customName = customName, !customName.isEmpty {
            if let customLabel = customLabel, !customLabel.isEmpty {
                return "\(customName)\(customLabel)"
            }
            return customName
        }

        // 설정에서 지정한 기본값 사용
        guard let context = context else {
            // context가 없으면 기본 rawValue 사용
            let baseName = actualType.rawValue
            if let customLabel = customLabel, !customLabel.isEmpty {
                return "\(baseName)\(customLabel)"
            }
            return baseName
        }

        let baseName = SectionDefaultsManager.getButtonText(for: actualType, context: context)
        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }

    // 섹션 색상 반환 (커스텀 섹션의 색상 포함)
    func color(context: ModelContext?) -> Color {
        let actualType = type ?? .verse

        // 커스텀 섹션인 경우
        if actualType == .custom, let customName = customName, let context = context {
            // CustomSectionType에서 색상 찾기
            let descriptor = FetchDescriptor<CustomSectionType>(
                predicate: #Predicate<CustomSectionType> { section in
                    section.name == customName
                }
            )
            if let customSection = try? context.fetch(descriptor).first {
                return customSection.color
            }
        }

        // 기본 섹션 색상 (커스터마이제이션 포함)
        return actualType.color(context: context)
    }
}
