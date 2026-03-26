//
//  SongListViewModelTests.swift
//  MusiconTests
//
//  SongListViewModel의 필터/정렬/선택 로직 단위 테스트
//  inMemory ModelContainer를 사용하여 실제 데이터베이스 없이 테스트
//

import XCTest
import SwiftData
@testable import Musicon

@MainActor
final class SongListViewModelTests: XCTestCase {

    var container: ModelContainer!
    var context: ModelContext!
    var vm: SongListViewModel!

    override func setUp() async throws {
        container = try ModelContainer(
            for: Song.self, SongSection.self, Tag.self, Folder.self,
            SetlistItem.self, SetlistItemSection.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
        vm = SongListViewModel()
    }

    override func tearDown() async throws {
        container = nil
        context = nil
        vm = nil
    }

    // MARK: - filteredSongs

    func test_filteredSongs_noFilter_returnsAll() {
        let songs = makeSongs(["Amazing Grace", "How Great Thou Art", "Blessed Be"])
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 3)
    }

    func test_filteredSongs_searchByTitle_matchesPartial() {
        let songs = makeSongs(["Amazing Grace", "How Great Thou Art", "Blessed Be"])
        vm.searchText = "Amazing"
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "Amazing Grace")
    }

    func test_filteredSongs_searchByTitle_caseInsensitive() {
        let songs = makeSongs(["Amazing Grace", "amazing nights"])
        vm.searchText = "amazing"
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 2)
    }

    func test_filteredSongs_searchNoMatch_returnsEmpty() {
        let songs = makeSongs(["Amazing Grace", "How Great"])
        vm.searchText = "Zzz"
        let result = vm.filteredSongs(from: songs)
        XCTAssertTrue(result.isEmpty)
    }

    func test_filteredSongs_keyFilter_filtersCorrectly() {
        let song1 = Song(title: "Song C", tempo: 120, key: "C", timeSignature: "4/4")
        let song2 = Song(title: "Song G", tempo: 80, key: "G", timeSignature: "4/4")
        let song3 = Song(title: "Song D", tempo: 100, key: "D", timeSignature: "4/4")
        let songs = [song1, song2, song3]

        vm.selectedKeys = ["C", "G"]
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 2)
        XCTAssertTrue(result.allSatisfy { $0.key == "C" || $0.key == "G" })
    }

    func test_filteredSongs_tempoFilter_minOnly() {
        let song1 = Song(title: "Slow", tempo: 60, key: "C", timeSignature: "4/4")
        let song2 = Song(title: "Fast", tempo: 140, key: "G", timeSignature: "4/4")
        let songs = [song1, song2]

        vm.minTempo = 100
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "Fast")
    }

    func test_filteredSongs_tempoFilter_maxOnly() {
        let song1 = Song(title: "Slow", tempo: 60, key: "C", timeSignature: "4/4")
        let song2 = Song(title: "Fast", tempo: 140, key: "G", timeSignature: "4/4")
        let songs = [song1, song2]

        vm.maxTempo = 100
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "Slow")
    }

    func test_filteredSongs_tempoFilter_range() {
        let songs = [
            Song(title: "A", tempo: 60, key: "C", timeSignature: "4/4"),
            Song(title: "B", tempo: 120, key: "C", timeSignature: "4/4"),
            Song(title: "C", tempo: 180, key: "C", timeSignature: "4/4"),
        ]
        vm.minTempo = 100
        vm.maxTempo = 150
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "B")
    }

    func test_filteredSongs_timeSignatureFilter() {
        let song1 = Song(title: "4/4 Song", tempo: 120, key: "C", timeSignature: "4/4")
        let song2 = Song(title: "3/4 Song", tempo: 80, key: "G", timeSignature: "3/4")
        let songs = [song1, song2]

        vm.selectedTimeSignatures = ["3/4"]
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.timeSignature, "3/4")
    }

    func test_filteredSongs_favoritesOnly() {
        let song1 = Song(title: "Favorite", tempo: 120, key: "C", timeSignature: "4/4")
        song1.isFavorite = true
        let song2 = Song(title: "Not Favorite", tempo: 80, key: "G", timeSignature: "4/4")
        song2.isFavorite = false
        let songs = [song1, song2]

        vm.showFavoritesOnly = true
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "Favorite")
    }

    // MARK: - sortSongs

    func test_sortSongs_titleAsc() {
        let songs = [
            Song(title: "Zebra", tempo: 120, key: "C", timeSignature: "4/4"),
            Song(title: "Apple", tempo: 80, key: "G", timeSignature: "4/4"),
            Song(title: "Mango", tempo: 100, key: "D", timeSignature: "4/4"),
        ]
        vm.sortOption = .titleAsc
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.map { $0.title }, ["Apple", "Mango", "Zebra"])
    }

    func test_sortSongs_titleDesc() {
        let songs = [
            Song(title: "Zebra", tempo: 120, key: "C", timeSignature: "4/4"),
            Song(title: "Apple", tempo: 80, key: "G", timeSignature: "4/4"),
        ]
        vm.sortOption = .titleDesc
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.map { $0.title }, ["Zebra", "Apple"])
    }

    func test_sortSongs_tempoAsc() {
        let songs = [
            Song(title: "Fast", tempo: 180, key: "C", timeSignature: "4/4"),
            Song(title: "Slow", tempo: 60, key: "G", timeSignature: "4/4"),
            Song(title: "Mid", tempo: 120, key: "D", timeSignature: "4/4"),
        ]
        vm.sortOption = .tempoAsc
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.map { $0.tempo ?? 0 }, [60, 120, 180])
    }

    func test_sortSongs_tempoDesc() {
        let songs = [
            Song(title: "Fast", tempo: 180, key: "C", timeSignature: "4/4"),
            Song(title: "Slow", tempo: 60, key: "G", timeSignature: "4/4"),
        ]
        vm.sortOption = .tempoDesc
        let result = vm.filteredSongs(from: songs)
        XCTAssertEqual(result.map { $0.tempo ?? 0 }, [180, 60])
    }

    // MARK: - hasActiveFilters

    func test_hasActiveFilters_initialState_isFalse() {
        XCTAssertFalse(vm.hasActiveFilters)
    }

    func test_hasActiveFilters_withKey_isTrue() {
        vm.selectedKeys = ["C"]
        XCTAssertTrue(vm.hasActiveFilters)
    }

    func test_hasActiveFilters_withMinTempo_isTrue() {
        vm.minTempo = 100
        XCTAssertTrue(vm.hasActiveFilters)
    }

    func test_hasActiveFilters_withTimeSignature_isTrue() {
        vm.selectedTimeSignatures = ["3/4"]
        XCTAssertTrue(vm.hasActiveFilters)
    }

    // MARK: - clearFilters

    func test_clearFilters_resetsAllFilterState() {
        vm.selectedKeys = ["C", "G"]
        vm.minTempo = 80
        vm.maxTempo = 160
        vm.selectedTimeSignatures = ["3/4"]
        vm.tagFilterMode = .all

        vm.clearFilters()

        XCTAssertTrue(vm.selectedKeys.isEmpty)
        XCTAssertNil(vm.minTempo)
        XCTAssertNil(vm.maxTempo)
        XCTAssertTrue(vm.selectedTimeSignatures.isEmpty)
        XCTAssertTrue(vm.selectedTagIds.isEmpty)
        XCTAssertEqual(vm.tagFilterMode, .any)
        XCTAssertFalse(vm.hasActiveFilters)
    }

    // MARK: - Selection Mode

    func test_exitSelectionMode_clearsSelectionAndMode() {
        vm.isSelectionMode = true
        vm.selectedSongIds = [UUID(), UUID()]

        vm.exitSelectionMode()

        XCTAssertFalse(vm.isSelectionMode)
        XCTAssertTrue(vm.selectedSongIds.isEmpty)
    }

    func test_toggleFavorite_togglesState() {
        let song = Song(title: "Test", tempo: 120, key: "C", timeSignature: "4/4")
        context.insert(song)
        XCTAssertFalse(song.isFavorite)

        vm.toggleFavorite(song, modelContext: context)
        XCTAssertTrue(song.isFavorite)

        vm.toggleFavorite(song, modelContext: context)
        XCTAssertFalse(song.isFavorite)
    }

    // MARK: - Helpers

    private func makeSongs(_ titles: [String]) -> [Song] {
        titles.map { Song(title: $0, tempo: 120, key: "C", timeSignature: "4/4") }
    }
}
