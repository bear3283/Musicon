//
//  ShareSheet.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  UIKit UIActivityViewController wrapper for sharing with rich metadata support
//

import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    /// Convenience initializer for sharing a URL with custom title
    /// - Parameters:
    ///   - url: The URL to share
    ///   - title: Display title for the shared link
    ///   - subtitle: Optional subtitle
    init(url: URL, title: String, subtitle: String? = nil) {
        let itemSource = ShareActivityItemSource(url: url, title: title, subtitle: subtitle)
        self.items = [itemSource]
    }

    /// Full initializer with custom items
    init(items: [Any]) {
        self.items = items
    }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)

        // iPad에서 popover 설정
        if let popoverController = controller.popoverPresentationController {
            popoverController.sourceView = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?.rootViewController?.view
            let screenBounds = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds ?? CGRect(x: 0, y: 0, width: 390, height: 844)
            popoverController.sourceRect = CGRect(
                x: screenBounds.width / 2,
                y: screenBounds.height / 2,
                width: 0,
                height: 0
            )
            popoverController.permittedArrowDirections = []
        } else {
        }

        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
