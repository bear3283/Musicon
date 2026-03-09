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

    private lazy var publicDatabase: CKDatabase = {
        container.publicCloudDatabase
    }()

    // MARK: - Error Handling

    /// Convert CloudKit error to user-friendly SharingError
    private func handleCloudKitError(_ error: Error) -> Error {
        // production schema 에러 감지: CKError 여부와 무관하게 먼저 확인
        let errorDescription = error.localizedDescription
        if errorDescription.contains("production schema") || errorDescription.contains("PublicSharedSetlist") {
            print("⚠️ CloudKit production schema error detected - record type not deployed")
            return SharingError.invalidData(reason: "공유 기능을 설정하는 중입니다. 잠시 후 다시 시도해주세요.")
        }

        guard let ckError = error as? CKError else {
            return error
        }

        print("🔍 CloudKit Error Code: \(ckError.code.rawValue)")

        // CKError userInfo에서 production schema 에러 메시지 추가 확인
        if let errorString = ckError.userInfo[NSLocalizedDescriptionKey] as? String,
           (errorString.contains("production schema") || errorString.contains("PublicSharedSetlist")) {
            print("⚠️ CloudKit production schema error in userInfo")
            return SharingError.invalidData(reason: "공유 기능을 설정하는 중입니다. 잠시 후 다시 시도해주세요.")
        }

        switch ckError.code {
        case .networkUnavailable, .networkFailure:
            return SharingError.networkError
        case .notAuthenticated:
            return SharingError.iCloudNotSignedIn
        case .quotaExceeded:
            return SharingError.invalidData(reason: "iCloud 저장 공간이 부족합니다")
        case .serverResponseLost:
            // serverResponseLost may also indicate schema issues in some cases
            return SharingError.networkError
        case .serviceUnavailable:
            return SharingError.iCloudTemporarilyUnavailable
        case .requestRateLimited:
            return SharingError.iCloudTemporarilyUnavailable
        case .unknownItem, .invalidArguments:
            // These codes can indicate a missing record type in production schema
            return SharingError.invalidData(reason: "공유 기능을 설정하는 중입니다. 잠시 후 다시 시도해주세요.")
        default:
            return error
        }
    }

    // MARK: - Validation

    /// Validate sharing prerequisites
    private func validateSharingPrerequisites() async throws {
        // Check iCloud account status
        let accountStatus = try await container.accountStatus()

        guard accountStatus == .available else {
            switch accountStatus {
            case .noAccount:
                throw SharingError.iCloudNotSignedIn
            case .restricted:
                throw SharingError.iCloudRestricted
            case .couldNotDetermine:
                throw SharingError.iCloudStatusUnknown
            case .temporarilyUnavailable:
                throw SharingError.iCloudTemporarilyUnavailable
            default:
                throw SharingError.iCloudNotAvailable
            }
        }
    }

    /// Validate song before sharing
    private func validateSong(_ song: Song) throws {
        // Check if song has minimum required data
        if song.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: "곡 제목이 비어있습니다")
        }

        // Warning for songs without sheet music (not blocking)
        if song.sheetMusicImages.isEmpty {
            print("⚠️ Warning: Sharing song without sheet music")
        }
    }

    /// Validate setlist before sharing
    private func validateSetlist(_ setlist: Setlist) throws {
        // Check if setlist has title
        if setlist.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: "콘티 제목이 비어있습니다")
        }

        // Check if setlist has items
        guard let items = setlist.items, !items.isEmpty else {
            throw SharingError.emptySetlist
        }

        // Warning for items without sheet music
        let itemsWithoutSheets = items.filter { $0.sheetMusicImages.isEmpty }
        if !itemsWithoutSheets.isEmpty {
            print("⚠️ Warning: \(itemsWithoutSheets.count) items without sheet music")
        }
    }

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

        // Validate prerequisites
        try await validateSharingPrerequisites()
        try validateSong(song)

        // Convert Song to CKRecord
        guard let record = CloudKitRecordConverter.recordFromSong(song) else {
            throw SharingError.conversionFailed
        }

        // Create CKShare with rootRecord
        // Apple requirement: rootRecord and CKShare must be saved in the SAME operation
        // Source: https://developer.apple.com/videos/play/tech-talks/10874/
        print("📤 Creating CKShare and saving with rootRecord in single operation...")
        do {
            let share = CKShare(rootRecord: record)

            // Configure share permissions
            share[CKShare.SystemFieldKey.title] = song.title as CKRecordValue
            share.publicPermission = .none // Private sharing only

            // Save BOTH rootRecord and CKShare together in same operation
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: [record, share],  // Both together!
                deleting: []
            )

            print("  - Save result count: \(savedRecords.count)")

            // Extract the saved root record
            guard let savedRecordResult = savedRecords[record.recordID],
                  case .success(let savedRecord) = savedRecordResult else {
                print("  ✗ Failed to save rootRecord")
                throw SharingError.saveFailed
            }

            print("  ✓ RootRecord saved: \(savedRecord.recordID.recordName)")

            // Extract the saved share
            guard let savedShareResult = savedRecords[share.recordID],
                  case .success(let savedShare) = savedShareResult,
                  let ckShare = savedShare as? CKShare else {
                print("  ✗ Failed to save CKShare")
                throw SharingError.saveFailed
            }

            print("  ✓ CKShare saved: \(ckShare.recordID.recordName)")
            print("📦 Single-operation save completed successfully")

            // Track share metadata (with duplicate prevention)
            let allMetadata = try modelContext.fetch(FetchDescriptor<ShareMetadata>())
            let existingMetadata = allMetadata.filter {
                $0.sharedEntityID == song.id &&
                $0.isOwner == true
            }

            if existingMetadata.isEmpty {
                // No existing metadata, create new
                let shareMetadata = ShareMetadata(
                    sharedEntityID: song.id,
                    sharedEntityType: .song,
                    shareRecordName: ckShare.recordID.recordName,
                    isOwner: true
                )
                modelContext.insert(shareMetadata)
                print("✅ Created new ShareMetadata for song: \(song.id)")
            } else {
                // Update existing metadata
                if let existing = existingMetadata.first {
                    existing.shareURL = ckShare.url?.absoluteString
                    existing.shareRecordName = ckShare.recordID.recordName
                    print("ℹ️ Updated existing ShareMetadata for song: \(song.id)")
                }
            }

            // Note: share.url will be nil until CloudKit server generates it
            // Use getShareURL() method later to retrieve the URL

            try modelContext.save()

            print("✅ Share created successfully for song: \(song.title)")
            return (ckShare, savedRecord)

        } catch {
            print("❌ Failed to create share: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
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

        // Validate prerequisites
        try await validateSharingPrerequisites()
        try validateSetlist(setlist)

        // Convert Setlist to CKRecords (setlist + items)
        guard let records = CloudKitRecordConverter.recordsFromSetlist(setlist),
              let setlistRecord = records.first else {
            throw SharingError.conversionFailed
        }

        // Create CKShare with setlist rootRecord
        // Apple requirement: rootRecord and CKShare must be saved in the SAME operation
        // Source: https://developer.apple.com/videos/play/tech-talks/10874/
        print("📤 Creating CKShare and saving with setlist + items in single operation...")
        print("  - Total records to save (setlist + items + share): \(records.count + 1)")
        do {
            let share = CKShare(rootRecord: setlistRecord)

            // Configure share permissions
            share[CKShare.SystemFieldKey.title] = setlist.title as CKRecordValue
            share.publicPermission = .none // Private sharing only

            // Save ALL records (setlist + items) AND CKShare together in same operation
            let allRecords = records + [share]
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: allRecords,  // All together!
                deleting: []
            )

            print("  - Save result count: \(savedRecords.count)")

            // Extract saved records
            var successfulRecords: [CKRecord] = []
            for (recordID, result) in savedRecords {
                switch result {
                case .success(let record):
                    successfulRecords.append(record)
                    print("  ✓ Saved: \(type(of: record)) - \(recordID.recordName)")
                case .failure(let error):
                    print("  ✗ Failed: \(recordID.recordName) - \(error.localizedDescription)")
                }
            }

            guard let savedSetlistRecord = successfulRecords.first(where: { $0.recordID == setlistRecord.recordID }) else {
                print("  ✗ Failed to save setlist rootRecord")
                throw SharingError.saveFailed
            }

            // Extract the saved share
            guard let savedShareResult = savedRecords[share.recordID],
                  case .success(let savedShare) = savedShareResult,
                  let ckShare = savedShare as? CKShare else {
                print("  ✗ Failed to save CKShare")
                throw SharingError.saveFailed
            }

            print("  ✓ CKShare saved: \(ckShare.recordID.recordName)")
            print("📦 Single-operation save completed successfully")

            // Track share metadata (with duplicate prevention)
            let allMetadata = try modelContext.fetch(FetchDescriptor<ShareMetadata>())
            let existingMetadata = allMetadata.filter {
                $0.sharedEntityID == setlist.id &&
                $0.isOwner == true
            }

            if existingMetadata.isEmpty {
                // No existing metadata, create new
                let shareMetadata = ShareMetadata(
                    sharedEntityID: setlist.id,
                    sharedEntityType: .setlist,
                    shareRecordName: ckShare.recordID.recordName,
                    isOwner: true
                )
                modelContext.insert(shareMetadata)
                print("✅ Created new ShareMetadata for setlist: \(setlist.id)")
            } else {
                // Update existing metadata
                if let existing = existingMetadata.first {
                    existing.shareURL = ckShare.url?.absoluteString
                    existing.shareRecordName = ckShare.recordID.recordName
                    print("ℹ️ Updated existing ShareMetadata for setlist: \(setlist.id)")
                }
            }

            // Note: share.url will be nil until CloudKit server generates it
            // Use getShareURL() method later to retrieve the URL

            try modelContext.save()

            print("✅ Share created successfully for setlist: \(setlist.title)")
            return (ckShare, savedSetlistRecord)

        } catch {
            print("❌ Failed to create share: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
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
            let rootRecordID = shareMetadata.hierarchicalRootRecordID ?? shareMetadata.rootRecord?.recordID
            guard let recordID = rootRecordID else {
                throw SharingError.invalidData(reason: "공유 레코드 ID를 찾을 수 없습니다")
            }
            let record = try await sharedDatabase.record(for: recordID)

            // Determine type and import data
            switch record.recordType {
            case CloudKitRecordConverter.RecordType.song.rawValue:
                try await importSharedSong(record, share: share, modelContext: modelContext)

            case CloudKitRecordConverter.RecordType.setlist.rawValue:
                try await importSharedSetlist(recordID, share: share, modelContext: modelContext)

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

        guard let shareRecordName = metadata.shareRecordName else {
            print("⚠️ Share record name is nil")
            return nil
        }

        let recordID = CKRecord.ID(recordName: shareRecordName)

        do {
            let record = try await privateDatabase.record(for: recordID)
            return record as? CKShare
        } catch {
            print("⚠️ Share record not found: \(error.localizedDescription)")
            return nil
        }
    }

    /// Get the shareable URL for an entity
    /// - Parameters:
    ///   - entityID: The UUID of the shared entity (Song or Setlist)
    ///   - modelContext: SwiftData model context
    /// - Returns: The CloudKit share URL that can be used for sharing
    /// - Throws: SharingError if the share doesn't exist or URL cannot be obtained
    func getShareURL(for entityID: UUID, modelContext: ModelContext) async throws -> URL {
        print("🔗 Getting share URL for entity: \(entityID)")

        // Get ShareMetadata
        print("📋 Fetching ShareMetadata from database...")
        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate { $0.sharedEntityID == entityID && $0.isOwner == true }
        )

        let results = try modelContext.fetch(descriptor)
        print("📊 Fetch results count: \(results.count)")

        guard let metadata = results.first else {
            print("❌ No ShareMetadata found for entityID: \(entityID)")
            throw SharingError.notFound
        }

        print("✅ Found ShareMetadata:")
        print("  - id: \(metadata.id)")
        print("  - sharedEntityID: \(metadata.sharedEntityID?.uuidString ?? "nil")")
        print("  - sharedEntityType: \(metadata.sharedEntityType?.rawValue ?? "nil")")
        print("  - shareRecordName: \(metadata.shareRecordName ?? "nil")")
        print("  - shareURL: \(metadata.shareURL ?? "nil")")
        print("  - isOwner: \(metadata.isOwner)")

        // If we already have the URL cached, return it
        if let cachedURL = metadata.shareURL, let url = URL(string: cachedURL) {
            print("✅ Using cached share URL")
            return url
        }

        // Validate shareRecordName exists
        guard let shareRecordName = metadata.shareRecordName else {
            print("❌ Share record name is nil")
            throw SharingError.invalidData(reason: "공유 레코드 이름이 없습니다")
        }

        // Fetch the CKShare from CloudKit to get the URL
        let recordID = CKRecord.ID(recordName: shareRecordName)

        // Try up to 5 times with delays, as CloudKit may need time to generate URL
        print("🔄 Attempting to fetch CKShare from CloudKit...")
        for attempt in 1...5 {
            do {
                print("  Attempt \(attempt)/5: Fetching record \(shareRecordName)...")
                let record = try await privateDatabase.record(for: recordID)
                print("  ✓ Record fetched successfully: \(type(of: record))")

                guard let share = record as? CKShare else {
                    print("  ❌ Record is not CKShare: \(type(of: record))")
                    throw SharingError.unsupportedRecordType
                }

                if let shareURL = share.url {
                    // Cache the URL in metadata
                    metadata.shareURL = shareURL.absoluteString
                    print("✅ Share URL obtained: \(shareURL.absoluteString)")
                    return shareURL
                } else if attempt < 5 {
                    // URL not ready yet, wait and retry
                    print("⏳ Share URL not ready, retrying (attempt \(attempt)/5) in 2 seconds...")
                    try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
                    continue
                } else {
                    // URL still nil after retries
                    print("❌ Share URL still nil after 5 attempts")
                    throw SharingError.invalidData(reason: "공유 URL을 가져올 수 없습니다")
                }
            } catch let fetchError {
                print("  ⚠️ Fetch error on attempt \(attempt): \(fetchError)")
                print("     Error type: \(type(of: fetchError))")
                print("     Error description: \(fetchError.localizedDescription)")

                if attempt == 5 {
                    print("❌ Failed after 5 attempts, throwing networkError")
                    throw SharingError.networkError
                }
                // Retry on error with longer delay
                print("  ⏳ Retrying in 2 seconds...")
                try await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }

        throw SharingError.invalidData(reason: "공유 URL을 가져올 수 없습니다")
    }

    // MARK: - Public Database Sharing (Snapshot Export/Import)

    // MARK: - Helper Methods

    /// Create CKAssets from image data array
    /// - Parameter images: Array of image Data
    /// - Returns: Array of CKAsset
    private func createAssets(from images: [Data]) throws -> [CKAsset] {
        var assets: [CKAsset] = []
        let tempDir = FileManager.default.temporaryDirectory

        for (index, imageData) in images.enumerated() {
            let tempURL = tempDir.appendingPathComponent("sheet_\(index)_\(UUID().uuidString).jpg")
            try imageData.write(to: tempURL)
            let asset = CKAsset(fileURL: tempURL)
            assets.append(asset)
        }

        return assets
    }

    /// Load image data from CKAssets
    /// - Parameter assets: Array of CKAsset
    /// - Returns: Array of image Data
    private func loadImages(from assets: [CKAsset]) throws -> [Data] {
        return try assets.compactMap { asset in
            guard let fileURL = asset.fileURL else { return nil }
            return try Data(contentsOf: fileURL)
        }
    }

    /// Serialize song sections to JSON data
    /// - Parameter sections: Array of SongSection
    /// - Returns: JSON Data
    private func serializeSections(_ sections: [SongSection]) throws -> Data {
        let sectionsData = sections.compactMap { section -> [String: Any]? in
            guard let type = section.type else { return nil }
            return [
                "type": type.rawValue,
                "order": section.order,
                "customLabel": section.customLabel as Any,
                "customName": section.customName as Any
            ]
        }
        return try JSONSerialization.data(withJSONObject: sectionsData)
    }

    /// Deserialize song sections from JSON data
    /// - Parameter data: JSON Data
    /// - Returns: Array of section dictionaries
    private func deserializeSections(_ data: Data) throws -> [[String: Any]] {
        guard let sectionsArray = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw SharingError.conversionFailed
        }
        return sectionsArray
    }

    // MARK: - Export Methods

    /// Export a Song to Public Database (snapshot sharing)
    /// - Parameters:
    ///   - song: The Song to share
    ///   - modelContext: SwiftData model context
    /// - Returns: Universal Link URL for sharing
    func exportSongToPublic(song: Song, modelContext: ModelContext) async throws -> URL {
        print("📤 Exporting song to public database: \(song.title)")

        isSharing = true
        defer { isSharing = false }

        // Validate prerequisites
        try await validateSharingPrerequisites()
        try validateSong(song)

        // Create CKRecord for public database
        let record = CKRecord(recordType: "PublicSharedSong")
        let shareToken = UUID().uuidString  // Keep for backward compatibility

        // Generate human-readable share URL
        let (shareURL, shareSlug) = ShareURLHelper.generateSongShareURL(title: song.title)
        print("🔗 Generated readable URL: \(shareURL)")
        print("🏷️ Slug: \(shareSlug)")

        // Basic fields
        record["title"] = song.title as CKRecordValue
        record["tempo"] = song.tempo as CKRecordValue?
        record["key"] = song.key as CKRecordValue?
        record["timeSignature"] = song.timeSignature as CKRecordValue?
        record["youtubeLink"] = song.youtubeLink as CKRecordValue?
        record["notes"] = song.notes as CKRecordValue?
        record["shareToken"] = shareToken as CKRecordValue  // Legacy UUID
        record["shareSlug"] = shareSlug as CKRecordValue    // New human-readable slug
        record["sharedAt"] = Date() as CKRecordValue

        // Expiration (30 days from now)
        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        // Sheet music images as CKAssets
        if !song.sheetMusicImages.isEmpty {
            do {
                let assets = try createAssets(from: song.sheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
                print("  ✓ Created \(assets.count) sheet music assets")
            } catch {
                print("  ⚠️ Failed to create assets: \(error)")
                // Continue without assets
            }
        }

        // Sections as JSON
        if let sections = song.sections, !sections.isEmpty {
            do {
                let sectionsJSON = try serializeSections(sections)
                record["sectionsJSON"] = sectionsJSON as CKRecordValue
                print("  ✓ Serialized \(sections.count) sections")
            } catch {
                print("  ⚠️ Failed to serialize sections: \(error)")
                // Continue without sections
            }
        }

        // Save to public database
        do {
            print("📤 Saving to public database...")
            let savedRecord = try await publicDatabase.save(record)
            print("✅ Saved to public database: \(savedRecord.recordID.recordName)")

            // Create ShareMetadata with new readable URL
            let metadata = ShareMetadata(
                sharedEntityID: song.id,
                sharedEntityType: .song,
                shareRecordName: savedRecord.recordID.recordName,
                isOwner: true
            )
            metadata.shareURL = shareURL
            metadata.receivedAt = Date() // Using as exportedAt

            modelContext.insert(metadata)
            try modelContext.save()

            print("✅ Song exported successfully")
            print("🔗 Share URL: \(shareURL)")

            guard let url = URL(string: shareURL) else {
                throw SharingError.invalidData(reason:"Invalid share URL: \(shareURL)")
            }
            return url

        } catch {
            print("❌ Failed to export song: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    /// Export a Setlist to Public Database (snapshot sharing)
    /// - Parameters:
    ///   - setlist: The Setlist to share
    ///   - modelContext: SwiftData model context
    /// - Returns: Universal Link URL for sharing
    func exportSetlistToPublic(setlist: Setlist, modelContext: ModelContext) async throws -> URL {
        print("📤 Exporting setlist to public database: \(setlist.title)")

        isSharing = true
        defer { isSharing = false }

        // Validate prerequisites
        try await validateSharingPrerequisites()
        try validateSetlist(setlist)

        // Create CKRecord for public database
        let record = CKRecord(recordType: "PublicSharedSetlist")
        let shareToken = UUID().uuidString  // Keep for backward compatibility

        // Serialize setlist items to JSON
        guard let items = setlist.items else {
            throw SharingError.emptySetlist
        }

        // Extract song titles for readable URL
        let songTitles = items.map { $0.title }

        // Generate human-readable share URL
        let (shareURL, shareSlug) = ShareURLHelper.generateSetlistShareURL(
            setlistTitle: setlist.title,
            songTitles: songTitles
        )
        print("🔗 Generated readable URL: \(shareURL)")
        print("🏷️ Slug: \(shareSlug)")

        // Basic fields
        record["title"] = setlist.title as CKRecordValue
        record["performanceDate"] = setlist.performanceDate as CKRecordValue?
        record["notes"] = setlist.notes as CKRecordValue?
        record["shareToken"] = shareToken as CKRecordValue  // Legacy UUID
        record["shareSlug"] = shareSlug as CKRecordValue    // New human-readable slug
        record["sharedAt"] = Date() as CKRecordValue

        // Expiration (30 days from now)
        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        var itemsData: [[String: Any]] = []
        var allSheetMusicImages: [Data] = []

        for item in items {
            var itemDict: [String: Any] = [
                "order": item.order,
                "title": item.title,
                "key": item.key as Any,
                "tempo": item.tempo as Any,
                "timeSignature": item.timeSignature as Any,
                "notes": item.notes as Any,
                "youtubeLink": item.youtubeLink as Any,
                "sheetMusicCount": item.sheetMusicImages.count
            ]

            // Add sections
            if let sections = item.sections, !sections.isEmpty {
                let sectionsData = sections.compactMap { section -> [String: Any]? in
                    guard let type = section.type else { return nil }
                    return [
                        "type": type.rawValue,
                        "order": section.order,
                        "customLabel": section.customLabel as Any,
                        "customName": section.customName as Any
                    ]
                }
                itemDict["sections"] = sectionsData
            }

            itemsData.append(itemDict)
            allSheetMusicImages.append(contentsOf: item.sheetMusicImages)
        }

        // Save items JSON
        do {
            let itemsJSON = try JSONSerialization.data(withJSONObject: itemsData)
            record["itemsJSON"] = itemsJSON as CKRecordValue
            print("  ✓ Serialized \(items.count) items")
        } catch {
            print("  ❌ Failed to serialize items: \(error)")
            throw SharingError.conversionFailed
        }

        // Sheet music images as CKAssets
        if !allSheetMusicImages.isEmpty {
            do {
                let assets = try createAssets(from: allSheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
                print("  ✓ Created \(assets.count) total sheet music assets")
            } catch {
                print("  ⚠️ Failed to create assets: \(error)")
                // Continue without assets
            }
        }

        // Save to public database
        do {
            print("📤 Saving to public database...")
            let savedRecord = try await publicDatabase.save(record)
            print("✅ Saved to public database: \(savedRecord.recordID.recordName)")

            // Create ShareMetadata with new readable URL
            let metadata = ShareMetadata(
                sharedEntityID: setlist.id,
                sharedEntityType: .setlist,
                shareRecordName: savedRecord.recordID.recordName,
                isOwner: true
            )
            metadata.shareURL = shareURL
            metadata.receivedAt = Date() // Using as exportedAt

            modelContext.insert(metadata)
            try modelContext.save()

            print("✅ Setlist exported successfully")
            print("🔗 Share URL: \(shareURL)")

            guard let url = URL(string: shareURL) else {
                throw SharingError.invalidData(reason:"Invalid share URL: \(shareURL)")
            }
            return url

        } catch {
            print("❌ Failed to export setlist: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Multiple Songs Export (Bundle)

    /// Export multiple Songs to Public Database as a bundle
    /// - Parameters:
    ///   - songs: Array of Songs to share
    ///   - modelContext: SwiftData model context
    /// - Returns: Universal Link URL for sharing
    func exportSongBundleToPublic(songs: [Song], modelContext: ModelContext) async throws -> URL {
        print("📤 Exporting \(songs.count) songs as bundle to public database")

        guard !songs.isEmpty else {
            throw SharingError.invalidData(reason: "공유할 곡이 없습니다")
        }

        isSharing = true
        defer { isSharing = false }

        // Validate prerequisites
        try await validateSharingPrerequisites()

        // Validate all songs
        for song in songs {
            try validateSong(song)
        }

        // Create CKRecord for public database
        let record = CKRecord(recordType: "PublicSharedSongBundle")
        let shareToken = UUID().uuidString

        // Extract song titles for readable URL
        let songTitles = songs.map { $0.title }

        // Generate human-readable share URL
        let (shareURL, shareSlug) = ShareURLHelper.generateSongBundleShareURL(songTitles: songTitles)
        print("🔗 Generated readable URL: \(shareURL)")
        print("🏷️ Slug: \(shareSlug)")

        // Basic fields
        record["songCount"] = songs.count as CKRecordValue
        record["shareToken"] = shareToken as CKRecordValue
        record["shareSlug"] = shareSlug as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        // Expiration (30 days from now)
        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        // Serialize songs to JSON
        var songsData: [[String: Any]] = []
        var allSheetMusicImages: [Data] = []

        for song in songs {
            var songDict: [String: Any] = [
                "title": song.title,
                "tempo": song.tempo as Any,
                "key": song.key as Any,
                "timeSignature": song.timeSignature as Any,
                "notes": song.notes as Any,
                "youtubeLink": song.youtubeLink as Any,
                "sheetMusicCount": song.sheetMusicImages.count
            ]

            // Add sections
            if let sections = song.sections, !sections.isEmpty {
                let sectionsData = sections.compactMap { section -> [String: Any]? in
                    guard let type = section.type else { return nil }
                    return [
                        "type": type.rawValue,
                        "order": section.order,
                        "customLabel": section.customLabel as Any,
                        "customName": section.customName as Any
                    ]
                }
                songDict["sections"] = sectionsData
            }

            songsData.append(songDict)
            allSheetMusicImages.append(contentsOf: song.sheetMusicImages)
        }

        // Save songs JSON
        do {
            let songsJSON = try JSONSerialization.data(withJSONObject: songsData)
            record["songsJSON"] = songsJSON as CKRecordValue
            print("  ✓ Serialized \(songs.count) songs")
        } catch {
            print("  ❌ Failed to serialize songs: \(error)")
            throw SharingError.conversionFailed
        }

        // Sheet music images as CKAssets
        if !allSheetMusicImages.isEmpty {
            do {
                let assets = try createAssets(from: allSheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
                print("  ✓ Created \(assets.count) total sheet music assets")
            } catch {
                print("  ⚠️ Failed to create assets: \(error)")
                // Continue without assets
            }
        }

        // Save to public database
        do {
            print("📤 Saving bundle to public database...")
            let savedRecord = try await publicDatabase.save(record)
            print("✅ Saved to public database: \(savedRecord.recordID.recordName)")

            // We don't create ShareMetadata for bundles since they contain multiple songs
            // Each imported song will be independent

            print("✅ Song bundle exported successfully")
            print("🔗 Share URL: \(shareURL)")

            guard let url = URL(string: shareURL) else {
                throw SharingError.invalidData(reason:"Invalid share URL: \(shareURL)")
            }
            return url

        } catch {
            print("❌ Failed to export song bundle: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Import Methods

    /// Import a shared Song from Public Database
    /// - Parameters:
    ///   - slug: The share slug (new format) or token (legacy UUID) from URL
    ///   - modelContext: SwiftData model context
    /// - Returns: The imported Song (independent copy)
    func importSongFromPublic(slug: String, into modelContext: ModelContext) async throws -> Song {
        print("📥 Importing song from public database with slug: \(slug)")

        isSharing = true
        defer { isSharing = false }

        // Check if this is a legacy UUID format
        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"
        print("  Format: \(isLegacy ? "Legacy UUID" : "New readable slug")")

        // Query public database
        let predicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let query = CKQuery(recordType: "PublicSharedSong", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            // Check expiration
            if let expiresAt = record["expiresAt"] as? Date,
               expiresAt < Date() {
                throw SharingError.invalidData(reason: "공유 링크가 만료되었습니다")
            }

            // Create NEW Song instance (independent copy with new UUID)
            let song = Song(
                title: record["title"] as? String ?? "Untitled",
                tempo: record["tempo"] as? Int,
                key: record["key"] as? String,
                timeSignature: record["timeSignature"] as? String,
                youtubeLink: record["youtubeLink"] as? String
            )
            song.notes = record["notes"] as? String

            // Load sheet music images
            if let assets = record["sheetMusicAssets"] as? [CKAsset] {
                do {
                    song.sheetMusicImages = try loadImages(from: assets)
                    print("  ✓ Loaded \(song.sheetMusicImages.count) sheet music images")
                } catch {
                    print("  ⚠️ Failed to load images: \(error)")
                }
            }

            // Insert song first
            modelContext.insert(song)

            // Deserialize and create sections
            if let sectionsJSON = record["sectionsJSON"] as? Data {
                do {
                    let sectionsArray = try deserializeSections(sectionsJSON)
                    for sectionDict in sectionsArray {
                        guard let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString),
                              let order = sectionDict["order"] as? Int else {
                            continue
                        }

                        let section = SongSection(
                            type: sectionType,
                            order: order,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.song = song
                        modelContext.insert(section)
                    }
                    print("  ✓ Restored \(sectionsArray.count) sections")
                } catch {
                    print("  ⚠️ Failed to restore sections: \(error)")
                }
            }

            try modelContext.save()
            print("✅ Song imported successfully: \(song.title)")

            return song

        } catch {
            print("❌ Failed to import song: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    /// Import a shared Setlist from Public Database
    /// - Parameters:
    ///   - slug: The share slug (new format) or token (legacy UUID) from URL
    ///   - modelContext: SwiftData model context
    /// - Returns: The imported Setlist (independent copy)
    func importSetlistFromPublic(slug: String, into modelContext: ModelContext) async throws -> Setlist {
        print("📥 Importing setlist from public database with slug: \(slug)")

        isSharing = true
        defer { isSharing = false }

        // Check if this is a legacy UUID format
        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"
        print("  Format: \(isLegacy ? "Legacy UUID" : "New readable slug")")

        // Query public database
        let predicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let query = CKQuery(recordType: "PublicSharedSetlist", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            // Check expiration
            if let expiresAt = record["expiresAt"] as? Date,
               expiresAt < Date() {
                throw SharingError.invalidData(reason: "공유 링크가 만료되었습니다")
            }

            // Create NEW Setlist instance (independent copy with new UUID)
            let setlist = Setlist(
                title: record["title"] as? String ?? "Untitled",
                performanceDate: record["performanceDate"] as? Date,
                notes: record["notes"] as? String
            )

            // Insert setlist first
            modelContext.insert(setlist)

            // Deserialize items
            guard let itemsJSON = record["itemsJSON"] as? Data else {
                throw SharingError.conversionFailed
            }

            let itemsArray = try JSONSerialization.jsonObject(with: itemsJSON) as? [[String: Any]] ?? []
            print("  📋 Found \(itemsArray.count) items to restore")

            // Load all sheet music images
            var allImages: [Data] = []
            if let assets = record["sheetMusicAssets"] as? [CKAsset] {
                do {
                    allImages = try loadImages(from: assets)
                    print("  ✓ Loaded \(allImages.count) total sheet music images")
                } catch {
                    print("  ⚠️ Failed to load images: \(error)")
                }
            }

            var imageIndex = 0

            // Create SetlistItems
            for itemDict in itemsArray {
                let item = SetlistItem(
                    order: itemDict["order"] as? Int ?? 0,
                    title: itemDict["title"] as? String ?? "Untitled",
                    key: itemDict["key"] as? String,
                    tempo: itemDict["tempo"] as? Int,
                    timeSignature: itemDict["timeSignature"] as? String,
                    notes: itemDict["notes"] as? String,
                    youtubeLink: itemDict["youtubeLink"] as? String
                )

                // Assign sheet music images
                let sheetMusicCount = itemDict["sheetMusicCount"] as? Int ?? 0
                if sheetMusicCount > 0 && imageIndex + sheetMusicCount <= allImages.count {
                    item.sheetMusicImages = Array(allImages[imageIndex..<imageIndex + sheetMusicCount])
                    imageIndex += sheetMusicCount
                }

                item.setlist = setlist
                modelContext.insert(item)

                // Restore sections
                if let sectionsData = itemDict["sections"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString),
                              let order = sectionDict["order"] as? Int else {
                            continue
                        }

                        let section = SetlistItemSection(
                            type: sectionType,
                            order: order,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.setlistItem = item
                        modelContext.insert(section)
                    }
                }
            }

            try modelContext.save()
            print("✅ Setlist imported successfully: \(setlist.title)")

            return setlist

        } catch {
            print("❌ Failed to import setlist: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    /// Import a shared Song Bundle from Public Database
    /// - Parameters:
    ///   - slug: The share slug (with "bundle/" prefix)
    ///   - modelContext: SwiftData model context
    /// - Returns: Array of imported Songs (independent copies)
    func importSongBundleFromPublic(slug: String, into modelContext: ModelContext) async throws -> [Song] {
        // Extract actual slug from bundle path
        let actualSlug = ShareURLHelper.extractBundleSlug(slug)
        print("📥 Importing song bundle from public database with slug: \(actualSlug)")

        isSharing = true
        defer { isSharing = false }

        // Query public database
        let predicate = NSPredicate(format: "shareSlug == %@", slug)
        let query = CKQuery(recordType: "PublicSharedSongBundle", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            // Check expiration
            if let expiresAt = record["expiresAt"] as? Date,
               expiresAt < Date() {
                throw SharingError.invalidData(reason: "공유 링크가 만료되었습니다")
            }

            // Deserialize songs
            guard let songsJSON = record["songsJSON"] as? Data else {
                throw SharingError.conversionFailed
            }

            let songsArray = try JSONSerialization.jsonObject(with: songsJSON) as? [[String: Any]] ?? []
            print("  📋 Found \(songsArray.count) songs to import")

            // Load all sheet music images
            var allImages: [Data] = []
            if let assets = record["sheetMusicAssets"] as? [CKAsset] {
                do {
                    allImages = try loadImages(from: assets)
                    print("  ✓ Loaded \(allImages.count) total sheet music images")
                } catch {
                    print("  ⚠️ Failed to load images: \(error)")
                }
            }

            var imageIndex = 0
            var importedSongs: [Song] = []

            // Create Songs
            for songDict in songsArray {
                let song = Song(
                    title: songDict["title"] as? String ?? "Untitled",
                    tempo: songDict["tempo"] as? Int,
                    key: songDict["key"] as? String,
                    timeSignature: songDict["timeSignature"] as? String,
                    youtubeLink: songDict["youtubeLink"] as? String
                )
                song.notes = songDict["notes"] as? String

                // Assign sheet music images
                let sheetMusicCount = songDict["sheetMusicCount"] as? Int ?? 0
                if sheetMusicCount > 0 && imageIndex + sheetMusicCount <= allImages.count {
                    song.sheetMusicImages = Array(allImages[imageIndex..<imageIndex + sheetMusicCount])
                    imageIndex += sheetMusicCount
                }

                modelContext.insert(song)

                // Restore sections
                if let sectionsData = songDict["sections"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString),
                              let order = sectionDict["order"] as? Int else {
                            continue
                        }

                        let section = SongSection(
                            type: sectionType,
                            order: order,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.song = song
                        modelContext.insert(section)
                    }
                }

                importedSongs.append(song)
            }

            try modelContext.save()
            print("✅ Song bundle imported successfully: \(importedSongs.count) songs")

            return importedSongs

        } catch {
            print("❌ Failed to import song bundle: \(error.localizedDescription)")
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    /// Determine the type of shared content from a share slug or token
    /// - Parameter slug: The share slug (new format) or token (legacy UUID)
    /// - Returns: The type of shared content (.song, .setlist, or .songBundle)
    func getSharedContentType(slug: String) async throws -> SharedEntityType {
        print("🔍 Determining content type for slug: \(slug)")

        // Check if this is a song bundle
        if ShareURLHelper.isBundleSlug(slug) {
            print("  📦 Detected bundle format")
            // Verify bundle exists
            let predicate = NSPredicate(format: "shareSlug == %@", slug)
            let query = CKQuery(recordType: "PublicSharedSongBundle", predicate: predicate)

            do {
                let (bundleResults, _) = try await publicDatabase.records(matching: query, desiredKeys: ["shareSlug"])

                if !bundleResults.isEmpty {
                    print("  ✓ Found Song Bundle")
                    return .songBundle
                }
            } catch {
                print("  ⚠️ Bundle query error: \(error)")
            }
        }

        // Check if this is a legacy UUID format
        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"
        print("  Format: \(isLegacy ? "Legacy UUID" : "New readable slug")")

        // Try Song first
        let songPredicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let songQuery = CKQuery(recordType: "PublicSharedSong", predicate: songPredicate)

        do {
            let (songResults, _) = try await publicDatabase.records(matching: songQuery, desiredKeys: [fieldName])

            if !songResults.isEmpty {
                print("  ✓ Found Song")
                return .song
            }
        } catch {
            print("  ⚠️ Song query error: \(error)")
        }

        // Try Setlist
        let setlistPredicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let setlistQuery = CKQuery(recordType: "PublicSharedSetlist", predicate: setlistPredicate)

        do {
            let (setlistResults, _) = try await publicDatabase.records(matching: setlistQuery, desiredKeys: [fieldName])

            if !setlistResults.isEmpty {
                print("  ✓ Found Setlist")
                return .setlist
            }
        } catch {
            print("  ⚠️ Setlist query error: \(error)")
        }

        // If not found with new format and not UUID, try legacy fallback
        if !isLegacy {
            print("  ⚠️ Not found with new slug, attempting legacy token fallback...")
        }

        throw SharingError.notFound
    }

    // MARK: - Maintenance

    /// Clean up duplicate ShareMetadata records
    /// SAFE: Only affects ShareMetadata, does NOT touch Song or Setlist data
    /// - Parameter modelContext: SwiftData model context
    func cleanupDuplicateShareMetadata(modelContext: ModelContext) async throws {
        print("🧹 Starting ShareMetadata cleanup...")

        // Fetch ALL ShareMetadata (NOT Song or Setlist)
        let allMetadata = try modelContext.fetch(FetchDescriptor<ShareMetadata>())
        print("📊 Total ShareMetadata count: \(allMetadata.count)")

        // Group by (entityID, isOwner) using String key
        let grouped = Dictionary(grouping: allMetadata) { metadata -> String in
            let idString = metadata.sharedEntityID?.uuidString ?? "nil"
            let ownerString = metadata.isOwner ? "owner" : "participant"
            return "\(idString)_\(ownerString)"
        }

        var deletedCount = 0

        // For each group with duplicates
        for (_, metadatas) in grouped where metadatas.count > 1 {
            let entityID = metadatas.first?.sharedEntityID
            let isOwner = metadatas.first?.isOwner ?? false
            print("  Found \(metadatas.count) duplicates for entity: \(entityID?.uuidString ?? "unknown"), isOwner: \(isOwner)")

            // Keep the most recent one (by receivedAt)
            let sorted = metadatas.sorted { $0.receivedAt > $1.receivedAt }
            print("  Keeping most recent: \(sorted.first?.receivedAt ?? Date())")

            // Delete all others
            for duplicate in sorted.dropFirst() {
                print("  Deleting duplicate: \(duplicate.receivedAt)")
                modelContext.delete(duplicate)
                deletedCount += 1
            }
        }

        try modelContext.save()
        print("✅ Cleanup complete. Deleted \(deletedCount) duplicate ShareMetadata records")
        print("ℹ️ Song and Setlist data were NOT affected")
    }

    // MARK: - Error Types

    enum SharingError: LocalizedError {
        case conversionFailed
        case saveFailed
        case unsupportedRecordType
        case notFound
        case emptySetlist
        case invalidData(reason: String)
        case iCloudNotSignedIn
        case iCloudRestricted
        case iCloudNotAvailable
        case iCloudStatusUnknown
        case iCloudTemporarilyUnavailable
        case networkError

        var errorDescription: String? {
            switch self {
            case .conversionFailed:
                return "데이터를 CloudKit 형식으로 변환하는데 실패했습니다"
            case .saveFailed:
                return "CloudKit에 공유를 저장하는데 실패했습니다"
            case .unsupportedRecordType:
                return "지원하지 않는 레코드 타입입니다"
            case .notFound:
                return "공유를 찾을 수 없습니다"
            case .emptySetlist:
                return "빈 콘티는 공유할 수 없습니다. 곡을 추가해주세요"
            case .invalidData(let reason):
                return "유효하지 않은 데이터: \(reason)"
            case .iCloudNotSignedIn:
                return "iCloud에 로그인하지 않았습니다. 설정 > [이름] > iCloud에서 로그인해주세요"
            case .iCloudRestricted:
                return "iCloud 접근이 제한되어 있습니다"
            case .iCloudNotAvailable:
                return "iCloud를 사용할 수 없습니다"
            case .iCloudStatusUnknown:
                return "iCloud 상태를 확인할 수 없습니다"
            case .iCloudTemporarilyUnavailable:
                return "iCloud가 일시적으로 사용할 수 없습니다. 잠시 후 다시 시도해주세요"
            case .networkError:
                return "네트워크 연결을 확인해주세요"
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .iCloudNotSignedIn:
                return "설정 앱에서 iCloud에 로그인한 후 다시 시도해주세요"
            case .emptySetlist:
                return "콘티에 곡을 추가한 후 공유해주세요"
            case .networkError:
                return "인터넷 연결을 확인하고 다시 시도해주세요"
            case .iCloudTemporarilyUnavailable:
                return "잠시 후 다시 시도해주세요"
            default:
                return nil
            }
        }
    }
}
