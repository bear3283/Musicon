//
//  TeamPushDelegate.swift
//  Musicon
//
//  찬양팀 실시간 동기화 (I4) — CloudKit silent push 수신용 AppDelegate.
//  SwiftUI 앱에 @UIApplicationDelegateAdaptor로 연결. 구독(team-*) 알림 수신 시 팀 동기화.
//  APNs Capability·remote-notification 백그라운드 모드는 이미 설정됨(entitlements/Info.plist).
//

import UIKit
import CloudKit
import SwiftData

final class TeamPushDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // silent push 수신을 위해 원격 알림 등록(권한 팝업 없음 — content-available)
        application.registerForRemoteNotifications()
        return true
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any]
    ) async -> UIBackgroundFetchResult {
        guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo) else {
            return .noData
        }
        let handled = await TeamSyncService.shared.handleRemoteNotification(
            subscriptionID: notification.subscriptionID
        )
        return handled ? .newData : .noData
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        // 시뮬레이터/미로그인 등 — 무해(실시간만 비활성, 수동 동기화는 유지)
        print("[TeamPush] remote notification register failed: \(error.localizedDescription)")
    }

    // MARK: - CKShare 수락 (표준 진입점)

    /// 메시지/메일 등에서 공유를 수락하면 iOS가 이 메서드를 호출(onOpenURL 아님).
    /// 팀 공유(zone-wide + team- 존)면 팀 수락 경로, 아니면 개인 곡/콘티 공유 경로로 전달.
    func application(
        _ application: UIApplication,
        userDidAcceptCloudKitShareWith metadata: CKShare.Metadata
    ) {
        // scene 기반이 아닌 경우의 폴백(SwiftUI 앱은 대부분 아래 Scene Delegate로 전달됨).
        MusiconShareAcceptor.handle(metadata)
    }

    // MARK: - Scene 연결 (CKShare 수락 콜백 수신용 Scene Delegate 지정)

    /// SwiftUI 앱은 scene 기반이라 application(_:userDidAcceptCloudKitShareWith:)가 호출되지 않는다.
    /// 커스텀 Scene Delegate를 지정해 windowScene(_:userDidAcceptCloudKitShareWith:)로 수락을 받는다.
    /// 이게 없으면 참가자가 '열기'를 눌러도 수락이 완료되지 않고 '초대됨'에 머무름(실측 원인).
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = MusiconSceneDelegate.self
        return config
    }
}

/// CKShare 수락 콜백 수신용 Scene Delegate.
/// ⚠️ 윈도우는 SwiftUI(WindowGroup)가 관리 — 여기서 window를 생성/설정하지 않는다.
final class MusiconSceneDelegate: UIResponder, UIWindowSceneDelegate {

    /// 콜드 런치: 앱이 꺼진 상태에서 공유 링크로 실행될 때 메타데이터가 여기로 온다.
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        if let metadata = connectionOptions.cloudKitShareMetadata {
            MusiconShareAcceptor.handle(metadata)
        }
    }

    /// 웜 런치: 앱 실행 중 공유를 수락할 때.
    func windowScene(
        _ windowScene: UIWindowScene,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        MusiconShareAcceptor.handle(cloudKitShareMetadata)
    }
}

/// 수락된 공유 메타데이터 라우팅(팀 공유 → 팀 수락 / 개인 곡·콘티 공유 → 수락 시트).
enum MusiconShareAcceptor {
    static func handle(_ metadata: CKShare.Metadata) {
        let isZoneWide = metadata.share.recordID.recordName == CKRecordNameZoneWideShare
        let isTeamZone = metadata.share.recordID.zoneID.zoneName.hasPrefix("team-")
        if isZoneWide && isTeamZone {
            // 찬양팀 초대 수락 — 성공/실패 알림은 acceptShare 내부에서 발신(팀 이름·에러 포함).
            Task { @MainActor in
                await TeamSyncService.shared.acceptShare(metadata, context: TeamDataStore.container.mainContext)
            }
        } else {
            // 개인 곡/콘티 공유 — MusiconApp의 수락 시트로 전달.
            NotificationCenter.default.post(name: .musiconCloudKitShareReceived, object: metadata)
        }
    }
}

extension Notification.Name {
    /// 팀 초대 수락 완료 → 팀 목록 갱신 + 알럿 (userInfo["teamName"])
    static let musiconTeamShareAccepted = Notification.Name("musiconTeamShareAccepted")
    /// 팀 초대 수락 실패 → 에러 알럿 (userInfo["error"])
    static let musiconTeamShareFailed = Notification.Name("musiconTeamShareFailed")
    /// 개인 곡/콘티 CKShare 수락 메타데이터 수신 → MusiconApp이 수락 시트 표시
    static let musiconCloudKitShareReceived = Notification.Name("musiconCloudKitShareReceived")
}
