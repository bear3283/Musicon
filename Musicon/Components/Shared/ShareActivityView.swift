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
/// Presents iOS standard activity/sharing sheet with rich link metadata support
struct ShareActivityView: UIViewControllerRepresentable {

    let activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil
    var onComplete: ((Bool) -> Void)?

    /// Convenience initializer for sharing a URL with custom title
    /// - Parameters:
    ///   - url: The URL to share
    ///   - title: Display title for the shared link
    ///   - subtitle: Optional subtitle
    ///   - onComplete: Completion handler
    init(url: URL, title: String, subtitle: String? = nil, onComplete: ((Bool) -> Void)? = nil) {
        let itemSource = ShareActivityItemSource(url: url, title: title, subtitle: subtitle)
        self.activityItems = [itemSource]
        self.onComplete = onComplete
    }

    /// Full initializer with custom activity items
    init(activityItems: [Any], applicationActivities: [UIActivity]? = nil, onComplete: ((Bool) -> Void)? = nil) {
        self.activityItems = activityItems
        self.applicationActivities = applicationActivities
        self.onComplete = onComplete
    }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )

        // iPad에서 popover 설정 필수 (없으면 크래시 또는 화면 미표시)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?.rootViewController?.view
            popover.sourceRect = CGRect(
                x: UIScreen.main.bounds.width / 2,
                y: UIScreen.main.bounds.height / 4,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }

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
