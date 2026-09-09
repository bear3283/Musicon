//
//  TeamError.swift
//  Musicon
//
//  찬양팀 기능 전용 오류 타입. ValidationError(개인 데이터)와 타입은 분리해 두되,
//  문구는 다른 화면과 같이 .strings에서 가져온다 — 이 메시지는 사용자에게 그대로 노출된다.
//

import Foundation

enum TeamError: LocalizedError {
    case emptyTeamName
    case teamNameTooLong
    case emptyFolderName
    case folderNameTooLong
    case notAuthorized          // 권한 부족
    case teamNotFound
    case memberNotFound
    case cannotRemoveLeader     // 팀장은 제거 불가(위임 먼저)

    var errorDescription: String? {
        switch self {
        case .emptyTeamName:     return LocalizedString.teamErrorEmptyTeamName.localized
        case .teamNameTooLong:   return LocalizedString.teamErrorTeamNameTooLong.localized
        case .emptyFolderName:   return LocalizedString.teamErrorEmptyFolderName.localized
        case .folderNameTooLong: return LocalizedString.teamErrorFolderNameTooLong.localized
        case .notAuthorized:     return LocalizedString.teamErrorNotAuthorized.localized
        case .teamNotFound:      return LocalizedString.teamErrorTeamNotFound.localized
        case .memberNotFound:    return LocalizedString.teamErrorMemberNotFound.localized
        case .cannotRemoveLeader: return LocalizedString.teamErrorCannotRemoveLeader.localized
        }
    }
}
