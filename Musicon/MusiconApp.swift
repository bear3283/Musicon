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
        }
        .modelContainer(sharedModelContainer)
    }

    // MARK: - CloudKit Share URL Handling

    private func handleIncomingURL(_ url: URL) {
        // Check if this is a CloudKit share URL
        guard url.scheme == "https" || url.scheme == "http",
              url.host?.contains("icloud.com") == true else {
            print("⚠️ Not a CloudKit share URL")
            return
        }

        print("🔗 Processing CloudKit share URL...")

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
