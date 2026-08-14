//
//  CustomSectionType.swift
//  Musicon
//
//  Created by Claude Code on 2025-10-30.
//  User-defined custom section types that can be saved and reused
//

import Foundation
import SwiftData
import SwiftUI

@Model
class CustomSectionType {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "D9A521"
    var buttonText: String?  // 빠른 추가 버튼에 표시될 텍스트 (nil이면 name 사용)
    var order: Int = 0
    var isQuickAdd: Bool = false  // 빠른 추가 버튼으로 표시할지 여부
    var createdAt: Date = Date()

    init(name: String, colorHex: String, buttonText: String? = nil, order: Int = 0, isQuickAdd: Bool = false) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.buttonText = buttonText
        self.order = order
        self.isQuickAdd = isQuickAdd
        self.createdAt = Date()
    }

    /// 저장된 색상을 SwiftUI Color로 변환
    var color: Color {
        Color(hex: colorHex)
    }
}

// MARK: - Color Hex Extension

extension Color {
    /// Color를 Hex 문자열로 변환
    ///
    /// ⚠️ 반드시 0...1로 클램프할 것.
    /// iOS ColorPicker는 Display P3 색상을 반환하고, 이를 extended sRGB로 옮기면
    /// sRGB 색역을 벗어난 채널이 음수거나 1을 넘는다.
    /// 클램프 없이 Int(-0.2267 * 255) = -57 을 "%02X"에 넘기면 32비트 2의 보수
    /// "FFFFFFC7"(8자)가 찍혀 "#116FFFFFFC7FFFFFFDA" 같은 깨진 문자열이 되고,
    /// Color(hex:)가 이를 파싱하지 못해 검은색으로 되돌린다.
    var hexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        // getRed(...)는 그레이스케일 색도 RGB로 변환해 준다 (cgColor.components 직접 접근과 달리)
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return "#808080"
        }
        func channel(_ value: CGFloat) -> Int {
            Int((min(max(value, 0), 1) * 255).rounded())
        }
        return String(format: "#%02X%02X%02X", channel(r), channel(g), channel(b))
    }
}
