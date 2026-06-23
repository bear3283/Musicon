//
//  TeamCurrentUser.swift
//  Musicon
//
//  현재 사용자 식별 (P1 임시) — CloudKit 미연동 단계에서 로컬 영구 UUID 사용.
//  P4에서 CKContainer.userRecordID(CKUserRecordID)로 교체 예정.
//  팀 생성자 = 팀장 식별, 변경 작성자(lastEditedBy/authorUserID) 기록에 사용.
//

import Foundation

enum TeamCurrentUser {
    private static let idKey = "team.currentUser.localID"
    private static let nameKey = "team.currentUser.displayName"

    /// 로컬 영구 사용자 ID. 최초 접근 시 생성 후 UserDefaults에 저장.
    /// ⚠️ P1 한정 — P2/P4에서 CKUserRecordID로 교체. 기기 간 동일성 보장 안 됨.
    static var id: String {
        if let existing = UserDefaults.standard.string(forKey: idKey) {
            return existing
        }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: idKey)
        return new
    }

    /// 표시 이름. 미설정 시 기본값.
    static var displayName: String {
        get { UserDefaults.standard.string(forKey: nameKey) ?? "나" }
        set { UserDefaults.standard.set(newValue, forKey: nameKey) }
    }
}
