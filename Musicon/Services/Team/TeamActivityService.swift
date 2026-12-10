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

    // MARK: - Pruning

    /// 팀당 보관할 변경 로그 최대 개수. 활동 피드는 "최근에 무슨 일이 있었나"를 보는 용도라
    /// 무한 보관할 이유가 없다.
    static let maxChangeLogsPerTeam = 300

    /// 오래된 변경 로그를 잘라낸다. **로컬 삭제만 하고, 삭제된 ID를 돌려준다** —
    /// 호출 측(TeamSyncService)이 CloudKit 에도 전파해야 다시 내려받지 않는다.
    ///
    /// ⚠️ 왜 필요한가: 로그는 무한 누적되는데 `recordsForTeam` 이 매 동기화마다 팀의 **모든**
    /// 레코드를 push 한다. 로그만으로도 CloudKit 의 단일 요청 레코드 한도에 도달할 수 있고,
    /// 그러면 그 팀의 동기화가 통째로 실패한다.
    @discardableResult
    func pruneChangeLogs(teamID: UUID, keeping limit: Int = maxChangeLogsPerTeam) -> [UUID] {
        let logs = changeLogs(teamID: teamID)   // 최신순
        guard logs.count > limit else { return [] }
        let stale = logs[limit...]
        let ids = stale.map(\.id)
        stale.forEach { context.delete($0) }
        return ids
    }

    // MARK: - Summary Builders ("무엇을 어떻게")

    /// 곡 정보 변경 요약 — 변경된 필드만 "이전→이후"로 나열(R10).
    static func songInfoSummary(title: String, changes: [(field: String, old: String, new: String)]) -> String {
        let author = TeamCurrentUser.displayName
        guard !changes.isEmpty else {
            return LocalizedString.teamActivityInfoChangedGeneric.localized(author, title)
        }
        let detail = changes.map { "\($0.field) \($0.old)→\($0.new)" }.joined(separator: ", ")
        return LocalizedString.teamActivityInfoChangedDetail.localized(author, title, detail)
    }

    /// 곡 구조 수정 요약(R10).
    static func songStructureSummary(title: String) -> String {
        LocalizedString.teamActivityStructureEdited.localized(TeamCurrentUser.displayName, title)
    }

    /// 콘티 순서 수정 요약(R10).
    static func setlistReorderSummary(title: String) -> String {
        LocalizedString.teamActivitySetlistReordered.localized(TeamCurrentUser.displayName, title)
    }

    /// 곡 삭제 요약(R10).
    static func songRemovedSummary(title: String) -> String {
        LocalizedString.teamActivitySongRemoved.localized(TeamCurrentUser.displayName, title)
    }

    /// 곡/콘티 추가 요약.
    /// 종류 단어를 문장에 끼워 넣지 않고 완성 문장 두 개를 둔다 — 한국어 조사('을/를')는
    /// 다른 언어에 없고, 어순도 달라 조각을 조립하면 문장이 무너진다.
    static func addedSummary(title: String, isSetlist: Bool) -> String {
        let key = isSetlist ? LocalizedString.teamActivityAddedSetlist : LocalizedString.teamActivityAddedSong
        return key.localized(TeamCurrentUser.displayName, title)
    }

    // MARK: - Edit Request (R7)

    @discardableResult
    func createRequest(
        teamID: UUID,
        targetType: TeamChangeTarget,
        targetID: UUID,
        message: String
    ) -> TeamEditRequest {
        // 요청자 이름은 "팀에서 쓰는 내 이름"(멤버십) 우선 — 전역 기본값('나')이 팀장에게 보이지 않도록.
        let teams = (try? context.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        let teamName: String? = teams.first(where: { $0.id == teamID }).flatMap { team in
            (try? TeamService(context: context).myMembership(in: team))??.displayName
        }
        let req = TeamEditRequest(
            teamID: teamID,
            targetType: targetType,
            targetID: targetID,
            requesterUserID: TeamCurrentUser.id,
            requesterName: (teamName?.isEmpty == false ? teamName! : TeamCurrentUser.displayName),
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

    /// 처리된(반영/반려) 요청 — 수신함 하단 '처리 내역'용. 최근순.
    func resolvedRequests(teamID: UUID, limit: Int = 30) -> [TeamEditRequest] {
        let all = (try? context.fetch(FetchDescriptor<TeamEditRequest>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        ))) ?? []
        return Array(all.filter { $0.teamID == teamID && $0.status != .pending }
            .sorted { ($0.reviewedAt ?? $0.createdAt) > ($1.reviewedAt ?? $1.createdAt) }
            .prefix(limit))
    }

    /// 내가 보낸 요청 — 요청자가 처리 결과(대기/반영/반려)를 확인하는 '내 요청' 화면용.
    func myRequests(teamID: UUID) -> [TeamEditRequest] {
        let me = TeamCurrentUser.id
        let all = (try? context.fetch(FetchDescriptor<TeamEditRequest>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        ))) ?? []
        return all.filter { $0.teamID == teamID && $0.requesterUserID == me }
    }

    /// 요청 대상(곡/콘티)의 현재 제목. 대상이 삭제됐으면 nil.
    func targetTitle(of req: TeamEditRequest) -> String? {
        let id = req.targetID
        switch req.targetType {
        case .setlist:
            return (try? context.fetch(FetchDescriptor<TeamSetlist>(predicate: #Predicate { $0.id == id })))?.first?.title
        default:
            return (try? context.fetch(FetchDescriptor<TeamSong>(predicate: #Predicate { $0.id == id })))?.first?.title
        }
    }

    /// 요청은 '메시지'다 — 승인(approved)은 "팀장이 직접 수정해 반영했음" 표시일 뿐 콘텐츠를 자동 변경하지 않는다.
    func resolveRequest(_ req: TeamEditRequest, approved: Bool) {
        req.status = approved ? .approved : .rejected
        req.reviewedByUserID = TeamCurrentUser.id
        req.reviewedAt = Date()
    }

    func save() throws { try context.save() }
}
