//
//  SectionDefaultsManager.swift
//  Musicon
//
//  기본 섹션 타입의 커스터마이제이션 관리 (SwiftData 기반)
//

import Foundation
import SwiftData

/// 각 SectionType의 버튼 텍스트와 기본 라벨을 관리하는 매니저 (SwiftData 기반)
final class SectionDefaultsManager {

    // MARK: - 조회 (Fetch)

    /// 특정 섹션 타입의 SectionDefault 가져오기
    static func getSectionDefault(for type: SectionType, context: ModelContext) -> SectionDefault? {
        let descriptor = FetchDescriptor<SectionDefault>(
            predicate: #Predicate { $0.sectionTypeRawValue == type.rawValue }
        )
        return try? context.fetch(descriptor).first
    }

    /// 특정 섹션 타입의 SectionDefault 가져오거나 생성
    static func getOrCreateSectionDefault(for type: SectionType, context: ModelContext) -> SectionDefault {
        if let existing = getSectionDefault(for: type, context: context) {
            return existing
        }

        let newDefault = SectionDefault(sectionTypeRawValue: type.rawValue)
        context.insert(newDefault)
        return newDefault
    }

    // MARK: - 생성될 섹션 텍스트 (Section Text)

    /// 특정 섹션 타입의 생성될 섹션 텍스트 가져오기
    static func getSectionText(for type: SectionType, context: ModelContext) -> String? {
        return getSectionDefault(for: type, context: context)?.sectionText
    }

    /// 특정 섹션 타입의 생성될 섹션 텍스트 설정
    static func setSectionText(for type: SectionType, text: String?, context: ModelContext) {
        let sectionDefault = getOrCreateSectionDefault(for: type, context: context)

        if let text = text, !text.isEmpty {
            sectionDefault.sectionText = text
        } else {
            sectionDefault.sectionText = nil
        }

        try? context.save()
    }

    // MARK: - 버튼 텍스트 (Button Text)

    /// 특정 섹션 타입의 커스텀 버튼 텍스트 가져오기 (없으면 rawValue 반환)
    static func getButtonText(for type: SectionType, context: ModelContext) -> String {
        if let customText = getSectionDefault(for: type, context: context)?.buttonText, !customText.isEmpty {
            return customText
        }
        return type.rawValue
    }

    /// 특정 섹션 타입의 커스텀 버튼 텍스트 설정
    static func setButtonText(for type: SectionType, text: String?, context: ModelContext) {
        let sectionDefault = getOrCreateSectionDefault(for: type, context: context)

        if let text = text, !text.isEmpty, text != type.rawValue {
            sectionDefault.buttonText = text
        } else {
            sectionDefault.buttonText = nil
        }

        try? context.save()
    }

    /// 특정 섹션 타입이 커스텀 버튼 텍스트를 가지고 있는지 확인
    static func hasCustomButtonText(for type: SectionType, context: ModelContext) -> Bool {
        if let text = getSectionDefault(for: type, context: context)?.buttonText {
            return !text.isEmpty && text != type.rawValue
        }
        return false
    }

    // MARK: - 초기화

    /// 모든 커스터마이제이션 초기화
    static func resetAllDefaults(context: ModelContext) {
        for type in SectionType.allCases where type != .custom {
            if let sectionDefault = getSectionDefault(for: type, context: context) {
                context.delete(sectionDefault)
            }
        }
        try? context.save()
    }

    /// 특정 섹션 타입의 모든 커스터마이제이션 초기화
    static func resetCustomization(for type: SectionType, context: ModelContext) {
        if let sectionDefault = getSectionDefault(for: type, context: context) {
            context.delete(sectionDefault)
            try? context.save()
        }
    }

    // MARK: - Helper

    /// 특정 섹션 타입이 생성될 섹션 텍스트를 가지고 있는지 확인
    static func hasSectionText(for type: SectionType, context: ModelContext) -> Bool {
        if let text = getSectionText(for: type, context: context) {
            return !text.isEmpty
        }
        return false
    }

    /// 특정 섹션 타입이 커스터마이제이션되어 있는지 확인
    static func isCustomized(for type: SectionType, context: ModelContext) -> Bool {
        return hasSectionText(for: type, context: context) || hasCustomButtonText(for: type, context: context)
    }

    /// 특정 섹션 타입의 실제 생성될 섹션 텍스트 가져오기 (폴백 포함)
    static func getActualSectionText(for type: SectionType, context: ModelContext) -> String {
        // 1. 커스텀 섹션 텍스트가 있으면 사용
        if let sectionText = getSectionText(for: type, context: context), !sectionText.isEmpty {
            return sectionText
        }
        // 2. 없으면 버튼 텍스트 사용
        return getButtonText(for: type, context: context)
    }

    // MARK: - 색상 (Color)

    /// 특정 섹션 타입의 커스텀 색상 가져오기
    static func getColorHex(for type: SectionType, context: ModelContext) -> String? {
        return getSectionDefault(for: type, context: context)?.colorHex
    }

    /// 특정 섹션 타입의 커스텀 색상 설정
    static func setColorHex(for type: SectionType, colorHex: String?, context: ModelContext) {
        let sectionDefault = getOrCreateSectionDefault(for: type, context: context)

        if let colorHex = colorHex, !colorHex.isEmpty {
            sectionDefault.colorHex = colorHex
        } else {
            sectionDefault.colorHex = nil
        }

        try? context.save()
    }

    /// 특정 섹션 타입이 커스텀 색상을 가지고 있는지 확인
    static func hasCustomColor(for type: SectionType, context: ModelContext) -> Bool {
        if let colorHex = getColorHex(for: type, context: context) {
            return !colorHex.isEmpty
        }
        return false
    }
}
