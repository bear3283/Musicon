//
//  SavedChord.swift
//  Musicon
//
//  저장된 코드 모델.
//  기타/피아노 코드, 분수 코드, 추천 진행을 북마크.
//  나중에 악보/콘티의 핀으로 바로 불러올 수 있도록 설계.
//

import Foundation
import SwiftData

// MARK: - SavedChordType

enum SavedChordType: String, Codable, CaseIterable {
    case chord       = "chord"       // 기타/피아노 코드
    case slash       = "slash"       // 분수 코드 (슬래시 코드)
    case progression = "progression" // 추천 코드 진행

    var label: String {
        switch self {
        case .chord:       return LocalizedString.savedChordTypeChord.localized
        case .slash:       return LocalizedString.savedChordTypeSlash.localized
        case .progression: return LocalizedString.savedChordTypeProgression.localized
        }
    }

    var icon: String {
        switch self {
        case .chord:       return "guitars"
        case .slash:       return "divide"
        case .progression: return "music.note.list"
        }
    }
}

// MARK: - SavedChord

@Model
final class SavedChord {
    // CloudKit 호환: 기본값 있는 프로퍼티
    var id: UUID = UUID()
    var type: SavedChordType = SavedChordType.chord
    var name: String = ""          // 표시 이름 (예: "Cmaj7", "G/B", "팝 진행 in C")
    var root: String = ""          // 코드/분수 코드용 루트음
    var quality: String = ""       // 코드 퀄리티 (분수 코드는 슬래시 키 전체)
    var progressionKey: String = "" // 진행용 조표 (예: "C", "Am")
    var progressionName: String = "" // 진행 이름 (예: "팝 진행")
    // CloudKit 호환: [String] → comma-separated String으로 저장
    var progressionChordsRaw: String = "" // 쉼표 구분 코드 목록
    var memo: String = ""           // 사용자 메모
    var createdAt: Date = Date()

    var progressionChords: [String] {
        get { progressionChordsRaw.isEmpty ? [] : progressionChordsRaw.components(separatedBy: ",") }
        set { progressionChordsRaw = newValue.joined(separator: ",") }
    }

    init(
        type: SavedChordType,
        name: String,
        root: String = "",
        quality: String = "",
        progressionKey: String = "",
        progressionName: String = "",
        progressionChords: [String] = [],
        memo: String = ""
    ) {
        self.type = type
        self.name = name
        self.root = root
        self.quality = quality
        self.progressionKey = progressionKey
        self.progressionName = progressionName
        self.progressionChordsRaw = progressionChords.joined(separator: ",")
        self.memo = memo
    }
}
