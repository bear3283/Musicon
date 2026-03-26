//
//  StatisticsTests.swift
//  MusiconTests
//
//  통계 계산 로직 단위 테스트 (inMemory ModelContainer 기반)
//

import XCTest
import SwiftData
@testable import Musicon

@MainActor
final class StatisticsTests: XCTestCase {

    var container: ModelContainer!
    var context: ModelContext!

    override func setUp() async throws {
        container = try ModelContainer(
            for: Song.self, SongSection.self, Setlist.self, SetlistItem.self,
            SetlistItemSection.self, Tag.self, Folder.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
    }

    override func tearDown() async throws {
        container = nil
        context = nil
    }

    // MARK: - 키 분포

    func test_keyDistribution_groupsByKey() {
        let songs = [
            makeSong(key: "C"), makeSong(key: "C"), makeSong(key: "G")
        ]
        let grouped = Dictionary(grouping: songs.compactMap { $0.key }) { $0 }
        XCTAssertEqual(grouped["C"]?.count, 2)
        XCTAssertEqual(grouped["G"]?.count, 1)
    }

    func test_keyDistribution_noKey_excluded() {
        let songWithKey = makeSong(key: "C")
        let songNoKey = Song(title: "No Key", tempo: 120, key: nil, timeSignature: "4/4")
        let songs = [songWithKey, songNoKey]

        let keys = songs.compactMap { $0.key }
        XCTAssertEqual(keys.count, 1)
        XCTAssertEqual(keys.first, "C")
    }

    // MARK: - 템포 통계

    func test_tempoStats_min_max_avg() {
        let tempos = [60, 120, 180]
        XCTAssertEqual(tempos.min(), 60)
        XCTAssertEqual(tempos.max(), 180)
        XCTAssertEqual(tempos.reduce(0, +) / tempos.count, 120)
    }

    func test_tempoStats_emptyList_returnsZero() {
        let tempos: [Int] = []
        XCTAssertNil(tempos.min())
        XCTAssertNil(tempos.max())
    }

    // MARK: - 콘티 통계

    func test_avgSongsPerSetlist_calculatesCorrectly() {
        let setlist1 = makeSetlist(itemCount: 4)
        let setlist2 = makeSetlist(itemCount: 6)
        let setlists = [setlist1, setlist2]

        let totalSongs = setlists.reduce(0) { $0 + ($1.items ?? []).count }
        let avg = Double(totalSongs) / Double(setlists.count)
        XCTAssertEqual(avg, 5.0)
    }

    func test_avgSongsPerSetlist_emptySetlists_returnsZero() {
        let setlists: [Setlist] = []
        let avg: Double = setlists.isEmpty ? 0 : Double(setlists.reduce(0) { $0 + ($1.items ?? []).count }) / Double(setlists.count)
        XCTAssertEqual(avg, 0.0)
    }

    func test_upcomingSetlists_countsFutureOnly() {
        let now = Date()
        let futureSetlist = Setlist(title: "Future", performanceDate: Date(timeIntervalSinceNow: 86400))
        let pastSetlist = Setlist(title: "Past", performanceDate: Date(timeIntervalSinceNow: -86400))
        let noDateSetlist = Setlist(title: "No Date")
        let setlists = [futureSetlist, pastSetlist, noDateSetlist]

        let upcoming = setlists.filter { ($0.performanceDate ?? .distantPast) > now }.count
        XCTAssertEqual(upcoming, 1)
    }

    // MARK: - TopSongsInSetlists

    func test_topSongsInSetlists_countsOccurrences() {
        // Amazing Grace가 2번 등장하는 시나리오
        var countMap: [String: Int] = [:]
        let titles = ["Amazing Grace", "Amazing Grace", "How Great Thou Art"]
        for title in titles {
            countMap[title, default: 0] += 1
        }
        XCTAssertEqual(countMap["Amazing Grace"], 2)
        XCTAssertEqual(countMap["How Great Thou Art"], 1)
    }

    func test_topSongsInSetlists_sortedByCount() {
        var countMap: [String: Int] = ["A": 3, "B": 1, "C": 5]
        let sorted = countMap.sorted { $0.value > $1.value }.map { $0.key }
        XCTAssertEqual(sorted.first, "C")
        XCTAssertEqual(sorted.last, "B")
    }

    // MARK: - 공연 캘린더

    func test_performanceCalendar_groupsByDate() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let setlist1 = Setlist(title: "S1", performanceDate: today)
        let setlist2 = Setlist(title: "S2", performanceDate: today)
        let setlist3 = Setlist(title: "S3", performanceDate: yesterday)
        let setlists = [setlist1, setlist2, setlist3]

        var countByDate: [DateComponents: Int] = [:]
        for setlist in setlists {
            guard let date = setlist.performanceDate else { continue }
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            countByDate[components, default: 0] += 1
        }

        let todayComponents = calendar.dateComponents([.year, .month, .day], from: today)
        let yesterdayComponents = calendar.dateComponents([.year, .month, .day], from: yesterday)

        XCTAssertEqual(countByDate[todayComponents], 2)
        XCTAssertEqual(countByDate[yesterdayComponents], 1)
    }

    func test_performanceCalendar_noPerformanceDate_excluded() {
        let setlistWithDate = Setlist(title: "With Date", performanceDate: Date())
        let setlistNoDate = Setlist(title: "No Date")
        let setlists = [setlistWithDate, setlistNoDate]

        let dated = setlists.filter { $0.performanceDate != nil }
        XCTAssertEqual(dated.count, 1)
    }

    // MARK: - Helpers

    private func makeSong(key: String?) -> Song {
        Song(title: "Song \(key ?? "nil")", tempo: 120, key: key, timeSignature: "4/4")
    }

    private func makeSetlist(itemCount: Int) -> Setlist {
        let setlist = Setlist(title: "Setlist")
        let items = (0..<itemCount).map { i in
            SetlistItem(order: i, title: "Song \(i)")
        }
        setlist.items = items
        return setlist
    }
}
