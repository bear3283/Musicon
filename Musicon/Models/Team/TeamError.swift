//
//  TeamError.swift
//  Musicon
//
//  찬양팀 기능 전용 오류 타입. ValidationError(개인 데이터, .strings 의존)와 분리하여
//  팀 기능 단계적 개발 중 현지화 키 추가 부담 없이 확장 가능하게 유지.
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
        case .emptyTeamName:     return "팀 이름을 입력해주세요"
        case .teamNameTooLong:   return "팀 이름은 30자 이하로 입력해주세요"
        case .emptyFolderName:   return "폴더 이름을 입력해주세요"
        case .folderNameTooLong: return "폴더 이름은 30자 이하로 입력해주세요"
        case .notAuthorized:     return "이 작업을 수행할 권한이 없습니다"
        case .teamNotFound:      return "찬양팀을 찾을 수 없습니다"
        case .memberNotFound:    return "팀원을 찾을 수 없습니다"
        case .cannotRemoveLeader: return "팀장은 제거할 수 없습니다. 먼저 다른 팀원에게 팀장을 위임해주세요"
        }
    }
}
