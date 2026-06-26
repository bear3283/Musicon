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
}
