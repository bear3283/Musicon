//
//  CloudKitSharingService.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Core: 싱글턴, CloudKit 프로퍼티, 에러 핸들링, 유효성 검사, 직렬화 헬퍼, SharingError
//
//  Extension files:
//  - CloudKitSharingService+SongSharing.swift     (곡 공유/내보내기/가져오기)
//  - CloudKitSharingService+SetlistSharing.swift  (콘티 공유/내보내기/가져오기)
//  - CloudKitSharingService+ShareManagement.swift (공유 수락/삭제/조회)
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

    let containerIdentifier = "iCloud.com.bear3745.Musicon.v2"

    lazy var container: CKContainer = {
        CKContainer(identifier: containerIdentifier)
    }()

    lazy var privateDatabase: CKDatabase = {
        container.privateCloudDatabase
    }()

    lazy var sharedDatabase: CKDatabase = {
        container.sharedCloudDatabase
    }()

    lazy var publicDatabase: CKDatabase = {
        container.publicCloudDatabase
    }()

    // MARK: - Error Handling

    /// Convert CloudKit error to user-friendly SharingError
    func handleCloudKitError(_ error: Error) -> Error {
        // production schema 에러 감지: CKError 여부와 무관하게 먼저 확인
        let errorDescription = error.localizedDescription
        if errorDescription.contains("production schema") || errorDescription.contains("PublicSharedSetlist") {
            return SharingError.invalidData(reason: LocalizedString.shareErrorSettingUp.localized)
        }

        guard let ckError = error as? CKError else {
            return error
        }

        // CKError userInfo에서 production schema 에러 메시지 추가 확인
        if let errorString = ckError.userInfo[NSLocalizedDescriptionKey] as? String,
           (errorString.contains("production schema") || errorString.contains("PublicSharedSetlist")) {
            return SharingError.invalidData(reason: LocalizedString.shareErrorSettingUp.localized)
        }

        switch ckError.code {
        case .networkUnavailable, .networkFailure:
            return SharingError.networkError
        case .notAuthenticated:
            return SharingError.iCloudNotSignedIn
        case .quotaExceeded:
            return SharingError.invalidData(reason: LocalizedString.shareErrorQuotaExceeded.localized)
        case .serverResponseLost:
            return SharingError.networkError
        case .serviceUnavailable:
            return SharingError.iCloudTemporarilyUnavailable
        case .requestRateLimited:
            return SharingError.iCloudTemporarilyUnavailable
        case .unknownItem:
            // 실제로 레코드가 없음 (삭제된 공유, 만료된 링크 등)
            return SharingError.notFound
        case .invalidArguments:
            // production schema에 레코드 타입이 없는 경우
            return SharingError.invalidData(reason: LocalizedString.shareErrorSettingUp.localized)
        default:
            return error
        }
    }

    // MARK: - Validation

    /// Validate sharing prerequisites
    func validateSharingPrerequisites() async throws {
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
    func validateSong(_ song: Song) throws {
        if song.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: LocalizedString.shareErrorEmptySongTitle.localized)
        }
    }

    /// Validate setlist before sharing
    func validateSetlist(_ setlist: Setlist) throws {
        if setlist.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: LocalizedString.shareErrorEmptySetlistTitle.localized)
        }

        guard let items = setlist.items, !items.isEmpty else {
            throw SharingError.emptySetlist
        }
    }

    // MARK: - Serialization Helpers

    /// Create CKAssets from image data array
    func createAssets(from images: [Data]) throws -> [CKAsset] {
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
    func loadImages(from assets: [CKAsset]) throws -> [Data] {
        return try assets.compactMap { asset in
            guard let fileURL = asset.fileURL else { return nil }
            return try Data(contentsOf: fileURL)
        }
    }

    /// Serialize song sections to JSON data
    func serializeSections(_ sections: [SongSection]) throws -> Data {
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
    func deserializeSections(_ data: Data) throws -> [[String: Any]] {
        guard let sectionsArray = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw SharingError.conversionFailed
        }
        return sectionsArray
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
                return LocalizedString.shareErrorEncodingFailed.localized
            case .saveFailed:
                return LocalizedString.shareErrorSaveFailed.localized
            case .unsupportedRecordType:
                return LocalizedString.shareErrorUnsupportedType.localized
            case .notFound:
                return LocalizedString.shareErrorNotFound.localized
            case .emptySetlist:
                return LocalizedString.shareErrorEmptySetlist.localized
            case .invalidData(let reason):
                return LocalizedString.shareErrorInvalidData.localized(reason)
            case .iCloudNotSignedIn:
                return LocalizedString.shareErrorNotSignedIn.localized
            case .iCloudRestricted:
                return LocalizedString.shareErrorRestricted.localized
            case .iCloudNotAvailable:
                return LocalizedString.shareErrorUnavailable.localized
            case .iCloudStatusUnknown:
                return LocalizedString.shareErrorStatusUnknown.localized
            case .iCloudTemporarilyUnavailable:
                return LocalizedString.shareErrorTemporarilyUnavailable.localized
            case .networkError:
                return LocalizedString.shareErrorNetwork.localized
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .iCloudNotSignedIn:
                return LocalizedString.shareRecoverySignIn.localized
            case .emptySetlist:
                return LocalizedString.shareRecoveryAddSongs.localized
            case .networkError:
                return LocalizedString.shareRecoveryCheckNetwork.localized
            case .iCloudTemporarilyUnavailable:
                return LocalizedString.shareRecoveryRetryLater.localized
            default:
                return nil
            }
        }
    }
}
