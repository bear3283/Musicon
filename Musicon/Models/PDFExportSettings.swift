//
//  PDFExportSettings.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  PDF export settings management using UserDefaults
//

import Foundation
import Combine

/// PDF 내보내기 설정
class PDFExportSettings: ObservableObject {

    // MARK: - Singleton

    static let shared = PDFExportSettings()

    private var remoteChangeObserver: NSObjectProtocol?

    private init() {
        loadSettings()

        // 다른 기기에서 바꾼 설정이 내려오면 다시 읽는다.
        // @AppStorage와 달리 이 클래스는 UserDefaults 값을 @Published에 캐시하므로
        // 알림 없이는 화면이 옛 값을 계속 보여준다.
        remoteChangeObserver = NotificationCenter.default.addObserver(
            forName: CloudSyncedDefaults.didApplyRemoteChanges,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.loadSettings()
        }
    }

    deinit {
        if let remoteChangeObserver {
            NotificationCenter.default.removeObserver(remoteChangeObserver)
        }
    }

    // MARK: - UserDefaults Keys

    private enum Keys {
        static let includeSetlistTitle = "pdf_include_setlist_title"
        static let includePerformanceDate = "pdf_include_performance_date"
        static let includeSetlistNotes = "pdf_include_setlist_notes"
        static let includeSongNumber = "pdf_include_song_number"
        static let includeSongTitle = "pdf_include_song_title"
        static let includeKey = "pdf_include_key"
        static let includeTempo = "pdf_include_tempo"
        static let includeTimeSignature = "pdf_include_time_signature"
        static let includeSongStructure = "pdf_include_song_structure"
        static let includeSongNotes = "pdf_include_song_notes"
        static let pinSizeMultiplier = "pdf_pin_size_multiplier"
    }

    // MARK: - Published Properties

    /// 콘티 제목 포함
    @Published var includeSetlistTitle: Bool = true {
        didSet { saveSettings() }
    }

    /// 공연 날짜 포함
    @Published var includePerformanceDate: Bool = true {
        didSet { saveSettings() }
    }

    /// 콘티 메모 포함
    @Published var includeSetlistNotes: Bool = true {
        didSet { saveSettings() }
    }

    /// 곡 번호 포함
    @Published var includeSongNumber: Bool = true {
        didSet { saveSettings() }
    }

    /// 곡 제목 포함
    @Published var includeSongTitle: Bool = true {
        didSet { saveSettings() }
    }

    /// 코드 포함
    @Published var includeKey: Bool = true {
        didSet { saveSettings() }
    }

    /// 템포 포함
    @Published var includeTempo: Bool = true {
        didSet { saveSettings() }
    }

    /// 박자 포함
    @Published var includeTimeSignature: Bool = true {
        didSet { saveSettings() }
    }

    /// 곡 구조 포함
    @Published var includeSongStructure: Bool = true {
        didSet { saveSettings() }
    }

    /// 곡 메모 포함
    @Published var includeSongNotes: Bool = true {
        didSet { saveSettings() }
    }

    /// PDF 핀 크기 배율 (0.5 ~ 2.0, 기본 1.0)
    @Published var pinSizeMultiplier: Double = 1.0 {
        didSet { saveSettings() }
    }

    // MARK: - Settings Management

    /// 로드 중에는 저장하지 않는다.
    /// 각 @Published의 didSet이 saveSettings()를 부르기 때문에, 이 가드가 없으면
    /// 값을 하나 읽을 때마다 전체 설정을 다시 쓴다(기동 시 11회 중복 write).
    private var isLoading = false

    /// UserDefaults에서 설정 로드
    private func loadSettings() {
        isLoading = true
        defer { isLoading = false }

        let defaults = UserDefaults.standard

        includeSetlistTitle = defaults.object(forKey: Keys.includeSetlistTitle) as? Bool ?? true
        includePerformanceDate = defaults.object(forKey: Keys.includePerformanceDate) as? Bool ?? true
        includeSetlistNotes = defaults.object(forKey: Keys.includeSetlistNotes) as? Bool ?? true
        includeSongNumber = defaults.object(forKey: Keys.includeSongNumber) as? Bool ?? true
        includeSongTitle = defaults.object(forKey: Keys.includeSongTitle) as? Bool ?? true
        includeKey = defaults.object(forKey: Keys.includeKey) as? Bool ?? true
        includeTempo = defaults.object(forKey: Keys.includeTempo) as? Bool ?? true
        includeTimeSignature = defaults.object(forKey: Keys.includeTimeSignature) as? Bool ?? true
        includeSongStructure = defaults.object(forKey: Keys.includeSongStructure) as? Bool ?? true
        includeSongNotes = defaults.object(forKey: Keys.includeSongNotes) as? Bool ?? true
        pinSizeMultiplier = defaults.object(forKey: Keys.pinSizeMultiplier) as? Double ?? 1.0
    }

    /// UserDefaults에 설정 저장
    private func saveSettings() {
        guard !isLoading else { return }
        let defaults = UserDefaults.standard

        defaults.set(includeSetlistTitle, forKey: Keys.includeSetlistTitle)
        defaults.set(includePerformanceDate, forKey: Keys.includePerformanceDate)
        defaults.set(includeSetlistNotes, forKey: Keys.includeSetlistNotes)
        defaults.set(includeSongNumber, forKey: Keys.includeSongNumber)
        defaults.set(includeSongTitle, forKey: Keys.includeSongTitle)
        defaults.set(includeKey, forKey: Keys.includeKey)
        defaults.set(includeTempo, forKey: Keys.includeTempo)
        defaults.set(includeTimeSignature, forKey: Keys.includeTimeSignature)
        defaults.set(includeSongStructure, forKey: Keys.includeSongStructure)
        defaults.set(includeSongNotes, forKey: Keys.includeSongNotes)
        defaults.set(pinSizeMultiplier, forKey: Keys.pinSizeMultiplier)
    }

    /// 모든 설정 초기화
    func resetToDefaults() {
        includeSetlistTitle = true
        includePerformanceDate = true
        includeSetlistNotes = true
        includeSongNumber = true
        includeSongTitle = true
        includeKey = true
        includeTempo = true
        includeTimeSignature = true
        includeSongStructure = true
        includeSongNotes = true
        pinSizeMultiplier = 1.0
    }
}
