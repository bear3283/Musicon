//
//  Tag.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Tag model for flexible song/setlist categorization
//

import Foundation
import SwiftData

@Model
final class Tag {
    // CloudKit 호환: 기본값 추가
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#D9A521"  // 기본: 골드 (앱 테마 색상)
    var createdAt: Date = Date()
    var usageCount: Int = 0  // 사용 빈도 추적

    // CloudKit 호환: 관계는 옵셔널 배열로
    @Relationship(inverse: \Song.tags)
    var songs: [Song]?

    @Relationship(inverse: \Setlist.tags)
    var setlists: [Setlist]?

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = "#D9A521",
        createdAt: Date = Date(),
        usageCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.usageCount = usageCount
    }

    // Validation
    func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ValidationError.emptyTagName
        }

        guard name.count <= 20 else {
            throw ValidationError.tagNameTooLong
        }
    }

    // 사용 횟수 계산 (computed)
    var totalUsageCount: Int {
        return (songs?.count ?? 0) + (setlists?.count ?? 0)
    }

    // 사용 빈도 업데이트
    func updateUsageCount() {
        usageCount = totalUsageCount
    }
}

// MARK: - Predefined Tag Colors

extension Tag {
    static let predefinedColors: [String] = [
        "#D9A521",  // Gold (기본)
        "#FF6B6B",  // Red
        "#4ECDC4",  // Teal
        "#45B7D1",  // Blue
        "#96CEB4",  // Green
        "#FFEAA7",  // Yellow
        "#DDA0DD",  // Plum
        "#98D8C8",  // Mint
        "#F7DC6F",  // Sunflower
        "#BB8FCE",  // Purple
        "#85C1E9",  // Light Blue
        "#F8B500",  // Orange
    ]

    static func randomColor() -> String {
        predefinedColors.randomElement() ?? "#D9A521"
    }
}
