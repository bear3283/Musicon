//
//  TeamTargetPicker.swift
//  Musicon
//
//  AddToTeamPicker의 역방향 — 보낼 대상이 이미 정해져 있고 "어느 팀 / 어느 폴더"를 고른다.
//  콘티 곡을 팀 자료실로 밀어넣을 때 사용(개인 곡 상세 등 다른 화면에서도 재사용 가능).
//
//  저장소 경계: 이 시트는 개인 컨테이너(저장소 A) 화면에서 열리므로 팀 데이터는
//  TeamDataStore.container에서 직접 fetch한다. 두 컨테이너를 섞지 않고, 값 복사만 단방향.
//

import SwiftUI
import SwiftData

struct TeamTargetPicker: View {
    @Environment(\.dismiss) private var dismiss

    /// 시트 상단에 보여줄 대상 이름 (예: 곡 제목)
    let itemTitle: String
    /// 팀·폴더가 확정되면 호출. 저장·동기화는 호출부 책임.
    let onConfirm: (_ teamID: UUID, _ folderID: UUID?) -> Void

    @State private var editableTeams: [WorshipTeam] = []
    @State private var selectedTeamID: UUID?
    @State private var folders: [TeamFolder] = []
    @State private var selectedFolderID: UUID?
    @State private var didLoad = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()

                if editableTeams.isEmpty {
                    noTeamHint
                } else {
                    List {
                        Section {
                            Text(itemTitle)
                                .font(.cardTitle)
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(2)
                        } header: {
                            Text(LocalizedString.teamTargetSongHeader.localized)
                        }

                        Section(LocalizedString.teamTargetTeamHeader.localized) {
                            ForEach(editableTeams) { team in
                                row(title: team.name,
                                    icon: team.iconName,
                                    isSelected: selectedTeamID == team.id) {
                                    selectTeam(team.id)
                                }
                            }
                        }

                        Section {
                            row(title: LocalizedString.teamTargetLibraryRoot.localized,
                                icon: "tray",
                                isSelected: selectedFolderID == nil) {
                                selectedFolderID = nil
                            }
                            ForEach(folders) { folder in
                                row(title: folder.name,
                                    icon: folder.iconName,
                                    isSelected: selectedFolderID == folder.id) {
                                    selectedFolderID = folder.id
                                }
                            }
                        } header: {
                            Text(LocalizedString.teamTargetFolderHeader.localized)
                        } footer: {
                            if folders.isEmpty {
                                Text(LocalizedString.teamTargetNoFolders.localized)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle(LocalizedString.teamAddToLibrary.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        if let teamID = selectedTeamID {
                            onConfirm(teamID, selectedFolderID)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedTeamID == nil)
                }
            }
            .onAppear {
                guard !didLoad else { return }
                didLoad = true
                loadTeams()
            }
        }
    }

    // MARK: - Rows

    private func row(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Image(systemName: icon)
                    .frame(width: 24)
                    .foregroundStyle(Color.brandAccent)
                Text(title)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.brandAccent)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var noTeamHint: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "person.3")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.brandAccent)
            Text(LocalizedString.teamTargetNoEditableTeamsTitle.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
            Text(LocalizedString.teamTargetNoEditableTeamsMessage.localized)
                .font(.cardCaption)
                .foregroundStyle(Color.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xl)
        }
    }

    // MARK: - Load

    /// 편집 권한이 있는 팀만 노출 — 권한 없는 팀을 비활성 상태로 보여주면 혼란만 준다
    private func loadTeams() {
        let ctx = TeamDataStore.container.mainContext
        let service = TeamService(context: ctx)
        let all = (try? ctx.fetch(FetchDescriptor<WorshipTeam>(sortBy: [SortDescriptor(\.name)]))) ?? []

        editableTeams = all.filter { team in
            ((try? service.myMembership(in: team))??.can(.editContent)) ?? false
        }

        if selectedTeamID == nil, let first = editableTeams.first {
            selectTeam(first.id)
        }
    }

    private func selectTeam(_ teamID: UUID) {
        selectedTeamID = teamID
        selectedFolderID = nil
        let ctx = TeamDataStore.container.mainContext
        folders = TeamContentService(context: ctx).folders(teamID: teamID, parentID: nil)
    }
}
