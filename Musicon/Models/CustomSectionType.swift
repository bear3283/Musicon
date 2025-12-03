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
        Color(hex: colorHex) ?? .gray
    }
}

// MARK: - Color Hex Extension

extension Color {
    /// Hex 문자열로부터 Color 생성
    /// - Parameter hex: "#RRGGBB" 또는 "RRGGBB" 형식
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        guard hexSanitized.count == 6 else { return nil }

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }

    /// Color를 Hex 문자열로 변환
    var hexString: String {
        guard let components = UIColor(self).cgColor.components,
              components.count >= 3 else {
            return "#808080" // 기본 회색
        }

        let r = Int(components[0] * 255.0)
        let g = Int(components[1] * 255.0)
        let b = Int(components[2] * 255.0)

        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
