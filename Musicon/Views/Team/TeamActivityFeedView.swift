//
//  TeamActivityFeedView.swift
//  Musicon
//
//  팀 활동 피드 (P5, R9, R10) — 변경 로그를 "누가/무엇을/어떻게" 시간순으로 표시.
//  곡 구조 수정·콘티 순서 수정·곡 삭제·곡 정보 변경 등이 여기에 누적됨.
//

import SwiftUI
import SwiftData

struct TeamActivityFeedView: View {
    @Environment(\.modelContext) private var teamContext

    let teamID: UUID

    @State private var entries: [TeamChangeLogEntry] = []

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            if entries.isEmpty {
                VStack(spacing: Spacing.md) {
                    Image(systemName: "bell.slash")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(Color.textSecondary)
                    Text(LocalizedString.teamActivityEmpty.localized)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            } else {
                List {
                    ForEach(entries) { entry in
                        HStack(alignment: .top, spacing: Spacing.md) {
                            Image(systemName: entry.changeType.iconName)
                                .font(.system(size: 18))
                                .foregroundStyle(Color.brandAccent)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(Color.brandAccent.opacity(0.12)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.summaryText)
                                    .font(.cardSubtitle)
                                    .foregroundStyle(Color.textPrimary)
                                Text(entry.createdAt.formatted(.relative(presentation: .named)))
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(Color.surfaceCard)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle(LocalizedString.teamMenuActivity.localized)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: reload)
    }

    private func reload() {
        entries = TeamActivityService(context: teamContext).changeLogs(teamID: teamID)
    }
}
