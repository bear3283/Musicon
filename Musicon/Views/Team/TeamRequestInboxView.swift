//
//  TeamRequestInboxView.swift
//  Musicon
//
//  수정 요청 수신함 (P5, R7) — 팀장/부팀장이 팀원의 수정 요청을 승인/반려.
//  승인 시 변경 로그 기록(실제 콘텐츠 적용은 요청 내용에 따라 수동 — P5 범위).
//

import SwiftUI
import SwiftData

struct TeamRequestInboxView: View {
    @Environment(\.modelContext) private var teamContext

    let teamID: UUID

    @State private var requests: [TeamEditRequest] = []

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            if requests.isEmpty {
                VStack(spacing: Spacing.md) {
                    Image(systemName: "tray")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(Color.textSecondary)
                    Text(LocalizedString.teamRequestEmpty.localized)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            } else {
                List {
                    ForEach(requests) { req in
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text(req.requesterName)
                                .font(.labelLarge)
                                .foregroundStyle(Color.textSecondary)
                            Text(req.message)
                                .font(.cardSubtitle)
                                .foregroundStyle(Color.textPrimary)
                            HStack(spacing: Spacing.md) {
                                Button {
                                    resolve(req, approved: true)
                                } label: {
                                    Label(LocalizedString.teamRequestApprove.localized, systemImage: "checkmark.circle")
                                        .font(.labelLarge)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, Spacing.md)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Color.brandAccent))
                                }
                                Button {
                                    resolve(req, approved: false)
                                } label: {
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
        requests = TeamActivityService(context: teamContext).pendingRequests(teamID: teamID)
    }

    private func resolve(_ req: TeamEditRequest, approved: Bool) {
        let activity = TeamActivityService(context: teamContext)
        activity.resolveRequest(req, approved: approved)
        // 처리 결과 로그 — 승인/반려로 동사만 갈아끼우지 않고 완성 문장을 고른다
        let key = approved
            ? LocalizedString.teamActivityRequestApproved
            : LocalizedString.teamActivityRequestRejected
        activity.log(teamID: teamID, targetType: req.targetType, targetID: req.targetID,
                     changeType: .comment,
                     summary: key.localized(TeamCurrentUser.displayName, req.requesterName))
        try? activity.save()
        reload()
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == teamID }) {
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
        }
    }
}
