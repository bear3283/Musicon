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
    @State private var importSlug: String?  // Changed from importToken to support new readable format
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
            ShareMetadata.self,  // Track shared items metadata
            // MARK: - Organization & Management (Phase 1-2)
            Tag.self,  // 태그 시스템
            Folder.self  // 폴더 시스템 (Phase 2)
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
                .alert(importAlertTitle, isPresented: $showingImportAlert, presenting: importType) { type in
                    Button("취소", role: .cancel) {
                        importSlug = nil
                        importType = nil
                    }
                    Button("가져오기") {
                        Task {
                            await importSharedContent()
                        }
                    }
                } message: { type in
                    // Display readable URL if available
                    if let slug = importSlug {
                        let decodedSlug = ShareURLHelper.decodeURLString(slug)
                        Text("\(importTypeDisplayName(type)): \(decodedSlug)\n\n내 라이브러리에 가져오시겠습니까?")
                    } else {
                        Text("이 \(importTypeDisplayName(type))을(를) 내 라이브러리에 가져오시겠습니까?")
                    }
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

        // Use ShareURLHelper to parse the URL
        let (slug, isLegacy) = ShareURLHelper.parseShareURL(url)

        guard let slug = slug else {
            print("❌ Failed to extract slug from URL")
            return
        }

        print("🔑 Extracted slug: \(slug)")
        print("📋 Format: \(isLegacy ? "Legacy UUID" : "New readable format")")

        if !isLegacy {
            // Decode and display readable format for logging
            let decodedSlug = ShareURLHelper.decodeURLString(slug)
            print("📖 Readable: \(decodedSlug)")
        }

        // Determine content type
        Task { @MainActor in
            do {
                let contentType = try await CloudKitSharingService.shared.getSharedContentType(slug: slug)
                print("✅ Content type: \(contentType.rawValue)")

                // Store slug and type, then show confirmation alert
                self.importSlug = slug
                self.importType = contentType
                self.showingImportAlert = true
            } catch {
                print("❌ Failed to determine content type: \(error.localizedDescription)")
                self.importError = error
            }
        }
    }

    // MARK: - Import Helpers

    private var importAlertTitle: String {
        switch importType {
        case .song:
            return "곡 가져오기"
        case .setlist:
            return "콘티 가져오기"
        case .songBundle:
            return "곡 모음 가져오기"
        case .none:
            return "가져오기"
        }
    }

    private func importTypeDisplayName(_ type: SharedEntityType) -> String {
        switch type {
        case .song:
            return "곡"
        case .setlist:
            return "콘티"
        case .songBundle:
            return "곡 모음"
        }
    }

    @MainActor
    private func importSharedContent() async {
        guard let slug = importSlug,
              let type = importType else {
            print("❌ No slug or type available")
            return
        }

        do {
            let modelContext = sharedModelContainer.mainContext

            switch type {
            case .song:
                print("📥 Importing song...")
                let song = try await CloudKitSharingService.shared.importSongFromPublic(
                    slug: slug,
                    into: modelContext
                )
                print("✅ Song imported: \(song.title)")

            case .setlist:
                print("📥 Importing setlist...")
                let setlist = try await CloudKitSharingService.shared.importSetlistFromPublic(
                    slug: slug,
                    into: modelContext
                )
                print("✅ Setlist imported: \(setlist.title)")

            case .songBundle:
                print("📥 Importing song bundle...")
                let songs = try await CloudKitSharingService.shared.importSongBundleFromPublic(
                    slug: slug,
                    into: modelContext
                )
                print("✅ Song bundle imported: \(songs.count) songs")
            }

            // Reset state
            importSlug = nil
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
