//
//  TeamEditRequestView.swift
//  Musicon
//
//  수정 요청 작성 (P5, R7) — 편집권 없는 팀원이 팀장/부팀장에게 변경을 요청.
//  요청은 저장 후 동기화로 관리자에게 전파(승인/반려는 TeamRequestInboxView).
//

import SwiftUI
import SwiftData

struct TeamEditRequestView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let teamID: UUID
    let targetType: TeamChangeTarget
    let targetID: UUID
    let targetTitle: String

    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.teamRequestTarget.localized) {
                    Text(targetTitle).foregroundStyle(Color.textPrimary)
                }
                Section(LocalizedString.teamRequestContent.localized) {
                    TextField(LocalizedString.teamRequestPlaceholder.localized, text: $message, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section {
                    Text(LocalizedString.teamRequestFooter.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .navigationTitle(LocalizedString.teamRequestAction.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(LocalizedString.actionCancel.localized) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.teamRequestSend.localized) { submit() }.fontWeight(.semibold)
                        .disabled(message.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func submit() {
        let activity = TeamActivityService(context: teamContext)
        activity.createRequest(teamID: teamID, targetType: targetType, targetID: targetID,
                               message: message.trimmingCharacters(in: .whitespaces))
        try? activity.save()
        // 동기화로 관리자에게 전파
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == teamID }) {
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
        }
        dismiss()
    }
}
