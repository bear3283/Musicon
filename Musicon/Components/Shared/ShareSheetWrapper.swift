//
//  ShareSheetWrapper.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  UICloudSharingController wrapper for SwiftUI
//

import SwiftUI
import CloudKit

/// SwiftUI wrapper for UICloudSharingController
/// Presents iOS standard sharing UI for CloudKit shares
struct ShareSheetWrapper: UIViewControllerRepresentable {

    let share: CKShare
    let container: CKContainer
    var onDismiss: (() -> Void)?

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: UICloudSharingController, context: Context) {
        // No updates needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDismiss: onDismiss)
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, UICloudSharingControllerDelegate {
        var onDismiss: (() -> Void)?

        init(onDismiss: (() -> Void)?) {
            self.onDismiss = onDismiss
        }

        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {
            print("❌ Failed to save share: \(error.localizedDescription)")
        }

        func itemTitle(for csc: UICloudSharingController) -> String? {
            return csc.share?.value(forKey: CKShare.SystemFieldKey.title) as? String
        }

        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
            print("⚠️ User stopped sharing")
            onDismiss?()
        }

        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
            print("✅ Share saved successfully")
        }
    }
}

// Alternative wrapper removed - using direct share presentation only
