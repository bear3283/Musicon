//
//  TeamActivityService.swift
//  Musicon
//
//  찬양팀 활동 기록 (P5) — 변경 로그(R9,R10) 생성 + 수정요청(R7) 처리.
//  "누가/무엇을/어떻게"를 사람이 읽는 요약 문장으로 조립. 곡 정보 변경·곡 구조 수정·
//  콘티 순서 수정·곡 삭제 등을 분류 기록. 변경 후 CloudKit 동기화로 팀원에게 전파.
//

import Foundation
import SwiftData

@MainActor
struct TeamActivityService {
    let context: ModelContext   // 저장소 B

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Change Log (R9, R10)

    /// 변경 로그 1건 생성. summary는 호출 측에서 조립하거나 헬퍼 사용.
    @discardableResult
    func log(
        teamID: UUID,
        targetType: TeamChangeTarget,
        targetID: UUID,
        changeType: TeamChangeType,
        summary: String,
        diffJSON: String? = nil
    ) -> TeamChangeLogEntry {
        let entry = TeamChangeLogEntry(
            teamID: teamID,
            targetType: targetType,
            targetID: targetID,
            changeType: changeType,
            authorUserID: TeamCurrentUser.id,
            authorName: TeamCurrentUser.displayName,
            summaryText: summary,
            diffJSON: diffJSON
        )
        context.insert(entry)
        return entry
    }

    /// 팀의 변경 로그(최신순).
    func changeLogs(teamID: UUID) -> [TeamChangeLogEntry] {
        let all = (try? context.fetch(FetchDescriptor<TeamChangeLogEntry>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        ))) ?? []
        return all.filter { $0.teamID == teamID }
    }

    // MARK: - Summary Builders ("무엇을 어떻게")

    /// 곡 정보 변경 요약 — 변경된 필드만 "이전→이후"로 나열(R10).
    static func songInfoSummary(title: String, changes: [(field: String, old: String, new: String)]) -> String {
        let author = TeamCurrentUser.displayName
        guard !changes.isEmpty else { return "\(author)님이 '\(title)' 정보를 수정했습니다" }
        let detail = changes.map { "\($0.field) \($0.old)→\($0.new)" }.joined(separator: ", ")
        return "\(author)님이 '\(title)'의 \(detail)"
    }

    /// 곡 구조 수정 요약(R10).
    static func songStructureSummary(title: String) -> String {
        "\(TeamCurrentUser.displayName)님이 '\(title)'의 곡 구조를 수정했습니다"
    }

    /// 콘티 순서 수정 요약(R10).
    static func setlistReorderSummary(title: String) -> String {
        "\(TeamCurrentUser.displayName)님이 '\(title)' 콘티의 곡 순서를 변경했습니다"
    }

    /// 곡 삭제 요약(R10).
    static func songRemovedSummary(title: String) -> String {
        "\(TeamCurrentUser.displayName)님이 '\(title)' 곡을 삭제했습니다"
    }

    /// 곡/콘티 추가 요약.
    static func addedSummary(title: String, isSetlist: Bool) -> String {
        let kind = isSetlist ? "콘티" : "곡"
        return "\(TeamCurrentUser.displayName)님이 '\(title)' \(kind)을(를) 추가했습니다"
    }

    // MARK: - Edit Request (R7)

    @discardableResult
    func createRequest(
        teamID: UUID,
        targetType: TeamChangeTarget,
        targetID: UUID,
        message: String
    ) -> TeamEditRequest {
        let req = TeamEditRequest(
            teamID: teamID,
            targetType: targetType,
            targetID: targetID,
            requesterUserID: TeamCurrentUser.id,
            requesterName: TeamCurrentUser.displayName,
            message: message
        )
        context.insert(req)
        return req
    }

    func pendingRequests(teamID: UUID) -> [TeamEditRequest] {
        let all = (try? context.fetch(FetchDescriptor<TeamEditRequest>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        ))) ?? []
        return all.filter { $0.teamID == teamID && $0.status == .pending }
    }

    func resolveRequest(_ req: TeamEditRequest, approved: Bool) {
        req.status = approved ? .approved : .rejected
        req.reviewedByUserID = TeamCurrentUser.id
        req.reviewedAt = Date()
    }

    func save() throws { try context.save() }
}
