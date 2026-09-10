//
//  SongListViewModel.swift
//  Musicon
//
//  SongListView의 필터/정렬/선택 상태와 비즈니스 로직을 분리한 ViewModel.
//
//  데이터 안전성 설계 원칙:
//  - @Query는 View에 유지 (SwiftData 요구사항)
//  - filteredSongs(from:)은 모델을 복사하지 않고 참조 배열 필터링만 수행
//  - @MainActor로 모든 SwiftData 작업을 메인 스레드에서 수행
//

import SwiftUI
import SwiftData

@Observable
@MainActor
final class SongListViewModel {

    // MARK: - UI State

    var showingCreateSheet = false
    var showingFilterSheet = false
    var songToDelete: Song?

    // MARK: - Duplication State
    var duplicateOptionsTarget: Song?
    var duplicateIncludePins = true
    var duplicateIncludeAnnotations = true
    var duplicatedSongTitle: String?
    var showingDuplicateSuccess = false

    // MARK: - Search & Filter State

    var searchText: String = ""
    var selectedKeys: Set<String> = []
    var minTempo: Int?
    var maxTempo: Int?
    var selectedTimeSignatures: Set<String> = []
    var selectedTagIds: Set<UUID> = []
    var tagFilterMode: TagFilterMode = .any

    // MARK: - Sort & Favorites State (UserDefaults 영속 — 앱 재시작·업데이트 후에도 유지)

    private enum PrefKey {
        static let songSort = "songListSortOption"
        static let songFavorites = "songListShowFavoritesOnly"
    }

    var sortOption: SongSortOption = .createdAtDesc {
        didSet { UserDefaults.standard.set(sortOption.rawValue, forKey: PrefKey.songSort) }
    }
    var showFavoritesOnly: Bool = false {
        didSet { UserDefaults.standard.set(showFavoritesOnly, forKey: PrefKey.songFavorites) }
    }

    init() {
        // 마지막으로 사용한 정렬·즐겨찾기 상태 복원(없으면 기본값 유지).
        if let raw = UserDefaults.standard.string(forKey: PrefKey.songSort),
           let saved = SongSortOption(rawValue: raw) {
            sortOption = saved
        }
        showFavoritesOnly = UserDefaults.standard.bool(forKey: PrefKey.songFavorites)
    }

    // MARK: - Selection & Share State

    var isSelectionMode: Bool = false
    var selectedSongIds: Set<UUID> = []
    var isExportingBundle: Bool = false
    var showingShareActivity: Bool = false
    var bundleShareURL: URL?
    var showingBulkDeleteAlert: Bool = false
    /// 번들 공유 시트에 넘길 OG 카드 / 상세 카드 이미지
    var bundleShareCardImage: UIImage?
    var bundleShareDetailImage: UIImage?

    // MARK: - Filter Logic

    /// 필터/정렬이 적용된 곡 목록 반환
    /// @Query 결과를 받아 필터링 — 모델 복사 없음
    func filteredSongs(from songs: [Song]) -> [Song] {
        var result = songs

        if !searchText.isEmpty {
            // 제목만으로는 곡이 많아질수록 못 찾는다 → 메모·태그명까지 확장.
            // 섹션·폴더는 곡 수 × 섹션 수만큼 비교가 늘어나고 이 메서드는 매 렌더 호출되므로 제외.
            result = result.filter { song in
                song.title.localizedStandardContains(searchText) ||
                (song.key?.localizedStandardContains(searchText) ?? false) ||
                (song.tempo != nil && "\(song.tempo!)".contains(searchText)) ||
                (song.timeSignature?.localizedStandardContains(searchText) ?? false) ||
                (song.notes?.localizedStandardContains(searchText) ?? false) ||
                (song.tags?.contains { $0.name.localizedStandardContains(searchText) } ?? false)
            }
        }

        if !selectedKeys.isEmpty {
            result = result.filter { song in
                if let key = song.key { return selectedKeys.contains(key) }
                return false
            }
        }

        if let minTempo {
            result = result.filter { ($0.tempo ?? 0) >= minTempo }
        }

        if let maxTempo {
            result = result.filter { ($0.tempo ?? Int.max) <= maxTempo }
        }

        if !selectedTimeSignatures.isEmpty {
            result = result.filter { song in
                if let ts = song.timeSignature { return selectedTimeSignatures.contains(ts) }
                return false
            }
        }

        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSongs(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        return sortSongs(result)
    }

    func sortSongs(_ songs: [Song]) -> [Song] {
        switch sortOption {
        case .createdAtDesc:  return songs.sorted { $0.createdAt > $1.createdAt }
        case .createdAtAsc:   return songs.sorted { $0.createdAt < $1.createdAt }
        case .titleAsc:       return songs.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .titleDesc:      return songs.sorted { $0.title.localizedCompare($1.title) == .orderedDescending }
        case .updatedAtDesc:  return songs.sorted { $0.updatedAt > $1.updatedAt }
        case .tempoAsc:       return songs.sorted { ($0.tempo ?? 0) < ($1.tempo ?? 0) }
        case .tempoDesc:      return songs.sorted { ($0.tempo ?? 0) > ($1.tempo ?? 0) }
        }
    }

    var hasActiveFilters: Bool {
        !selectedKeys.isEmpty || minTempo != nil || maxTempo != nil ||
        !selectedTimeSignatures.isEmpty || !selectedTagIds.isEmpty
    }

    func clearFilters() {
        selectedKeys.removeAll()
        minTempo = nil
        maxTempo = nil
        selectedTimeSignatures.removeAll()
        selectedTagIds.removeAll()
        tagFilterMode = .any
    }

    // MARK: - Actions

    /// 즐겨찾기 토글
    func toggleFavorite(_ song: Song, modelContext: ModelContext) {
        song.isFavorite.toggle()
        song.updatedAt = Date()
        try? modelContext.save()
    }

    /// 곡 복제 (핀/필기 포함 여부 선택)
    func duplicate(_ song: Song, modelContext: ModelContext) {
        if let title = SongDuplicationService.duplicate(
            song,
            includePins: duplicateIncludePins,
            includeAnnotations: duplicateIncludeAnnotations,
            modelContext: modelContext
        ) {
            duplicatedSongTitle = title
            showingDuplicateSuccess = true
        }
    }

    /// 선택된 곡들을 번들로 공유
    func shareSelectedSongs(songs: [Song], modelContext: ModelContext) async {
        let selectedSongs = songs.filter { selectedSongIds.contains($0.id) }
        guard !selectedSongs.isEmpty else { return }

        isExportingBundle = true
        defer { isExportingBundle = false }

        // 공유 카드 이미지 — 업로드 전에 미리 렌더 (곡 상세 공유와 동일한 결과물)
        let images = SongShareImages.make(for: selectedSongs, modelContext: modelContext)

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSongBundleToPublic(
                songs: selectedSongs,
                modelContext: modelContext
            )
            bundleShareURL = shareURL
            bundleShareCardImage = images.preview
            bundleShareDetailImage = images.detail
            showingShareActivity = true
        } catch {
            // 공유 실패 — 조용히 처리
        }
    }

    /// 선택 모드 종료 및 선택 초기화
    func exitSelectionMode() {
        isSelectionMode = false
        selectedSongIds.removeAll()
    }
}
