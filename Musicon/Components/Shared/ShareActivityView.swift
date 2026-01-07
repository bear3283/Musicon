//
//  ShareActivityView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-06.
//  UIActivityViewController wrapper for sharing links
//

import SwiftUI
import UIKit

/// SwiftUI wrapper for UIActivityViewController
/// Presents iOS standard activity/sharing sheet
struct ShareActivityView: UIViewControllerRepresentable {

    let activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil
    var onComplete: ((Bool) -> Void)?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )

        // 카카오톡이 자동으로 포함됩니다
        // 메시지, 메일, 복사, Safari로 열기 등도 자동 포함

        controller.completionWithItemsHandler = { activityType, completed, returnedItems, error in
            if let error = error {
                print("❌ Share activity error: \(error.localizedDescription)")
            }

            if completed {
                print("✅ Share completed via: \(activityType?.rawValue ?? "unknown")")
            } else {
                print("⚠️ Share cancelled")
            }

            onComplete?(completed)
        }

        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No updates needed
    }
}
