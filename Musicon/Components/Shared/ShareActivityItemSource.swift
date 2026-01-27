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

    /// Initialize with URL and display information
    /// - Parameters:
    ///   - url: The CloudKit share URL to be shared
    ///   - title: Display title (e.g., song title or setlist title)
    ///   - subtitle: Optional subtitle (e.g., "Musicon에서 공유됨")
    init(url: URL, title: String, subtitle: String? = nil) {
        self.url = url
        self.title = title
        self.subtitle = subtitle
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
        return url
    }

    /// Rich link metadata for preview
    /// This is what makes the title appear in Messages, KakaoTalk, Mail, etc.
    func activityViewControllerLinkMetadata(
        _ activityViewController: UIActivityViewController
    ) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        metadata.url = url

        // Set original URL if subtitle is provided
        if subtitle != nil {
            metadata.originalURL = url
        }

        return metadata
    }
}
