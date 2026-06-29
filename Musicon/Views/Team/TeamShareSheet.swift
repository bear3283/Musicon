//
//  TeamShareSheet.swift
//  Musicon
//
//  팀 초대 시트 (P2c) — UICloudSharingController를 SwiftUI로 래핑.
//  소유자가 CKShare를 만들어 메시지/메일/링크로 팀원을 초대. 권한(읽기/쓰기) 설정 가능.
//

import SwiftUI
import CloudKit
import UIKit

struct TeamShareSheet: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    let teamName: String

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        // 권한 모델(I1/I2): 비공개(.allowPrivate, 초대받은 사람만) + 읽기쓰기(.allowReadWrite)만 허용.
        // readOnly를 빼는 이유 — 팀원도 본인 멤버십·수정요청·코멘트를 shared DB에 써야 하므로
        // readOnly로 초대되면 그 기능이 깨진다. 세부 권한(편집/삭제/관리)은 앱 RBAC(TeamPermission)가
        // 제어한다. CloudKit은 "팀 멤버만 접근"까지만 강제하고, 그 안의 역할 제어는 앱 신뢰 모델.
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: UICloudSharingController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(teamName: teamName) }

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        let teamName: String
        init(teamName: String) { self.teamName = teamName }

        func itemTitle(for csc: UICloudSharingController) -> String? { teamName }

        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {
            print("[TeamShare] ❌ failed to save share: \(error.localizedDescription)")
        }

        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
            print("[TeamShare] share saved")
        }

        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
            print("[TeamShare] stopped sharing")
        }
    }
}
