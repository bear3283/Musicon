//
//  MusiconApp.swift
//  Musicon
//
//  Created by bear on 10/11/25.
//

import SwiftUI
import SwiftData
import CloudKit

@main
struct MusiconApp: App {
    @Environment(\.scenePhase) private var scenePhase
    // 찬양팀 실시간 동기화(I4): CloudKit silent push 수신용 AppDelegate
    @UIApplicationDelegateAdaptor(TeamPushDelegate.self) private var teamPushDelegate
    @State private var shareMetadata: CKShare.Metadata?
    @State private var showingAcceptShare = false
    @State private var showingImportAlert = false
    @State private var importSlug: String?  // Changed from importToken to support new readable format
    @State private var importType: SharedEntityType?
    @State private var importError: Error?
    @State private var importSuccessType: SharedEntityType?  // 가져오기 완료 알럿 + 목록 이동용
    @State private var importSuccessMessage: String?  // 가져온 항목 이름 요약
    @State private var pendingMusiconFile: URL?       // 메신저·파일 앱에서 연 .musicon (가져오기 확인 대기)
    @State private var musiconImportResult: String?   // .musicon 가져오기 결과/오류 문구
    /// UI Test / 스크린샷 자동화 모드 (in-memory + CloudKit off + 샘플 데이터 시딩)
    static let isUITestMode: Bool = ProcessInfo.processInfo.arguments.contains("-UITestMode")
    #if DEBUG
    /// DEBUG 전용 런타임 언어 전환 (스크린샷 촬영용)
    @StateObject private var debugLanguage = DebugLanguageManager.shared
    #endif

    // static: 찬양팀 탭(저장소 B 환경)에서도 개인 데이터(저장소 A)에 접근하기 위해 타입 레벨로 노출.
    // 컨테이너 생성 로직은 변경 없음 — 단지 인스턴스 → 타입 레벨(데이터 영향 없음).
    static let sharedModelContainer: ModelContainer = {
        // ⚠️⚠️⚠️ CRITICAL WARNING: SwiftData Schema Management ⚠️⚠️⚠️
        //
        // NEVER modify this Schema without understanding migration impact!
        // Changes to this list can cause COMPLETE DATA LOSS for users.
        //
        // DANGEROUS OPERATIONS:
        // ❌ Removing models from Schema → Data loss
        // ❌ Renaming model classes → Migration failure
        // ❌ Changing @Attribute properties → Storage incompatibility
        // ❌ Modifying @Relationship rules → Cascade delete issues
        //
        // SAFE OPERATIONS:
        // ✅ Adding NEW models to Schema
        // ✅ Adding NEW optional properties to existing models
        // ✅ Commenting out models ONLY if they were never deployed
        //
        // See: claudedocs/DATABASE_MIGRATION_GUIDE.md for safe migration practices
        let schema = Schema([
            Song.self,
            SongSection.self,
            Setlist.self,
            SetlistItem.self,
            SetlistItemSection.self,
            CustomSectionType.self,
            SectionDefault.self,
            SectionTemplate.self,
            TemplateSectionItem.self,
            // MARK: - CloudKit Sharing
            ShareMetadata.self,  // Track shared items metadata
            // MARK: - Organization & Management (Phase 1-2)
            Tag.self,  // 태그 시스템
            Folder.self,  // 폴더 시스템 (Phase 2)
            // MARK: - Chord
            SavedChord.self  // 저장된 코드 (코드표, 분수 코드, 추천 진행 북마크)
        ])

        // CloudKit 환경별 설정
        #if DEBUG
        // Development 환경 (시뮬레이터/디버그 빌드)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        #else
        // Production 환경 (TestFlight/App Store)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        #endif

        // UI Test 모드: in-memory + CloudKit 비활성화 (실제 사용자 데이터에 영향 없음)
        let uiTestMode = ProcessInfo.processInfo.arguments.contains("-UITestMode")

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: uiTestMode,
            allowsSave: true,
            cloudKitDatabase: uiTestMode ? .none : cloudKitConfig
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            // 성공 시 이전 실패 플래그 제거 (복구된 경우)
            UserDefaults.standard.removeObject(forKey: "cloudKitContainerInitFailed")
            UserDefaults.standard.removeObject(forKey: "cloudKitContainerInitError")
            return container
        } catch {
            // CloudKit 초기화 실패 시 로컬 전용으로 폴백
            // 플래그는 다음 성공 시까지 유지됨 (반복 실패 시에도 사용자에게 계속 표시)
            UserDefaults.standard.set(true, forKey: "cloudKitContainerInitFailed")
            UserDefaults.standard.set(error.localizedDescription, forKey: "cloudKitContainerInitError")

            let fallbackConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true,
                cloudKitDatabase: .none
            )

            do {
                let container = try ModelContainer(for: schema, configurations: [fallbackConfig])
                return container
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear {
                    // 전역: 텍스트 필드 밖 탭 시 키보드 내림
                    DispatchQueue.main.async {
                        UIApplication.shared.enableKeyboardDismissOnTap()
                    }
                    // UI Test 모드: 샘플 데이터 시딩
                    if Self.isUITestMode {
                        SampleDataLoader.populateIfNeeded(Self.sharedModelContainer.mainContext)
                    }
                    // 설정 기기 간 동기화 (UI Test 모드에서는 실제 iCloud를 건드리지 않는다)
                    if !Self.isUITestMode {
                        CloudSyncedDefaults.shared.start()
                    }
                    // CloudKit 컨테이너 초기화 실패 여부 확인 (성공할 때까지 플래그 유지)
                    if UserDefaults.standard.bool(forKey: "cloudKitContainerInitFailed") {
                        CloudKitManager.shared.isContainerUsingCloudKit = false
                        CloudKitManager.shared.containerInitErrorDescription =
                            UserDefaults.standard.string(forKey: "cloudKitContainerInitError")
                        // 플래그는 여기서 제거하지 않음 — 다음 성공적인 초기화 시에만 제거됨
                    }
                    // iCloud 계정 상태 확인
                    Task {
                        await CloudKitManager.shared.checkAccountStatus()
                    }
                    // 찬양팀: CloudKit 사용자 ID 확보(C1) + 실시간 동기화 구독 등록(I4)
                    Task {
                        await TeamCurrentUser.bootstrapCloudID()
                        await TeamSyncService.shared.registerSubscriptions()
                    }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    // 백그라운드 → 포어그라운드 진입 시 iCloud 계정 상태 재확인
                    // (사용자가 설정에서 iCloud 로그인/로그아웃 후 앱 복귀 케이스)
                    if newPhase == .active {
                        Task {
                            await CloudKitManager.shared.checkAccountStatus()
                        }
                        // KVS는 동기화 시점을 보장하지 않는다. 복귀할 때마다 재촉한다.
                        CloudSyncedDefaults.shared.refresh()
                    }
                }
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
                // 개인 곡/콘티 CKShare 수락(표준 진입점 userDidAcceptCloudKitShareWith → AppDelegate에서 전달)
                .onReceive(NotificationCenter.default.publisher(for: .musiconCloudKitShareReceived)) { note in
                    if let metadata = note.object as? CKShare.Metadata {
                        shareMetadata = metadata
                        showingAcceptShare = true
                    }
                }
                .sheet(isPresented: $showingAcceptShare) {
                    if let metadata = shareMetadata {
                        AcceptShareView(metadata: metadata)
                    }
                }
                .alert(importAlertTitle, isPresented: $showingImportAlert, presenting: importType) { type in
                    Button(LocalizedString.actionCancel.localized, role: .cancel) {
                        importSlug = nil
                        importType = nil
                    }
                    Button(LocalizedString.importConfirmAction.localized) {
                        Task {
                            await importSharedContent()
                        }
                    }
                } message: { type in
                    // Display readable URL if available
                    if let slug = importSlug {
                        let decodedSlug = ShareURLHelper.decodeURLString(slug)
                        Text(LocalizedString.importAlertMessage.localized(importTypeDisplayName(type), decodedSlug))
                    } else {
                        Text(LocalizedString.importAlertMessageSingle.localized(importTypeDisplayName(type)))
                    }
                }
                .alert(LocalizedString.importErrorAlertTitle.localized, isPresented: .constant(importError != nil)) {
                    Button(LocalizedString.importErrorConfirm.localized, role: .cancel) {
                        importError = nil
                    }
                } message: {
                    if let error = importError {
                        Text(error.localizedDescription)
                    }
                }
                .alert(LocalizedString.importSuccessTitle.localized, isPresented: Binding(
                    get: { importSuccessType != nil },
                    set: { if !$0 { importSuccessType = nil } }
                ), presenting: importSuccessType) { type in
                    Button(LocalizedString.actionConfirm.localized) {
                        let toSongs = (type == .song || type == .songBundle)
                        NotificationCenter.default.post(
                            name: .musiconNavigateToList,
                            object: nil,
                            userInfo: ["songs": toSongs]
                        )
                        importSuccessType = nil
                        importSuccessMessage = nil
                    }
                } message: { type in
                    let toSongs = (type == .song || type == .songBundle)
                    let dest = toSongs ? LocalizedString.importGoToSongs.localized : LocalizedString.importGoToSetlists.localized
                    let names = importSuccessMessage.map { "\($0)\n\n" } ?? ""
                    Text("\(names)가져오기가 완료되었습니다. \(dest)")
                }
                .alert(LocalizedString.importMusiconConfirmTitle.localized, isPresented: Binding(
                    get: { pendingMusiconFile != nil },
                    set: { if !$0 { pendingMusiconFile = nil } }
                ), presenting: pendingMusiconFile) { url in
                    Button(LocalizedString.actionCancel.localized, role: .cancel) { pendingMusiconFile = nil }
                    Button(LocalizedString.importConfirmAction.localized) { importMusiconFile(url) }
                } message: { url in
                    Text(LocalizedString.importMusiconConfirmMessage.localized(url.lastPathComponent))
                }
                .alert(LocalizedString.importMusiconConfirmTitle.localized, isPresented: Binding(
                    get: { musiconImportResult != nil },
                    set: { if !$0 { musiconImportResult = nil } }
                )) {
                    Button(LocalizedString.actionConfirm.localized) { musiconImportResult = nil }
                } message: {
                    Text(musiconImportResult ?? "")
                }
                #if DEBUG
                // DEBUG 언어 전환: locale 적용 + 변경 시 전체 트리 리빌드로 문자열 갱신
                .environment(\.locale, debugLanguage.locale)
                .id(debugLanguage.refreshID)
                #endif
        }
        .modelContainer(Self.sharedModelContainer)
    }

    // MARK: - URL Handling

    private func handleIncomingURL(_ url: URL) {

        // 안드로이드/iOS 콘티곰이 내보낸 .musicon 파일 (메신저·메일·파일 앱에서 '콘티곰으로 열기')
        if url.isFileURL && url.pathExtension.lowercased() == "musicon" {
            pendingMusiconFile = url
            return
        }

        // Check if this is a Public Database share URL (musicon://share/TOKEN or https://musicon.app/share/TOKEN)
        if (url.scheme == "musicon" || url.scheme == "https") &&
           (url.host == "share" || url.host == "musicon.app") {
            handlePublicShareURL(url)
            return
        }

        // Check if this is a legacy CloudKit share URL (CKShare)
        if (url.scheme == "https" || url.scheme == "http") &&
           url.host?.contains("icloud.com") == true {
            handleCloudKitShareURL(url)
            return
        }

    }

    private func importMusiconFile(_ url: URL) {
        pendingMusiconFile = nil
        do {
            let summary = try MusiconFileImporter.importFile(at: url, into: Self.sharedModelContainer.mainContext)
            musiconImportResult = LocalizedString.importMusiconResult.localized(summary.songCount, summary.setlistCount)
            // 받은 편지함(Documents/Inbox) 사본은 가져온 뒤 정리
            if url.path.contains("/Inbox/") { try? FileManager.default.removeItem(at: url) }
        } catch {
            musiconImportResult = error.localizedDescription
        }
    }

    // MARK: - Public Database Share Handling

    private func handlePublicShareURL(_ url: URL) {

        // Use ShareURLHelper to parse the URL
        let (slug, isLegacy) = ShareURLHelper.parseShareURL(url)

        guard let slug = slug else {
            return
        }


        if !isLegacy {
            // URL is valid for processing
        }

        // Determine content type
        Task { @MainActor in
            do {
                let contentType = try await CloudKitSharingService.shared.getSharedContentType(slug: slug)

                // Store slug and type, then show confirmation alert
                self.importSlug = slug
                self.importType = contentType
                self.showingImportAlert = true
            } catch {
                self.importError = error
            }
        }
    }

    // MARK: - Import Helpers

    private var importAlertTitle: String {
        switch importType {
        case .song:
            return LocalizedString.importAlertTitleSong.localized
        case .setlist:
            return LocalizedString.importAlertTitleSetlist.localized
        case .songBundle, .setlistBundle:
            return LocalizedString.importAlertTitleBundle.localized
        case .none:
            return LocalizedString.importAlertTitle.localized
        }
    }

    private func importTypeDisplayName(_ type: SharedEntityType) -> String {
        switch type {
        case .song:
            return LocalizedString.importDisplayNameSong.localized
        case .setlist:
            return LocalizedString.importDisplayNameSetlist.localized
        case .songBundle:
            return LocalizedString.importDisplayNameBundle.localized
        case .setlistBundle:
            return LocalizedString.importDisplayNameSetlist.localized
        }
    }

    /// 콘티 1개 요약 — "• 콘티명" + 포함 곡 들여쓰기 목록
    @MainActor
    private func setlistSummary(_ setlist: Setlist) -> String {
        let items = (setlist.items ?? []).sorted { $0.order < $1.order }
        var lines = ["• \(setlist.title)"]
        lines += items.map { "   - \($0.title)" }
        return lines.joined(separator: "\n")
    }

    @MainActor
    private func importSharedContent() async {
        guard let slug = importSlug,
              let type = importType else {
            return
        }

        do {
            let modelContext = Self.sharedModelContainer.mainContext

            let summary: String
            switch type {
            case .song:
                let song = try await CloudKitSharingService.shared.importSongFromPublic(
                    slug: slug,
                    into: modelContext
                )
                summary = "• \(song.title)"

            case .setlist:
                let setlist = try await CloudKitSharingService.shared.importSetlistFromPublic(
                    slug: slug,
                    into: modelContext
                )
                summary = setlistSummary(setlist)

            case .songBundle:
                let songs = try await CloudKitSharingService.shared.importSongBundleFromPublic(
                    slug: slug,
                    into: modelContext
                )
                summary = songs.map { "• \($0.title)" }.joined(separator: "\n")

            case .setlistBundle:
                let setlists = try await CloudKitSharingService.shared.importSetlistBundleFromPublic(
                    slug: slug,
                    into: modelContext
                )
                summary = setlists.map { setlistSummary($0) }.joined(separator: "\n\n")
            }

            // Reset state + 완료 안내 (목록 이동 트리거)
            importSlug = nil
            importType = nil
            importSuccessType = type
            importSuccessMessage = summary

        } catch {
            importError = error
        }
    }

    // MARK: - Legacy CloudKit Share Handling (CKShare)

    private func handleCloudKitShareURL(_ url: URL) {

        let container = CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
        container.fetchShareMetadata(with: url) { metadata, fetchError in
            if fetchError != nil {
                return
            }

            guard let metadata = metadata else {
                return
            }

            // 찬양팀 공유(존 단위 + team- 존)면 팀 수락 경로로, 아니면 기존(개인 곡/콘티) 경로.
            let isZoneWide = metadata.share.recordID.recordName == CKRecordNameZoneWideShare
            let isTeamZone = metadata.share.recordID.zoneID.zoneName.hasPrefix("team-")

            Task { @MainActor in
                if isZoneWide && isTeamZone {
                    await TeamSyncService.shared.acceptShare(metadata, context: TeamDataStore.container.mainContext)
                } else {
                    self.shareMetadata = metadata
                    self.showingAcceptShare = true
                }
            }
        }
    }
}
