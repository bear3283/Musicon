//
//  TempSection.swift
//  Musicon
//
//  Extracted from SongListView.swift
//  Temporary data model used during song/section creation
//

import SwiftUI
import SwiftData

struct TempSection: Identifiable {
    let id = UUID()
    var type: SectionType
    var order: Int
    var customLabel: String?
    var customName: String?
    var customColor: String?  // 커스텀 섹션의 색상

    /// 표시 라벨.
    /// customName은 타입과 무관하게 우선한다 — SongSection·SetlistItemSection과 동일한 규칙.
    /// 기본 섹션도 빠른 추가 시 커스터마이즈된 텍스트가 customName에 담기므로
    /// (CreateSongStructureSection.addQuickSection), .custom일 때만 쓰면
    /// 수정 전 rawValue("V", "C"…)가 표시된다.
    var displayLabel: String {
        let baseName: String
        if let customName = customName, !customName.isEmpty {
            baseName = customName
        } else {
            baseName = type.rawValue
        }

        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }

    /// 설정의 커스텀 버튼 텍스트를 반영한 표시 라벨 — SongSection.displayLabel(context:)와 동일한 규칙.
    func displayLabel(context: ModelContext?) -> String {
        if let customName = customName, !customName.isEmpty { return displayLabel }
        guard let context = context else { return displayLabel }
        let baseName = SectionDefaultsManager.getButtonText(for: type, context: context)
        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }
}
