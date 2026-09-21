//
//  CloudSyncedDefaults.swift
//  Musicon
//
//  기기 간 설정 동기화 (UserDefaults ⇄ NSUbiquitousKeyValueStore 미러링)
//

import Foundation

/// 설정값을 iCloud 키-값 저장소로 기기 간 동기화한다.
///
/// 설계 원칙 세 가지:
///
/// 1. **화이트리스트 방식.** 기본은 비동기화다. 기기별로 달라야 하는 값
///    (악보 배율·핀 크기·상세 레이아웃)까지 동기화하면 아이패드에서 맞춘 설정이
///    아이폰 화면을 망가뜨린다. 새 설정을 추가할 때 여기 넣을지 의식적으로 판단할 것.
///
/// 2. **UserDefaults가 항상 진실.** 읽기는 전부 기존대로 UserDefaults에서 한다.
///    @AppStorage가 UserDefaults에 직접 쓰므로, 그 변경을 알림으로 잡아 KVS에 밀어넣고
///    (push), 원격 변경이 오면 UserDefaults에 반영한다(pull). 기존 코드는 손댈 필요가 없다.
///
/// 3. **없어도 앱은 그대로 동작한다.** KVS entitlement가 없거나 iCloud 계정이 없으면
///    동기화만 조용히 멈추고 로컬 설정은 정상 동작한다.
final class CloudSyncedDefaults {

    static let shared = CloudSyncedDefaults()

    private init() {}

    // MARK: - 동기화 대상

    /// ⚠️ 여기 없는 키는 동기화되지 않는다. 추가 전에 "이 값이 기기마다 달라야 하나?"를 먼저 묻자.
    ///
    /// 의도적으로 **제외한** 키들:
    /// - `sheetMusicChipScale`, `sectionPinSize` — 화면 크기에 맞춰 조정하는 값
    /// - `setlistDetailLayout` — iPad/iPhone 레이아웃 선택
    /// - `hasCompletedOnboarding` — 설치 상태
    /// - `cloudKitContainerInitFailed/Error` — 기기별 진단 정보
    /// - AppReviewManager 카운터 — 기기별 리뷰 유도 상태
    static let syncedKeys: Set<String> = [
        // PDF 내보내기 — 피드백 5번의 직접 요청
        "pdf_include_setlist_title",
        "pdf_include_performance_date",
        "pdf_include_setlist_notes",
        "pdf_include_song_number",
        "pdf_include_song_title",
        "pdf_include_key",
        "pdf_include_tempo",
        "pdf_include_time_signature",
        "pdf_include_song_structure",
        "pdf_include_song_notes",
        "pdf_pin_size_multiplier",
        "pdfExportLayout",

        // 목록 취향
        "songListSortOption",
        "songListShowFavoritesOnly",
        "setlistListSortOption",
        "setlistListShowFavoritesOnly",
        "setlistFolderLayout",
        "teamLibrarySongSort",
        "teamLibrarySetlistSort",

        // 공유 기본값
        "shareIncludeAnnotations",
        "shareIncludePins",

        // 동작·외관 취향
        "chordPickerAutoSound",
        "chordSoundHintDismissed",
        "appTheme",
    ]

    /// 원격 변경이 UserDefaults에 반영된 뒤 게시된다.
    /// @AppStorage는 자동 갱신되지만, UserDefaults를 직접 읽어 캐시하는 객체
    /// (PDFExportSettings 등)는 이 알림을 받아 다시 로드해야 한다.
    static let didApplyRemoteChanges = Notification.Name("musicon.cloudSyncedDefaults.didApplyRemoteChanges")

    // MARK: - State

    private let store = NSUbiquitousKeyValueStore.default
    private var isStarted = false

    /// pull이 UserDefaults를 건드리면 didChangeNotification이 다시 울린다.
    /// 그대로 두면 pull → push → pull 루프가 된다.
    /// 아래 상태는 전부 메인에서만 읽고 쓴다.
    private var isApplyingRemoteChange = false

    // MARK: - Lifecycle

    func start() {
        guard !isStarted else { return }
        isStarted = true

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(remoteStoreChanged(_:)),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(localDefaultsChanged),
            name: UserDefaults.didChangeNotification,
            object: nil
        )

        store.synchronize()

        // 최초 1회: 원격에 있는데 로컬에 없는 값을 받아온다.
        // 새 기기에서 기존 설정을 그대로 물려받는 경로다.
        applyRemoteValues(for: Self.syncedKeys, overwriteExisting: false)

        // 로컬에만 있는 값은 올려둔다.
        pushLocalValues()
    }

    /// 포그라운드 복귀 시 호출. KVS는 동기화를 보장하지 않으므로 명시적으로 재촉한다.
    func refresh() {
        guard isStarted else { return }
        store.synchronize()
    }

    // MARK: - Push (로컬 → 원격)

    /// UserDefaults.didChangeNotification은 매우 자주, 알림을 만든 스레드에서 온다.
    /// 상태 플래그 경쟁을 피하려고 항상 메인으로 넘긴다.
    /// pushLocalValues는 바뀐 값이 없으면 아무것도 하지 않으므로 잦은 호출은 문제되지 않는다.
    @objc private func localDefaultsChanged() {
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.isApplyingRemoteChange else { return }
            self.pushLocalValues()
        }
    }

    private func pushLocalValues() {
        let defaults = UserDefaults.standard
        var changed = false

        for key in Self.syncedKeys {
            guard let localValue = defaults.object(forKey: key) else { continue }
            let remoteValue = store.object(forKey: key)
            if !isEqual(localValue, remoteValue) {
                store.set(localValue, forKey: key)
                changed = true
            }
        }

        if changed { store.synchronize() }
    }

    // MARK: - Pull (원격 → 로컬)

    @objc private func remoteStoreChanged(_ note: Notification) {
        // 이 알림도 백그라운드 스레드로 올 수 있다. UI가 보는 UserDefaults를 건드리므로 메인에서 처리.
        let reason = note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
        let changedKeys = note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            // 계정이 바뀌면 원격 값 전체를 신뢰하고 받는다.
            if reason == NSUbiquitousKeyValueStoreAccountChange {
                self.applyRemoteValues(for: Self.syncedKeys, overwriteExisting: true)
                return
            }

            let keys = Set(changedKeys ?? []).intersection(Self.syncedKeys)
            guard !keys.isEmpty else { return }

            self.applyRemoteValues(for: keys, overwriteExisting: true)
        }
    }

    private func applyRemoteValues(for keys: Set<String>, overwriteExisting: Bool) {
        let defaults = UserDefaults.standard
        var applied = false

        isApplyingRemoteChange = true
        for key in keys {
            guard let remoteValue = store.object(forKey: key) else { continue }
            if !overwriteExisting && defaults.object(forKey: key) != nil { continue }
            if isEqual(defaults.object(forKey: key), remoteValue) { continue }

            defaults.set(remoteValue, forKey: key)
            applied = true
        }
        isApplyingRemoteChange = false

        if applied {
            NotificationCenter.default.post(name: Self.didApplyRemoteChanges, object: nil)
        }
    }

    // MARK: - Helpers

    /// KVS에 들어가는 값은 plist 타입(Bool/Int/Double/String/Data/Array/Dictionary)뿐이라
    /// NSObject 비교로 충분하다.
    private func isEqual(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): return true
        case let (l as NSObject, r as NSObject): return l.isEqual(r)
        default: return false
        }
    }
}
