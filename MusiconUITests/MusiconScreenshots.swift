// MusiconScreenshots.swift
// App Store screenshot automation for Musicon v1.15.0
//
// How to run:
//   fastlane snapshot  (captures all languages × all devices)
//   fastlane screenshots (alias defined in Fastfile)
//
// Screenshot plan (5 screens × 5 devices × 4 languages = 100 screenshots total):
//   01_song_library       — 곡 라이브러리 목록 (곡 있는 상태)
//   02_setlist_list       — 셋리스트 목록 (셋리스트 있는 상태)
//   03_setlist_detail     — 셋리스트 상세 뷰 (곡 목록 펼침)
//   04_sheet_music        — 악보 뷰어 (공연 모드)
//   05_performance_dark   — 퍼포먼스 다크 모드 (야간 공연 화면)

import XCTest

final class MusiconScreenshots: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()

        // fastlane snapshot 언어 설정
        setupSnapshot(app)

        // 온보딩 건너뛰기 (스크린샷 촬영 시 불필요)
        app.launchArguments += ["-hasSeenOnboarding", "true"]
        // 테스트용 샘플 데이터 자동 로드
        app.launchArguments += ["-UITestMode", "true"]
        app.launchArguments += ["-loadSampleData", "true"]

        app.launch()
    }

    // MARK: - Screen 01: 곡 라이브러리

    func test01_SongLibrary() throws {
        // 곡 탭 선택 (iPhone: 탭바, iPad: 사이드바)
        let songsTab = app.tabBars.buttons.element(boundBy: 0)
        if songsTab.exists {
            songsTab.tap()
        }

        // 곡이 로드될 때까지 대기
        let firstSong = app.cells.element(boundBy: 0)
        let exists = firstSong.waitForExistence(timeout: 5)
        if !exists {
            XCTFail("No songs loaded for screenshot")
        }

        snapshot("01_song_library")
    }

    // MARK: - Screen 02: 셋리스트 목록

    func test02_SetlistList() throws {
        // 셋리스트 탭 선택
        let setlistTab = app.tabBars.buttons.element(boundBy: 1)
        if setlistTab.exists {
            setlistTab.tap()
        }

        // 셋리스트 로드 대기
        let firstSetlist = app.cells.element(boundBy: 0)
        let exists = firstSetlist.waitForExistence(timeout: 5)
        if !exists {
            XCTFail("No setlists loaded for screenshot")
        }

        snapshot("02_setlist_list")
    }

    // MARK: - Screen 03: 셋리스트 상세

    func test03_SetlistDetail() throws {
        // 셋리스트 탭으로 이동
        let setlistTab = app.tabBars.buttons.element(boundBy: 1)
        if setlistTab.exists {
            setlistTab.tap()
        }

        // 첫 번째 셋리스트 탭
        let firstSetlist = app.cells.element(boundBy: 0)
        guard firstSetlist.waitForExistence(timeout: 5) else {
            XCTFail("No setlists available")
            return
        }
        firstSetlist.tap()

        // 셋리스트 상세 화면 로드 대기
        sleep(1)

        snapshot("03_setlist_detail")
    }

    // MARK: - Screen 04: 악보 뷰어 (공연 모드)

    func test04_SheetMusicViewer() throws {
        // 셋리스트 상세로 이동
        let setlistTab = app.tabBars.buttons.element(boundBy: 1)
        if setlistTab.exists {
            setlistTab.tap()
        }

        let firstSetlist = app.cells.element(boundBy: 0)
        guard firstSetlist.waitForExistence(timeout: 5) else {
            XCTFail("No setlists available")
            return
        }
        firstSetlist.tap()

        // 악보보기 버튼 탭 (play 또는 music.note 아이콘)
        let sheetMusicButton = app.buttons["악보 보기"]
            .firstMatch
        if !sheetMusicButton.exists {
            // 아이콘 기반 버튼 탐색
            let altButton = app.navigationBars.buttons.element(boundBy: 0)
            if altButton.exists { altButton.tap() }
        } else {
            sheetMusicButton.tap()
        }

        sleep(2)
        snapshot("04_sheet_music")
    }

    // MARK: - Screen 05: 퍼포먼스 다크 모드

    func test05_PerformanceDarkMode() throws {
        // 악보 뷰어까지 이동 (test04와 동일)
        let setlistTab = app.tabBars.buttons.element(boundBy: 1)
        if setlistTab.exists {
            setlistTab.tap()
        }

        let firstSetlist = app.cells.element(boundBy: 0)
        guard firstSetlist.waitForExistence(timeout: 5) else {
            XCTFail("No setlists available")
            return
        }
        firstSetlist.tap()

        let sheetMusicButton = app.buttons["악보 보기"].firstMatch
        if sheetMusicButton.exists {
            sheetMusicButton.tap()
        } else {
            let altButton = app.navigationBars.buttons.element(boundBy: 0)
            if altButton.exists { altButton.tap() }
        }

        sleep(1)

        // 달 버튼(다크 모드 토글) 탭
        let darkModeButton = app.buttons["Performance Mode Off"].firstMatch
        if !darkModeButton.exists {
            let moonButton = app.buttons.matching(NSPredicate(format: "label CONTAINS 'moon' OR label CONTAINS 'moon.fill' OR label CONTAINS 'Performance'")).firstMatch
            if moonButton.exists { moonButton.tap() }
        } else {
            darkModeButton.tap()
        }

        sleep(1)
        snapshot("05_performance_dark")
    }
}

// MARK: - Helper

private func setupSnapshot(_ app: XCUIApplication) {
    // fastlane snapshot 헬퍼 호출 — SnapshotHelper.swift에서 처리
}
