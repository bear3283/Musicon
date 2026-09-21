//
//  DemoDataProviderTests.swift
//  MusiconTests
//
//  데모 데이터 생성 가드 회귀 테스트
//  inMemory ModelContainer를 사용하여 실제 데이터베이스 없이 테스트
//
//  배경: 예전 가드는 곡 개수만 확인했다. 기존 사용자가 새 기기에 설치하면
//  CloudKit 첫 동기화 전이라 곡이 0개로 보였고, 그 틈에 데모 데이터가 생성되어
//  iCloud를 통해 모든 기기로 퍼졌다. 이 테스트는 그 경로를 다시 열지 않도록 막는다.
//

import XCTest
import SwiftData
@testable import Musicon

@MainActor
final class DemoDataProviderTests: XCTestCase {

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

    // MARK: - Helpers

    private func count<T: PersistentModel>(_ type: T.Type) -> Int {
        (try? context.fetchCount(FetchDescriptor<T>())) ?? 0
    }

    // MARK: - hasExistingData

    func test_hasExistingData_빈저장소면false() {
        XCTAssertFalse(DemoDataProvider.hasExistingData(context: context))
    }

    func test_hasExistingData_곡만있어도true() {
        context.insert(Song(title: "테스트 곡"))
        XCTAssertTrue(DemoDataProvider.hasExistingData(context: context))
    }

    /// 곡 없이 태그만 정리해 둔 사용자 — 예전 가드(곡 개수만 확인)가 놓치던 경우다.
    func test_hasExistingData_태그만있어도true() {
        context.insert(Tag(name: "예배"))
        XCTAssertTrue(DemoDataProvider.hasExistingData(context: context))
    }

    /// 콘티만 있는 경우도 마찬가지로 기존 사용자다.
    func test_hasExistingData_콘티만있어도true() {
        context.insert(Setlist(title: "주일 1부"))
        XCTAssertTrue(DemoDataProvider.hasExistingData(context: context))
    }

    func test_hasExistingData_폴더만있어도true() {
        context.insert(Folder(name: "찬양"))
        XCTAssertTrue(DemoDataProvider.hasExistingData(context: context))
    }

    // MARK: - createDemoData 가드

    func test_createDemoData_빈저장소면생성된다() {
        DemoDataProvider.createDemoData(context: context)

        XCTAssertGreaterThan(count(Song.self), 0, "빈 저장소에서는 샘플 곡이 생성되어야 한다")
        XCTAssertGreaterThan(count(Tag.self), 0, "빈 저장소에서는 샘플 태그가 생성되어야 한다")
    }

    /// 핵심 회귀 테스트 — 태그만 있는 상태에서 데모가 생성되면 안 된다.
    /// 이게 깨지면 기존 사용자의 iCloud에 샘플 데이터가 주입되는 버그가 재발한 것이다.
    func test_createDemoData_태그만있어도생성하지않는다() {
        context.insert(Tag(name: "내가 만든 태그"))
        let tagsBefore = count(Tag.self)

        DemoDataProvider.createDemoData(context: context)

        XCTAssertEqual(count(Tag.self), tagsBefore, "기존 태그가 있으면 데모 태그를 추가하면 안 된다")
        XCTAssertEqual(count(Song.self), 0, "기존 데이터가 있으면 데모 곡을 만들면 안 된다")
    }

    func test_createDemoData_곡이있으면생성하지않는다() {
        context.insert(Song(title: "내 곡"))

        DemoDataProvider.createDemoData(context: context)

        XCTAssertEqual(count(Song.self), 1, "기존 곡만 남아야 한다")
        XCTAssertEqual(count(Tag.self), 0, "데모 태그가 생기면 안 된다")
    }

    /// 두 번 호출해도 누적되지 않아야 한다 (재설치 반복 시나리오).
    func test_createDemoData_두번호출해도누적되지않는다() {
        DemoDataProvider.createDemoData(context: context)
        let songsAfterFirst = count(Song.self)
        let tagsAfterFirst = count(Tag.self)

        DemoDataProvider.createDemoData(context: context)

        XCTAssertEqual(count(Song.self), songsAfterFirst)
        XCTAssertEqual(count(Tag.self), tagsAfterFirst)
    }
}
