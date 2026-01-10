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
    @State private var shareMetadata: CKShare.Metadata?
    @State private var showingAcceptShare = false
    @State private var showingImportAlert = false
    @State private var importToken: String?
    @State private var importType: SharedEntityType?
    @State private var importError: Error?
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
            ShareMetadata.self  // Track shared items metadata
            // MARK: - Annotation System (moved to feature/annotation-system branch)
            // SheetMusicAnnotation.self,  // 섹션 스티커 배치 정보
            // SectionSticker.self          // 섹션 스티커
        ])

        // CloudKit 환경별 설정
        #if DEBUG
        // Development 환경 (시뮬레이터/디버그 빌드)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        print("🔧 개발 모드: CloudKit Development 환경 사용")
        #else
        // Production 환경 (TestFlight/App Store)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        print("🚀 프로덕션 모드: CloudKit Production 환경 사용")
        #endif

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: cloudKitConfig
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            print("✅ ModelContainer 생성 성공 (CloudKit 활성화)")
            return container
        } catch {
            // CloudKit 초기화 실패 시 로컬 전용으로 폴백
            print("⚠️ CloudKit 초기화 실패. 로컬 전용 모드로 실행합니다.")
            print("에러: \(error.localizedDescription)")

            let fallbackConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true,
                cloudKitDatabase: .none
            )

            do {
                let container = try ModelContainer(for: schema, configurations: [fallbackConfig])
                print("✅ ModelContainer 생성 성공 (로컬 전용 모드)")
                return container
            } catch {
                print("❌ 로컬 ModelContainer도 생성 실패:")
                print("에러: \(error.localizedDescription)")
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear {
                    // iCloud 계정 상태 확인
                    Task {
                        await CloudKitManager.shared.checkAccountStatus()
                    }
                }
                .onOpenURL { url in
                    print("📨 Received URL: \(url.absoluteString)")
                    handleIncomingURL(url)
                }
                .sheet(isPresented: $showingAcceptShare) {
                    if let metadata = shareMetadata {
                        AcceptShareView(metadata: metadata)
                    }
                }
                .alert("곡 가져오기", isPresented: $showingImportAlert, presenting: importType) { type in
                    Button("취소", role: .cancel) {
                        importToken = nil
                        importType = nil
                    }
                    Button("가져오기") {
                        Task {
                            await importSharedContent()
                        }
                    }
                } message: { type in
                    Text(type == .song ? "이 곡을 내 라이브러리에 가져오시겠습니까?" : "이 콘티를 내 라이브러리에 가져오시겠습니까?")
                }
                .alert("가져오기 오류", isPresented: .constant(importError != nil)) {
                    Button("확인", role: .cancel) {
                        importError = nil
                    }
                } message: {
                    if let error = importError {
                        Text(error.localizedDescription)
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }

    // MARK: - URL Handling

    private func handleIncomingURL(_ url: URL) {
        print("📨 Processing URL: \(url.absoluteString)")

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

        print("⚠️ Unknown URL format")
    }

    // MARK: - Public Database Share Handling

    private func handlePublicShareURL(_ url: URL) {
        print("🔗 Processing Public Database share URL...")
        print("   Scheme: \(url.scheme ?? "nil"), Host: \(url.host ?? "nil")")
        print("   Path components: \(url.pathComponents)")

        // Extract token based on URL format
        let token: String

        // Custom scheme: musicon://share/TOKEN
        if url.scheme == "musicon" && url.host == "share" {
            let pathComponents = url.pathComponents
            guard pathComponents.count >= 2 else {
                print("❌ Invalid custom URL format - missing token")
                return
            }
            token = pathComponents[1]
            print("🔑 Extracted token from custom scheme: \(token)")
        }
        // Universal link: https://musicon.app/share/TOKEN
        else if url.scheme == "https" && url.host == "musicon.app" {
            let pathComponents = url.pathComponents
            guard let tokenIndex = pathComponents.firstIndex(of: "share"),
                  tokenIndex + 1 < pathComponents.count else {
                print("❌ Invalid HTTPS URL format - share/token not found")
                return
            }
            token = pathComponents[tokenIndex + 1]
            print("🔑 Extracted token from universal link: \(token)")
        }
        else {
            print("❌ Unsupported URL format - scheme: \(url.scheme ?? "nil"), host: \(url.host ?? "nil")")
            return
        }

        // Determine content type
        Task { @MainActor in
            do {
                let contentType = try await CloudKitSharingService.shared.getSharedContentType(token: token)
                print("✅ Content type: \(contentType.rawValue)")

                // Store token and type, then show confirmation alert
                self.importToken = token
                self.importType = contentType
                self.showingImportAlert = true
            } catch {
                print("❌ Failed to determine content type: \(error.localizedDescription)")
                self.importError = error
            }
        }
    }

    @MainActor
    private func importSharedContent() async {
        guard let token = importToken,
              let type = importType else {
            print("❌ No token or type available")
            return
        }

        do {
            let modelContext = sharedModelContainer.mainContext

            switch type {
            case .song:
                print("📥 Importing song...")
                let song = try await CloudKitSharingService.shared.importSongFromPublic(
                    shareToken: token,
                    into: modelContext
                )
                print("✅ Song imported: \(song.title)")

            case .setlist:
                print("📥 Importing setlist...")
                let setlist = try await CloudKitSharingService.shared.importSetlistFromPublic(
                    shareToken: token,
                    into: modelContext
                )
                print("✅ Setlist imported: \(setlist.title)")
            }

            // Reset state
            importToken = nil
            importType = nil

        } catch {
            print("❌ Import failed: \(error.localizedDescription)")
            importError = error
        }
    }

    // MARK: - Legacy CloudKit Share Handling (CKShare)

    private func handleCloudKitShareURL(_ url: URL) {
        print("🔗 Processing legacy CloudKit share URL...")

        let container = CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
        container.fetchShareMetadata(with: url) { metadata, error in
            if let error = error {
                print("❌ Failed to fetch share metadata: \(error.localizedDescription)")
                return
            }

            guard let metadata = metadata else {
                print("❌ No metadata returned")
                return
            }

            print("✅ Share metadata fetched successfully")
            print("📦 Share type: \(metadata.rootRecordID.recordName)")

            Task { @MainActor in
                self.shareMetadata = metadata
                self.showingAcceptShare = true
            }
        }
    }
}
