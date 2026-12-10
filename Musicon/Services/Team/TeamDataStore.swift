//
//  TeamDataStore.swift
//  Musicon
//
//  저장소 B — 팀 데이터 전용 SwiftData ModelContainer (개인 데이터 저장소 A와 완전 분리).
//
//  P1: cloudKitDatabase: .none (로컬 전용). 개인 데이터 저장소(.automatic)를 절대 건드리지
//  않음으로써 v1.4 유실 사고 위험을 격리. P2에서 이 저장소를 CKShare 비공개 공유 영역으로
//  CKSyncEngine 수동 동기화.
//
//  See: claudedocs/WORSHIP_TEAM_DESIGN.md §2.2
//

import Foundation
import SwiftData

@MainActor
enum TeamDataStore {

    /// 팀 데이터 전용 컨테이너. 찬양팀 탭 서브트리에 .modelContainer(...)로 주입.
    static let container: ModelContainer = {
        let schema = Schema([
            WorshipTeam.self,
            TeamMembership.self,
            TeamFolder.self,
            TeamSong.self,
            TeamSetlist.self,
            TeamSetlistItem.self,
            TeamChangeLogEntry.self,
            TeamEditRequest.self
        ])

        // UI Test 모드: in-memory
        let inMemory = ProcessInfo.processInfo.arguments.contains("-UITestMode")

        // P1: CloudKit 미연동. 로컬 전용 저장.
        let config = ModelConfiguration(
            "TeamStore",
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // 팀 저장소 실패는 개인 데이터에 영향 없음. in-memory로 폴백하여 앱 기동 보장.
            let fallback = ModelConfiguration(
                "TeamStore",
                schema: schema,
                isStoredInMemoryOnly: true,
                allowsSave: true,
                cloudKitDatabase: .none
            )
            do {
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("Could not create Team ModelContainer: \(error)")
            }
        }
    }()
}

import SwiftUI

extension View {
    /// 팀 화면에 저장소 B를 주입. **push되는 모든 팀 화면의 목적지에 붙일 것.**
    /// iPad(NavigationSplitView 안 공용 NavigationStack)에서는 push된 화면이 부모가 아니라
    /// 스플릿뷰 위쪽(앱 루트 = 개인 저장소 A)의 환경을 받는다 → 팀 상세에서 멤버가 0명으로 보여
    /// '팀원 초대'·'내 곡/콘티 추가' 버튼이 사라졌던 원인(2.8.0 iPad 리뷰). iPhone엔 무해.
    func teamStore() -> some View {
        modelContainer(TeamDataStore.container)
    }
}
