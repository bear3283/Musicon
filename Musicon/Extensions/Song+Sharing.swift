//
//  Song+Sharing.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Extensions for Song sharing status
//

import Foundation
import SwiftData

extension Song {
    /// Check if this song is shared
    func isShared(in context: ModelContext) -> Bool {
        let songID = self.id
        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate<ShareMetadata> { $0.sharedEntityID == songID }
        )

        do {
            let results = try context.fetch(descriptor)
            // Filter by type in Swift since the enum comparison doesn't work in predicates
            return results.contains { $0.sharedEntityType == .song }
        } catch {
            print("⚠️ Failed to check share status: \(error.localizedDescription)")
            return false
        }
    }

    /// Get share metadata for this song
    func shareMetadata(in context: ModelContext) -> ShareMetadata? {
        let songID = self.id
        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate<ShareMetadata> { $0.sharedEntityID == songID }
        )

        do {
            let results = try context.fetch(descriptor)
            // Filter by type in Swift since the enum comparison doesn't work in predicates
            return results.first { $0.sharedEntityType == .song }
        } catch {
            print("⚠️ Failed to fetch share metadata: \(error.localizedDescription)")
            return nil
        }
    }

    /// Check if this song was received from someone else
    func isReceivedShare(in context: ModelContext) -> Bool {
        guard let metadata = shareMetadata(in: context) else {
            return false
        }
        return !metadata.isOwner
    }

    /// Get sender name if this is a received share
    func shareSender(in context: ModelContext) -> String? {
        guard let metadata = shareMetadata(in: context),
              !metadata.isOwner else {
            return nil
        }
        return metadata.senderName
    }
}
