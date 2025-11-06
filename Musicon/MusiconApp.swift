//
//  MusiconApp.swift
//  Musicon
//
//  Created by bear on 10/11/25.
//

import SwiftUI
import SwiftData

@main
struct MusiconApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Song.self,
            SongSection.self,
            Setlist.self,
            SetlistItem.self,
            SetlistItemSection.self,
            CustomSectionType.self,
            SectionDefault.self
        ])

        // CloudKit 환경별 설정
        // ⚠️ 임시로 모든 환경에서 CloudKit 비활성화
        // CloudKit 스키마 문제로 인해 앱 크래시 발생
        //
        // 해결 방법:
        // 1. Xcode > Product > Clean Build Folder
        // 2. 시뮬레이터/디바이스에서 앱 삭제
        // 3. CloudKit Dashboard에서 Development Schema 확인
        // 4. Schema 준비 완료 후 아래를 다시 활성화
        //
        // #if DEBUG
        // let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
        // #else
        // let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .none
        // #endif

        // 임시: 모든 환경에서 CloudKit 비활성화    
        let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .none

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: cloudKitConfig
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            // 더 자세한 에러 정보 출력
            print("❌ ModelContainer 생성 실패:")
            print("에러: \(error)")
            print("에러 설명: \(error.localizedDescription)")
            print("전체 에러 정보: \(String(describing: error))")
            fatalError("Could not create ModelContainer: \(error)")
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
        }
        .modelContainer(sharedModelContainer)
    }
}
