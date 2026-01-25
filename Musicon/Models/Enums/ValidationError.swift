//
//  ValidationError.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import Foundation

enum ValidationError: LocalizedError {
    case emptyTitle
    case invalidTempo
    case duplicateOrder
    case imageCompressionFailed
    case imageLimitExceeded

    // MARK: - Tag Errors (Phase 1)
    case emptyTagName
    case tagNameTooLong
    case duplicateTagName

    // MARK: - Folder Errors (Phase 2)
    case emptyFolderName
    case folderNameTooLong
    case circularFolderReference
    case folderDepthExceeded
    case cannotDeleteSystemFolder
    case folderHasSubfolders

    var errorDescription: String? {
        switch self {
        case .emptyTitle:
            return LocalizedString.alertValidationEmptyTitle.localized
        case .invalidTempo:
            return LocalizedString.errorInvalidTempo.localized
        case .duplicateOrder:
            return LocalizedString.errorDuplicateOrder.localized
        case .imageCompressionFailed:
            return LocalizedString.errorImageCompressionFailed.localized
        case .imageLimitExceeded:
            return LocalizedString.alertImageLimitMessage.localized

        // Tag Errors
        case .emptyTagName:
            return LocalizedString.errorEmptyTagName.localized
        case .tagNameTooLong:
            return LocalizedString.errorTagNameTooLong.localized
        case .duplicateTagName:
            return LocalizedString.errorDuplicateTagName.localized

        // Folder Errors
        case .emptyFolderName:
            return LocalizedString.errorEmptyFolderName.localized
        case .folderNameTooLong:
            return LocalizedString.errorFolderNameTooLong.localized
        case .circularFolderReference:
            return LocalizedString.errorCircularFolderReference.localized
        case .folderDepthExceeded:
            return LocalizedString.errorFolderDepthExceeded.localized
        case .cannotDeleteSystemFolder:
            return LocalizedString.errorCannotDeleteSystemFolder.localized
        case .folderHasSubfolders:
            return LocalizedString.errorFolderHasSubfolders.localized
        }
    }
}
