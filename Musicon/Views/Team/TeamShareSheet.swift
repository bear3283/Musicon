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
        controller.availablePermissions = [.allowReadWrite, .allowReadOnly, .allowPrivate]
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
