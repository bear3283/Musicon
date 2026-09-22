//
//  HelpData.swift
//  Musicon
//
//  자주 묻는 질문 (FAQ) 데이터 모델 + 콘텐츠.
//
//  ⚠️ 본문 텍스트는 이 파일에 없다. Localizable.strings 에 있다.
//  키 규칙: help.<id>.q(질문) / .s(요약) / .b1..bN(본문) / .t1..tM(팁)
//  아티클을 추가하면 bodyCount·tipCount 를 실제 문자열 개수와 맞출 것 —
//  숫자가 크면 없는 키를 읽어 키 문자열이 그대로 화면에 뜬다.
//

import SwiftUI

// MARK: - Model

enum HelpCategory: String, CaseIterable, Identifiable {
    case song, setlist, chord, sharing, organize

    var id: String { rawValue }

    /// 화면에 보이는 이름 — rawValue 는 키 용도이므로 표시에 쓰지 말 것
    var displayName: String {
        switch self {
        case .song:     return LocalizedString.helpCategorySong.localized
        case .setlist:  return LocalizedString.helpCategorySetlist.localized
        case .chord:    return LocalizedString.helpCategoryChord.localized
        case .sharing:  return LocalizedString.helpCategorySharing.localized
        case .organize: return LocalizedString.helpCategoryOrganize.localized
        }
    }

    var icon: String {
        switch self {
        case .song:     return "music.note"
        case .setlist:  return "music.note.list"
        case .chord:    return "pianokeys"
        case .sharing:  return "square.and.arrow.up"
        case .organize: return "folder"
        }
    }
}

struct HelpArticle: Identifiable, Hashable {
    let id: String
    let category: HelpCategory
    /// 본문 단락 수 (help.<id>.b1 ... bN)
    let bodyCount: Int
    /// 팁 개수 (help.<id>.t1 ... tM)
    let tipCount: Int
    let simulationKey: String?

    var question: String { "help.\(id).q".localized }
    var summary: String  { "help.\(id).s".localized }
    var body: [String]   { (1...max(bodyCount, 1)).prefix(bodyCount).map { "help.\(id).b\($0)".localized } }
    var tips: [String]   { tipCount == 0 ? [] : (1...tipCount).map { "help.\(id).t\($0)".localized } }

    /// 검색 매칭을 위한 결합 문자열 — 현재 표시 언어 기준으로 검색된다
    var searchableText: String {
        ([question, summary] + body + tips).joined(separator: " ")
    }
}

// MARK: - Content

enum HelpContent {
    static let articles: [HelpArticle] = [
        HelpArticle(
            id: "add-song",
            category: .song,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "add-song"
        ),

        HelpArticle(
            id: "edit-song-info",
            category: .song,
            bodyCount: 4,
            tipCount: 1,
            simulationKey: "edit-song-info"
        ),

        HelpArticle(
            id: "add-sheet-music",
            category: .song,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "add-sheet-music"
        ),

        HelpArticle(
            id: "song-structure",
            category: .song,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "song-structure"
        ),

        HelpArticle(
            id: "structure-grouping",
            category: .song,
            bodyCount: 5,
            tipCount: 3,
            simulationKey: "structure-grouping"
        ),

        HelpArticle(
            id: "create-setlist",
            category: .setlist,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "create-setlist"
        ),

        HelpArticle(
            id: "reorder-setlist",
            category: .setlist,
            bodyCount: 4,
            tipCount: 1,
            simulationKey: "reorder-setlist"
        ),

        HelpArticle(
            id: "export-pdf",
            category: .setlist,
            bodyCount: 4,
            tipCount: 1,
            simulationKey: "export-pdf"
        ),

        HelpArticle(
            id: "tap-tempo",
            category: .song,
            bodyCount: 5,
            tipCount: 3,
            simulationKey: nil
        ),

        HelpArticle(
            id: "chord-picker-sound",
            category: .song,
            bodyCount: 4,
            tipCount: 3,
            simulationKey: nil
        ),

        HelpArticle(
            id: "chord-preview",
            category: .chord,
            bodyCount: 5,
            tipCount: 2,
            simulationKey: "chord-preview"
        ),

        HelpArticle(
            id: "chord-pin",
            category: .chord,
            bodyCount: 5,
            tipCount: 2,
            simulationKey: "chord-pin"
        ),

        HelpArticle(
            id: "annotation",
            category: .chord,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "annotation"
        ),

        HelpArticle(
            id: "share-song",
            category: .sharing,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "share-song"
        ),

        HelpArticle(
            id: "icloud-sync",
            category: .sharing,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "icloud-sync"
        ),

        HelpArticle(
            id: "receive-share",
            category: .sharing,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "receive-share"
        ),

        HelpArticle(
            id: "tag-management",
            category: .organize,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "tag-management"
        ),

        HelpArticle(
            id: "folder-organize",
            category: .organize,
            bodyCount: 4,
            tipCount: 2,
            simulationKey: "folder-organize"
        )
    ]

    static func articles(in category: HelpCategory) -> [HelpArticle] {
        articles.filter { $0.category == category }
    }

    /// 검색 — searchableText 가 현재 표시 언어로 평가되므로 사용자가 보는 문구로 검색된다
    static func search(_ query: String) -> [HelpArticle] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return articles
        }
        let lower = query.lowercased()
        return articles.filter { $0.searchableText.lowercased().contains(lower) }
    }
}
