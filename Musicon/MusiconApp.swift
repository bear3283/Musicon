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
    @State private var shareMetadata: CKShare.Metadata?
    @State private var showingAcceptShare = false
    @State private var showingImportAlert = false
    @State private var importSlug: String?  // Changed from importToken to support new readable format
    @State private var importType: SharedEntityType?
    @State private var importError: Error?
    /// UI Test / 스크린샷 자동화 모드 (in-memory + CloudKit off + 샘플 데이터 시딩)
    static let isUITestMode: Bool = ProcessInfo.processInfo.arguments.contains("-UITestMode")
    #if DEBUG
    /// DEBUG 전용 런타임 언어 전환 (스크린샷 촬영용)
    @StateObject private var debugLanguage = DebugLanguageManager.shared
    #endif

    var sharedModelContainer: ModelContainer = {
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
                        SampleDataLoader.populateIfNeeded(sharedModelContainer.mainContext)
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
                }
                .onChange(of: scenePhase) { _, newPhase in
                    // 백그라운드 → 포어그라운드 진입 시 iCloud 계정 상태 재확인
                    // (사용자가 설정에서 iCloud 로그인/로그아웃 후 앱 복귀 케이스)
                    if newPhase == .active {
                        Task {
                            await CloudKitManager.shared.checkAccountStatus()
                        }
                    }
                }
                .onOpenURL { url in
                    handleIncomingURL(url)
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
                #if DEBUG
                // DEBUG 언어 전환: locale 적용 + 변경 시 전체 트리 리빌드로 문자열 갱신
                .environment(\.locale, debugLanguage.locale)
                .id(debugLanguage.refreshID)
                #endif
        }
        .modelContainer(sharedModelContainer)
    }

    // MARK: - URL Handling

    private func handleIncomingURL(_ url: URL) {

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

    @MainActor
    private func importSharedContent() async {
        guard let slug = importSlug,
              let type = importType else {
            return
        }

        do {
            let modelContext = sharedModelContainer.mainContext

            switch type {
            case .song:
                _ = try await CloudKitSharingService.shared.importSongFromPublic(
                    slug: slug,
                    into: modelContext
                )

            case .setlist:
                _ = try await CloudKitSharingService.shared.importSetlistFromPublic(
                    slug: slug,
                    into: modelContext
                )

            case .songBundle:
                _ = try await CloudKitSharingService.shared.importSongBundleFromPublic(
                    slug: slug,
                    into: modelContext
                )

            case .setlistBundle:
                _ = try await CloudKitSharingService.shared.importSetlistBundleFromPublic(
                    slug: slug,
                    into: modelContext
                )
            }

            // Reset state
            importSlug = nil
            importType = nil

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


            Task { @MainActor in
                self.shareMetadata = metadata
                self.showingAcceptShare = true
            }
        }
    }
}
