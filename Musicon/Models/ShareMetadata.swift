//
//  ShareMetadata.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Tracking metadata for shared items via CloudKit
//

import Foundation
import SwiftData

/// Metadata tracking for items shared via CloudKit
/// This model is SAFE to add - it does NOT modify existing models
@Model
final class ShareMetadata {
    var id: UUID = UUID()
    var sharedEntityID: UUID
    var sharedEntityType: SharedEntityType
    var shareRecordName: String
    var shareURL: String?
    var senderName: String?
    var receivedAt: Date = Date()
    var isOwner: Bool = false

    init(sharedEntityID: UUID,
         sharedEntityType: SharedEntityType,
         shareRecordName: String,
         senderName: String? = nil,
         isOwner: Bool = false) {
        self.sharedEntityID = sharedEntityID
        self.sharedEntityType = sharedEntityType
        self.shareRecordName = shareRecordName
        self.senderName = senderName
        self.isOwner = isOwner
    }
}

/// Type of shared entity
enum SharedEntityType: String, Codable {
    case song
    case setlist
}
