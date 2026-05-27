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
///
/// IMPORTANT: All critical attributes are optional to comply with CloudKit requirements.
/// CloudKit integration requires that all attributes be optional or have default values
/// to handle partial record synchronization scenarios.
@Model
final class ShareMetadata {
    var id: UUID = UUID()
    var sharedEntityID: UUID?          // Optional for CloudKit compatibility
    var sharedEntityType: SharedEntityType?  // Optional for CloudKit compatibility
    var shareRecordName: String?       // Optional for CloudKit compatibility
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
    case songBundle  // 다중 곡 공유
    case setlistBundle  // 다중 콘티 공유
}
