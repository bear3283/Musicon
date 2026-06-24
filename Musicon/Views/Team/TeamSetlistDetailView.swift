//
//  TeamSetlistDetailView.swift
//  Musicon
//
//  팀 콘티 상세 — 기존 SetlistDetailView를 그대로 재사용해 개인 콘티와 100% 동일한 UI로 표시.
//  TeamSetlist → 임시 Setlist(격리 in-memory) 변환 후 읽기 전용으로 띄움(곡 펼침·악보 동일).
//  순서 변경(권한자)은 별도 시트로 분리(R10 알림), 편집권 없으면 수정 요청(R7).
//

import SwiftUI
import SwiftData

struct TeamSetlistDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let setlist: TeamSetlist
    let membership: TeamMembership?

    @State private var previewSetlist: Setlist?
    @State private var showingRequest = false
    @State private var showingReorder = false

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    var body: some View {
        Group {
            if let previewSetlist {
                // 기존 콘티 상세 화면을 그대로 재사용(읽기 전용) — 개인 콘티와 동일한 UI(곡 펼침·악보)
                SetlistDetailView(setlist: previewSetlist, isReadOnly: true)
                    .modelContainer(TeamModelAdapter.previewContainer)
            } else {
                Color.brandSurface.ignoresSafeArea()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                trailingToolbarButton
            }
        }
        .sheet(isPresented: $showingReorder, onDismiss: refresh) {
            TeamSetlistReorderView(setlist: setlist)
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id, targetTitle: setlist.title)
        }
        .onAppear(perform: refresh)
    }

    @ViewBuilder
    private var trailingToolbarButton: some View {
        if canEdit {
            Button { showingReorder = true } label: { Image(systemName: "arrow.up.arrow.down") }
                .accessibilityLabel("곡 순서 변경")
        } else if canRequest {
            Button { showingRequest = true } label: { Image(systemName: "exclamationmark.bubble") }
                .accessibilityLabel("수정 요청")
        }
    }

    private func refresh() {
        previewSetlist = TeamModelAdapter.previewSetlist(from: setlist)
    }
}

// MARK: - 순서 변경 시트 (권한자)

private struct TeamSetlistReorderView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let setlist: TeamSetlist
    @State private var items: [TeamSetlistItem] = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(items) { item in
                    HStack(spacing: Spacing.md) {
                        Text("\(item.order + 1)")
                            .font(.labelLarge)
                            .foregroundStyle(Color.textSecondary)
                            .frame(width: 24)
                        Text(item.title).foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(Color.textTertiary)
                    }
                }
                .onMove(perform: moveItems)
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("곡 순서 변경")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") { commitReorder(); dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                items = (setlist.items ?? []).sorted { $0.order < $1.order }
            }
        }
    }

    private func moveItems(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
        for (idx, item) in items.enumerated() { item.order = idx }
    }

    private func commitReorder() {
        setlist.updatedAt = Date()
        setlist.lastEditedByUserID = TeamCurrentUser.id
        // 변경 로그(R10) + 동기화
        let activity = TeamActivityService(context: teamContext)
        activity.log(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id,
                     changeType: .setlistReordered,
                     summary: TeamActivityService.setlistReorderSummary(title: setlist.title))
        try? teamContext.save()
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == setlist.teamID }) {
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
        }
    }
}
