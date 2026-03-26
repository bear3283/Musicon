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

    fileprivate let containerIdentifier = "iCloud.com.bear3745.Musicon.v2"

    fileprivate lazy var container: CKContainer = {
        CKContainer(identifier: containerIdentifier)
    }()

    fileprivate lazy var privateDatabase: CKDatabase = {
        container.privateCloudDatabase
    }()

    fileprivate lazy var sharedDatabase: CKDatabase = {
        container.sharedCloudDatabase
    }()

    fileprivate lazy var publicDatabase: CKDatabase = {
        container.publicCloudDatabase
    }()

    // MARK: - Error Handling

    /// Convert CloudKit error to user-friendly SharingError
    fileprivate func handleCloudKitError(_ error: Error) -> Error {
        // production schema 에러 감지: CKError 여부와 무관하게 먼저 확인
        let errorDescription = error.localizedDescription
        if errorDescription.contains("production schema") || errorDescription.contains("PublicSharedSetlist") {
            return SharingError.invalidData(reason: "공유 기능을 설정하는 중입니다. 잠시 후 다시 시도해주세요.")
        }

        guard let ckError = error as? CKError else {
            return error
        }

        // CKError userInfo에서 production schema 에러 메시지 추가 확인
        if let errorString = ckError.userInfo[NSLocalizedDescriptionKey] as? String,
           (errorString.contains("production schema") || errorString.contains("PublicSharedSetlist")) {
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
    fileprivate func validateSharingPrerequisites() async throws {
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
    fileprivate func validateSong(_ song: Song) throws {
        if song.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: "곡 제목이 비어있습니다")
        }
    }

    /// Validate setlist before sharing
    fileprivate func validateSetlist(_ setlist: Setlist) throws {
        if setlist.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SharingError.invalidData(reason: "콘티 제목이 비어있습니다")
        }

        guard let items = setlist.items, !items.isEmpty else {
            throw SharingError.emptySetlist
        }
    }

    // MARK: - Serialization Helpers

    /// Create CKAssets from image data array
    fileprivate func createAssets(from images: [Data]) throws -> [CKAsset] {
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
    fileprivate func loadImages(from assets: [CKAsset]) throws -> [Data] {
        return try assets.compactMap { asset in
            guard let fileURL = asset.fileURL else { return nil }
            return try Data(contentsOf: fileURL)
        }
    }

    /// Serialize song sections to JSON data
    fileprivate func serializeSections(_ sections: [SongSection]) throws -> Data {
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
    fileprivate func deserializeSections(_ data: Data) throws -> [[String: Any]] {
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
