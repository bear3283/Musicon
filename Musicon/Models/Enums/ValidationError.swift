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
        }
    }
}
