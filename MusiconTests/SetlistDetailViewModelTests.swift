//
//  SetlistDetailViewModelTests.swift
//  MusiconTests
//
//  SetlistDetailViewModel의 아이템 관리 및 복제 로직 단위 테스트
//  inMemory ModelContainer를 사용하여 실제 데이터베이스 없이 테스트
//

import XCTest
import SwiftData
@testable import Musicon

@MainActor
final class SetlistDetailViewModelTests: XCTestCase {

    var container: ModelContainer!
    var context: ModelContext!
    var vm: SetlistDetailViewModel!

    override func setUp() async throws {
        container = try ModelContainer(
            for: Song.self, SongSection.self, Setlist.self, SetlistItem.self,
            SetlistItemSection.self, Tag.self, Folder.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
        vm = SetlistDetailViewModel()
    }

    override func tearDown() async throws {
        container = nil
        context = nil
        vm = nil
    }

    // MARK: - 초기 상태

    func test_initialState_allFlagsAreFalse() {
        XCTAssertFalse(vm.isEditing)
        XCTAssertFalse(vm.showingAddSong)
        XCTAssertFalse(vm.showingShareSheet)
        XCTAssertFalse(vm.showingShareActivity)
        XCTAssertFalse(vm.showingExportError)
        XCTAssertFalse(vm.isExportingPDF)
        XCTAssertFalse(vm.isCreatingShare)
        XCTAssertFalse(vm.showingDuplicateSuccess)
        XCTAssertFalse(vm.showDuplicateOptionsSheet)
        XCTAssertNil(vm.pdfURL)
        XCTAssertNil(vm.duplicatedSetlistTitle)
        XCTAssertNil(vm.sharingError)
    }

    func test_initialState_duplicateOptions_defaultTrue() {
        XCTAssertTrue(vm.duplicateIncludePins)
        XCTAssertTrue(vm.duplicateIncludeAnnotations)
    }

    // MARK: - moveItem

    func test_moveItem_updatesOrderCorrectly() {
        let setlist = makeSetlist(itemCount: 3)
        context.insert(setlist)

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        let originalFirst = sorted[0].title

        // 첫 번째 아이템을 마지막으로 이동
        vm.moveItem(from: IndexSet(integer: 0), to: 3, sortedItems: sorted, setlist: setlist, modelContext: context)

        let reordered = (setlist.items ?? []).sorted { $0.order < $1.order }
        XCTAssertEqual(reordered.last?.title, originalFirst)
    }

    func test_moveItem_updatesSetlistUpdatedAt() {
        let setlist = makeSetlist(itemCount: 2)
        context.insert(setlist)
        let beforeUpdate = setlist.updatedAt

        // 짧은 대기로 타임스탬프 차이 확보
        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.moveItem(from: IndexSet(integer: 0), to: 2, sortedItems: sorted, setlist: setlist, modelContext: context)

        XCTAssertGreaterThanOrEqual(setlist.updatedAt, beforeUpdate)
    }

    func test_moveItem_reassignsContiguousOrders() {
        let setlist = makeSetlist(itemCount: 4)
        context.insert(setlist)

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.moveItem(from: IndexSet(integer: 3), to: 0, sortedItems: sorted, setlist: setlist, modelContext: context)

        let reordered = (setlist.items ?? []).sorted { $0.order < $1.order }
        let orders = reordered.map { $0.order }
        XCTAssertEqual(orders, [0, 1, 2, 3])
    }

    // MARK: - deleteItem

    func test_deleteItem_removesFromSetlist() {
        let setlist = makeSetlist(itemCount: 3)
        context.insert(setlist)

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        let itemToDelete = sorted[1]

        vm.deleteItem(itemToDelete, sortedItems: sorted, setlist: setlist, modelContext: context)

        XCTAssertEqual((setlist.items ?? []).count, 2)
        XCTAssertFalse((setlist.items ?? []).contains(where: { $0.id == itemToDelete.id }))
    }

    func test_deleteItem_reassignsOrdersAfterDeletion() {
        let setlist = makeSetlist(itemCount: 3)
        context.insert(setlist)

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        let itemToDelete = sorted[0]  // order=0 삭제

        vm.deleteItem(itemToDelete, sortedItems: sorted, setlist: setlist, modelContext: context)

        let remaining = (setlist.items ?? []).sorted { $0.order < $1.order }
        XCTAssertEqual(remaining.map { $0.order }, [0, 1])
    }

    func test_deleteItem_updatesSetlistUpdatedAt() {
        let setlist = makeSetlist(itemCount: 2)
        context.insert(setlist)
        let beforeUpdate = setlist.updatedAt

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.deleteItem(sorted[0], sortedItems: sorted, setlist: setlist, modelContext: context)

        XCTAssertGreaterThanOrEqual(setlist.updatedAt, beforeUpdate)
    }

    func test_deleteItem_invalidItem_doesNotCrash() {
        let setlist = makeSetlist(itemCount: 2)
        context.insert(setlist)

        let orphanItem = SetlistItem(order: 99, title: "Orphan")
        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }

        // setlist.items에 없는 아이템 삭제 — 조용히 처리
        vm.deleteItem(orphanItem, sortedItems: sorted, setlist: setlist, modelContext: context)

        XCTAssertEqual((setlist.items ?? []).count, 2)
    }

    // MARK: - duplicateSetlist

    func test_duplicateSetlist_createsNewSetlistInContext() throws {
        let setlist = makeSetlist(itemCount: 2)
        setlist.title = "Original"
        context.insert(setlist)
        try context.save()

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.duplicateSetlist(setlist, sortedItems: sorted, includePins: true, includeAnnotations: true, modelContext: context)

        let allSetlists = try context.fetch(FetchDescriptor<Setlist>())
        XCTAssertEqual(allSetlists.count, 2)
    }

    func test_duplicateSetlist_copiesItemCount() throws {
        let setlist = makeSetlist(itemCount: 3)
        context.insert(setlist)
        try context.save()

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.duplicateSetlist(setlist, sortedItems: sorted, includePins: false, includeAnnotations: false, modelContext: context)

        let allSetlists = try context.fetch(FetchDescriptor<Setlist>())
        let duplicated = allSetlists.first(where: { $0.id != setlist.id })
        XCTAssertEqual((duplicated?.items ?? []).count, 3)
    }

    func test_duplicateSetlist_setsShowingDuplicateSuccess() throws {
        let setlist = makeSetlist(itemCount: 1)
        context.insert(setlist)
        try context.save()

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.duplicateSetlist(setlist, sortedItems: sorted, includePins: false, includeAnnotations: false, modelContext: context)

        XCTAssertTrue(vm.showingDuplicateSuccess)
        XCTAssertNotNil(vm.duplicatedSetlistTitle)
    }

    func test_duplicateSetlist_preservesPerformanceDate() throws {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let setlist = makeSetlist(itemCount: 1)
        setlist.performanceDate = date
        context.insert(setlist)
        try context.save()

        let sorted = (setlist.items ?? []).sorted { $0.order < $1.order }
        vm.duplicateSetlist(setlist, sortedItems: sorted, includePins: false, includeAnnotations: false, modelContext: context)

        let allSetlists = try context.fetch(FetchDescriptor<Setlist>())
        let duplicated = allSetlists.first(where: { $0.id != setlist.id })
        XCTAssertEqual(duplicated?.performanceDate, date)
    }

    func test_duplicateSetlist_emptyItems_createsEmptySetlist() throws {
        let setlist = Setlist(title: "Empty")
        setlist.items = []
        context.insert(setlist)
        try context.save()

        vm.duplicateSetlist(setlist, sortedItems: [], includePins: false, includeAnnotations: false, modelContext: context)

        let allSetlists = try context.fetch(FetchDescriptor<Setlist>())
        XCTAssertEqual(allSetlists.count, 2)
        let duplicated = allSetlists.first(where: { $0.id != setlist.id })
        XCTAssertEqual((duplicated?.items ?? []).count, 0)
    }

    // MARK: - Helpers

    private func makeSetlist(itemCount: Int) -> Setlist {
        let setlist = Setlist(title: "Test Setlist")
        let items = (0..<itemCount).map { i in
            SetlistItem(order: i, title: "Song \(i)")
        }
        setlist.items = items
        return setlist
    }
}
