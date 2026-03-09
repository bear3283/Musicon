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
        ])

        // CloudKit 환경별 설정
        #if DEBUG
        // Development 환경 (시뮬레이터/디버그 빌드)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        #else
        // Production 환경 (TestFlight/App Store)
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        #endif

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: cloudKitConfig
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            return container
        } catch {
            // CloudKit 초기화 실패 시 로컬 전용으로 폴백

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
                    // iCloud 계정 상태 확인
                    Task {
                        await CloudKitManager.shared.checkAccountStatus()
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
            // Decode and display readable format for logging
            let decodedSlug = ShareURLHelper.decodeURLString(slug)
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
            return
        }

        do {
            let modelContext = sharedModelContainer.mainContext

            switch type {
            case .song:
                let song = try await CloudKitSharingService.shared.importSongFromPublic(
                    slug: slug,
                    into: modelContext
                )

            case .setlist:
                let setlist = try await CloudKitSharingService.shared.importSetlistFromPublic(
                    slug: slug,
                    into: modelContext
                )

            case .songBundle:
                let songs = try await CloudKitSharingService.shared.importSongBundleFromPublic(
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
        container.fetchShareMetadata(with: url) { metadata, error in
            if let error = error {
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
