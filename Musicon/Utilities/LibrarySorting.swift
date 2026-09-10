//
//  LibrarySorting.swift
//  Musicon
//
//  개인(저장소 A)과 팀(저장소 B)의 곡·콘티를 같은 기준으로 정렬하기 위한 공용 어댑터.
//
//  배경: 팀 자료실은 최근 수정순(TeamContentService.songs), '팀에 추가' 피커는 제목순
//  (AddToTeamPicker.loadPersonalData)으로 서로 다르게 하드코딩돼 있었다. 제목순으로 골라
//  추가했는데 자료실에서는 뒤섞여 보여 "방금 추가한 곡이 어디 갔지"가 됐다.
//  기존 SongSortOption / SetlistSortOption을 그대로 재사용해 두 화면을 일치시킨다.
//

import Foundation

// MARK: - Song-like 정렬

/// Song(개인)과 TeamSong(팀)을 같은 기준으로 정렬하기 위한 추상화
protocol SongSortable {
    var sortTitle: String { get }
    var sortCreatedAt: Date { get }
    var sortUpdatedAt: Date { get }
    var sortTempo: Int? { get }
}

extension Song: SongSortable {
    var sortTitle: String { title }
    var sortCreatedAt: Date { createdAt }
    var sortUpdatedAt: Date { updatedAt }
    var sortTempo: Int? { tempo }
}

extension TeamSong: SongSortable {
    var sortTitle: String { title }
    var sortCreatedAt: Date { createdAt }
    var sortUpdatedAt: Date { updatedAt }
    var sortTempo: Int? { tempo }
}

extension Array where Element: SongSortable {
    /// 템포가 없는 곡은 템포 정렬에서 항상 뒤로 보낸다 (0으로 취급하면 느린 곡과 섞인다)
    func sorted(using option: SongSortOption) -> [Element] {
        switch option {
        case .createdAtDesc:
            return sorted { $0.sortCreatedAt > $1.sortCreatedAt }
        case .createdAtAsc:
            return sorted { $0.sortCreatedAt < $1.sortCreatedAt }
        case .titleAsc:
            return sorted { $0.sortTitle.localizedStandardCompare($1.sortTitle) == .orderedAscending }
        case .titleDesc:
            return sorted { $0.sortTitle.localizedStandardCompare($1.sortTitle) == .orderedDescending }
        case .updatedAtDesc:
            return sorted { $0.sortUpdatedAt > $1.sortUpdatedAt }
        case .tempoAsc:
            return sorted { lhs, rhs in
                guard let l = lhs.sortTempo else { return false }
                guard let r = rhs.sortTempo else { return true }
                return l < r
            }
        case .tempoDesc:
            return sorted { lhs, rhs in
                guard let l = lhs.sortTempo else { return false }
                guard let r = rhs.sortTempo else { return true }
                return l > r
            }
        }
    }
}

// MARK: - Setlist-like 정렬

/// Setlist(개인)과 TeamSetlist(팀)을 같은 기준으로 정렬하기 위한 추상화
protocol SetlistSortable {
    var sortTitle: String { get }
    var sortCreatedAt: Date { get }
    var sortPerformanceDate: Date? { get }
    var sortSongCount: Int { get }
}

extension Setlist: SetlistSortable {
    var sortTitle: String { title }
    var sortCreatedAt: Date { createdAt }
    var sortPerformanceDate: Date? { performanceDate }
    var sortSongCount: Int { items?.count ?? 0 }
}

extension TeamSetlist: SetlistSortable {
    var sortTitle: String { title }
    var sortCreatedAt: Date { createdAt }
    var sortPerformanceDate: Date? { performanceDate }
    var sortSongCount: Int { items?.count ?? 0 }
}

extension Array where Element: SetlistSortable {
    /// 공연일이 없는 콘티는 공연일 정렬에서 항상 뒤로 보낸다
    func sorted(using option: SetlistSortOption) -> [Element] {
        switch option {
        case .createdAtDesc:
            return sorted { $0.sortCreatedAt > $1.sortCreatedAt }
        case .createdAtAsc:
            return sorted { $0.sortCreatedAt < $1.sortCreatedAt }
        case .titleAsc:
            return sorted { $0.sortTitle.localizedStandardCompare($1.sortTitle) == .orderedAscending }
        case .titleDesc:
            return sorted { $0.sortTitle.localizedStandardCompare($1.sortTitle) == .orderedDescending }
        case .performanceDateDesc:
            return sorted { lhs, rhs in
                guard let l = lhs.sortPerformanceDate else { return false }
                guard let r = rhs.sortPerformanceDate else { return true }
                return l > r
            }
        case .performanceDateAsc:
            return sorted { lhs, rhs in
                guard let l = lhs.sortPerformanceDate else { return false }
                guard let r = rhs.sortPerformanceDate else { return true }
                return l < r
            }
        case .songCountDesc:
            return sorted { $0.sortSongCount > $1.sortSongCount }
        case .songCountAsc:
            return sorted { $0.sortSongCount < $1.sortSongCount }
        }
    }
}

// MARK: - 공용 저장 키

/// 팀 자료실과 '팀에 추가' 피커가 공유하는 정렬 설정 키.
/// 두 화면이 같은 키를 써야 고른 순서 그대로 자료실에 보인다.
enum TeamLibraryPrefKey {
    static let songSort = "teamLibrarySongSort"
    static let setlistSort = "teamLibrarySetlistSort"
}
