//
//  CloudKitSharingService.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Manages CloudKit sharing for Songs and Setlists
//

import Foundation
import CloudKit
import SwiftData
import Combine

/// Service for managing CloudKit sharing of Songs and Setlists
/// This service creates, manages, and accepts shares using CKShare
@MainActor
final class CloudKitSharingService: ObservableObject {

    // MARK: - Singleton

    static let shared = CloudKitSharingService()

    private init() {}

    // MARK: - Published Properties

    @Published var isSharing = false
    @Published var sharingError: Error?

    // MARK: - CloudKit Properties

    private let containerIdentifier = "iCloud.com.bear3745.Musicon.v2"

    private lazy var container: CKContainer = {
        CKContainer(identifier: containerIdentifier)
    }()

    private lazy var privateDatabase: CKDatabase = {
        container.privateCloudDatabase
    }()

    private lazy var sharedDatabase: CKDatabase = {
        container.sharedCloudDatabase
    }()

    // MARK: - Share Creation

    /// Create a share for a Song
    /// - Parameters:
    ///   - song: The Song to share
    ///   - modelContext: SwiftData model context
    /// - Returns: CKShare and root CKRecord for UICloudSharingController
    func createShareForSong(_ song: Song, modelContext: ModelContext) async throws -> (CKShare, CKRecord) {
        print("📤 Creating share for song: \(song.title)")

        isSharing = true
        defer { isSharing = false }

        // Convert Song to CKRecord
        guard let record = CloudKitRecordConverter.recordFromSong(song) else {
            throw SharingError.conversionFailed
        }

        // Create CKShare
        let share = CKShare(rootRecord: record)

        // Configure share permissions
        share[CKShare.SystemFieldKey.title] = song.title as CKRecordValue
        share.publicPermission = .none // Private sharing only

        // Save to CloudKit
        do {
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: [record, share],
                deleting: []
            )

            guard savedRecords.count == 2 else {
                throw SharingError.saveFailed
            }

            // Track share metadata
            let shareMetadata = ShareMetadata(
                sharedEntityID: song.id,
                sharedEntityType: .song,
                shareRecordName: share.recordID.recordName,
                isOwner: true
            )
            modelContext.insert(shareMetadata)

            if let shareURL = share.url?.absoluteString {
                shareMetadata.shareURL = shareURL
            }

            try modelContext.save()

            print("✅ Share created successfully for song: \(song.title)")
            return (share, record)

        } catch {
            print("❌ Failed to create share: \(error.localizedDescription)")
            sharingError = error
            throw error
        }
    }

    /// Create a share for a Setlist
    /// - Parameters:
    ///   - setlist: The Setlist to share
    ///   - modelContext: SwiftData model context
    /// - Returns: CKShare and root CKRecord for UICloudSharingController
    func createShareForSetlist(_ setlist: Setlist, modelContext: ModelContext) async throws -> (CKShare, CKRecord) {
        print("📤 Creating share for setlist: \(setlist.title)")

        isSharing = true
        defer { isSharing = false }

        // Convert Setlist to CKRecords (setlist + items)
        guard let records = CloudKitRecordConverter.recordsFromSetlist(setlist),
              let setlistRecord = records.first else {
            throw SharingError.conversionFailed
        }

        // Create CKShare
        let share = CKShare(rootRecord: setlistRecord)

        // Configure share permissions
        share[CKShare.SystemFieldKey.title] = setlist.title as CKRecordValue
        share.publicPermission = .none // Private sharing only

        // Save to CloudKit (setlist + items + share)
        var recordsToSave = records
        recordsToSave.append(share)

        do {
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: recordsToSave,
                deleting: []
            )

            guard !savedRecords.isEmpty else {
                throw SharingError.saveFailed
            }

            // Track share metadata
            let shareMetadata = ShareMetadata(
                sharedEntityID: setlist.id,
                sharedEntityType: .setlist,
                shareRecordName: share.recordID.recordName,
                isOwner: true
            )
            modelContext.insert(shareMetadata)

            if let shareURL = share.url?.absoluteString {
                shareMetadata.shareURL = shareURL
            }

            try modelContext.save()

            print("✅ Share created successfully for setlist: \(setlist.title)")
            return (share, setlistRecord)

        } catch {
            print("❌ Failed to create share: \(error.localizedDescription)")
            sharingError = error
            throw error
        }
    }

    // MARK: - Share Acceptance

    /// Accept a shared Song or Setlist
    /// - Parameters:
    ///   - shareMetadata: CKShare.Metadata from accepted share
    ///   - modelContext: SwiftData model context
    func acceptShare(_ shareMetadata: CKShare.Metadata, modelContext: ModelContext) async throws {
        print("📥 Accepting share...")

        isSharing = true
        defer { isSharing = false }

        // Accept the share
        do {
            let share = try await container.accept(shareMetadata)

            // Fetch the shared records
            let rootRecordID = shareMetadata.rootRecordID
            let record = try await sharedDatabase.record(for: rootRecordID)

            // Determine type and import data
            switch record.recordType {
            case CloudKitRecordConverter.RecordType.song.rawValue:
                try await importSharedSong(record, share: share, modelContext: modelContext)

            case CloudKitRecordConverter.RecordType.setlist.rawValue:
                try await importSharedSetlist(rootRecordID, share: share, modelContext: modelContext)

            default:
                throw SharingError.unsupportedRecordType
            }

            print("✅ Share accepted successfully")

        } catch {
            print("❌ Failed to accept share: \(error.localizedDescription)")
            sharingError = error
            throw error
        }
    }

    // MARK: - Private Import Methods

    /// Import a shared Song into local database
    private func importSharedSong(_ record: CKRecord, share: CKShare, modelContext: ModelContext) async throws {
        guard let songData = CloudKitRecordConverter.songDataFromRecord(record) else {
            throw SharingError.conversionFailed
        }

        // Create new Song from shared data
        let song = Song(
            title: songData["title"] as? String ?? "Untitled",
            tempo: songData["tempo"] as? Int,
            key: songData["key"] as? String,
            timeSignature: songData["timeSignature"] as? String,
            youtubeLink: songData["youtubeLink"] as? String
        )

        // Set notes after initialization
        song.notes = songData["notes"] as? String

        // Set sheet music images
        if let sheetMusicImages = songData["sheetMusicImages"] as? [Data] {
            song.sheetMusicImages = sheetMusicImages
        }

        modelContext.insert(song)

        // Restore sections from sectionsData
        if let sectionsData = songData["sectionsData"] as? [[String: Any]] {
            for sectionDict in sectionsData {
                guard let orderInt = sectionDict["order"] as? Int,
                      let typeString = sectionDict["type"] as? String,
                      let sectionType = SectionType(rawValue: typeString) else {
                    continue
                }

                let section = SongSection(
                    type: sectionType,
                    order: orderInt,
                    customLabel: sectionDict["customLabel"] as? String,
                    customName: sectionDict["customName"] as? String
                )
                section.song = song
                modelContext.insert(section)
            }
        }

        // Track share metadata
        let metadata = ShareMetadata(
            sharedEntityID: song.id,
            sharedEntityType: .song,
            shareRecordName: share.recordID.recordName,
            senderName: share.owner.userIdentity.nameComponents?.formatted(),
            isOwner: false
        )

        if let shareURL = share.url?.absoluteString {
            metadata.shareURL = shareURL
        }

        modelContext.insert(metadata)
        try modelContext.save()

        print("✅ Imported shared song: \(song.title)")
    }

    /// Import a shared Setlist into local database
    private func importSharedSetlist(_ rootRecordID: CKRecord.ID, share: CKShare, modelContext: ModelContext) async throws {
        // Fetch all related records (setlist + items)
        let query = CKQuery(recordType: CloudKitRecordConverter.RecordType.setlistItem.rawValue, predicate: NSPredicate(value: true))
        let (matchResults, _) = try await sharedDatabase.records(matching: query)

        var allRecords: [CKRecord] = []

        // Get root setlist record
        let rootRecord = try await sharedDatabase.record(for: rootRecordID)
        allRecords.append(rootRecord)

        // Get all item records
        for (_, result) in matchResults {
            if case .success(let record) = result {
                allRecords.append(record)
            }
        }

        // Convert to setlist data
        guard let setlistData = CloudKitRecordConverter.setlistDataFromRecords(allRecords) else {
            throw SharingError.conversionFailed
        }

        // Create new Setlist from shared data
        let setlist = Setlist(
            title: setlistData["title"] as? String ?? "Untitled",
            performanceDate: setlistData["performanceDate"] as? Date,
            notes: setlistData["notes"] as? String
        )

        modelContext.insert(setlist)

        // Create SetlistItems
        if let itemsData = setlistData["items"] as? [[String: Any]] {
            for itemData in itemsData {
                let item = SetlistItem(
                    order: itemData["order"] as? Int ?? 0,
                    title: itemData["title"] as? String ?? "Untitled",
                    key: itemData["key"] as? String,
                    tempo: itemData["tempo"] as? Int,
                    timeSignature: itemData["timeSignature"] as? String,
                    notes: itemData["notes"] as? String,
                    youtubeLink: itemData["youtubeLink"] as? String
                )

                if let sheetMusicImages = itemData["sheetMusicImages"] as? [Data] {
                    item.sheetMusicImages = sheetMusicImages
                }

                item.setlist = setlist
                modelContext.insert(item)

                // Restore sections from sectionsData
                if let sectionsData = itemData["sectionsData"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let orderInt = sectionDict["order"] as? Int,
                              let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString) else {
                            continue
                        }

                        let section = SetlistItemSection(
                            type: sectionType,
                            order: orderInt,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.setlistItem = item
                        modelContext.insert(section)
                    }
                }
            }
        }

        // Track share metadata
        let metadata = ShareMetadata(
            sharedEntityID: setlist.id,
            sharedEntityType: .setlist,
            shareRecordName: share.recordID.recordName,
            senderName: share.owner.userIdentity.nameComponents?.formatted(),
            isOwner: false
        )

        if let shareURL = share.url?.absoluteString {
            metadata.shareURL = shareURL
        }

        modelContext.insert(metadata)
        try modelContext.save()

        print("✅ Imported shared setlist: \(setlist.title)")
    }

    // MARK: - Share Management

    /// Delete a share
    /// - Parameters:
    ///   - shareRecordName: The CKShare record name
    ///   - modelContext: SwiftData model context
    func deleteShare(shareRecordName: String, modelContext: ModelContext) async throws {
        print("🗑️ Deleting share: \(shareRecordName)")

        isSharing = true
        defer { isSharing = false }

        let recordID = CKRecord.ID(recordName: shareRecordName)

        do {
            _ = try await privateDatabase.deleteRecord(withID: recordID)

            // Remove share metadata
            let descriptor = FetchDescriptor<ShareMetadata>(
                predicate: #Predicate { $0.shareRecordName == shareRecordName }
            )

            if let metadata = try modelContext.fetch(descriptor).first {
                modelContext.delete(metadata)
                try modelContext.save()
            }

            print("✅ Share deleted successfully")

        } catch {
            print("❌ Failed to delete share: \(error.localizedDescription)")
            sharingError = error
            throw error
        }
    }

    /// Fetch existing share for an entity
    /// - Parameters:
    ///   - entityID: The Song or Setlist ID
    ///   - modelContext: SwiftData model context
    /// - Returns: CKShare if exists
    func fetchShare(for entityID: UUID, modelContext: ModelContext) async throws -> CKShare? {
        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate { $0.sharedEntityID == entityID && $0.isOwner == true }
        )

        guard let metadata = try modelContext.fetch(descriptor).first else {
            return nil
        }

        let recordID = CKRecord.ID(recordName: metadata.shareRecordName)

        do {
            let record = try await privateDatabase.record(for: recordID)
            return record as? CKShare
        } catch {
            print("⚠️ Share record not found: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Error Types

    enum SharingError: LocalizedError {
        case conversionFailed
        case saveFailed
        case unsupportedRecordType
        case notFound

        var errorDescription: String? {
            switch self {
            case .conversionFailed:
                return "Failed to convert data to CloudKit format"
            case .saveFailed:
                return "Failed to save share to CloudKit"
            case .unsupportedRecordType:
                return "Unsupported record type"
            case .notFound:
                return "Share not found"
            }
        }
    }
}
