//
//  SortOption.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Sort options for songs and setlists (Phase 3)
//

import Foundation

// MARK: - Song Sort Options

enum SongSortOption: String, CaseIterable, Identifiable {
    case createdAtDesc = "createdAt_desc"
    case createdAtAsc = "createdAt_asc"
    case titleAsc = "title_asc"
    case titleDesc = "title_desc"
    case updatedAtDesc = "updatedAt_desc"
    case tempoAsc = "tempo_asc"
    case tempoDesc = "tempo_desc"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .createdAtDesc:
            return LocalizedString.sortCreatedNewest.localized
        case .createdAtAsc:
            return LocalizedString.sortCreatedOldest.localized
        case .titleAsc:
            return LocalizedString.sortTitleAZ.localized
        case .titleDesc:
            return LocalizedString.sortTitleZA.localized
        case .updatedAtDesc:
            return LocalizedString.sortUpdatedNewest.localized
        case .tempoAsc:
            return LocalizedString.sortTempoLow.localized
        case .tempoDesc:
            return LocalizedString.sortTempoHigh.localized
        }
    }

    var iconName: String {
        switch self {
        case .createdAtDesc, .updatedAtDesc:
            return "clock.arrow.circlepath"
        case .createdAtAsc:
            return "clock"
        case .titleAsc:
            return "textformat.abc"
        case .titleDesc:
            return "textformat.abc"
        case .tempoAsc, .tempoDesc:
            return "metronome"
        }
    }
}

// MARK: - Setlist Sort Options

enum SetlistSortOption: String, CaseIterable, Identifiable {
    case createdAtDesc = "createdAt_desc"
    case createdAtAsc = "createdAt_asc"
    case titleAsc = "title_asc"
    case titleDesc = "title_desc"
    case performanceDateDesc = "performanceDate_desc"
    case performanceDateAsc = "performanceDate_asc"
    case songCountDesc = "songCount_desc"
    case songCountAsc = "songCount_asc"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .createdAtDesc:
            return LocalizedString.sortCreatedNewest.localized
        case .createdAtAsc:
            return LocalizedString.sortCreatedOldest.localized
        case .titleAsc:
            return LocalizedString.sortTitleAZ.localized
        case .titleDesc:
            return LocalizedString.sortTitleZA.localized
        case .performanceDateDesc:
            return LocalizedString.sortPerformanceNewest.localized
        case .performanceDateAsc:
            return LocalizedString.sortPerformanceOldest.localized
        case .songCountDesc:
            return LocalizedString.sortSongCountHigh.localized
        case .songCountAsc:
            return LocalizedString.sortSongCountLow.localized
        }
    }

    var iconName: String {
        switch self {
        case .createdAtDesc, .createdAtAsc:
            return "clock"
        case .titleAsc, .titleDesc:
            return "textformat.abc"
        case .performanceDateDesc, .performanceDateAsc:
            return "calendar"
        case .songCountDesc, .songCountAsc:
            return "music.note.list"
        }
    }
}
