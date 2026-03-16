//
//  TempSection.swift
//  Musicon
//
//  Extracted from SongListView.swift
//  Temporary data model used during song/section creation
//

import SwiftUI

struct TempSection: Identifiable {
    let id = UUID()
    var type: SectionType
    var order: Int
    var customLabel: String?
    var customName: String?
    var customColor: String?  // 커스텀 섹션의 색상

    var displayLabel: String {
        let baseName = (type == .custom && !(customName ?? "").isEmpty) ? (customName ?? type.rawValue) : type.rawValue

        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }

    var displayColor: Color {
        if type == .custom, let colorHex = customColor {
            return Color(hex: colorHex) ?? type.color
        }
        return type.color
    }
}
