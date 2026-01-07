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

    // MARK: - Error Handling

    /// Convert CloudKit error to user-friendly SharingError
    private func handleCloudKitError(_ error: Error) -> Error {
        guard let ckError = error as? CKError else {
            return error
        }

        print("🔍 CloudKit Error Code: \(ckError.code.rawValue)")

        switch ckError.code {
        case .networkUnavailable, .networkFailure:
            return SharingError.networkError
        case .notAuthenticated:
            return SharingError.iCloudNotSignedIn
        case .quotaExceeded:
            return SharingError.invalidData(reason: "iCloud 저장 공간이 부족합니다")
        case .serverResponseLost:
            return SharingError.networkError
        case .serviceUnavailable:
            return SharingError.iCloudTemporarilyUnavailable
        case .requestRateLimited:
            return SharingError.iCloudTemporarilyUnavailable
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

        // PHASE 1: Save rootRecord to CloudKit first
        // CKShare requires the rootRecord to already exist in CloudKit
        print("📤 Phase 1: Saving rootRecord to CloudKit...")
        do {
            let (savedRootRecords, _) = try await privateDatabase.modifyRecords(
                saving: [record],
                deleting: []
            )

            print("  - RootRecord save result count: \(savedRootRecords.count)")

            // Extract the saved root record
            guard let savedRecordResult = savedRootRecords[record.recordID],
                  case .success(let savedRecord) = savedRecordResult else {
                print("  ✗ Failed to save rootRecord")
                throw SharingError.saveFailed
            }

            print("  ✓ RootRecord saved: \(savedRecord.recordID.recordName)")

            // PHASE 2: Create CKShare with the SAVED record
            print("📤 Phase 2: Creating CKShare with saved rootRecord...")
            let share = CKShare(rootRecord: savedRecord)

            // Configure share permissions
            share[CKShare.SystemFieldKey.title] = song.title as CKRecordValue
            share.publicPermission = .none // Private sharing only

            let (savedShareRecords, _) = try await privateDatabase.modifyRecords(
                saving: [share],
                deleting: []
            )

            print("  - CKShare save result count: \(savedShareRecords.count)")

            // Extract the saved share
            guard let savedShareResult = savedShareRecords[share.recordID],
                  case .success(let savedShare) = savedShareResult,
                  let ckShare = savedShare as? CKShare else {
                print("  ✗ Failed to save CKShare")
                throw SharingError.saveFailed
            }

            print("  ✓ CKShare saved: \(ckShare.recordID.recordName)")
            print("📦 Two-phase save completed successfully")

            // Track share metadata
            let shareMetadata = ShareMetadata(
                sharedEntityID: song.id,
                sharedEntityType: .song,
                shareRecordName: ckShare.recordID.recordName,
                isOwner: true
            )
            modelContext.insert(shareMetadata)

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

        // PHASE 1: Save all records (setlist + items) to CloudKit first
        // CKShare requires the rootRecord to already exist in CloudKit
        print("📤 Phase 1: Saving setlist and items to CloudKit...")
        print("  - Total records to save: \(records.count)")
        do {
            let (savedRootRecords, _) = try await privateDatabase.modifyRecords(
                saving: records,
                deleting: []
            )

            print("  - Save result count: \(savedRootRecords.count)")

            // Extract saved records and verify setlist record was saved
            var successfulRecords: [CKRecord] = []
            for (recordID, result) in savedRootRecords {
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

            print("  ✓ All records saved successfully")

            // PHASE 2: Create CKShare with the SAVED setlist record
            print("📤 Phase 2: Creating CKShare with saved rootRecord...")
            let share = CKShare(rootRecord: savedSetlistRecord)

            // Configure share permissions
            share[CKShare.SystemFieldKey.title] = setlist.title as CKRecordValue
            share.publicPermission = .none // Private sharing only

            let (savedShareRecords, _) = try await privateDatabase.modifyRecords(
                saving: [share],
                deleting: []
            )

            print("  - CKShare save result count: \(savedShareRecords.count)")

            // Extract the saved share
            guard let savedShareResult = savedShareRecords[share.recordID],
                  case .success(let savedShare) = savedShareResult,
                  let ckShare = savedShare as? CKShare else {
                print("  ✗ Failed to save CKShare")
                throw SharingError.saveFailed
            }

            print("  ✓ CKShare saved: \(ckShare.recordID.recordName)")
            print("📦 Two-phase save completed successfully")

            // Track share metadata
            let shareMetadata = ShareMetadata(
                sharedEntityID: setlist.id,
                sharedEntityType: .setlist,
                shareRecordName: ckShare.recordID.recordName,
                isOwner: true
            )
            modelContext.insert(shareMetadata)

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
