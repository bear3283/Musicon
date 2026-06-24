//
//  TeamSetlistDetailView.swift
//  Musicon
//
//  팀 콘티 상세 (P3 조회 + P3b 순서 편집) — 곡 목록 표시, 권한 시 순서 변경(R10 알림).
//  편집권 없으면 보기 전용 + 수정요청(R7).
//

import SwiftUI
import SwiftData

struct TeamSetlistDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let setlist: TeamSetlist
    let membership: TeamMembership?

    @State private var items: [TeamSetlistItem] = []
    @State private var isReordering = false
    @State private var showingRequest = false

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            if items.isEmpty {
                VStack {
                    Spacer()
                    Text("곡이 없습니다").font(.bodyMedium).foregroundStyle(Color.textSecondary)
                    Spacer()
                }
            } else {
                List {
                    ForEach(items) { item in
                        NavigationLink {
                            TeamSetlistItemDetailView(item: item)
                        } label: {
                            HStack(spacing: Spacing.md) {
                                Text("\(item.order + 1)")
                                    .font(.labelLarge)
                                    .foregroundStyle(Color.textSecondary)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title).foregroundStyle(Color.textPrimary)
                                    if let key = item.key {
                                        Text(key).font(.labelMedium).foregroundStyle(Color.textSecondary)
                                    }
                                }
                                Spacer()
                                if !item.sheetMusicImages.isEmpty {
                                    Image(systemName: "doc.richtext")
                                        .font(.labelMedium)
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                        }
                        .listRowBackground(Color.surfaceCard)
                    }
                    .onMove(perform: moveItems)  // editMode active(순서 변경 모드)일 때만 작동
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .environment(\.editMode, .constant(isReordering ? .active : .inactive))
            }
        }
        .navigationTitle(setlist.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                trailingToolbarButton
            }
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id, targetTitle: setlist.title)
        }
        .onAppear(perform: reload)
    }

    @ViewBuilder
    private var trailingToolbarButton: some View {
        if canEdit {
            Button(isReordering ? "완료" : "순서 변경") {
                if isReordering { commitReorder() }
                isReordering.toggle()
            }
        } else if canRequest {
            Button { showingRequest = true } label: { Image(systemName: "exclamationmark.bubble") }
                .accessibilityLabel("수정 요청")
        }
    }

    private func reload() {
        items = (setlist.items ?? []).sorted { $0.order < $1.order }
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
