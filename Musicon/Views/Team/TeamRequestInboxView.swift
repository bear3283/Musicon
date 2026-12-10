//
//  TeamRequestInboxView.swift
//  Musicon
//
//  수정 요청 — 메시지형 흐름.
//  요청은 팀원이 남기는 '메시지'이고, 콘텐츠를 자동으로 바꾸지 않는다.
//  팀장/부팀장: 요청 → [열기]로 해당 곡/콘티로 이동해 직접 수정 → [반영 완료] 또는 [반려].
//  요청자: '내 요청'(TeamMyRequestsView)에서 대기/반영/반려 상태를 확인.
//

import SwiftUI
import SwiftData

// MARK: - 수신함 (팀장/부팀장)

struct TeamRequestInboxView: View {
    @Environment(\.modelContext) private var teamContext

    let teamID: UUID
    let membership: TeamMembership?

    @State private var pending: [TeamEditRequest] = []
    @State private var resolved: [TeamEditRequest] = []

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            if pending.isEmpty && resolved.isEmpty {
                TeamRequestEmptyView(text: LocalizedString.teamRequestEmpty.localized)
            } else {
                List {
                    Section {
                        if pending.isEmpty {
                            Text(LocalizedString.teamRequestEmpty.localized)
                                .font(.bodyMedium)
                                .foregroundStyle(Color.textSecondary)
                                .listRowBackground(Color.surfaceCard)
                        }
                        ForEach(pending) { req in
                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                TeamRequestRow(request: req, membership: membership)
                                HStack(spacing: Spacing.md) {
                                    Button { resolve(req, approved: true) } label: {
                                        Label(LocalizedString.teamRequestApprove.localized, systemImage: "checkmark.circle")
                                            .font(.labelLarge)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, Spacing.md)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(Color.brandAccent))
                                    }
                                    Button { resolve(req, approved: false) } label: {
                                        Label(LocalizedString.teamRequestReject.localized, systemImage: "xmark.circle")
                                            .font(.labelLarge)
                                            .foregroundStyle(Color.textSecondary)
                                            .padding(.horizontal, Spacing.md)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(Color.surfaceSubtle))
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                            .listRowBackground(Color.surfaceCard)
                        }
                    } header: {
                        Text(LocalizedString.teamRequestPendingHeader.localized)
                    } footer: {
                        Text(LocalizedString.teamRequestInboxFooter.localized)
                    }

                    if !resolved.isEmpty {
                        Section(LocalizedString.teamRequestHistoryHeader.localized) {
                            ForEach(resolved) { req in
                                TeamRequestRow(request: req, membership: membership, showsStatus: true)
                                    .padding(.vertical, 4)
                                    .listRowBackground(Color.surfaceCard)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle(LocalizedString.teamMenuRequests.localized)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: reload)
    }

    private func reload() {
        let activity = TeamActivityService(context: teamContext)
        pending = activity.pendingRequests(teamID: teamID)
        resolved = activity.resolvedRequests(teamID: teamID)
    }

    private func resolve(_ req: TeamEditRequest, approved: Bool) {
        let activity = TeamActivityService(context: teamContext)
        activity.resolveRequest(req, approved: approved)
        // 처리 결과 로그 — 반영/반려로 동사만 갈아끼우지 않고 완성 문장을 고른다
        let key = approved
            ? LocalizedString.teamActivityRequestApproved
            : LocalizedString.teamActivityRequestRejected
        let myName = membership?.displayName.isEmpty == false ? membership!.displayName : TeamCurrentUser.displayName
        activity.log(teamID: teamID, targetType: req.targetType, targetID: req.targetID,
                     changeType: .comment,
                     summary: key.localized(myName, req.requesterName))
        try? activity.save()
        reload()
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == teamID }) {
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
        }
    }
}

// MARK: - 내 요청 (요청자)

struct TeamMyRequestsView: View {
    @Environment(\.modelContext) private var teamContext

    let teamID: UUID
    let membership: TeamMembership?

    @State private var requests: [TeamEditRequest] = []

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            if requests.isEmpty {
                TeamRequestEmptyView(text: LocalizedString.teamMyRequestsEmpty.localized)
            } else {
                List {
                    Section {
                        ForEach(requests) { req in
                            TeamRequestRow(request: req, membership: membership, showsStatus: true, showsRequester: false)
                                .padding(.vertical, 4)
                                .listRowBackground(Color.surfaceCard)
                        }
                    } footer: {
                        Text(LocalizedString.teamMyRequestsFooter.localized)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle(LocalizedString.teamMyRequestsTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: reload)
        .refreshable { await refresh() }
    }

    private func reload() {
        requests = TeamActivityService(context: teamContext).myRequests(teamID: teamID)
    }

    private func refresh() async {
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == teamID }) {
            await TeamSyncService.shared.sync(team: team, context: teamContext)
        }
        reload()
    }
}

// MARK: - 공용 행

/// 요청 1건: 대상(곡/콘티 제목 + 열기), 요청자, 메시지, 날짜, (선택) 상태 배지.
private struct TeamRequestRow: View {
    @Environment(\.modelContext) private var teamContext

    let request: TeamEditRequest
    let membership: TeamMembership?
    var showsStatus: Bool = false
    var showsRequester: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: request.targetType == .setlist ? "music.note.list" : "music.note")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.brandAccent)
                targetLink
                Spacer(minLength: Spacing.sm)
                if showsStatus { statusBadge }
            }
            Text(request.message)
                .font(.cardSubtitle)
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                if showsRequester {
                    Text(request.requesterName)
                    Text("·")
                }
                Text(request.createdAt, format: .dateTime.month().day().hour().minute())
            }
            .font(.labelMedium)
            .foregroundStyle(Color.textSecondary)
        }
    }

    /// 대상 제목. 대상이 남아 있으면 탭해서 바로 열 수 있다(팀장이 직접 수정하러 가는 동선).
    @ViewBuilder
    private var targetLink: some View {
        let id = request.targetID
        if request.targetType == .setlist,
           let setlist = (try? teamContext.fetch(FetchDescriptor<TeamSetlist>(predicate: #Predicate { $0.id == id })))?.first {
            NavigationLink {
                TeamSetlistDetailView(setlist: setlist, membership: membership).teamStore()
            } label: {
                linkLabel(setlist.title)
            }
            .buttonStyle(.plain)
        } else if request.targetType != .setlist,
                  let song = (try? teamContext.fetch(FetchDescriptor<TeamSong>(predicate: #Predicate { $0.id == id })))?.first {
            NavigationLink {
                TeamSongDetailView(song: song, membership: membership).teamStore()
            } label: {
                linkLabel(song.title)
            }
            .buttonStyle(.plain)
        } else {
            Text(LocalizedString.teamRequestTargetDeleted.localized)
                .font(.labelLarge)
                .foregroundStyle(Color.textSecondary)
        }
    }

    private func linkLabel(_ title: String) -> some View {
        HStack(spacing: 2) {
            Text(title)
                .font(.labelLarge)
                .foregroundStyle(Color.brandAccent)
                .lineLimit(1)
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.brandAccent)
        }
    }

    private var statusBadge: some View {
        let (text, color): (String, Color) = {
            switch request.status {
            case .pending:  return (LocalizedString.teamRequestStatusPending.localized, .orange)
            case .approved: return (LocalizedString.teamRequestStatusApproved.localized, .green)
            case .rejected: return (LocalizedString.teamRequestStatusRejected.localized, Color.textSecondary)
            }
        }()
        return Text(text)
            .font(.labelSmall.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}

private struct TeamRequestEmptyView: View {
    let text: String
    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Color.textSecondary)
            Text(text)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(Spacing.lg)
    }
}
