//
//  ShareActivityItemSource.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-11.
//  Custom activity item source for rich link sharing with titles
//

import LinkPresentation
import UIKit

/// Custom activity item source that provides rich metadata for shared links
/// This enables sharing with meaningful titles instead of raw CloudKit URLs
class ShareActivityItemSource: NSObject, UIActivityItemSource {
    private let url: URL
    private let title: String
    private let subtitle: String?
    private let image: UIImage?

    /// Initialize with URL and display information
    /// - Parameters:
    ///   - url: The CloudKit share URL to be shared
    ///   - title: Display title (e.g., song title or setlist title)
    ///   - subtitle: Optional subtitle (e.g., "Musicon에서 공유됨")
    ///   - image: Optional preview image shown in share sheet metadata
    init(url: URL, title: String, subtitle: String? = nil, image: UIImage? = nil) {
        self.url = url
        self.title = title
        self.subtitle = subtitle
        self.image = image
        super.init()
    }

    // MARK: - UIActivityItemSource

    /// Placeholder item for the activity view controller
    func activityViewControllerPlaceholderItem(
        _ activityViewController: UIActivityViewController
    ) -> Any {
        return url
    }

    /// Actual item to be shared
    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        // URL의 percent-encoding을 제거하여 한국어가 그대로 보이도록 디코딩
        let decodedURLString = url.absoluteString.removingPercentEncoding ?? url.absoluteString

        // 메시징/소셜 앱: 읽기 쉬운 텍스트 형식으로 전달
        // KakaoTalk, Messages, Telegram, Line 등에서 제목이 표시됨
        if let activityType = activityType {
            let isMessaging = activityType.rawValue.lowercased().contains("kakao")
                || activityType == .message
                || activityType.rawValue.lowercased().contains("telegram")
                || activityType.rawValue.lowercased().contains("line")
                || activityType.rawValue.lowercased().contains("whatsapp")
                || activityType == .mail

            if isMessaging {
                return Self.buildShareMessage(title: title, urlString: decodedURLString)
            }
        }

        // 복사 등 나머지: 앱 다운로드 안내 포함 텍스트 반환
        return Self.buildShareMessage(title: title, urlString: decodedURLString)
    }

    /// 공유 메시지 조합
    /// 앱이 없는 수신자도 App Store에서 바로 다운로드할 수 있도록 링크 포함
    private static func buildShareMessage(title: String, urlString: String) -> String {
        return """
        🎵 \(title)

        Musicon 앱으로 열기:
        \(urlString)

        앱이 없으신가요? 아래에서 다운받고 콘티를 공유받으세요 👇
        \(ShareURLHelper.appStoreURL)
        """
    }

    /// Rich link metadata for preview
    /// This is what makes the title appear in Messages, KakaoTalk, Mail, etc.
    func activityViewControllerLinkMetadata(
        _ activityViewController: UIActivityViewController
    ) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        metadata.url = url

        if let image = image {
            metadata.imageProvider = NSItemProvider(object: image)
        }

        if subtitle != nil {
            metadata.originalURL = url
        }

        return metadata
    }
}
