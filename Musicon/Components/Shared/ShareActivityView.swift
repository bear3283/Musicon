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
    /// - previewImage: iOS 공유 시트 상단 미리보기용 (LPLinkMetadata.imageProvider, OG 카드)
    /// - detailImage: 카카오톡 등 메시징 앱에 실제 전송되는 상세 이미지
    init(
        url: URL,
        title: String,
        subtitle: String? = nil,
        previewImage: UIImage? = nil,
        detailImage: UIImage? = nil,
        youtubeLinks: [String] = [],
        onComplete: ((Bool) -> Void)? = nil
    ) {
        let itemSource = ShareActivityItemSource(url: url, title: title, subtitle: subtitle, image: previewImage, youtubeLinks: youtubeLinks)
        // detailImage를 activityItems에 직접 포함:
        // 카카오톡/메시지 앱은 LPLinkMetadata.imageProvider를 무시하므로
        // 상세 카드 이미지를 별도 항목으로 전달해야 실제 이미지로 수신됨
        let sendImage = detailImage ?? previewImage
        if let img = sendImage {
            self.activityItems = [itemSource, img]
        } else {
            self.activityItems = [itemSource]
        }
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
            let screenBounds = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds ?? CGRect(x: 0, y: 0, width: 390, height: 844)
            popover.sourceRect = CGRect(
                x: screenBounds.width / 2,
                y: screenBounds.height / 4,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }

        // 카카오톡이 자동으로 포함됩니다
        // 메시지, 메일, 복사, Safari로 열기 등도 자동 포함

        controller.completionWithItemsHandler = { _, completed, _, _ in
            onComplete?(completed)
        }

        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No updates needed
    }
}
