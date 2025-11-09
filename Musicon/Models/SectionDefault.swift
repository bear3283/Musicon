//
//  SectionDefault.swift
//  Musicon
//
//  기본 섹션 타입 커스터마이제이션 데이터 모델
//

import Foundation
import SwiftData

@Model
final class SectionDefault {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()

    /// 섹션 타입의 rawValue (예: "V", "C", "B")
    var sectionTypeRawValue: String = ""

    /// 커스텀 버튼 텍스트 (nil이면 rawValue 사용)
    var buttonText: String?

    /// 생성될 섹션 텍스트 (nil이면 buttonText 또는 rawValue 사용)
    var sectionText: String?

    /// 커스텀 색상 (hex 문자열, nil이면 기본 색상 사용)
    var colorHex: String?

    /// 빠른 추가 버튼으로 표시할지 여부
    var isQuickAdd: Bool = true

    /// 빠른 추가 버튼 표시 순서
    var order: Int = 0

    init(
        id: UUID = UUID(),
        sectionTypeRawValue: String,
        buttonText: String? = nil,
        sectionText: String? = nil,
        colorHex: String? = nil,
        isQuickAdd: Bool = true,
        order: Int = 0
    ) {
        self.id = id
        self.sectionTypeRawValue = sectionTypeRawValue
        self.buttonText = buttonText
        self.sectionText = sectionText
        self.colorHex = colorHex
        self.isQuickAdd = isQuickAdd
        self.order = order
    }
}
